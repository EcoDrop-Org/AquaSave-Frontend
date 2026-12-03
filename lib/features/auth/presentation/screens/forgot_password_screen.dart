import 'package:flutter/material.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../data/datasources/remote/auth_remote_datasource.dart';
import '../widgets/auth_panel.dart';
import '../widgets/auth_primary_button.dart';
import '../widgets/auth_underline_field.dart';

/// Recuperar la contrasena (US04).
///
/// El proyecto no tiene servicio de correo, asi que el backend devuelve el
/// token en la respuesta y aqui se muestra para pegarlo en el paso 2. Se
/// indica explicitamente para que nadie espere un correo que no llegara.
class ForgotPasswordScreen extends StatefulWidget {
  final VoidCallback onBackToLogin;

  const ForgotPasswordScreen({super.key, required this.onBackToLogin});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _remote = AuthRemoteDataSourceImpl();
  final _emailCtrl = TextEditingController();
  final _tokenCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  bool _loading = false;
  String? _error;
  String? _notice;

  /// true cuando ya se pidió el token y toca escribir la contraseña nueva.
  bool _secondStep = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _tokenCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _requestToken() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = 'Escribe un correo valido.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _notice = null;
    });

    try {
      final token = await _remote.requestPasswordReset(email);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _secondStep = true;
        if (token != null) {
          _tokenCtrl.text = token;
          _notice =
              'Listo. Tu codigo ya esta puesto abajo: elige tu '
              'contrasena nueva.';
        } else {
          // Sin token: o el correo no esta registrado o el backend si manda
          // correo. No se distingue, a proposito.
          _notice =
              'Si ese correo tiene una cuenta, recibiras un codigo. '
              'Pegalo abajo para continuar.';
        }
      });
    } on ServerException catch (err) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = err.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'No se pudo iniciar la recuperacion. Intenta de nuevo.';
      });
    }
  }

  Future<void> _resetPassword() async {
    final token = _tokenCtrl.text.trim();
    final password = _passwordCtrl.text;

    if (token.length < 20) {
      setState(() => _error = 'El codigo no parece completo.');
      return;
    }
    if (password.length < 8) {
      setState(
        () => _error = 'La contrasena nueva necesita al menos 8 caracteres.',
      );
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await _remote.resetPassword(token: token, newPassword: password);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Contrasena actualizada. Inicia sesion de nuevo.'),
        ),
      );
      widget.onBackToLogin();
    } on ServerException catch (err) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = err.message;
      });
    } on AuthException catch (err) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = err.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'No se pudo cambiar la contrasena. Intenta de nuevo.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: AuthFormCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const AuthFormHeading(
                      title: 'Recuperar acceso',
                      subtitle:
                          'Te damos un codigo para crear una '
                          'contrasena nueva.',
                    ),
                    const SizedBox(height: 24),
                    AuthUnderlineField(
                      label: 'Correo de tu cuenta',
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _requestToken(),
                    ),
                    const SizedBox(height: AppDimensions.spaceMd),
                    if (!_secondStep)
                      AuthPrimaryButton(
                        label: 'Enviarme un codigo',
                        onPressed: _requestToken,
                        isLoading: _loading,
                      ),
                    if (_notice != null) ...[
                      const SizedBox(height: AppDimensions.spaceMd),
                      _Banner(text: _notice!, color: cs.primary),
                    ],
                    if (_secondStep) ...[
                      const SizedBox(height: AppDimensions.spaceMd),
                      AuthUnderlineField(
                        label: 'Codigo de recuperacion',
                        controller: _tokenCtrl,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: AppDimensions.spaceMd),
                      AuthUnderlineField(
                        label: 'Contrasena nueva',
                        controller: _passwordCtrl,
                        obscureText: true,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _resetPassword(),
                      ),
                      const SizedBox(height: AppDimensions.spaceLg),
                      AuthPrimaryButton(
                        label: 'Guardar contrasena',
                        onPressed: _resetPassword,
                        isLoading: _loading,
                      ),
                      const SizedBox(height: AppDimensions.spaceXs),
                      TextButton(
                        onPressed: _loading ? null : _requestToken,
                        child: const Text('Pedir otro codigo'),
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: AppDimensions.spaceMd),
                      _Banner(text: _error!, color: cs.error),
                    ],
                    const SizedBox(height: AppDimensions.spaceMd),
                    Center(
                      child: TextButton(
                        onPressed: widget.onBackToLogin,
                        child: Text(
                          'Volver a iniciar sesion',
                          style: tt.labelLarge,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  final String text;
  final Color color;

  const _Banner({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(text, style: tt.bodySmall?.copyWith(color: color)),
    );
  }
}
