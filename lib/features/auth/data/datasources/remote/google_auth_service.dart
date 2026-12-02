import 'package:flutter/foundation.dart';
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

  /// En Android el cliente es el de Android y el backend sigue siendo el
  /// web; en web el mismo ID hace de ambos.
  static String? get _platformClientId {
    if (kIsWeb) return AppConstants.googleClientId;
    final android = AppConstants.googleAndroidClientId;
    return android.isEmpty ? null : android;
  }

  /// Publico: en web el boton de Google debe renderizarse DESPUES de
  /// initialize(), asi que la pantalla necesita poder esperarlo.
  Future<void> ensureInitialized() => _ensureInitialized();

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    await GoogleSignIn.instance.initialize(
      clientId: _platformClientId,
      // Siempre el web: es el `aud` que el backend exige en el id_token.
      // Pasar aqui el de Android haria que el backend lo rechazara.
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
