import 'package:google_sign_in/google_sign_in.dart';

import '../../../../../core/constants/app_constants.dart';
import '../../../../../core/errors/exceptions.dart';

/// Inicio de sesion con Google (US03).
///
/// Solo obtiene el id_token: la validacion la hace el backend contra
/// tokeninfo de Google, que es el unico lugar donde se puede confiar en el.
class GoogleAuthService {
  bool _initialized = false;

  /// El boton se oculta si no hay client ID compilado.
  static bool get isConfigured => AppConstants.googleClientId.isNotEmpty;

  /// En web el plugin exige su propio boton renderizado por Google, asi que
  /// alli no se puede lanzar el flujo desde un boton propio.
  bool get supportsOwnButton =>
      GoogleSignIn.instance.supportsAuthenticate();

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    await GoogleSignIn.instance.initialize(
      clientId: AppConstants.googleClientId,
      serverClientId: AppConstants.googleClientId,
    );
    _initialized = true;
  }

  /// Devuelve el id_token para enviarlo a POST /api/auth/google.
  Future<String> obtainIdToken() async {
    if (!isConfigured) {
      throw const ServerException(
        'El inicio con Google no esta configurado en esta app.',
      );
    }

    await _ensureInitialized();

    final account = await GoogleSignIn.instance.authenticate();
    final idToken = account.authentication.idToken;

    if (idToken == null || idToken.isEmpty) {
      throw const ServerException(
        'Google no devolvio un token valido. Intenta de nuevo.',
      );
    }
    return idToken;
  }

  Future<void> signOut() async {
    if (!_initialized) return;
    await GoogleSignIn.instance.signOut();
  }
}
