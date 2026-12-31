import 'package:flutter_test/flutter_test.dart';
import 'package:las_fuesas/ui/widgets/library/jiggle_widget.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget build({required bool animate}) => Directionality(
    textDirection: TextDirection.ltr,
    child: JiggleWidget(animate: animate, child: const Text('card')),
  );

  Matrix4 rotation(WidgetTester tester) =>
      tester.widget<Transform>(find.byType(Transform)).transform;

  testWidgets('is straight while it does not jiggle', (tester) async {
    await tester.pumpWidget(build(animate: false));

    expect(rotation(tester), Matrix4.identity());
  });

  testWidgets('is straight again after jiggling', (tester) async {
    await tester.pumpWidget(build(animate: true));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 50));
    expect(rotation(tester), isNot(Matrix4.identity()));

    await tester.pumpWidget(build(animate: false));
    await tester.pump();

    expect(rotation(tester), Matrix4.identity());
  });
}
