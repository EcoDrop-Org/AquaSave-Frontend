import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../shared/widgets/auth_top_bar.dart';
import '../../data/datasources/remote/google_auth_service.dart';
import '../widgets/google_sign_in_button.dart';
import '../bloc/auth_bloc.dart';
import '../widgets/auth_link_row.dart';
import '../widgets/auth_panel.dart';
import '../widgets/auth_primary_button.dart';
import '../widgets/auth_underline_field.dart';

/// Frame 1 — Login.
/// Layout ancho: imagen botánica con marca a la izquierda + tarjeta flotante
/// con el formulario a la derecha. En móvil: franja de imagen arriba y la
/// tarjeta del formulario superpuesta.
class LoginScreen extends StatefulWidget {
  final VoidCallback onGoToRegister;
  final VoidCallback onLoginSuccess;
  final VoidCallback onForgotPassword;

  const LoginScreen({
    super.key,
    required this.onGoToRegister,
    required this.onLoginSuccess,
    required this.onForgotPassword,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _google = GoogleAuthService();
  String? _usernameError;
  String? _passwordError;
  bool _googleLoading = false;
  StreamSubscription<GoogleSignInAuthenticationEvent>? _googleSub;

  @override
  void initState() {
    super.initState();
    if (!GoogleAuthService.isConfigured) return;
    // En web el token no llega al pulsar el boton, sino por este stream.
    _googleSub = googleAuthEvents().listen((event) {
      if (event is! GoogleSignInAuthenticationEventSignIn) return;
      final idToken = event.user.authentication.idToken;
      if (idToken == null || idToken.isEmpty || !mounted) return;
      context.read<AuthBloc>().add(GoogleLoginRequested(idToken));
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _googleSub?.cancel();
    _usernameCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final l10n = AppLocalizations.of(context);
    final username = _usernameCtrl.text.trim();
    final password = _passwordCtrl.text;

    setState(() {
      _usernameError = username.isEmpty ? l10n.t('fieldRequired') : null;
      _passwordError = password.isEmpty ? l10n.t('fieldRequired') : null;
    });

    if (_usernameError != null || _passwordError != null) return;

    context.read<AuthBloc>().add(
      LoginRequested(username: username, password: password),
    );
  }

  Future<void> _signInWithGoogle() async {
    setState(() => _googleLoading = true);
    try {
      final idToken = await _google.obtainIdToken();
      if (!mounted) return;
      context.read<AuthBloc>().add(GoogleLoginRequested(idToken));
    } catch (err) {
      if (!mounted) return;
      final message = err is ServerException
          ? err.message
          : 'No se pudo abrir el inicio con Google.';
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthAuthenticated) {
          TextInput.finishAutofillContext();
          widget.onLoginSuccess();
        } else if (state is AuthFailureState) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(state.message)));
        }
      },
      builder: (context, state) {
        final isLoading = state is AuthLoading;
        return Scaffold(
          body: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 800;
              final body = isWide
                  ? _WideLayout(
                      usernameCtrl: _usernameCtrl,
                      passwordCtrl: _passwordCtrl,
                      isLoading: isLoading,
                      onSubmit: _submit,
                      onGoToRegister: widget.onGoToRegister,
                      onForgotPassword: widget.onForgotPassword,
                      onGoogleSignIn: _signInWithGoogle,
                      googleLoading: _googleLoading,
                      googleService: _google,
                      usernameError: _usernameError,
                      passwordError: _passwordError,
                    )
                  : _NarrowLayout(
                      usernameCtrl: _usernameCtrl,
                      passwordCtrl: _passwordCtrl,
                      isLoading: isLoading,
                      onSubmit: _submit,
                      onGoToRegister: widget.onGoToRegister,
                      onForgotPassword: widget.onForgotPassword,
                      onGoogleSignIn: _signInWithGoogle,
                      googleLoading: _googleLoading,
                      googleService: _google,
                      usernameError: _usernameError,
                      passwordError: _passwordError,
                    );
              return Stack(
                children: [
                  Positioned.fill(child: body),
                  const Positioned(top: 0, right: 0, child: AuthTopBar()),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

// ── Wide layout (tablet/desktop) ─────────────────────────────────────────────

class _WideLayout extends StatelessWidget {
  final TextEditingController usernameCtrl;
  final TextEditingController passwordCtrl;
  final bool isLoading;
  final VoidCallback onSubmit;
  final VoidCallback onGoToRegister;
  final VoidCallback onForgotPassword;
  final VoidCallback onGoogleSignIn;
  final bool googleLoading;
  final GoogleAuthService googleService;
  final String? usernameError;
  final String? passwordError;

  const _WideLayout({
    required this.usernameCtrl,
    required this.passwordCtrl,
    required this.isLoading,
    required this.onSubmit,
    required this.onGoToRegister,
    required this.onForgotPassword,
    required this.onGoogleSignIn,
    required this.googleLoading,
    required this.googleService,
    this.usernameError,
    this.passwordError,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Lado izquierdo — imagen botánica con la marca.
        const Expanded(flex: 11, child: AuthHeroPanel()),
        // Lado derecho — tarjeta flotante con el formulario.
        Expanded(
          flex: 9,
          child: Container(
            color: Theme.of(context).scaffoldBackgroundColor,
            alignment: Alignment.center,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 48),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 470),
                  child: AuthFormCard(
                    child: _FormContent(
                      usernameCtrl: usernameCtrl,
                      passwordCtrl: passwordCtrl,
                      isLoading: isLoading,
                      onSubmit: onSubmit,
                      onGoToRegister: onGoToRegister,
                      onForgotPassword: onForgotPassword,
                      onGoogleSignIn: onGoogleSignIn,
                      googleLoading: googleLoading,
                      googleService: googleService,
                      usernameError: usernameError,
                      passwordError: passwordError,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Narrow layout (mobile) ────────────────────────────────────────────────────

class _NarrowLayout extends StatelessWidget {
  final TextEditingController usernameCtrl;
  final TextEditingController passwordCtrl;
  final bool isLoading;
  final VoidCallback onSubmit;
  final VoidCallback onGoToRegister;
  final VoidCallback onForgotPassword;
  final VoidCallback onGoogleSignIn;
  final bool googleLoading;
  final GoogleAuthService googleService;
  final String? usernameError;
  final String? passwordError;

  const _NarrowLayout({
    required this.usernameCtrl,
    required this.passwordCtrl,
    required this.isLoading,
    required this.onSubmit,
    required this.onGoToRegister,
    required this.onForgotPassword,
    required this.onGoogleSignIn,
    required this.googleLoading,
    required this.googleService,
    this.usernameError,
    this.passwordError,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          // Franja de imagen con la marca; esquinas inferiores redondeadas.
          const SizedBox(
            height: 264,
            width: double.infinity,
            child: ClipRRect(
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(AppDimensions.radiusHero + 8),
              ),
              child: AuthHeroPanel(compact: true),
            ),
          ),
          // La tarjeta del formulario "flota" sobre la imagen.
          Container(
            transform: Matrix4.translationValues(0, -26, 0),
            padding: const EdgeInsets.symmetric(horizontal: 18),
            constraints: const BoxConstraints(maxWidth: 520),
            child: AuthFormCard(
              child: _FormContent(
                usernameCtrl: usernameCtrl,
                passwordCtrl: passwordCtrl,
                isLoading: isLoading,
                onSubmit: onSubmit,
                onGoToRegister: onGoToRegister,
                onForgotPassword: onForgotPassword,
                onGoogleSignIn: onGoogleSignIn,
                googleLoading: googleLoading,
                googleService: googleService,
                usernameError: usernameError,
                passwordError: passwordError,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Shared form content ───────────────────────────────────────────────────────

class _FormContent extends StatelessWidget {
  final TextEditingController usernameCtrl;
  final TextEditingController passwordCtrl;
  final bool isLoading;
  final VoidCallback onSubmit;
  final VoidCallback onGoToRegister;
  final VoidCallback onForgotPassword;
  final VoidCallback onGoogleSignIn;
  final bool googleLoading;
  final GoogleAuthService googleService;
  final String? usernameError;
  final String? passwordError;

  const _FormContent({
    required this.usernameCtrl,
    required this.passwordCtrl,
    required this.isLoading,
    required this.onSubmit,
    required this.onGoToRegister,
    required this.onForgotPassword,
    required this.onGoogleSignIn,
    required this.googleLoading,
    required this.googleService,
    this.usernameError,
    this.passwordError,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        AuthFormHeading(
          title: l10n.t('welcomeBack'),
          subtitle: l10n.t('loginSubtitle'),
        ),
        const SizedBox(height: 32),
        AutofillGroup(
          child: Column(
            children: [
              AuthUnderlineField(
                label: l10n.t('username'),
                controller: usernameCtrl,
                errorText: usernameError,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [
                  AutofillHints.username,
                  AutofillHints.email,
                ],
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: AppDimensions.spaceMd),
              AuthUnderlineField(
                label: l10n.t('password'),
                controller: passwordCtrl,
                obscureText: true,
                errorText: passwordError,
                autofillHints: const [AutofillHints.password],
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => onSubmit(),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppDimensions.spaceXs),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: onForgotPassword,
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(0, 36),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text('Olvide mi contrasena', style: tt.labelLarge),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: AuthLinkRow(
            prefixText: l10n.t('noAccount'),
            linkText: l10n.t('registerLink'),
            onTap: onGoToRegister,
          ),
        ),
        const SizedBox(height: AppDimensions.spaceXl),
        AuthPrimaryButton(
          label: l10n.t('login'),
          onPressed: onSubmit,
          isLoading: isLoading,
        ),
        // US03: solo si la app se compilo con el client ID de Google.
        if (GoogleAuthService.isConfigured) ...[
          const SizedBox(height: AppDimensions.spaceMd),
          Row(
            children: [
              Expanded(child: Divider(color: cs.outlineVariant)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'o',
                  style: tt.labelMedium?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ),
              Expanded(child: Divider(color: cs.outlineVariant)),
            ],
          ),
          const SizedBox(height: AppDimensions.spaceMd),
          GoogleSignInButton(
            service: googleService,
            busy: googleLoading,
            onPressed: onGoogleSignIn,
          ),
        ],
      ],
    );
  }
}
