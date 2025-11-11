import 'package:firebase_auth/firebase_auth.dart';

/// Returns a user-friendly Spanish message for common Firebase Auth errors.
String authErrorMessage(Object error, {bool isLogin = false}) {
  const genericLogin = 'No se pudo iniciar sesión. Intenta de nuevo.';
  const genericRegister = 'No se pudo crear la cuenta. Intenta de nuevo.';
  const generic = 'Ocurrió un error. Intenta de nuevo.';

  final defaultMsg = isLogin ? genericLogin : genericRegister;

  if (error is FirebaseAuthException) {
    switch (error.code) {
      case 'wrong-password':
      case 'user-not-found':
        return 'Usuario o contraseña incorrectos.';
      case 'invalid-email':
        return 'Email inválido.';
      case 'too-many-requests':
        return 'Demasiados intentos. Espera un momento e inténtalo de nuevo.';
      case 'network-request-failed':
        return 'Sin conexión. Verifica tu Internet e intenta de nuevo.';
      case 'user-disabled':
        return 'Tu cuenta está deshabilitada.';
      case 'email-already-in-use':
        return 'Este email ya está registrado.';
      case 'weak-password':
        return 'La contraseña es muy débil.';
      case 'operation-not-allowed':
        return 'Operación no permitida. Contacta soporte.';
      case 'invalid-credential':
      case 'account-exists-with-different-credential':
        return 'No se pudo iniciar sesión con Google. Intenta de nuevo.';
      default:
        return defaultMsg;
    }
  }

  // Non-Firebase errors
  return defaultMsg.isNotEmpty ? defaultMsg : generic;
}
