import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../theme/app_colors.dart';
import '../../theme/illustrations.dart';
import 'email_sign_in_screen.dart';
import 'phone_sign_in_screen.dart';

class SignInChooserScreen extends StatelessWidget {
  const SignInChooserScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.signInTitle)),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CopeiMark(size: 84, steam: true),
            const SizedBox(height: 24),
            Text(
              l10n.joinClubTitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 24),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.signInChooserSubtitle,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.inkSoft),
            ),
            const SizedBox(height: 32),
            FilledButton.icon(
              icon: const Icon(Icons.phone),
              label: Text(l10n.continueWithPhone),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const PhoneSignInScreen(),
                ),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.email),
              label: Text(l10n.continueWithEmail),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(54)),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const EmailSignInScreen(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
