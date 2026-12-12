
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  tearDown(Get.reset);

  test('async initialized controller is shared and ready when found',
      () async {
    var builds = 0;
    Future<_AsyncController> create() async {
      builds++;
      await Future<void>.delayed(const Duration(milliseconds: 30));
      final controller = _AsyncController();
      await controller.initialize();
      return controller;
    }

    // The page enters fast: two consumers ask for the controller while the
    // first asynchronous initialization is still in flight.
    final f1 = Get.putAsync<_AsyncController>(create);
    final f2 = Get.putAsync<_AsyncController>(create);

    final c1 = await f1;
    final c2 = await f2;
    expect(identical(c1, c2), isTrue, reason: 'no duplicate construction');
    expect(builds, 1);

    final found = Get.find<_AsyncController>();
    expect(identical(found, c1), isTrue);
    expect(found.ready, isTrue);
  });

  test('find waits for an in-flight asynchronous initialization', () async {
    var builds = 0;
    Future<_AsyncController> create() async {
      builds++;
      await Future<void>.delayed(const Duration(milliseconds: 30));
      final controller = _AsyncController();
      await controller.initialize();
      return controller;
    }

    Get.putAsync<_AsyncController>(create);

    final found = await Get.findAsync<_AsyncController>();
    expect(builds, 1);
    expect(found.ready, isTrue);
  });

  test('findAsync resolves immediately for a registered sync instance',
      () async {
    final controller = Get.put<_SyncController>(_SyncController());

    final found = await Get.findAsync<_SyncController>();

    expect(identical(found, controller), isTrue);
  });

  test('concurrent findAsync calls share one in-flight build', () async {
    var builds = 0;
    Future<_AsyncController> create() async {
      builds++;
      await Future<void>.delayed(const Duration(milliseconds: 20));
      final controller = _AsyncController();
      await controller.initialize();
      return controller;
    }

    Get.putAsync<_AsyncController>(create);
    final results = await Future.wait([
      Get.findAsync<_AsyncController>(),
      Get.findAsync<_AsyncController>(),
      Get.findAsync<_AsyncController>(),
    ]);

    expect(builds, 1);
    expect(results.every((element) => identical(element, results.first)),
        isTrue);
  });

  test('a failed async build can be retried and then succeeds', () async {
    var attempts = 0;
    Future<_AsyncController> flaky() async {
      attempts++;
      if (attempts == 1) {
        throw StateError('boot failure');
      }
      final controller = _AsyncController();
      await controller.initialize();
      return controller;
    }

    await expectLater(Get.putAsync<_AsyncController>(flaky), throwsStateError);
    expect(Get.isRegistered<_AsyncController>(), isFalse);

    final controller = await Get.putAsync<_AsyncController>(flaky);
    expect(attempts, 2);
    expect(controller.ready, isTrue);
    expect(Get.find<_AsyncController>(), controller);
  });
}

class _SyncController extends GetxController {}

class _AsyncController extends GetxController {
  bool ready = false;

  Future<void> initialize() async {
    await Future<void>.delayed(const Duration(milliseconds: 10));
    ready = true;
  }
}
