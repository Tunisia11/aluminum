import 'dart:convert';
import 'dart:io';

Future<void> main() async {
  final token = (Platform.environment['REPLICATE_API_TOKEN'] ?? '').trim();
  if (token.isEmpty) {
    stderr.writeln(
      'Missing REPLICATE_API_TOKEN. Export it before running the proxy.',
    );
    exitCode = 64;
    return;
  }

  final host = (Platform.environment['REPLICATE_PROXY_HOST'] ?? '127.0.0.1')
      .trim();
  final port =
      int.tryParse(
        (Platform.environment['REPLICATE_PROXY_PORT'] ?? '').trim(),
      ) ??
      8787;

  final server = await HttpServer.bind(host, port);
  stdout.writeln('Replicate proxy listening on http://$host:$port');
  stdout.writeln(
    'Forwarding requests from /v1/* to https://api.replicate.com/v1/*',
  );

  await for (final request in server) {
    await _handleRequest(request, token);
  }
}

Future<void> _handleRequest(HttpRequest request, String token) async {
  final response = request.response;
  _setCorsHeaders(response);

  if (request.method == 'OPTIONS') {
    response.statusCode = HttpStatus.noContent;
    await response.close();
    return;
  }

  final path = request.uri.path;
  if (!path.startsWith('/v1/')) {
    response.statusCode = HttpStatus.notFound;
    response.headers.contentType = ContentType.json;
    response.write(
      jsonEncode({
        'error': 'Unknown path. Use /v1/* for Replicate API passthrough.',
      }),
    );
    await response.close();
    return;
  }

  final target = Uri.https(
    'api.replicate.com',
    path,
    request.uri.queryParameters.isEmpty ? null : request.uri.queryParameters,
  );

  final client = HttpClient();
  try {
    final upstreamRequest = await client.openUrl(request.method, target);
    upstreamRequest.headers.set(
      HttpHeaders.authorizationHeader,
      'Token $token',
    );

    if (request.headers.contentType != null) {
      upstreamRequest.headers.contentType = request.headers.contentType;
    }

    _copyAllowedHeaders(request.headers, upstreamRequest.headers);

    final body = await request.fold<List<int>>(
      <int>[],
      (buffer, chunk) => buffer..addAll(chunk),
    );
    if (body.isNotEmpty) {
      upstreamRequest.add(body);
    }

    final upstreamResponse = await upstreamRequest.close();
    response.statusCode = upstreamResponse.statusCode;
    _copyUpstreamHeaders(upstreamResponse.headers, response.headers);
    _setCorsHeaders(response);

    await upstreamResponse.pipe(response);
  } catch (error) {
    response.statusCode = HttpStatus.badGateway;
    response.headers.contentType = ContentType.json;
    response.write(
      jsonEncode({
        'error': 'Proxy request failed',
        'details': error.toString(),
      }),
    );
    await response.close();
  } finally {
    client.close(force: true);
  }
}

void _setCorsHeaders(HttpResponse response) {
  response.headers.set(HttpHeaders.accessControlAllowOriginHeader, '*');
  response.headers.set(
    HttpHeaders.accessControlAllowMethodsHeader,
    'GET,POST,OPTIONS',
  );
  response.headers.set(
    HttpHeaders.accessControlAllowHeadersHeader,
    'Content-Type,Authorization',
  );
  response.headers.set(HttpHeaders.accessControlMaxAgeHeader, '86400');
}

void _copyAllowedHeaders(HttpHeaders source, HttpHeaders target) {
  const blockedHeaders = <String>{
    'authorization',
    'host',
    'origin',
    'referer',
    'content-length',
    'connection',
    'accept-encoding',
  };

  source.forEach((name, values) {
    final lowerName = name.toLowerCase();
    if (blockedHeaders.contains(lowerName)) {
      return;
    }

    if (values.isEmpty) {
      return;
    }
    target.set(name, values.join(','));
  });
}

void _copyUpstreamHeaders(HttpHeaders source, HttpHeaders target) {
  const hopByHopHeaders = <String>{
    'connection',
    'keep-alive',
    'proxy-authenticate',
    'proxy-authorization',
    'te',
    'trailer',
    'transfer-encoding',
    'upgrade',
    'content-length',
  };

  source.forEach((name, values) {
    if (hopByHopHeaders.contains(name.toLowerCase())) {
      return;
    }
    target.set(name, values.join(','));
  });
}
