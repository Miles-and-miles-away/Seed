import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/utils/validators.dart';
import 'package:seed_app/features/settings/presentation/widgets/language_picker_sheet.dart';
import 'package:seed_app/shared/providers/app_language_provider.dart';
import 'package:seed_app/shared/widgets/messages.dart';
import '../providers/auth_providers.dart';
import '../utils/auth_cooldown.dart';
import '../utils/listen_auth_result.dart';
import '../utils/sign_in_with_social.dart';
import '../widgets/auth_header.dart';
import '../widgets/auth_submit_button.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/or_divider.dart';
import '../widgets/social_sign_in_button.dart';
import '../widgets/social_sign_in_row.dart';

/// Login screen with email/password and social sign-in options.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> with AuthCooldown {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  SocialProvider? _pendingSocial;
  late final bool _isFirstLaunch;

  @override
  void initState() {
    super.initState();
    _isFirstLaunch = !ref.read(deviceLanguageProvider).firstLaunchDone;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _showFirstLaunchSheet(),
    );
  }

  /// Opens the language picker once per install, answered or dismissed.
  Future<void> _showFirstLaunchSheet() async {
    if (!mounted || ref.read(deviceLanguageProvider).firstLaunchDone) return;
    final device = ref.read(deviceLanguageProvider.notifier);
    await showLanguagePickerSheet(context);
    await device.markFirstLaunchDone();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final isLoading = authState.isLoading;

    listenAuthResult(context, ref, onError: startCooldown);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(spacingXxl),
          child: Form(
            key: _formKey,
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AuthHeader(
                    title: _isFirstLaunch
                        ? l10n.authWelcomeNew
                        : l10n.authWelcomeBack,
                    subtitle: _isFirstLaunch
                        ? l10n.appTagline
                        : l10n.authSignInSubtitle,
                  ),
                  const SizedBox(height: spacingHuge),
                  AuthTextField(
                    controller: _emailController,
                    label: l10n.authEmail,
                    autofillHints: const [
                      AutofillHints.username,
                      AutofillHints.email,
                    ],
                    keyboardType: TextInputType.emailAddress,
                    prefixIcon: Icons.email_outlined,
                    textInputAction: TextInputAction.next,
                    validator: (v) => validateEmail(
                      v,
                      emptyError: l10n.authValidationEmailRequired,
                      invalidError: l10n.authValidationEmailInvalid,
                    ),
                  ),
                  const SizedBox(height: spacingLg),
                  AuthTextField(
                    controller: _passwordController,
                    label: l10n.authPassword,
                    autofillHints: const [AutofillHints.password],
                    obscurable: true,
                    prefixIcon: Icons.lock_outlined,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _handleSignIn(),
                    validator: (v) => validatePassword(
                      v,
                      emptyError: l10n.authValidationPasswordRequired,
                      shortError: l10n.authValidationPasswordShort,
                    ),
                  ),
                  const SizedBox(height: spacingSm),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: isLoading ? null : _showForgotPasswordDialog,
                      child: Text(l10n.authForgotPassword),
                    ),
                  ),
                  const SizedBox(height: spacingXxl),
                  AuthSubmitButton(
                    label: l10n.authSignIn,
                    isSubmitting: isLoading && _pendingSocial == null,
                    onPressed: isLoading || isCooldown ? null : _handleSignIn,
                  ),
                  const SizedBox(height: spacingXxl),
                  OrDivider(label: l10n.authOrContinueWith),
                  const SizedBox(height: spacingXxl),
                  SocialSignInRow(
                    isLoading: isLoading,
                    isCooldown: isCooldown,
                    pendingProvider: _pendingSocial,
                    onPressed: (provider) {
                      setState(() => _pendingSocial = provider);
                      signInWithSocial(ref, provider);
                    },
                  ),
                  const SizedBox(height: spacingHuge),
                  // Wraps rather than overflows when a translation is long.
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        l10n.authNoAccount,
                        style: theme.textTheme.bodyMedium,
                      ),
                      TextButton(
                        onPressed: isLoading
                            ? null
                            : () => context.go(appRoutes.register),
                        child: Text(l10n.authRegister),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _handleSignIn() {
    setState(() => _pendingSocial = null);
    if (_formKey.currentState?.validate() ?? false) {
      ref
          .read(authProvider.notifier)
          .signInWithEmailAndPassword(
            _emailController.text.trim(),
            _passwordController.text,
          );
    }
  }

  Future<void> _showForgotPasswordDialog() {
    return showDialog<void>(
      context: context,
      builder: (_) =>
          _ForgotPasswordDialog(initialEmail: _emailController.text),
    );
  }
}

/// The reset-email dialog owns its controller so Flutter disposes it
/// when the dialog element unmounts -- after the exit animation.
/// Disposing in a finally after `await showDialog` crashed: the pop
/// dismisses the keyboard, the inset change rebuilds the departing
/// dialog, and its TextField touched a disposed controller.
class _ForgotPasswordDialog extends ConsumerStatefulWidget {
  const _ForgotPasswordDialog({required this.initialEmail});

  final String initialEmail;

  @override
  ConsumerState<_ForgotPasswordDialog> createState() =>
      _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends ConsumerState<_ForgotPasswordDialog> {
  late final _emailController = TextEditingController(
    text: widget.initialEmail,
  );
  String? _errorText;
  bool _isSending = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _handleSend() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final email = _emailController.text.trim();
    final validationError = validateEmail(
      email,
      emptyError: l10n.authValidationEmailRequired,
      invalidError: l10n.authValidationEmailInvalid,
    );
    if (validationError != null) {
      setState(() => _errorText = validationError);
      return;
    }

    setState(() {
      _errorText = null;
      _isSending = true;
    });
    await ref.read(authProvider.notifier).sendPasswordResetEmail(email);
    if (!mounted) return;

    // Failures surface through the authProvider listener in the login
    // screen's build (mapped, localized); keep the dialog open so the
    // user can retry or cancel.
    if (ref.read(authProvider).hasError) {
      setState(() => _isSending = false);
      return;
    }

    Navigator.pop(context);
    showMessage(messenger, l10n.authForgotPasswordSent);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.authForgotPasswordTitle),
      content: TextField(
        controller: _emailController,
        decoration: InputDecoration(
          labelText: l10n.authEmail,
          hintText: l10n.authForgotPasswordHint,
          errorText: _errorText,
        ),
        keyboardType: TextInputType.emailAddress,
        autofillHints: const [AutofillHints.email],
        autofocus: true,
      ),
      actions: [
        TextButton(
          onPressed: _isSending ? null : () => Navigator.pop(context),
          child: Text(l10n.buttonCancel),
        ),
        FilledButton(
          onPressed: _isSending ? null : _handleSend,
          child: Text(l10n.authForgotPasswordSend),
        ),
      ],
    );
  }
}
