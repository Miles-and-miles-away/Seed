import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/utils/external_link.dart';
import 'package:seed_app/features/settings/presentation/feedback_mailto.dart';
import 'package:seed_app/shared/providers/package_info_provider.dart';
import '../widgets/settings_section.dart';
import '../widgets/settings_tile.dart';

const _sdgIconGuidelines = {
  'en':
      'https://www.un.org/sustainabledevelopment/news/communications-material/',
  'ja':
      'https://www.unic.or.jp/activities/economic_social_development/'
      'sustainable_development/2030agenda/sdgs_logo/',
  'es':
      'https://www.un.org/sustainabledevelopment/es/news/communications-material/',
};

/// Screen displaying app information, version, and legal links.
class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final pkgAsync = ref.watch(packageInfoProvider);
    final version = pkgAsync.value?.version ?? '...';
    final buildNumber = pkgAsync.value?.buildNumber ?? '';

    return Scaffold(
      appBar: AppBar(title: Text(l10n.aboutSettingsTitle)),
      body: SafeArea(
        top: false,
        child: ListView(
          children: [
            // App info header
            _buildAppHeader(context, theme),

            // Version info
            SettingsSection(
              title: l10n.aboutSettingsVersion,
              showTopDivider: true,
              children: [
                ListTile(
                  leading: const Icon(Icons.tag),
                  title: Text(appVersionLabel(version, buildNumber)),
                  subtitle: Text(l10n.aboutSubtitleTracker),
                ),
              ],
            ),

            // Legal section
            SettingsSection(
              title: l10n.aboutLegal,
              showTopDivider: true,
              children: [
                SettingsTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: l10n.aboutSettingsPrivacy,
                  onTap: () => context.push(appRoutes.privacy),
                ),
                SettingsTile(
                  leading: const Icon(Icons.description_outlined),
                  title: l10n.aboutSettingsTerms,
                  onTap: () => context.push(appRoutes.terms),
                ),
                SettingsTile(
                  leading: const Icon(Icons.source_outlined),
                  title: l10n.aboutSettingsLicenses,
                  onTap: () => _showLicenses(context),
                ),
                SettingsTile(
                  leading: const Icon(Icons.fact_check_outlined),
                  title: '${l10n.aboutFactSources} $externalLinkChar',
                  showChevron: false,
                  onTap: () => openExternalUrl(
                    context,
                    // The site reads a language code in the fragment.
                    '${AppConstants.sourcesPageUrl}#'
                    '${Localizations.localeOf(context).languageCode}',
                  ),
                ),
                SettingsTile(
                  leading: const Icon(Icons.public),
                  title: '${l10n.aboutSdgIconsCredit} $externalLinkChar',
                  showChevron: false,
                  onTap: () => openExternalUrl(
                    context,
                    _sdgIconGuidelines[Localizations.localeOf(
                          context,
                        ).languageCode] ??
                        _sdgIconGuidelines['en']!,
                  ),
                ),
              ],
            ),

            const SizedBox(height: spacingXxxl),

            // Footer with SDG acknowledgement
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: spacingXxl),
              child: Text(
                l10n.aboutFooterSdg,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(
                    alpha: opacityModerate,
                  ),
                ),
                textAlign: TextAlign.center,
              ),
            ),

            const SizedBox(height: spacingSm),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: spacingXxl),
              child: Text(
                l10n.aboutFooterMade,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(
                    alpha: opacityMedium,
                  ),
                ),
                textAlign: TextAlign.center,
              ),
            ),

            const SizedBox(height: spacingXxxl),
          ],
        ),
      ),
    );
  }

  Widget _buildAppHeader(BuildContext context, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: spacingXxxl),
      child: Column(
        children: [
          // App icon
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: borderRadiusXl,
            ),
            child: Icon(
              Icons.eco,
              size: spacingHuge,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: spacingLg),
          Text(
            'Seed',
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: spacingXs),
          Text(
            AppLocalizations.of(context).appTagline,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(
                alpha: opacityStrong,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showLicenses(BuildContext context) {
    showLicensePage(
      context: context,
      applicationName: 'Seed',
      applicationIcon: Padding(
        padding: const EdgeInsets.all(spacingSm),
        child: Icon(
          Icons.eco,
          size: 48,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
      applicationLegalese: '\u00a9 ${DateTime.now().year} Seed App',
    );
  }
}
