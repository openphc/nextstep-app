import 'package:flutter_test/flutter_test.dart';
import 'package:nextstep_app/main.dart';

void main() {
  testWidgets('app starts and shows its name', (tester) async {
    await tester.pumpWidget(const NextStepApp());
    expect(find.text('Next Step'), findsOneWidget);
  });
}
