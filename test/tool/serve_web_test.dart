import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/serve_web.dart';

typedef Reply = ({int status, HttpHeaders headers, String body});

Future<HttpServer> startServer() async {
  final outside = await Directory.systemTemp.createTemp('serve_web');
  addTearDown(() => outside.delete(recursive: true));
  File('${outside.path}/secret.txt').writeAsStringSync('secret');
  final root = Directory('${outside.path}/web')..createSync();
  Directory('${root.path}/assets').createSync();
  File('${root.path}/index.html').writeAsStringSync('<p>home</p>');
  File('${root.path}/sqlite3.wasm').writeAsBytesSync([0, 97, 115, 109]);
  File('${root.path}/assets/data.bin').writeAsBytesSync([1, 2, 3]);
  final server = await serveWeb(root, port: 0);
  addTearDown(server.close);
  return server;
}

Future<Reply> send(
  HttpServer server,
  String path, {
  String method = 'GET',
  String? host,
  DateTime? ifModifiedSince,
}) async {
  final client = HttpClient();
  try {
    final request = await client.openUrl(
      method,
      Uri.parse('http://127.0.0.1:${server.port}$path'),
    );
    if (host != null) request.headers.host = host;
    request.headers.ifModifiedSince = ifModifiedSince;
    final response = await request.close();
    return (
      status: response.statusCode,
      headers: response.headers,
      body: await response.transform(utf8.decoder).join(),
    );
  } finally {
    client.close();
  }
}

void main() {
  group('the port', () {
    for (final (arguments, port) in [
      (<String>[], defaultPort),
      (['50000'], 50000),
      (['1024'], 1024),
      (['65535'], 65535),
      (['80'], null),
      (['65536'], null),
      (['80a'], null),
    ]) {
      test('$arguments gives $port', () {
        expect(parsePort(arguments), port);
      });
    }
  });

  test('listens only on this computer', () async {
    final server = await startServer();

    expect(server.address, InternetAddress.loopbackIPv4);
  });

  test('the root serves the app page', () async {
    final reply = await send(await startServer(), '/');

    expect(reply.status, HttpStatus.ok);
    expect(reply.headers.contentType?.mimeType, 'text/html');
    expect(reply.body, '<p>home</p>');
  });

  test('the database module is served as WebAssembly', () async {
    final reply = await send(await startServer(), '/sqlite3.wasm');

    expect(reply.status, HttpStatus.ok);
    expect(reply.headers.contentType?.mimeType, 'application/wasm');
  });

  test('an unknown extension is served as raw bytes', () async {
    final reply = await send(await startServer(), '/assets/data.bin');

    expect(reply.status, HttpStatus.ok);
    expect(reply.headers.contentType?.mimeType, 'application/octet-stream');
  });

  test('every reply carries the security headers', () async {
    final server = await startServer();

    for (final path in ['/', '/missing.js']) {
      final reply = await send(server, path);
      securityHeaders.forEach((name, value) {
        expect(reply.headers.value(name), value, reason: '$path $name');
      });
    }
  });

  test('a file unchanged since the last load is not sent again', () async {
    final server = await startServer();
    final first = await send(server, '/');
    final lastModified = HttpDate.parse(
      first.headers.value(HttpHeaders.lastModifiedHeader)!,
    );

    final again = await send(server, '/', ifModifiedSince: lastModified);

    expect(again.status, HttpStatus.notModified);
    expect(again.body, isEmpty);
  });

  test('a missing file is not found', () async {
    final reply = await send(await startServer(), '/missing.js');

    expect(reply.status, HttpStatus.notFound);
  });

  test('a fallback font the app does not ship is answered empty', () async {
    final reply = await send(
      await startServer(),
      '/fallback-fonts/notosansjp/v53/missing.woff2',
    );

    expect(reply.status, HttpStatus.ok);
    expect(reply.headers.contentLength, 0);
    expect(reply.body, isEmpty);
  });

  test('a folder is not found', () async {
    final reply = await send(await startServer(), '/assets');

    expect(reply.status, HttpStatus.notFound);
  });

  group('a path outside the app folder is not found', () {
    for (final path in [
      '/%2E%2E/secret.txt',
      '/..%2Fsecret.txt',
      '/assets%2F..%2F..%2Fsecret.txt',
      '/..%5Csecret.txt',
    ]) {
      test(path, () async {
        final reply = await send(await startServer(), path);

        expect(reply.status, HttpStatus.notFound);
        expect(reply.body, isNot(contains('secret')));
      });
    }
  });

  test('a malformed address is refused and the server keeps going', () async {
    final server = await startServer();

    final malformed = await send(server, '/%FF');
    final next = await send(server, '/');

    expect(malformed.status, HttpStatus.badRequest);
    expect(next.status, HttpStatus.ok);
  });

  group('only the 127.0.0.1 address is answered', () {
    for (final host in ['localhost', 'evil.example']) {
      test(host, () async {
        final server = await startServer();

        final reply = await send(server, '/', host: '$host:${server.port}');

        expect(reply.status, HttpStatus.forbidden);
        expect(reply.body, isEmpty);
      });
    }
  });

  test('only reading is allowed', () async {
    final reply = await send(await startServer(), '/', method: 'POST');

    expect(reply.status, HttpStatus.methodNotAllowed);
    expect(reply.headers.value(HttpHeaders.allowHeader), 'GET, HEAD');
  });

  test('a HEAD request gets the size without the body', () async {
    final reply = await send(await startServer(), '/', method: 'HEAD');

    expect(reply.status, HttpStatus.ok);
    expect(reply.headers.contentLength, '<p>home</p>'.length);
    expect(reply.body, isEmpty);
  });
}
