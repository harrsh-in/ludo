import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:ludo/core/online/api_address.dart';
import 'package:ludo/core/online/api_error.dart';
import 'package:ludo/core/online/play_integrity.dart';

// The one web client of the app. Only tests replace it.
var httpClient = http.Client();

const apiTimeLimit = Duration(seconds: 10);

// What every request to the server carries, the socket included (docs/ONLINE.md).
Map<String, String> apiHeaders([String? token]) => {
  'X-Ludo-Protocol': '1',
  if (token != null) 'Authorization': 'Bearer $token',
};

// One request, and its answer as JSON. Empty when the answer has no body. Every failure is an [ApiError]. With [needsProof] it carries a proof of Google Play, which the server asks of what gives a token, deletes a profile, or makes or joins a game (docs/ONLINE.md).
Future<Map<String, Object?>> callApi(
  String method,
  String path, {
  String? token,
  Map<String, Object?>? body,
  bool needsProof = false,
}) async {
  final request = http.Request(method, Uri.parse('$apiAddress$path'))
    ..headers.addAll(apiHeaders(token));
  // The server refuses a JSON type with no body.
  if (body != null) {
    request
      ..headers['Content-Type'] = 'application/json'
      ..body = jsonEncode(body);
  }
  if (needsProof) {
    // Made for exactly what is sent, the login included. With no proof the request still goes.
    final content = [
      method,
      path,
      request.body,
      ?request.headers['Authorization'],
    ].join('\n');
    final proof = await integrityToken(content)
        .timeout(apiTimeLimit, onTimeout: () => null);
    if (proof != null) request.headers['x-integrity-token'] = proof;
  }
  try {
    final response = await httpClient
        .send(request)
        .then(http.Response.fromStream)
        .timeout(apiTimeLimit);
    final Object? answer = response.body.isEmpty
        ? const <String, Object?>{}
        : jsonDecode(response.body);
    if (answer case final Map<String, Object?> json) {
      if (response.statusCode < 300) return json;
      if (json['code'] case final String code) throw ApiError(code);
    }
  } on ApiError catch (error) {
    // Before the message, so the player can fix it right here.
    if (needsProof) await showIntegrityFix(error.code);
    rethrow;
  } on Exception {
    // No connection, no answer in time, or a page of another server instead of JSON.
  }
  throw const ApiError(ApiError.noNetwork);
}
