import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/widgets/button_spinner.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/app_colors.dart';
import 'auth_providers.dart';
import 'models.dart';
import 'otp_rate_limiter.dart';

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
    final l10n = AppLocalizations.of(context)!;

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
      appBar: AppBar(title: Text(l10n.phoneSignInTitle)),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!codeStage) ...[
              TextField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: l10n.phoneNumberLabel,
                  hintText: l10n.phoneNumberHint,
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
                    : Text(l10n.sendCode),
              ),
            ] else ...[
              Text(l10n.enterCodeSentTo(_phoneController.text)),
              const SizedBox(height: 8),
              TextField(
                controller: _codeController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: l10n.codeLabel),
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
                    : Text(l10n.verify),
              ),
              TextButton(
                onPressed: () =>
                    ref.read(phoneAuthControllerProvider.notifier).reset(),
                child: Text(l10n.useDifferentNumber),
              ),
            ],
            if (state is PhoneAuthError) ...[
              const SizedBox(height: 12),
              Text(
                state.message,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            if (state is PhoneAuthCooldown) ...[
              const SizedBox(height: 12),
              Text(
                l10n.otpWaitError(formatWait(state.wait)),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showWelcomeVoucherDialog(BuildContext context, WelcomeVoucher v) {
    final l10n = AppLocalizations.of(context)!;
    final validUntil = DateFormat('d MMM yyyy').format(v.validUntil.toLocal());
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Column(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: AppColors.heroGradient),
              ),
              child: const Icon(Icons.celebration, color: AppColors.ink, size: 32),
            ),
            const SizedBox(height: 12),
            Text(l10n.welcomeVoucherTitle, textAlign: TextAlign.center),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.welcomeVoucherBody(validUntil),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.amberPale,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.amberDark),
              ),
              child: Text(
                v.code,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                  letterSpacing: 2,
                  color: AppColors.roast,
                ),
              ),
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(44)),
            child: Text(l10n.commonNice),
          ),
        ],
      ),
    );
  }
}

