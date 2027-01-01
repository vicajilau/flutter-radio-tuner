import 'package:flutter_test/flutter_test.dart';
import 'package:las_fuesas/ui/widgets/home/stretchy_header.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('grows up to the top as the list is pulled down', (tester) async {
    const header = Key('header');
    await tester.pumpWidget(
      const MaterialApp(
        home: CustomScrollView(
          physics: BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            StretchyHeader(height: 100, child: SizedBox.expand(key: header)),
          ],
        ),
      ),
    );

    final gesture = await tester.startGesture(const Offset(200, 50));
    await gesture.moveBy(const Offset(0, 200));
    await tester.pump();

    expect(tester.getTopLeft(find.byKey(header)).dy, 0);
    expect(tester.getSize(find.byKey(header)).height, greaterThan(100));

    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byKey(header)).height, 100);
  });
}
