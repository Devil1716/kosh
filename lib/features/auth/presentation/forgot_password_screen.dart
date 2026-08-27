import 'package:flutter/material.dart';

import '../../../core/theme/kosh_tokens.dart';
import '../../../shared/widgets/kosh_ds.dart';
import '../state/auth_controller.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _email = TextEditingController();
  String? _error;
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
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
          appBar: AppBar(title: const Text('Reset password')),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Forgot password',
                        style: text.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _sent
                            ? 'If an account exists for that email, a reset link is on the way.'
                            : 'Enter your email and we will send a Firebase password reset link.',
                        style: text.bodyMedium?.copyWith(
                          color: KoshTokens.textMuted,
                        ),
                      ),
                      const SizedBox(height: 24),
                      if (!_sent) ...[
                        TextField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(labelText: 'Email'),
                        ),
                        const SizedBox(height: 16),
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
                          label: auth.busy ? 'Sending…' : 'Send reset email',
                          onPressed: auth.busy
                              ? null
                              : () async {
                                  final err = await auth.sendPasswordReset(
                                    _email.text,
                                  );
                                  if (!mounted) return;
                                  setState(() {
                                    _error = err;
                                    _sent = err == null;
                                  });
                                },
                        ),
                      ] else
                        KoshButton(
                          label: 'Back to sign in',
                          onPressed: () => Navigator.pop(context),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
