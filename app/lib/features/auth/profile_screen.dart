import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/locale_provider.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/app_colors.dart';
import '../loyalty/membership_home_screen.dart';
import 'auth_providers.dart';
import 'models.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateChangesProvider).value;
    final profileAsync = ref.watch(memberProfileProvider);
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.profileTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: l10n.signOutTooltip,
            onPressed: () =>
                ref.read(authControllerProvider.notifier).signOut(),
          ),
        ],
      ),
      body: user == null
          ? Center(child: Text(l10n.notSignedIn))
          : profileAsync.when(
              data: (profile) => _ProfileBody(user: user, profile: profile),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) =>
                  Center(child: Text(l10n.profileLoadError(error.toString()))),
            ),
    );
  }
}

class _ProfileBody extends ConsumerWidget {
  const _ProfileBody({required this.user, required this.profile});

  final User user;
  final MemberProfile? profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = (profile?.name.isNotEmpty ?? false)
        ? profile!.name
        : (user.displayName ?? '—');
    final initial = name.isNotEmpty && name != '—' ? name[0].toUpperCase() : '?';
    final l10n = AppLocalizations.of(context)!;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: AppColors.heroGradient),
              ),
              alignment: Alignment.center,
              child: Text(
                initial,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: AppColors.ink,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 20)),
                  const SizedBox(height: 2),
                  Text(
                    user.email ?? user.phoneNumber ?? '',
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: AppColors.inkSoft),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const MembershipHomeScreen(),
              ),
            ),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.outline),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.amberPale,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.card_giftcard, color: AppColors.roast),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.copeiCoffeeClub, style: const TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text(
                          l10n.stampsVouchersRewards(profile?.stampBalance ?? 0),
                          style: Theme.of(
                            context,
                          ).textTheme.bodySmall?.copyWith(color: AppColors.inkSoft),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: AppColors.inkSoft),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.outline),
          ),
          child: Column(
            children: [
              _ProfileField(label: l10n.commonName, value: name),
              const Divider(height: 1),
              _ProfileField(label: l10n.commonEmail, value: user.email ?? profile?.email ?? '—'),
              const Divider(height: 1),
              _ProfileField(
                label: l10n.profileFieldPhone,
                value: user.phoneNumber ?? profile?.phone ?? '—',
              ),
              const Divider(height: 1),
              _ProfileField(label: l10n.profileFieldDob, value: profile?.dob ?? l10n.commonNotSet),
              const Divider(height: 1),
              _ProfileField(
                label: l10n.profileFieldPreferredOutlet,
                value: profile?.preferredOutletId ?? l10n.commonNotSet,
              ),
              const Divider(height: 1),
              _ProfileField(
                label: l10n.profileFieldStampBalance,
                value: l10n.profileStampBalanceValue(profile?.stampBalance ?? 0),
                last: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            const Icon(Icons.language, size: 18, color: AppColors.roast),
            const SizedBox(width: 8),
            Text(l10n.languageLabel, style: Theme.of(context).textTheme.titleMedium),
            const Spacer(),
            const _LanguageSwitcher(),
          ],
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            const Icon(Icons.payment, size: 18, color: AppColors.roast),
            const SizedBox(width: 8),
            Text(l10n.savedPaymentMethods, style: Theme.of(context).textTheme.titleMedium),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          l10n.savedPaymentMethodsNote,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.inkSoft),
        ),
      ],
    );
  }
}

/// EN/BM toggle — a manual choice always wins over the device's system
/// locale once made; picking "system" isn't offered since the two
/// supported languages are simple enough for a plain two-way toggle.
class _LanguageSwitcher extends ConsumerWidget {
  const _LanguageSwitcher();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = Localizations.localeOf(context).languageCode;
    return SegmentedButton<String>(
      segments: const [
        ButtonSegment(value: 'en', label: Text('EN')),
        ButtonSegment(value: 'ms', label: Text('BM')),
      ],
      selected: {current},
      onSelectionChanged: (selection) => ref
          .read(localeProvider.notifier)
          .setLocale(Locale(selection.first)),
    );
  }
}

class _ProfileField extends StatelessWidget {
  const _ProfileField({required this.label, required this.value, this.last = false});

  final String label;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: 12, bottom: last ? 12 : 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.inkSoft),
            ),
          ),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
