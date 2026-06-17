import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';

/// Wraps Firebase Phone Authentication for OTP send and verify.
///
/// Stores the [_verificationId] and optional [_resendToken] between
/// [sendOtp] and [verifyOtp] calls. Must be a long-lived singleton.
class FirebaseAuthService {
  /// Creates the service.
  FirebaseAuthService(this._auth);

  final FirebaseAuth _auth;

  String? _verificationId;
  int? _resendToken;

  /// Initiates Firebase phone-number verification and sends an SMS OTP.
  ///
  /// [phoneNumber] must include the country code (e.g. `+919876543210`).
  /// Completes when Firebase confirms the SMS was dispatched.
  /// Throws [FirebaseAuthException] on failure.
  Future<void> sendOtp(String phoneNumber) {
    final completer = Completer<void>();

    _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      forceResendingToken: _resendToken,
      verificationCompleted: (PhoneAuthCredential credential) {
        // Auto-verification (Android instant verify / test numbers).
        // Store the credential so verifyOtp can skip manual code entry.
        _autoCredential = credential;
        if (!completer.isCompleted) completer.complete();
      },
      verificationFailed: (FirebaseAuthException e) {
        if (!completer.isCompleted) completer.completeError(e);
      },
      codeSent: (String verificationId, int? resendToken) {
        _verificationId = verificationId;
        _resendToken = resendToken;
        _autoCredential = null;
        if (!completer.isCompleted) completer.complete();
      },
      codeAutoRetrievalTimeout: (String verificationId) {
        _verificationId = verificationId;
        if (!completer.isCompleted) completer.complete();
      },
    );

    return completer.future;
  }

  // Stored during auto-verification; used in [verifyOtp] when present.
  PhoneAuthCredential? _autoCredential;

  /// Verifies [smsCode] entered by the user and returns a Firebase ID token.
  ///
  /// If Firebase auto-verified the number (Android), the stored credential
  /// is used directly. Otherwise a credential is built from [_verificationId]
  /// and [smsCode].
  ///
  /// Throws [FirebaseAuthException] on invalid code or session expiry.
  Future<String> verifyOtp(String smsCode) async {
    PhoneAuthCredential credential;

    if (_autoCredential != null) {
      credential = _autoCredential!;
    } else {
      if (_verificationId == null) {
        throw FirebaseAuthException(
          code: 'session-expired',
          message: 'No OTP verification in progress. Please request a new OTP.',
        );
      }
      credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: smsCode,
      );
    }

    final userCredential = await _auth.signInWithCredential(credential);
    final idToken = await userCredential.user?.getIdToken();

    if (idToken == null) {
      throw FirebaseAuthException(
        code: 'token-missing',
        message: 'Could not retrieve authentication token. Please try again.',
      );
    }

    return idToken;
  }
}
