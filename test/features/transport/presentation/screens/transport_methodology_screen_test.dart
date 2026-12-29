import 'package:flutter_test/flutter_test.dart';
import 'package:markdown_widget/markdown_widget.dart';
import 'package:seed_app/features/transport/presentation/providers/transport_providers.dart';
import 'package:seed_app/features/transport/presentation/screens/transport_methodology_screen.dart';
import 'package:seed_app/shared/widgets/widgets.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../../../../helpers/test_helpers.dart';

void main() {
  setUp(() {
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
  });

  Future<void> pump(WidgetTester tester, Map<String, dynamic> metadata) async {
    await tester.pumpWidget(
      createTestWidget(
        overrides: [
          transportModesProvider.overrideWith((_) async => const []),
          transportMetadataProvider.overrideWith((_) async => metadata),
        ],
        child: const TransportMethodologyScreen(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows the grid factor from the dataset', (tester) async {
    await pump(tester, {'grid_factor_g_per_kwh': 321});

    final body = tester.widget<MarkdownWidget>(find.byType(MarkdownWidget));
    expect(body.data, contains('321'));
  });

  testWidgets('shows an error when the grid factor is missing', (tester) async {
    await pump(tester, {});

    expect(find.byType(ErrorDisplay), findsOneWidget);
  });
}
