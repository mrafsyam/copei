import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/widgets/button_spinner.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/app_colors.dart';
import 'auth_providers.dart';
import 'models.dart';

class EmailSignInScreen extends ConsumerStatefulWidget {
  const EmailSignInScreen({super.key});

  @override
  ConsumerState<EmailSignInScreen> createState() => _EmailSignInScreenState();
}

class _EmailSignInScreenState extends ConsumerState<EmailSignInScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authControllerProvider);
    final isLoading = state.isLoading;
    final l10n = AppLocalizations.of(context)!;

    ref.listen<AsyncValue<WelcomeVoucher?>>(authControllerProvider, (
      previous,
      next,
    ) {
      next.whenOrNull(
        error: (error, _) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(error.toString())));
        },
        data: (voucher) {
          if (previous is! AsyncLoading) return;
          Navigator.of(context).pop();
          if (voucher != null) _showWelcomeVoucherDialog(context, voucher);
        },
      );
    });

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.signInTitle),
        bottom: TabBar(
          controller: _tabController,
          tabs: [Tab(text: l10n.emailSignInTab), Tab(text: l10n.emailSignUpTab)],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [_buildSignInForm(isLoading, l10n), _buildSignUpForm(isLoading, l10n)],
      ),
    );
  }

  Widget _buildSignInForm(bool isLoading, AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(labelText: l10n.commonEmail),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _passwordController,
            obscureText: true,
            decoration: InputDecoration(labelText: l10n.passwordLabel),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: isLoading ? null : _submitSignIn,
            child: isLoading ? const ButtonSpinner() : Text(l10n.emailSignInTab),
          ),
          TextButton(
            onPressed: isLoading ? null : _showForgotPasswordDialog,
            child: Text(l10n.forgotPassword),
          ),
        ],
      ),
    );
  }

  Widget _buildSignUpForm(bool isLoading, AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _nameController,
            decoration: InputDecoration(labelText: l10n.commonName),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(labelText: l10n.commonEmail),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              labelText: l10n.phoneOptionalLabel,
              hintText: l10n.phoneNumberHint,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _passwordController,
            obscureText: true,
            decoration: InputDecoration(labelText: l10n.passwordLabel),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: isLoading ? null : _submitSignUp,
            child: isLoading ? const ButtonSpinner() : Text(l10n.emailSignUpTab),
          ),
        ],
      ),
    );
  }

  void _submitSignIn() {
    ref
        .read(authControllerProvider.notifier)
        .signInWithEmail(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
  }

  void _submitSignUp() {
    ref
        .read(authControllerProvider.notifier)
        .signUpWithEmail(
          email: _emailController.text.trim(),
          password: _passwordController.text,
          name: _nameController.text.trim(),
          phone: _phoneController.text.trim().isEmpty
              ? null
              : _phoneController.text.trim(),
        );
  }

  void _showForgotPasswordDialog() {
    final l10n = AppLocalizations.of(context)!;
    final resetEmailController = TextEditingController(
      text: _emailController.text,
    );
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.resetPasswordTitle),
        content: TextField(
          controller: resetEmailController,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(labelText: l10n.commonEmail),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () {
              ref
                  .read(authControllerProvider.notifier)
                  .sendPasswordResetEmail(resetEmailController.text.trim());
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(l10n.resetEmailSentSnackbar)),
              );
            },
            child: Text(l10n.sendResetLink),
          ),
        ],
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
                border: Border.all(color: AppColors.amberDark, style: BorderStyle.solid),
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
