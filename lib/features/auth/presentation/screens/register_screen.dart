import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/theme/app_colors.dart';
import 'package:seed_app/core/utils/validators.dart';
import 'package:seed_app/shared/widgets/phrase_text.dart';
import '../providers/auth_providers.dart';
import '../utils/listen_auth_result.dart';
import '../utils/sign_in_with_social.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/language_pill.dart';
import '../widgets/or_divider.dart';
import '../widgets/social_sign_in_button.dart';
import '../widgets/social_sign_in_row.dart';

/// Registration screen with email/password and social sign-in.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _acceptedTerms = false;
  bool _isCooldown = false;
  SocialProvider? _pendingSocial;
  Timer? _cooldownTimer;

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _startCooldown() {
    setState(() => _isCooldown = true);
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer(
      const Duration(seconds: AppConstants.authCooldownSeconds),
      () {
        if (mounted) setState(() => _isCooldown = false);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final isLoading = authState.isLoading;

    listenAuthResult(
      context,
      ref,
      onError: _startCooldown,
      onCompleted: () => context.go(appRoutes.emailVerification),
    );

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
                  const Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: LanguagePill(),
                  ),
                  Icon(Icons.eco, size: 64, color: theme.colorScheme.primary),
                  const SizedBox(height: spacingLg),
                  Text(
                    l10n.authCreateAccount,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: spacingSm),
                  PhraseText(
                    l10n.authCreateAccountSubtitle,
                    minLineWidth: phraseNarrowestScreenWidth - 2 * spacingXxl,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: spacingXxxl),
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
                    helperText: l10n.authValidationPasswordShort,
                    autofillHints: const [AutofillHints.newPassword],
                    obscurable: true,
                    prefixIcon: Icons.lock_outlined,
                    textInputAction: TextInputAction.next,
                    validator: (v) => validatePassword(
                      v,
                      emptyError: l10n.authValidationPasswordRequired,
                      shortError: l10n.authValidationPasswordShort,
                    ),
                  ),
                  const SizedBox(height: spacingLg),
                  AuthTextField(
                    controller: _confirmPasswordController,
                    label: l10n.authConfirmPassword,
                    autofillHints: const [AutofillHints.newPassword],
                    obscurable: true,
                    prefixIcon: Icons.lock_outlined,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _handleSignUp(),
                    validator: (v) => _validateConfirmPassword(v, l10n),
                  ),
                  const SizedBox(height: spacingLg),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Checkbox(
                        value: _acceptedTerms,
                        onChanged: isLoading
                            ? null
                            : (value) {
                                setState(() => _acceptedTerms = value ?? false);
                              },
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: spacingMd),
                          child: PhraseText.rich(
                            minLineWidth:
                                phraseNarrowestScreenWidth -
                                2 * spacingXxl -
                                kMinInteractiveDimension,
                            TextSpan(
                              text: l10n.authAgreePrefix,
                              style: theme.textTheme.bodyMedium,
                              children: [
                                TextSpan(
                                  text: l10n.settingsTerms,
                                  style: TextStyle(
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.w500,
                                    decoration: TextDecoration.underline,
                                  ),
                                  recognizer: TapGestureRecognizer()
                                    ..onTap = () =>
                                        context.push(appRoutes.terms),
                                ),
                                TextSpan(text: l10n.authAgreeAnd),
                                TextSpan(
                                  text: l10n.settingsPrivacy,
                                  style: TextStyle(
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.w500,
                                    decoration: TextDecoration.underline,
                                  ),
                                  recognizer: TapGestureRecognizer()
                                    ..onTap = () =>
                                        context.push(appRoutes.privacy),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: spacingXxl),
                  FilledButton(
                    onPressed: isLoading || _isCooldown ? null : _handleSignUp,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(spacingHuge),
                    ),
                    child: isLoading && _pendingSocial == null
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(l10n.authCreateAccount),
                  ),
                  const SizedBox(height: spacingXxl),
                  OrDivider(label: l10n.authOrSignUpWith),
                  const SizedBox(height: spacingXxl),
                  SocialSignInRow(
                    isLoading: isLoading,
                    isCooldown: _isCooldown,
                    pendingProvider: _pendingSocial,
                    onPressed: (provider) {
                      setState(() => _pendingSocial = provider);
                      signInWithSocial(ref, provider);
                    },
                  ),
                  const SizedBox(height: spacingXxxl),
                  // Wraps rather than overflows when a translation is long.
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        l10n.authHaveAccount,
                        style: theme.textTheme.bodyMedium,
                      ),
                      TextButton(
                        onPressed: isLoading
                            ? null
                            : () => context.go(appRoutes.login),
                        child: Text(l10n.authSignIn),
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

  String? _validateConfirmPassword(String? value, AppLocalizations l10n) {
    if (value == null || value.isEmpty) {
      return l10n.authValidationConfirmRequired;
    }
    if (value != _passwordController.text) {
      return l10n.accountSettingsPasswordMismatch;
    }
    return null;
  }

  void _handleSignUp() {
    setState(() => _pendingSocial = null);
    final l10n = AppLocalizations.of(context);
    if (!_acceptedTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.authAcceptTermsError,
            style: TextStyle(color: inkOnFill(AppColors.warning)),
          ),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    if (_formKey.currentState?.validate() ?? false) {
      ref
          .read(authProvider.notifier)
          .createUserWithEmailAndPassword(
            _emailController.text.trim(),
            _passwordController.text,
          );
    }
  }
}
