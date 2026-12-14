import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';

/// PIN hashing and biometric authentication for the optional app lock.
class AuthService {
  final LocalAuthentication _auth = LocalAuthentication();

  /// Returns "salt:hash". The PIN itself is never stored.
  static String hashPin(String pin, {String? salt}) {
    final s = salt ?? _randomSalt();
    final digest = sha256.convert(utf8.encode('$s:$pin'));
    return '$s:${digest.toString()}';
  }

  static bool verifyPin(String pin, String? stored) {
    if (stored == null) return false;
    final i = stored.indexOf(':');
    if (i < 0) return false;
    return hashPin(pin, salt: stored.substring(0, i)) == stored;
  }

  static String _randomSalt() {
    final r = Random.secure();
    return base64UrlEncode(List<int>.generate(12, (_) => r.nextInt(256)));
  }

  Future<bool> biometricAvailable() async {
    try {
      return await _auth.isDeviceSupported() && await _auth.canCheckBiometrics;
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticate(String reason) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        options:
            const AuthenticationOptions(biometricOnly: true, stickyAuth: true),
      );
    } catch (e) {
      debugPrint('Biometric auth failed: $e');
      return false;
    }
  }
}
