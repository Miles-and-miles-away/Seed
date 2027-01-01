import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/mascot/presentation/drawn/drawn_mascot_painter.dart';
import 'package:seed_app/features/mascot/presentation/drawn/mascot_pose.dart';
import 'package:seed_app/features/mascot/presentation/screens/mascot_lab_screen.dart';
import 'package:seed_app/features/mascot/presentation/widgets/mascot_image.dart';

const _frame = Duration(milliseconds: 50);

void main() {
  testWidgets('the chips follow the character, and each one plays', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(2400, 4800);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MascotLabScreen(),
        ),
      ),
    );
    MascotPose heroPose() => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((paint) => paint.painter)
        .whereType<DrawnMascotPainter>()
        .first
        .pose;
    Future<void> play(String name, int frames) async {
      final chip = find.widgetWithText(ChoiceChip, name);
      await tester.ensureVisible(chip);
      await tester.tap(chip);
      for (var i = 0; i < frames; i++) {
        await tester.pump(_frame);
      }
      expect(tester.takeException(), isNull, reason: name);
    }

    List<String> names() => [
      for (final chip in tester.widgetList<ChoiceChip>(find.byType(ChoiceChip)))
        (chip.label as Text).data!,
    ];
    Future<void> select(int species, int stage) async {
      final member = find
          .byType(InkWell)
          .evaluate()
          .where(
            (cell) =>
                cell.widget is InkWell &&
                (cell.widget as InkWell).child is MascotImage,
          );
      (member.elementAt(species * 4 + stage - 1).widget as InkWell).onTap!();
      await tester.pump();
    }

    const always = [
      ...['idle', 'dance', 'cheer', 'sleep', 'yawn'],
      ...['look around', 'nuzzle', 'nod', 'grow', 'proud'],
      'sparkle',
      ...['sleepy eyes', 'smile once'],
      ...['smile', 'greet', 'first log', 'jump'],
      ...['stroll', 'sow', 'pour', 'turn'],
    ];
    const second = ['evolve', 'giggle', 'hum'];
    const third = [...second, 'wink', 'point and wink'];
    for (final (species, stage, extra) in [
      (0, 1, ['hatch', 'leaf rustle']),
      (0, 4, [...third, 'leaf rustle', 'perch']),
      (1, 2, second),
      (1, 3, [...third, 'fish dart', 'kiss']),
      (2, 1, ['hatch']),
      (2, 2, [...second, 'spore puff', 'hat tip']),
    ]) {
      await select(species, stage);
      expect(
        names(),
        unorderedEquals([...always, ...extra]),
        reason: '$species $stage',
      );
      final chips = tester.widgetList<ChoiceChip>(find.byType(ChoiceChip));
      expect(chips.where((chip) => chip.selected), hasLength(1));
      for (final name in names()) {
        await play(name, 20);
      }
    }

    await play('turn', 30);
    expect((heroPose().away, heroPose().mirrored), (true, true));
    for (var i = 0; i < 40; i++) {
      await tester.pump(_frame);
    }
    expect((heroPose().away, heroPose().mirrored), (false, true));

    for (var click = 0; click < 2; click++) {
      await play('smile', 15);
      expect(heroPose().smile, greaterThan(0.8), reason: 'click $click');
      for (var i = 0; i < 60; i++) {
        await tester.pump(_frame);
      }
      expect(heroPose().smile, lessThan(0.05), reason: 'click $click');
    }
  });
}
