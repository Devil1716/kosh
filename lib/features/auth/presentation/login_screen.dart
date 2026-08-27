import 'package:flutter/material.dart';

import '../../../core/theme/kosh_tokens.dart';
import '../../../shared/widgets/kosh_ds.dart';
import '../../../widgets/kosh_chrome.dart';
import '../state/auth_controller.dart';
import 'forgot_password_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.of(context);
    final text = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) {
        return Scaffold(
          body: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF0E1210), KoshTokens.background],
              ),
            ),
            child: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const KoshBrandMark(),
                        const SizedBox(height: 20),
                        Text(
                          'KOSH',
                          textAlign: TextAlign.left,
                          style: text.displayMedium?.copyWith(
                            letterSpacing: 4,
                            fontWeight: FontWeight.w700,
                            color: KoshTokens.primary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Your money,\neverywhere.',
                          style: text.displaySmall?.copyWith(
                            height: 1.05,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Sign in to sync across devices, or explore locally as a guest.',
                          style: text.bodyMedium?.copyWith(
                            color: KoshTokens.textMuted,
                          ),
                        ),
                        const SizedBox(height: 32),
                        FilledButton.icon(
                          onPressed: auth.busy
                              ? null
                              : () async {
                                  final err = await auth.signInWithGoogle();
                                  if (mounted) setState(() => _error = err);
                                },
                          icon: const Icon(Icons.g_mobiledata_rounded),
                          label: const Text('Continue with Google'),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            const Expanded(child: Divider()),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              child: Text('OR', style: text.labelLarge),
                            ),
                            const Expanded(child: Divider()),
                          ],
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          decoration: const InputDecoration(labelText: 'Email'),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _password,
                          obscureText: true,
                          autofillHints: const [AutofillHints.password],
                          decoration: const InputDecoration(
                            labelText: 'Password',
                          ),
                          onSubmitted: (_) => _signIn(auth),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const ForgotPasswordScreen(),
                                ),
                              );
                            },
                            child: const Text('Forgot password?'),
                          ),
                        ),
                        if (_error != null) ...[
                          Text(
                            _error!,
                            style: text.bodySmall?.copyWith(
                              color: KoshTokens.danger,
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        KoshButton(
                          label: auth.busy ? 'Signing in…' : 'Sign In',
                          onPressed: auth.busy ? null : () => _signIn(auth),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: auth.busy
                              ? null
                              : () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => const RegisterScreen(),
                                    ),
                                  );
                                },
                          child: const Text('Create account'),
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton(
                          onPressed: auth.busy
                              ? null
                              : () async {
                                  await auth.continueAsGuest();
                                },
                          child: const Text('Continue as Guest'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _signIn(AuthController auth) async {
    final err = await auth.signInEmail(_email.text, _password.text);
    if (mounted) setState(() => _error = err);
  }
}
