import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postcrate/core/theme/app_theme.dart';
import 'package:postcrate/core/widgets/widgets.dart';

void main() {
  Widget page({required int items}) => MaterialApp(
    theme: buildAppTheme(Brightness.light),
    home: Scaffold(
      body: PcEdgeFade(
        child: ListView(children: [for (var i = 0; i < items; i++) SizedBox(height: 100, child: Text('Post $i'))]),
      ),
    ),
  );

  testWidgets('reports content behind the bar until the end of the page', (tester) async {
    await tester.pumpWidget(page(items: 30));
    await tester.pumpAndSettle();
    expect(PcBottomBar.contentBehind.value, isTrue);

    await tester.drag(find.byType(ListView), const Offset(0, -10000));
    await tester.pumpAndSettle();
    expect(PcBottomBar.contentBehind.value, isFalse);
  });

  testWidgets('a short page has nothing behind the bar', (tester) async {
    PcBottomBar.contentBehind.value = true;
    await tester.pumpWidget(page(items: 2));
    await tester.pumpAndSettle();
    expect(PcBottomBar.contentBehind.value, isFalse);
  });
}
