import 'package:flutter/material.dart';

/// Sustituto para movil: alli nunca se usa el boton renderizado por Google.
class GoogleWebSignInButton extends StatelessWidget {
  const GoogleWebSignInButton({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
