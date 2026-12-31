import 'package:flutter/material.dart';
import 'package:markdown_widget/markdown_widget.dart';

import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/utils/external_link.dart';
import 'package:seed_app/core/utils/helpers.dart';
import 'package:seed_app/shared/models/emission_source_model.dart';
import 'package:seed_app/shared/widgets/messages.dart';
import 'package:seed_app/shared/widgets/phrase_text.dart';

/// The markdown source list every science sheet ends with: a bullet
/// per citation, its quote as a blockquote, and the access date.
String sourcesMarkdown(List<EmissionSource> sources, AppLocalizations l10n) {
  final buffer = StringBuffer()..writeln('### ${l10n.scienceSourcesHeading}');
  for (final source in sources) {
    buffer.writeln('- [${source.name}](${source.url})');
    if (source.quote.isNotEmpty) buffer.writeln('  > ${source.quote}');
    if (source.accessed.isNotEmpty) {
      buffer.writeln('  ${l10n.scienceAccessed(source.accessed)}');
    }
  }
  return buffer.toString();
}

/// The union of every source across [items], first name seen per URL
/// wins, as a plain link list for the methodology screens.
String dedupedSourcesMarkdown(
  Iterable<EmissionSource> sources,
  AppLocalizations l10n,
) {
  final buffer = StringBuffer()..writeln('### ${l10n.scienceSourcesHeading}');
  final byUrl = <String, String>{};
  for (final source in sources) {
    byUrl.putIfAbsent(source.url, () => source.name);
  }
  for (final entry in byUrl.entries) {
    buffer.writeln('- [${entry.value}](${entry.key})');
  }
  return buffer.toString();
}

/// One dataset entry's science body: the bold factor line, an optional
/// basis note, the calculation notes, then the sources (or
/// [noSourcesNote] when the entry deliberately ships without any).
String scienceMarkdown(
  AppLocalizations l10n, {
  required String factorLine,
  required String notes,
  required List<EmissionSource> sources,
  String? basisNote,
  String? noSourcesNote,
}) {
  final buffer = StringBuffer()
    ..writeln('**$factorLine**')
    ..writeln();
  if (basisNote != null) {
    buffer
      ..writeln(basisNote)
      ..writeln();
  }
  if (notes.isNotEmpty) {
    buffer
      ..writeln('### ${l10n.scienceNotesHeading}')
      ..writeln(keepUnitsTogether(notes))
      ..writeln();
  }
  if (sources.isNotEmpty) {
    buffer.write(sourcesMarkdown(sources, l10n));
  } else if (noSourcesNote != null) {
    buffer
      ..writeln('### ${l10n.scienceSourcesHeading}')
      ..writeln(noSourcesNote);
  }
  return buffer.toString();
}

String _sourcesLink(
  BuildContext context,
  String anchor, {
  required bool hasQuote,
}) {
  final l10n = AppLocalizations.of(context);
  final label = hasQuote ? l10n.sourcesPageLink : l10n.sourceNotesPageLink;
  final url = sourcesEntryUrl(
    context,
    anchor,
    page: AppConstants.calculatorSourcesPageUrl,
  );
  return '[$label]($url)';
}

const _bodyWidth = phraseNarrowestScreenWidth - 2 * spacingXxl;

/// Draggable sheet holding one dataset entry's markdown explanation.
///
/// The chrome only -- each calculator assembles its own [markdown],
/// because what is worth saying about a transport mode, a food item
/// and a home-energy behaviour genuinely differs.
class ScienceSheet extends StatelessWidget {
  const ScienceSheet({
    required this.title,
    required this.markdown,
    this.sourcesAnchor,
    this.hasQuote = true,
    super.key,
  });

  final String title;
  final String markdown;

  /// The entry's anchor on the calculator sources page, when it has one.
  final String? sourcesAnchor;

  /// False when that page has no quote for the entry.
  final bool hasQuote;

  /// Shows the sheet with the app's bottom-sheet conventions.
  static void show(
    BuildContext context, {
    required String title,
    required String markdown,
    String? sourcesAnchor,
    bool hasQuote = true,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: sheetShape,
      builder: (_) => SheetMessages(
        child: ScienceSheet(
          title: title,
          markdown: markdown,
          sourcesAnchor: sourcesAnchor,
          hasQuote: hasQuote,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final anchor = sourcesAnchor;
    final body = anchor == null
        ? markdown
        : '$markdown\n\n${_sourcesLink(context, anchor, hasQuote: hasQuote)}';
    return DraggableScrollableSheet(
      initialChildSize: sheetInitialChildSize(context),
      maxChildSize: sheetMaxChildSize,
      minChildSize: sheetMinChildSize,
      expand: false,
      // Sharing the sheet's controller lets a drag grow the sheet first.
      builder: (context, scrollController) => SingleChildScrollView(
        controller: scrollController,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: spacingXxl),
              child: Text(
                keepUnitsTogether(title),
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: spacingLg),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(spacingXxl),
              child: MarkdownBlock(
                data: appendExternalLinkArrow(body),
                generator: phraseMarkdownGenerator(bodyWidth: _bodyWidth),
                config: markdownConfigFor(
                  context,
                ).copy(configs: [externalLinkConfig(context)]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
