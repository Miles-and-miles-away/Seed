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
    test('gives the helicopter its own sublabel', () {
      expect(
        transportModeBasisNote(l10n, _mode('helicopter', 765)),
        l10n.transportBasisHelicopter,
      );
    });

    test('says that the Shinkansen factor has a different basis', () {
      expect(
        transportModeBasisNote(l10n, _mode('rail_shinkansen', 16.94)),
        l10n.transportBasisShinkansen,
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
