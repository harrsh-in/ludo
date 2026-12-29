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

// The screen of Google that can fix a refusal of the server, by its code.
const _fixes = {
  'INTEGRITY_FAILED': 'getIntegrity',
  'RISKY_APP': 'closeScreenApps',
  'PLAY_PROTECT': 'getStrongIntegrity',
  'OLD_SECURITY_UPDATE': 'getStrongIntegrity',
};

// Shows that screen for the last proof, and ends when it is closed. Nothing for a refusal Google cannot fix.
Future<void> showIntegrityFix(String code) async {
  if (_fixes[code] case final fix?) await _ask('fix', {'fix': fix});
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
