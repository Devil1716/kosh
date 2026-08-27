import 'package:flutter/foundation.dart';

enum AuthPhase { unknown, loading, guest, authenticated, signedOut, error }

@immutable
class AuthUserView {
  const AuthUserView({
    required this.uid,
    required this.displayName,
    required this.email,
    this.photoUrl = '',
    this.phoneNumber = '',
    this.isAnonymous = false,
  });

  final String uid;
  final String displayName;
  final String email;
  final String photoUrl;
  final String phoneNumber;
  final bool isAnonymous;

  bool get hasEmail => email.trim().isNotEmpty;
}

class AuthMessages {
  const AuthMessages._();

  static String fromCode(
    String? code, {
    String fallback = 'Something went wrong.',
  }) {
    switch (code) {
      case 'user-cancelled':
        return 'Sign-in was cancelled.';
      case 'network-request-failed':
        return "You're offline. Check your connection and try again.";
      case 'wrong-password':
      case 'invalid-credential':
      case 'user-not-found':
      case 'INVALID_LOGIN_CREDENTIALS':
        return "We couldn't sign you in. Please check your credentials.";
      case 'email-already-in-use':
        return 'That email already has a Kosh account. Try signing in.';
      case 'weak-password':
        return 'Use a stronger password (at least 6 characters).';
      case 'invalid-email':
        return 'Enter a valid email address.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'operation-not-allowed':
        return 'This sign-in method is not enabled yet.';
      case 'account-exists-with-different-credential':
        return 'An account already exists with a different sign-in method.';
      case 'google-unavailable':
        return 'Google Sign-In is not available on this device yet.';
      default:
        return fallback;
    }
  }
}
