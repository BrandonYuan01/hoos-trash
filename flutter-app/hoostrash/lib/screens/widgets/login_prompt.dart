import 'package:flutter/material.dart';
import '../../auth_service.dart';

class LoginPrompt extends StatelessWidget {
  final String featureName;
  final VoidCallback? onSignedIn;
  final String? title; // optional custom title (defaults to "Sign in required")
  final String? message; // optional custom message body

  const LoginPrompt({
    super.key,
    required this.featureName,
    this.onSignedIn,
    this.title,
    this.message,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Card(
          margin: const EdgeInsets.all(16),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.lock_outline,
                  size: 48,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 12),
                Text(
                  title ?? 'Sign in required',
                  style: theme.textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  message ?? 'Please sign in to access $featureName.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                // Google-styled CTA (you can swap to a branded asset later)
                FilledButton.icon(
                  icon: const Icon(Icons.login),
                  label: const Text('Sign in with Google'),
                  onPressed: () async {
                    try {
                      final user = await AuthService().signInWithGoogle();
                      onSignedIn?.call();
                      /*if (user == null) {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Sign-in cancelled or failed.'),
                          ),
                        );
                        return;*/
                    } catch (e) {
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Sign-in failed: $e')),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
