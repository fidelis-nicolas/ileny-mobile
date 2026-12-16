import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/auth_state.dart';
import '../widgets/auth_shell.dart';

/// Shown on launch when the stored session couldn't be checked because the
/// server was unreachable. The session is kept, so a retry with signal
/// brings the user straight back in without their password.
class OfflineScreen extends StatefulWidget {
  const OfflineScreen({super.key});

  @override
  State<OfflineScreen> createState() => _OfflineScreenState();
}

class _OfflineScreenState extends State<OfflineScreen> {
  bool _retrying = false;

  Future<void> _retry() async {
    setState(() => _retrying = true);
    await context.read<AuthState>().bootstrap();
    if (mounted) setState(() => _retrying = false);
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthState>();
    return AuthShell(
      title: "Can't reach ileny",
      description: authState.offlineMessage ??
          'Could not reach the server. Check your network and try again.',
      children: [
        ElevatedButton(
          onPressed: _retrying ? null : _retry,
          child: _retrying
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Text('Try again'),
        ),
        const SizedBox(height: 6),
        TextButton(
          onPressed: _retrying ? null : () => context.read<AuthState>().abandonStoredSession(),
          child: const Text('Sign in with a different account'),
        ),
      ],
    );
  }
}
