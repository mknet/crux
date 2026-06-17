import 'package:http/http.dart' as http;

import 'types.dart';

/// Handles [EffectHttp] by performing real network requests.
class CruxHttpClient {
  final http.Client _client;

  CruxHttpClient([http.Client? client]) : _client = client ?? http.Client();

  Future<HttpResult> request(HttpRequest req) async {
    try {
      final uri = Uri.parse(req.url);
      final headers = <String, String>{
        for (final h in req.headers) h.name: h.value,
      };

      final response = await _doRequest(req.method, uri, headers, req.body);

      final responseHeaders = response.headers.entries
          .map((e) => HttpHeader(e.key, e.value))
          .toList();

      return HttpResultOk(HttpResponse(
        response.statusCode,
        responseHeaders,
        response.bodyBytes,
      ));
    } on http.ClientException catch (e) {
      return HttpResultErr(HttpErrorIo(e.message));
    } catch (e) {
      return HttpResultErr(HttpErrorIo(e.toString()));
    }
  }

  Future<http.Response> _doRequest(
    String method,
    Uri uri,
    Map<String, String> headers,
    List<int> body,
  ) {
    return switch (method.toUpperCase()) {
      'GET' => _client.get(uri, headers: headers),
      'POST' => _client.post(uri, headers: headers, body: body),
      'PUT' => _client.put(uri, headers: headers, body: body),
      'DELETE' => _client.delete(uri, headers: headers),
      _ => _client.get(uri, headers: headers),
    };
  }
}
