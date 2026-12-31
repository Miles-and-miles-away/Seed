import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:seed_app/app/router.dart';
import 'package:seed_app/core/constants/app_constants.dart';
import 'package:seed_app/core/constants/ui_constants.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/core/theme/app_colors.dart';
import 'package:seed_app/core/utils/reduce_motion.dart';
import 'package:seed_app/features/mascot/data/mascot_species_loader.dart';
import 'package:seed_app/features/mascot/data/models/mascot_species_model.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_pose.dart';
import 'package:seed_app/features/mascot/presentation/drawn/reveal_effects.dart';
import 'package:seed_app/features/mascot/presentation/providers/mascot_providers.dart';
import 'package:seed_app/features/mascot/presentation/widgets/egg_hatching_celebration.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_image.dart';
import 'package:seed_app/shared/widgets/error_display.dart';
import 'package:seed_app/shared/widgets/phrase_text.dart';

/// Its own name, Seed, is also the name of the app.
const _treeSpeciesId = 'seed';

const _maxEggSize = 140.0;
const _hatchSize = 200.0;
const _maxContentWidth = 480.0;
const _minLineWidth = phraseNarrowestScreenWidth - 2 * spacingXxl;

/// The first step of a new user: choose one of three eggs, meet the
/// companion that hatches, and name it.
class MascotSelectionScreen extends ConsumerStatefulWidget {
  const MascotSelectionScreen({super.key});

  @override
  ConsumerState<MascotSelectionScreen> createState() =>
      _MascotSelectionScreenState();
}

class _MascotSelectionScreenState extends ConsumerState<MascotSelectionScreen> {
  /// New for each egg, because the last form is still fading out.
  var _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  MascotSpeciesModel? _chosen;
  bool _hatched = false;
  bool _isSubmitting = false;
  Timer? _hatching;

  @override
  void dispose() {
    _hatching?.cancel();
    _nameController.dispose();
    super.dispose();
  }

  void _choose(MascotSpeciesModel species) {
    if (_chosen != null) return;
    final still = reduceMotionOf(context);
    setState(() {
      _formKey = GlobalKey();
      _chosen = species;
      _hatched = still;
    });
    if (still) return;
    _hatching = Timer(
      eggHatchingPromptDelay,
      () => setState(() => _hatched = true),
    );
  }

  void _backToEggs() {
    _hatching?.cancel();
    _nameController.clear();
    setState(() => _chosen = null);
  }

  void _submit() {
    final chosen = _chosen;
    if (chosen == null || _isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);
    // Not awaited: the write lands in the local cache at once and only
    // completes on server ack.
    unawaited(
      ref
          .read(mascotProvider.notifier)
          .selectMascot(speciesId: chosen.id, name: _nameController.text.trim())
          .whenComplete(() {
            if (mounted) setState(() => _isSubmitting = false);
          }),
    );
    context.go(appRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    final speciesAsync = ref.watch(mascotSpeciesDataProvider);
    final allSpecies = speciesAsync.value;
    if (allSpecies == null) {
      return Scaffold(
        body: Center(
          child: speciesAsync.hasError
              ? ErrorDisplay(
                  onRetry: () => ref.invalidate(mascotSpeciesDataProvider),
                )
              : const CircularProgressIndicator(),
        ),
      );
    }

    final chosen = _chosen;
    return PopScope(
      canPop: chosen == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_isSubmitting) _backToEggs();
      },
      child: Scaffold(
        body: SafeArea(
          // Fills the screen, and scrolls once the keyboard takes the room.
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.all(spacingXxl),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: _maxContentWidth,
                    minHeight: max(0, constraints.maxHeight - 2 * spacingXxl),
                  ),
                  child: AnimatedSwitcher(
                    duration: reduceMotionOf(context)
                        ? Duration.zero
                        : durationNormal,
                    child: chosen == null
                        ? _buildEggs(selectableSpecies(allSpecies))
                        : _buildHatching(chosen),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEggs(List<MascotSpeciesModel> speciesList) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      key: const ValueKey('eggs'),
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Title(l10n.mascotSelectionTitle),
        const SizedBox(height: spacingSm),
        PhraseText(
          l10n.mascotSelectionSubtitle,
          minLineWidth: _minLineWidth,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: spacingHuge),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final species in speciesList)
              Expanded(
                child: _EggChoice(
                  species: species,
                  onTap: () => _choose(species),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildHatching(MascotSpeciesModel species) {
    final l10n = AppLocalizations.of(context);
    final fade = reduceMotionOf(context) ? Duration.zero : durationMedium;
    return Form(
      key: _formKey,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            liveRegion: true,
            child: _Title(
              _hatched ? l10n.eggHatchingNamePrompt : l10n.eggHatchingTitle,
            ),
          ),
          const SizedBox(height: spacingXxl),
          Center(
            child: SizedBox.square(
              dimension: _hatchSize,
              child: HatchingEgg(
                size: _hatchSize,
                tint: AppColors.speciesThemeSeeds[species.id],
                child: MascotImage(
                  assetPath: species.evolutionStages.first.assetPath,
                  width: _hatchSize,
                  height: _hatchSize,
                  routine: hatch,
                ),
              ),
            ),
          ),
          const SizedBox(height: spacingXxl),
          // It has its place from the start, so nothing moves when it shows.
          Visibility(
            visible: _hatched,
            maintainState: true,
            maintainAnimation: true,
            maintainSize: true,
            child: AnimatedOpacity(
              opacity: _hatched ? 1 : 0,
              duration: fade,
              child: _buildNaming(l10n),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNaming(AppLocalizations l10n) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        label: l10n.mascotNameLabel,
        child: TextFormField(
          controller: _nameController,
          decoration: InputDecoration(
            errorMaxLines: 2,
            border: OutlineInputBorder(borderRadius: borderRadiusMd),
          ),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _submit(),
          validator: (value) {
            final name = value?.trim() ?? '';
            if (name.isEmpty) return l10n.mascotNameRequired;
            return name.length > AppConstants.maxMascotNameLength
                ? l10n.mascotNameTooLong
                : null;
          },
        ),
      ),
      const SizedBox(height: spacingLg),
      FilledButton(
        onPressed: _isSubmitting ? null : _submit,
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: spacingLg),
          shape: RoundedRectangleBorder(borderRadius: borderRadiusMd),
        ),
        child: Text(l10n.mascotSelectionConfirm),
      ),
      const SizedBox(height: spacingSm),
      TextButton(
        onPressed: _isSubmitting ? null : _backToEggs,
        child: Text(l10n.mascotSelectionOtherEgg),
      ),
    ],
  );
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => PhraseText(
    text,
    minLineWidth: _minLineWidth,
    style: Theme.of(
      context,
    ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
    textAlign: TextAlign.center,
  );
}

/// One egg with one word under it.
class _EggChoice extends StatelessWidget {
  const _EggChoice({required this.species, required this.onTap});

  final MascotSpeciesModel species;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: borderRadiusLg,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: spacingMd),
          child: Column(
            children: [
              LayoutBuilder(
                builder: (_, box) => DrawnEgg(
                  size: min(_maxEggSize, box.maxWidth),
                  tint: AppColors.speciesThemeSeeds[species.id],
                ),
              ),
              const SizedBox(height: spacingSm),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  species.id == _treeSpeciesId
                      ? AppLocalizations.of(context).eggTree
                      : species.name(locale),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
