import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/utils/date_helpers.dart';
import 'package:seed_app/features/eco_fact/data/eco_facts_data.dart';
import 'package:seed_app/features/eco_fact/data/models/eco_fact_model.dart';
import 'package:seed_app/features/eco_fact/presentation/providers/eco_fact_providers.dart';
import 'package:seed_app/features/eco_fact/presentation/widgets/eco_fact_card.dart';
import 'package:seed_app/shared/providers/clock_provider.dart';
import 'package:seed_app/shared/widgets/widgets.dart';

/// Shows a single eco-fact and marks it read on open. Today's fact is
/// shown in its locked state when the daily challenge is incomplete.
class EcoFactDetailScreen extends ConsumerStatefulWidget {
  const EcoFactDetailScreen({required this.dateKey, super.key});

  final String dateKey;

  @override
  ConsumerState<EcoFactDetailScreen> createState() =>
      _EcoFactDetailScreenState();
}

class _EcoFactDetailScreenState extends ConsumerState<EcoFactDetailScreen> {
  bool _marked = false;

  bool get _isToday =>
      widget.dateKey == formatDateKey(ref.read(clockProvider)());

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final factsAsync = ref.watch(ecoFactsProvider);
    final isLockedToday = ref.watch(isEcoFactLockedProvider);

    return factsAsync.when(
      data: (facts) {
        final fact = _factForDateKey(facts, widget.dateKey);
        if (fact == null) {
          return Scaffold(
            appBar: AppBar(title: Text(l10n.ecoFactTitle)),
            body: const Center(child: ErrorDisplay()),
          );
        }

        final isLocked = _isToday && isLockedToday;
        _maybeMarkViewed(isLocked: isLocked);

        final name = fact.name(locale);
        final card = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            EcoFactCard(fact: fact, isLocked: isLocked),
            if (isLocked) ...[
              const SizedBox(height: spacingLg),
              FilledButton(
                onPressed: () => context.go(appRoutes.home),
                child: Text(l10n.ecoFactLockedAction),
              ),
            ],
          ],
        );
        final inBar = name.isEmpty || _fitsAppBar(context, name);
        return Scaffold(
          // "Today's" would be wrong for an inbox fact, so the bar stays blank.
          appBar: AppBar(
            title: inBar ? Text(name.isEmpty ? l10n.ecoFactTitle : name) : null,
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(spacingLg),
            child: inBar
                ? card
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: _titleStyle(context)),
                      const SizedBox(height: spacingMd),
                      card,
                    ],
                  ),
          ),
        );
      },
      loading: () => Scaffold(
        appBar: AppBar(title: Text(l10n.ecoFactTitle)),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (_, _) => Scaffold(
        appBar: AppBar(title: Text(l10n.ecoFactTitle)),
        body: const Center(child: ErrorDisplay()),
      ),
    );
  }

  TextStyle? _titleStyle(BuildContext context) {
    final theme = Theme.of(context);
    return theme.appBarTheme.titleTextStyle ?? theme.textTheme.titleLarge;
  }

  // Assumes a centred title with a back button on each side.
  bool _fitsAppBar(BuildContext context, String name) {
    final painter = TextPainter(
      text: TextSpan(text: name, style: _titleStyle(context)),
      maxLines: 1,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: MediaQuery.sizeOf(context).width - 2 * kToolbarHeight);
    final fits = !painter.didExceedMaxLines;
    painter.dispose();
    return fits;
  }

  void _maybeMarkViewed({required bool isLocked}) {
    if (_marked || isLocked) return;
    _marked = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(factViewedProvider.notifier).markDateViewed(widget.dateKey);
    });
  }
}

EcoFact? _factForDateKey(List<EcoFact> facts, String dateKey) {
  // The key comes from a deep link and is stored once viewed, so only a
  // real calendar day in date-key form counts.
  final date = DateTime.tryParse(dateKey);
  if (date == null || formatDateKey(date) != dateKey) return null;
  final doy = dayOfYear(date);
  return facts.firstWhereOrNull((f) => f.dayOfYear == doy);
}
