import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';

// Proofs of Google Play that a request comes from this app, installed from there. The other side is android/app/src/main/kotlin/com/harrsh/ludo/PlayIntegrity.kt.
const _channel = MethodChannel('ludo/integrity');
// The number of the Google Cloud project that Play Console is linked to, not a secret.
const _cloudProject = 706601689207;

// Takes some seconds the first time, so it is done before a proof is needed.
Future<void> prepareIntegrity() => _ask('prepare');

// A proof for a request with [content], or null. The server decides what to do with a request without one.
Future<String?> integrityToken(String content) =>
    _ask('token', {'requestHash': '${sha256.convert(utf8.encode(content))}'});

// Google's screen to fix the last proof, when the server refused it with [code]. Ends when it is closed.
Future<void> showIntegrityFix(String code) async {
  if (code == 'INTEGRITY_FAILED') await _ask('fix');
}

Future<String?> _ask(
  String method, [
  Map<String, Object> arguments = const {},
]) async {
  try {
    return await _channel.invokeMethod<String>(method, {
      'cloudProject': _cloudProject,
      ...arguments,
    });
  } on Exception {
    // No Google Play services, or Google gave no proof.
    return null;
  }
}
