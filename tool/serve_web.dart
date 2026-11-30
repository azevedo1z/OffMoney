import 'dart:async';
import 'dart:io';

const defaultPort = 47817;
const _minPort = 1024;
const _maxPort = 65535;
const _defaultRoot = 'build/web';
const _get = 'GET';
const _head = 'HEAD';
const List<String> _readMethods = [_get, _head];
const _fallbackFonts = 'fallback-fonts';

const String contentSecurityPolicy =
    "default-src 'self'; "
    "script-src 'self' 'wasm-unsafe-eval'; "
    "style-src 'self' 'unsafe-inline'; "
    "img-src 'self' data: blob:; "
    "font-src 'self' data:; "
    "worker-src 'self' blob:; "
    "connect-src 'self'; "
    "object-src 'none'; "
    "base-uri 'self'; "
    "form-action 'none'; "
    "frame-ancestors 'none'";

const Map<String, String> securityHeaders = {
  'Content-Security-Policy': contentSecurityPolicy,
  'Cross-Origin-Resource-Policy': 'same-origin',
  'Referrer-Policy': 'no-referrer',
  'X-Content-Type-Options': 'nosniff',
};

const _contentTypes = {
  'html': 'text/html; charset=utf-8',
  'js': 'text/javascript; charset=utf-8',
  'mjs': 'text/javascript; charset=utf-8',
  'json': 'application/json',
  'wasm': 'application/wasm',
  'css': 'text/css; charset=utf-8',
  'png': 'image/png',
  'ico': 'image/x-icon',
  'svg': 'image/svg+xml',
  'otf': 'font/otf',
  'ttf': 'font/ttf',
  'woff2': 'font/woff2',
  'txt': 'text/plain; charset=utf-8',
};

typedef _Reply = ({int status, Map<String, String> headers, File? body});

Future<void> main(List<String> arguments) async {
  final port = parsePort(arguments);
  if (port == null) {
    _fail('"${arguments.first}" is not a port from $_minPort to $_maxPort.');
    return;
  }
  final root = Directory(_defaultRoot);
  if (!root.existsSync()) {
    _fail('Run "flutter build web" first: $_defaultRoot is missing.');
    return;
  }
  final HttpServer server;
  try {
    server = await serveWeb(root, port: port);
  } on SocketException catch (error) {
    _fail('Port $port is unavailable (${error.osError?.message}).');
    return;
  }
  stdout.writeln('OffMoney: http://127.0.0.1:${server.port} (Ctrl+C to stop)');
}

int? parsePort(List<String> arguments) {
  if (arguments.isEmpty) return defaultPort;
  final port = int.tryParse(arguments.first);
  return port != null && port >= _minPort && port <= _maxPort ? port : null;
}

void _fail(String problem) {
  stderr
    ..writeln(problem)
    ..writeln('Usage: dart run tool/serve_web.dart [port]');
  exitCode = 1;
}

Future<HttpServer> serveWeb(Directory root, {int port = defaultPort}) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
  final site = _Site(root.resolveSymbolicLinksSync(), server.port);
  server.listen(
    (request) => unawaited(_respond(site, request).catchError(_report)),
  );
  return server;
}

void _report(Object error) => stderr.writeln('Request failed: $error');

Future<void> _respond(_Site site, HttpRequest request) async {
  final response = request.response;
  var sendingBody = false;
  try {
    final reply = await _route(site, request);
    response.statusCode = reply.status;
    securityHeaders.forEach(response.headers.set);
    reply.headers.forEach(response.headers.set);
    if (reply.body case final body? when request.method == _get) {
      sendingBody = true;
      await response.addStream(body.openRead());
    }
  } on Object catch (error) {
    _report(error);
    if (!sendingBody) response.statusCode = HttpStatus.internalServerError;
  } finally {
    await response.close();
  }
}

Future<_Reply> _route(_Site site, HttpRequest request) async {
  if (!site.accepts(request.headers.value(HttpHeaders.hostHeader))) {
    return _refusal(HttpStatus.forbidden);
  }
  if (!_readMethods.contains(request.method)) {
    return _refusal(
      HttpStatus.methodNotAllowed,
      headers: {HttpHeaders.allowHeader: _readMethods.join(', ')},
    );
  }
  final List<String> segments;
  try {
    segments = request.uri.pathSegments;
  } on FormatException {
    return _refusal(HttpStatus.badRequest);
  }
  final found = await site.fileAt(segments);
  if (found == null) return _missing(segments);
  final (file, stat) = found;
  final lastModified = {
    HttpHeaders.lastModifiedHeader: HttpDate.format(stat.modified),
  };
  if (_unchangedSince(request.headers.ifModifiedSince, stat.modified)) {
    return (
      status: HttpStatus.notModified,
      headers: lastModified,
      body: null,
    );
  }
  return (
    status: HttpStatus.ok,
    headers: {
      ...lastModified,
      HttpHeaders.contentTypeHeader: _contentTypeOf(file.path),
      HttpHeaders.contentLengthHeader: '${stat.size}',
      HttpHeaders.cacheControlHeader: 'no-cache',
    },
    body: file,
  );
}

_Reply _missing(List<String> segments) => segments.firstOrNull == _fallbackFonts
    ? (
        status: HttpStatus.ok,
        headers: {
          HttpHeaders.contentTypeHeader: 'font/woff2',
          HttpHeaders.contentLengthHeader: '0',
          HttpHeaders.cacheControlHeader: 'no-cache',
        },
        body: null,
      )
    : _refusal(HttpStatus.notFound);

_Reply _refusal(int status, {Map<String, String> headers = const {}}) =>
    (status: status, headers: headers, body: null);

bool _unchangedSince(DateTime? since, DateTime modified) =>
    since != null &&
    modified.millisecondsSinceEpoch ~/ Duration.millisecondsPerSecond <=
        since.millisecondsSinceEpoch ~/ Duration.millisecondsPerSecond;

String _contentTypeOf(String path) =>
    _contentTypes[path.split('.').last.toLowerCase()] ??
    'application/octet-stream';

final class _Site {
  _Site(this.root, int port) : _host = '127.0.0.1:$port';

  final String root;
  final String _host;

  bool accepts(String? host) => host == _host;

  Future<(File, FileStat)?> fileAt(List<String> segments) async {
    final relative = segments.where((segment) => segment.isNotEmpty).join('/');
    final candidate = File(
      '$root/${relative.isEmpty ? 'index.html' : relative}',
    );
    try {
      final resolved = await candidate.resolveSymbolicLinks();
      if (!resolved.startsWith('$root${Platform.pathSeparator}')) return null;
      final file = File(resolved);
      final stat = file.statSync();
      return stat.type == FileSystemEntityType.file ? (file, stat) : null;
    } on FileSystemException {
      return null;
    }
  }
}
