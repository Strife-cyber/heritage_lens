import 'package:example/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:target_ar_platform_interface/target_ar_platform_interface.dart';

/// An engine that cannot start, so the example's error path is shown.
class _BrokenPlatform extends TargetArPlatform {
  @override
  Future<void> initialize({required String licenseKey}) async {
    throw const LicenseError('No license key was given.');
  }
}

void main() {
  testWidgets('shows the reason when the engine cannot start', (tester) async {
    TargetArPlatform.instance = _BrokenPlatform();

    await tester.pumpWidget(const ExampleApp());
    await tester.pump();

    expect(find.text('No license key was given.'), findsOneWidget);
  });
}
