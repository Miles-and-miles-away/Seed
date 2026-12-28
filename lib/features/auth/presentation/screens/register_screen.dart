import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/theme/app_colors.dart';
import 'package:seed_app/core/utils/validators.dart';
import 'package:seed_app/shared/widgets/phrase_text.dart';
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

/// Registration screen with email/password and social sign-in.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen>
    with AuthCooldown {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _acceptedTerms = false;
  SocialProvider? _pendingSocial;
  late final _termsTap = TapGestureRecognizer()
    ..onTap = () => context.push(appRoutes.terms);
  late final _privacyTap = TapGestureRecognizer()
    ..onTap = () => context.push(appRoutes.privacy);

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _termsTap.dispose();
    _privacyTap.dispose();
    super.dispose();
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
      onError: startCooldown,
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
                  AuthHeader(
                    title: l10n.authCreateAccount,
                    subtitle: l10n.authCreateAccountSubtitle,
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
                                  recognizer: _termsTap,
                                ),
                                TextSpan(text: l10n.authAgreeAnd),
                                TextSpan(
                                  text: l10n.settingsPrivacy,
                                  style: TextStyle(
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.w500,
                                    decoration: TextDecoration.underline,
                                  ),
                                  recognizer: _privacyTap,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: spacingXxl),
                  AuthSubmitButton(
                    label: l10n.authCreateAccount,
                    isSubmitting: isLoading && _pendingSocial == null,
                    onPressed: isLoading || isCooldown ? null : _handleSignUp,
                  ),
                  const SizedBox(height: spacingXxl),
                  OrDivider(label: l10n.authOrSignUpWith),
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
