import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  testWidgets(
    'each item Obx rebuilds exactly once when the shared Rx changes once',
    (tester) async {
      final shared = 0.obs;
      final builds = List<int>.filled(5, 0);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                for (var i = 0; i < 5; i++)
                  Obx(() {
                    builds[i]++;
                    return Text('item$i:${shared.value}');
                  }),
              ],
            ),
          ),
        ),
      );

      expect(builds, List<int>.filled(5, 1));

      shared.value = 42;
      await tester.pump();

      // A single value change must rebuild each observer exactly once.
      expect(builds, List<int>.filled(5, 2));
      for (var i = 0; i < 5; i++) {
        expect(find.text('item$i:42'), findsOneWidget);
      }
    },
  );

  testWidgets('nested Obx keeps independent subscriptions', (tester) async {
    final outer = 0.obs;
    final inner = 0.obs;
    var outerBuilds = 0;
    var innerBuilds = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Obx(() {
            outerBuilds++;
            return Column(
              children: [
                Text('outer:${outer.value}'),
                Obx(() {
                  innerBuilds++;
                  return Text('inner:${inner.value}');
                }),
              ],
            );
          }),
        ),
      ),
    );

    expect(outerBuilds, 1);
    expect(innerBuilds, 1);

    inner.value = 1;
    await tester.pump();
    expect(innerBuilds, 2);
    expect(outerBuilds, 1, reason: 'inner change must not rebuild outer');

    outer.value = 1;
    await tester.pump();
    expect(outerBuilds, 2);
    // The inner Obx is a descendant, so it rebuilds once with the parent.
    expect(innerBuilds, 3);
  });
}
