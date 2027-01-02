import 'package:flutter_test/flutter_test.dart';
import 'package:seed_app/core/utils/haptics.dart';

import '../../helpers/test_helpers.dart';

void main() {
  testWidgets('both haptics obey the setting', (tester) async {
    final haptics = recordHaptics(tester);
    addTearDown(() => hapticsEnabled = true);

    hapticLight();
    hapticMedium();
    expect(haptics, [
      'HapticFeedbackType.lightImpact',
      'HapticFeedbackType.mediumImpact',
    ]);

    hapticsEnabled = false;
    hapticLight();
    hapticMedium();
    expect(haptics, hasLength(2));
  });
}
