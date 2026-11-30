import 'dart:async';
import 'dart:io';

const _defaultPort = 8080;
const _maxPort = 65535;
const _defaultRoot = 'build/web';
const _readMethods = {'GET', 'HEAD'};

const contentSecurityPolicy =
    "default-src 'self'; "
    "script-src 'self' 'wasm-unsafe-eval'; "
    "style-src 'self' 'unsafe-inline'; "
    "img-src 'self' data: blob:; "
    "font-src 'self' data:; "
    "worker-src 'self' blob:; "
    "connect-src 'self'";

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

Future<void> main(List<String> arguments) async {
  final port = arguments.isEmpty ? _defaultPort : int.tryParse(arguments.first);
  if (port == null || port < 0 || port > _maxPort) {
    _fail('"${arguments.first}" is not a port number (0 to $_maxPort).');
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
  stdout.writeln('OffMoney: http://localhost:${server.port} (Ctrl+C to stop)');
}

void _fail(String problem) {
  stderr
    ..writeln(problem)
    ..writeln('Usage: dart run tool/serve_web.dart [port]');
  exitCode = 1;
}

Future<HttpServer> serveWeb(Directory root, {int port = _defaultPort}) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
  final site = _Site(root.resolveSymbolicLinksSync(), server.port);
  server.listen(
    (request) => unawaited(_respond(site, request).catchError(_report)),
  );
  return server;
}

void _report(Object error) => stderr.writeln('Request failed: $error');

Future<void> _respond(_Site site, HttpRequest request) async {
  final (status, file) = _route(site, request);
  final response = request.response..statusCode = status;
  response.headers.set('Content-Security-Policy', contentSecurityPolicy);
  if (status == HttpStatus.methodNotAllowed) {
    response.headers.set(HttpHeaders.allowHeader, _readMethods.join(', '));
  }
  if (file != null) {
    response.headers
      ..contentType = ContentType.parse(_contentTypeOf(file.path))
      ..contentLength = file.lengthSync()
      ..set(HttpHeaders.cacheControlHeader, 'no-cache');
    if (request.method == 'GET') await response.addStream(file.openRead());
  }
  await response.close();
}

(int, File?) _route(_Site site, HttpRequest request) {
  if (!site.hosts.contains(request.headers.value(HttpHeaders.hostHeader))) {
    return (HttpStatus.forbidden, null);
  }
  if (!_readMethods.contains(request.method)) {
    return (HttpStatus.methodNotAllowed, null);
  }
  final List<String> segments;
  try {
    segments = request.uri.pathSegments;
  } on FormatException {
    return (HttpStatus.badRequest, null);
  }
  final file = site.fileAt(segments);
  return file == null ? (HttpStatus.notFound, null) : (HttpStatus.ok, file);
}

String _contentTypeOf(String path) =>
    _contentTypes[path.split('.').last.toLowerCase()] ??
    'application/octet-stream';

final class _Site {
  _Site(this.root, int port) : hosts = {'localhost:$port', '127.0.0.1:$port'};

  final String root;
  final Set<String> hosts;

  File? fileAt(List<String> segments) {
    final relative = segments.where((segment) => segment.isNotEmpty).join('/');
    final candidate = File(
      '$root/${relative.isEmpty ? 'index.html' : relative}',
    );
    try {
      if (!candidate.existsSync()) return null;
      final resolved = candidate.resolveSymbolicLinksSync();
      return resolved.startsWith('$root${Platform.pathSeparator}')
          ? File(resolved)
          : null;
    } on FileSystemException {
      return null;
    }
  }
}
