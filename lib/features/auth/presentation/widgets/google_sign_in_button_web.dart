import 'package:flutter/material.dart';
import 'package:google_sign_in_web/web_only.dart' as google_web;

/// Boton oficial renderizado por Google (solo web).
class GoogleWebSignInButton extends StatelessWidget {
  const GoogleWebSignInButton({super.key});

  @override
  Widget build(BuildContext context) => google_web.renderButton(
    configuration: google_web.GSIButtonConfiguration(
      theme: Theme.of(context).brightness == Brightness.dark
          ? google_web.GSIButtonTheme.filledBlack
          : google_web.GSIButtonTheme.outline,
      size: google_web.GSIButtonSize.large,
      text: google_web.GSIButtonText.continueWith,
      shape: google_web.GSIButtonShape.rectangular,
      logoAlignment: google_web.GSIButtonLogoAlignment.left,
    ),
  );
}
