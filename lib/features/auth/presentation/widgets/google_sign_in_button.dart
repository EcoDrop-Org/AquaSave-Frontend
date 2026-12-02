import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../data/datasources/remote/google_auth_service.dart';
import 'google_sign_in_button_web.dart'
    if (dart.library.io) 'google_sign_in_button_stub.dart';

/// Boton de "Continuar con Google" (US03).
///
/// En web el plugin NO soporta authenticate(): lanza UnimplementedError y
/// exige el boton que renderiza el propio Google (requisito suyo, para que
/// el usuario vea que el popup lo abre Google y no la pagina). En movil si
/// se puede lanzar el flujo desde un boton propio, y ahi se usa el nuestro
/// para que encaje con el diseno de la pantalla.
class GoogleSignInButton extends StatelessWidget {
  final GoogleAuthService service;
  final bool busy;

  /// Solo se usa en movil; en web el token llega por el stream del plugin.
  final VoidCallback onPressed;

  const GoogleSignInButton({
    super.key,
    required this.service,
    required this.busy,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      return FutureBuilder<void>(
        future: service.ensureInitialized(),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const SizedBox(height: 44);
          }
          return const SizedBox(
            width: double.infinity,
            child: GoogleWebSignInButton(),
          );
        },
      );
    }

    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: busy ? null : onPressed,
        icon: busy
            ? const SizedBox(
                height: 18,
                width: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : SvgPicture.asset(
                'assets/images/google-logo.svg',
                width: 18,
                height: 18,
              ),
        label: const Text('Continuar con Google'),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }
}

/// Escucha los inicios de sesion que emite el plugin.
///
/// En web el boton de Google no devuelve el token al pulsarlo: la sesion
/// llega por este stream, asi que la pantalla debe estar suscrita.
Stream<GoogleSignInAuthenticationEvent> googleAuthEvents() =>
    GoogleSignIn.instance.authenticationEvents;
