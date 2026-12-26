import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:seed_app/features/settings/presentation/feedback_category.dart';

/// Recipient inbox for in-app feedback submissions.
const String feedbackRecipientEmail = 'support@seedahabit.com';

/// Caps the feedback description length, counted as the text field counts
/// it, so an emoji is one character. Overly long `mailto:` URIs can
/// exceed platform intent limits and silently fail to launch the client.
const int feedbackDescriptionMaxLength = 2000;

/// `version (buildNumber)`, or just `version` when the build number is
/// absent, so no empty parentheses are shown.
String appVersionLabel(String version, String buildNumber) =>
    buildNumber.isEmpty ? version : '$version ($buildNumber)';

/// Builds the `mailto:` URI launched when a user submits feedback.
///
/// The subject is prefixed by [category]'s tag (e.g. `[Bug]`) and the
/// body bundles the user's description with app/device metadata so the
/// developer has context without round-tripping.
///
/// [appVersion] / [buildNumber] come from `package_info_plus`.
/// [platform] / [osVersion] come from `dart:io` Platform.
/// [locale] is the active locale tag (e.g. `en`, `ja`).
/// [userId] is omitted from the body when null (unauthenticated users).
///
/// The description is capped at [feedbackDescriptionMaxLength]; the UI also
/// enforces this, but the cap is applied here too so any caller is safe from
/// producing an over-long `mailto:` URI.
Uri buildFeedbackMailto({
  required FeedbackCategory category,
  required String categoryLabel,
  required String description,
  required String appVersion,
  required String buildNumber,
  required String platform,
  required String osVersion,
  required String locale,
  String? userId,
  String recipient = feedbackRecipientEmail,
}) {
  final subject = '${category.subjectPrefix} Seed App Feedback';

  final cappedDescription = description.trim().characters.take(
    feedbackDescriptionMaxLength,
  );
  final body = StringBuffer()
    ..writeln('Category: $categoryLabel')
    ..writeln('---')
    ..writeln(cappedDescription)
    ..writeln('---')
    ..writeln('App: Seed v${appVersionLabel(appVersion, buildNumber)}')
    ..writeln('Platform: $platform $osVersion')
    ..writeln('Locale: $locale');
  if (userId != null && userId.isNotEmpty) {
    body.writeln('User ID: $userId');
  }

  // Build the query string manually so spaces encode as `%20` (RFC 6068)
  // instead of `+`, which some mail clients render literally in the body.
  final query =
      'subject=${Uri.encodeComponent(subject)}'
      '&body=${Uri.encodeComponent(body.toString())}';

  return Uri.parse('mailto:$recipient?$query');
}
