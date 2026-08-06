import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/widgets/button_spinner.dart';
import 'auth_providers.dart';
import 'models.dart';

class PhoneSignInScreen extends ConsumerStatefulWidget {
  const PhoneSignInScreen({super.key});

  @override
  ConsumerState<PhoneSignInScreen> createState() => _PhoneSignInScreenState();
}

class _PhoneSignInScreenState extends ConsumerState<PhoneSignInScreen> {
  final _phoneController = TextEditingController();
  final _codeController = TextEditingController();

  @override
  void dispose() {
    _phoneController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(phoneAuthControllerProvider);

    ref.listen<PhoneAuthState>(phoneAuthControllerProvider, (
      previous,
      next,
    ) {
      if (next is PhoneAuthSuccess) {
        Navigator.of(context).pop();
        if (next.welcomeVoucher != null) {
          _showWelcomeVoucherDialog(context, next.welcomeVoucher!);
        }
      }
    });

    final codeStage = state is PhoneAuthCodeSent;

    return Scaffold(
      appBar: AppBar(title: const Text('Sign in with phone')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!codeStage) ...[
              TextField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone number',
                  hintText: '+60123456789',
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: state is PhoneAuthSending
                    ? null
                    : () => ref
                          .read(phoneAuthControllerProvider.notifier)
                          .sendOtp(_phoneController.text.trim()),
                child: state is PhoneAuthSending
                    ? const ButtonSpinner()
                    : const Text('Send code'),
              ),
            ] else ...[
              Text('Enter the code sent to ${_phoneController.text}'),
              const SizedBox(height: 8),
              TextField(
                controller: _codeController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: '6-digit code'),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: state is PhoneAuthVerifying
                    ? null
                    : () => ref
                          .read(phoneAuthControllerProvider.notifier)
                          .confirmOtp(_codeController.text.trim()),
                child: state is PhoneAuthVerifying
                    ? const ButtonSpinner()
                    : const Text('Verify'),
              ),
              TextButton(
                onPressed: () =>
                    ref.read(phoneAuthControllerProvider.notifier).reset(),
                child: const Text('Use a different number'),
              ),
            ],
            if (state is PhoneAuthError) ...[
              const SizedBox(height: 12),
              Text(
                state.message,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showWelcomeVoucherDialog(BuildContext context, WelcomeVoucher v) {
    final validUntil = DateFormat('d MMM yyyy').format(v.validUntil.toLocal());
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Welcome to Copei Coffee Club!'),
        content: Text(
          "You've received a Buy 1 Free 1 voucher (code ${v.code}), "
          'valid until $validUntil.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Nice!'),
          ),
        ],
      ),
    );
  }
}

