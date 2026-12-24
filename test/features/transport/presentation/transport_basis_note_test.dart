import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:seed_app/core/l10n/generated/app_localizations.dart';
import 'package:seed_app/features/transport/data/models/transport_mode_model.dart';
import 'package:seed_app/features/transport/presentation/widgets/transport_display.dart';

TransportMode _mode(String id, double gCo2ePerKm) => TransportMode(
  id: id,
  group: 'high_impact',
  nameEn: id,
  nameJa: '',
  nameEs: '',
  gCo2ePerKm: gCo2ePerKm,
);

void main() {
  late AppLocalizations l10n;

  setUpAll(() async {
    l10n = await AppLocalizations.delegate.load(const Locale('en'));
  });

  group('transportModeBasisNote', () {
    // The helicopter factor is 450 x 1.7, so it carries the same
    // radiative forcing uplift as the private jet.
    test('gives the helicopter the radiative forcing sublabel', () {
      expect(
        transportModeBasisNote(l10n, _mode('helicopter', 765)),
        l10n.transportBasisJetRf,
      );
    });

    test('gives the private jet the radiative forcing sublabel', () {
      expect(
        transportModeBasisNote(l10n, _mode('private_jet', 1456)),
        l10n.transportBasisJetRf,
      );
    });
  });
}
