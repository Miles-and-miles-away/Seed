import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:markdown_widget/markdown_widget.dart';

import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/utils/external_link.dart';
import 'package:seed_app/features/transport/data/models/transport_mode_model.dart';
import 'package:seed_app/features/transport/presentation/providers/transport_providers.dart';
import 'package:seed_app/shared/widgets/widgets.dart';

/// Methodology & sources page (Phase 8.4): the credibility layer.
///
/// Static localized prose (scope, occupancy, radiative forcing, why
/// category averages, the coach 2026 caveat, grid-factor context)
/// plus a source list derived from the dataset itself, so it can
/// never drift from the factors actually shipped. Markdown-rendered
/// with tappable links, like the privacy policy screen.
class TransportMethodologyScreen extends ConsumerWidget {
  const TransportMethodologyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final modesAsync = ref.watch(transportModesProvider);
    final metadataAsync = ref.watch(transportMetadataProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.transportMethodologyTitle)),
      body: switch ((modesAsync, metadataAsync)) {
        (
          AsyncData(value: final modes),
          AsyncData(value: {'grid_factor_g_per_kwh': final num grid}),
        ) =>
          MarkdownWidget(
            data: appendExternalLinkArrow(
              _methodologyMarkdown(l10n, modes, grid.round()),
            ),
            padding: const EdgeInsets.all(spacingXxl),
            markdownGenerator: phraseMarkdownGenerator(
              bodyWidth: phraseNarrowestScreenWidth - 2 * spacingXxl,
            ),
            config: markdownConfigFor(
              context,
            ).copy(configs: [externalLinkConfig(context)]),
          ),
        (AsyncLoading(), _) ||
        (_, AsyncLoading()) => const Center(child: CircularProgressIndicator()),
        _ => const Center(child: ErrorDisplay()),
      },
    );
  }

  /// Localized prose plus a deduplicated, data-derived source list.
  String _methodologyMarkdown(
    AppLocalizations l10n,
    List<TransportMode> modes,
    int grid,
  ) {
    final buffer = StringBuffer()
      ..writeln(l10n.transportMethodologyBody(grid))
      ..writeln()
      ..write(dedupedSourcesMarkdown(modes.expand((m) => m.sources), l10n));
    return buffer.toString();
  }
}
