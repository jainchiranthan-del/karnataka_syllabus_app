import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

class FakeHttpClient extends http.BaseClient {
  final http.Response response;
  http.BaseRequest? lastRequest;
  String? lastBody;

  FakeHttpClient(this.response);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    lastRequest = request;
    lastBody = request is http.Request ? request.body : null;
    return http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode(response.body)),
      response.statusCode,
      headers: response.headers,
      request: request,
    );
  }
}
