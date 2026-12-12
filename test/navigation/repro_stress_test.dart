import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  tearDown(Get.reset);

  testWidgets(
    'rapid deep round-trips only keep controllers of live pages',
    (tester) async {
      await tester.pumpWidget(
        GetMaterialApp(
          initialRoute: '/home',
          getPages: <GetPage>[
            GetPage(
              name: '/home',
              page: () => const _Page('home'),
              binding: _HomeBinding(),
            ),
            for (var depth = 1; depth <= 40; depth++)
              GetPage(
                name: '/p$depth',
                page: () => _Page('p$depth'),
                binding: _DepthBinding(depth),
              ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      // Fire a long burst of pushes faster than any frame can settle.
      for (var depth = 1; depth <= 40; depth++) {
        Get.toNamed('/p$depth');
      }
      for (var depth = 0; depth < 40; depth++) {
        Get.back();
      }
      await tester.pumpAndSettle();

      expect(find.text('home'), findsOneWidget);
      expect(Get.isRegistered<_HomeController>(), isTrue);
      for (var depth = 1; depth <= 40; depth++) {
        expect(
          Get.isRegistered<_DepthController>(tag: 'p$depth'),
          isFalse,
          reason: 'controller p$depth must be released on back',
        );
      }

      // A second burst must behave identically (no dirty/leaked state).
      Get.toNamed('/p1');
      Get.toNamed('/p2');
      await tester.pumpAndSettle();
      expect(Get.isRegistered<_DepthController>(tag: 'p1'), isTrue);
      expect(Get.isRegistered<_DepthController>(tag: 'p2'), isTrue);

      Get.back();
      Get.back();
      await tester.pumpAndSettle();
      expect(Get.isRegistered<_DepthController>(tag: 'p1'), isFalse);
      expect(Get.isRegistered<_DepthController>(tag: 'p2'), isFalse);
    },
  );

  testWidgets('rapid pushes with redirect keep their own arguments',
      (tester) async {
    await tester.pumpWidget(
      GetMaterialApp(
        initialRoute: '/home',
          getPages: <GetPage>[
          GetPage(name: '/home', page: () => const _Page('home')),
          GetPage(
            name: '/gate',
            page: () => const _Page('gate'),
            middlewares: [_GateMiddleware()],
          ),
          GetPage(name: '/done', page: () => const _CapturePage()),
        ],
      ),
    );
    await tester.pumpAndSettle();

    for (var i = 0; i < 10; i++) {
      Get.toNamed('/gate', arguments: 'payload-$i');
    }
    await tester.pumpAndSettle();

    final state = tester.state<_CapturePageState>(find.byType(_CapturePage));
    expect(state.arguments, 'payload-9');
  });
}

class _GateMiddleware extends GetMiddleware {
  @override
  Future<RouteDecoder?> redirectDelegate(RouteDecoder route) async {
    await Future<void>.delayed(const Duration(milliseconds: 5));
    return RouteDecoder.fromRoute('/done');
  }
}

class _HomeController extends GetxController {}

class _DepthController extends GetxController {
  _DepthController(this.depth);
  final int depth;
}

class _HomeBinding extends Bindings {
  @override
  void dependencies() => Get.put<_HomeController>(_HomeController());
}

class _DepthBinding extends Bindings {
  _DepthBinding(this.depth);
  final int depth;

  @override
  void dependencies() =>
      Get.put<_DepthController>(_DepthController(depth), tag: 'p$depth');
}

class _Page extends StatelessWidget {
  const _Page(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Scaffold(body: Text(label));
}

class _CapturePage extends StatefulWidget {
  const _CapturePage();

  @override
  State<_CapturePage> createState() => _CapturePageState();
}

class _CapturePageState extends State<_CapturePage> {
  Object? arguments;

  @override
  void initState() {
    super.initState();
    arguments = Get.arguments;
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
