import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  tearDown(() {
    Get.reset();
  });

  testWidgets('rapid nested navigation disposes every popped controller',
      (tester) async {
    await tester.pumpWidget(
      GetMaterialApp(
        initialRoute: '/',
        getPages: [
          GetPage(
            name: '/',
            page: () => const _HomePage(),
            binding: _HomeBinding(),
          ),
          GetPage(
            name: '/detail',
            page: () => const _DetailPage(),
            binding: _DetailBinding(),
          ),
          GetPage(
            name: '/deeper',
            page: () => const _DeeperPage(),
            binding: _DeeperBinding(),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(Get.isRegistered<_HomeController>(), isTrue);

    // Fire pushes back-to-back without pumping, like a real device where
    // the user navigates faster than frame/middleware work completes.
    Get.toNamed('/detail');
    Get.toNamed('/deeper');
    await tester.pumpAndSettle();

    expect(find.byType(_DeeperPage), findsOneWidget);
    expect(Get.isRegistered<_DetailController>(), isTrue);
    expect(Get.isRegistered<_DeeperController>(), isTrue);

    // Slow, deliberate pops must still release every page controller.
    Get.back();
    await tester.pumpAndSettle();
    expect(Get.isRegistered<_DeeperController>(), isFalse);

    Get.back();
    await tester.pumpAndSettle();
    expect(find.byType(_HomePage), findsOneWidget);
    expect(Get.isRegistered<_DetailController>(), isFalse);
    expect(Get.isRegistered<_HomeController>(), isTrue);
  });

  testWidgets('arguments survive a parameterised middle page on rapid push',
      (tester) async {
    await tester.pumpWidget(
      GetMaterialApp(
        initialRoute: '/',
        getPages: [
          GetPage(name: '/', page: () => const _HomePage()),
          GetPage(
            name: '/middle',
            page: () => const _MiddlePage(),
            middlewares: [_AsyncRedirectMiddleware()],
          ),
          GetPage(name: '/target', page: () => const _TargetPage()),
        ],
      ),
    );
    await tester.pumpAndSettle();

    Get.toNamed('/middle', arguments: 'first-payload');
    Get.toNamed('/middle', arguments: 'second-payload');
    await tester.pumpAndSettle();

    final state =
        tester.state<_TargetPageState>(find.byType(_TargetPage));
    expect(state.capturedArguments, 'second-payload');
  });

  testWidgets('query parameters survive a middleware redirect',
      (tester) async {
    await tester.pumpWidget(
      GetMaterialApp(
        initialRoute: '/',
        getPages: [
          GetPage(name: '/', page: () => const _HomePage()),
          GetPage(
            name: '/gate',
            page: () => const _MiddlePage(),
            middlewares: [_AsyncRedirectMiddleware()],
          ),
          GetPage(name: '/target', page: () => const _TargetPage()),
        ],
      ),
    );
    await tester.pumpAndSettle();

    Get.toNamed('/gate?order=42', arguments: 'payload');
    await tester.pumpAndSettle();

    final state =
        tester.state<_TargetPageState>(find.byType(_TargetPage));
    expect(state.capturedArguments, 'payload');
    expect(Get.parameters['order'], '42');
  });
}

class _AsyncRedirectMiddleware extends GetMiddleware {
  @override
  Future<RouteDecoder?> redirectDelegate(RouteDecoder route) async {
    await Future<void>.delayed(const Duration(milliseconds: 20));
    return RouteDecoder.fromRoute('/target');
  }
}

class _HomeController extends GetxController {}

class _DetailController extends GetxController {}

class _DeeperController extends GetxController {}

class _HomeBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(_HomeController());
  }
}

class _DetailBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(_DetailController());
  }
}

class _DeeperBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(_DeeperController());
  }
}

class _HomePage extends StatelessWidget {
  const _HomePage();

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _DetailPage extends StatelessWidget {
  const _DetailPage();

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _DeeperPage extends StatelessWidget {
  const _DeeperPage();

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _MiddlePage extends StatelessWidget {
  const _MiddlePage();

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _TargetPage extends StatefulWidget {
  const _TargetPage();

  @override
  State<_TargetPage> createState() => _TargetPageState();
}

class _TargetPageState extends State<_TargetPage> {
  Object? capturedArguments;

  @override
  void initState() {
    super.initState();
    capturedArguments = Get.arguments;
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
