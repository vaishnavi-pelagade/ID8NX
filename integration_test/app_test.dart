// End-to-end checks of the brief, run against the real app on a device or
// simulator: real Hive storage, real screens, the stub endpoint.
//
//   flutter test integration_test -d <device>

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:id8nx/app/bindings/initial_binding.dart';
import 'package:id8nx/core/network/network_simulator.dart';
import 'package:id8nx/data/datasources/local/visit_local_data_source.dart';
import 'package:id8nx/domain/entities/sync_status.dart';
import 'package:id8nx/domain/entities/visit.dart';
import 'package:id8nx/domain/repositories/visit_repository.dart';
import 'package:id8nx/domain/sync/visit_sync_engine.dart';
import 'package:id8nx/main.dart';
import 'package:id8nx/presentation/shared/widgets/sync_status_badge.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    // Every test starts from a clean phone.
    await Hive.initFlutter();
    await Hive.deleteBoxFromDisk(HiveVisitLocalDataSource.boxName);
    ImagePickerPlatform.instance = _FakeImagePicker();
  });

  _appTest('form validates and cancel discards', (tester) async {
    await _launch(tester);
    expect(find.text('No visits yet today'), findsOneWidget);

    await tester.tap(find.text('Log visit'));
    await _settle(tester);
    await tester.tap(find.text('Save visit'));
    await _settle(tester);

    expect(find.text('Enter the shop name'), findsOneWidget);
    expect(find.text('Pick what happened at the shop'), findsOneWidget);

    await tester.tap(find.byTooltip('Cancel'));
    await _settle(tester);
    expect(find.text('Log a visit'), findsNothing);
    expect(await _visits(), isEmpty);
  });

  _appTest('online: a logged visit appears and syncs', (tester) async {
    await _launch(tester);

    await _logVisit(tester, shop: 'Sharma Store', outcome: 'Order placed', note: 'Restock biscuits');

    expect(find.text('Sharma Store'), findsOneWidget);
    expect(find.text('Restock biscuits'), findsOneWidget);
    await _pumpUntil(tester, find.text('All visits synced'));
    expect(_badges('Synced'), findsOneWidget);
  });

  _appTest('logging two visits back to back saves each exactly once', (tester) async {
    await _launch(tester);

    // The "saved" snackbar from the first visit is still showing when the
    // second form is saved.
    await _logVisit(tester, shop: 'First Shop', outcome: 'No order');
    await _logVisit(tester, shop: 'Second Shop', outcome: 'Follow-up');

    expect(find.text('Log a visit'), findsNothing, reason: 'the form should close after saving');
    expect((await _visits()).map((v) => v.shopName), unorderedEquals(['First Shop', 'Second Shop']));
  });

  _appTest('offline: visits queue, survive a restart, then sync when back online', (tester) async {
    await _launch(tester);
    await _setNetwork(tester, NetworkMode.offline);
    expect(find.text('Offline'), findsOneWidget);

    await _logVisit(tester, shop: 'Gupta Kirana', outcome: 'Order placed');
    await _logVisit(tester, shop: 'Patel Traders', outcome: 'Shop closed');

    expect(_badges('Waiting'), findsNWidgets(2));
    expect(find.text('2 visits saved on this phone'), findsOneWidget);

    // Restart while still offline.
    await _restart(tester, offline: true);
    expect(find.text('Gupta Kirana'), findsOneWidget);
    expect(find.text('Patel Traders'), findsOneWidget);
    expect(_badges('Waiting'), findsNWidgets(2));

    await _setNetwork(tester, NetworkMode.online);
    await _pumpUntil(tester, find.text('All visits synced'));
    expect(_badges('Synced'), findsNWidgets(2));
    expect((await _visits()).every((v) => v.syncStatus == SyncStatus.synced), isTrue);
  });

  _appTest('flaky: failed uploads are shown, retried and eventually synced', (tester) async {
    await _launch(tester);
    await _setNetwork(tester, NetworkMode.flaky);

    for (var i = 1; i <= 6; i++) {
      await _logVisit(tester, shop: 'Flaky Shop $i', outcome: 'Follow-up');
    }

    // With half the uploads failing, six visits all succeeding first time is
    // a 1-in-64 event, so a failure should show up.
    await _pumpUntil(tester, _badges('Not synced'), timeout: const Duration(seconds: 30));
    expect(find.textContaining('Retrying'), findsWidgets);

    // Back to a good network: tapping "Retry now" uploads right away.
    await _setNetwork(tester, NetworkMode.online);
    final retry = find.text('Retry now');
    if (retry.evaluate().isNotEmpty) {
      await tester.tap(retry.first);
    }
    await _pumpUntil(tester, find.text('All visits synced'), timeout: const Duration(seconds: 30));
    expect((await _visits()).every((v) => v.syncStatus == SyncStatus.synced), isTrue);
  });

  _appTest('failed visits retry as soon as the network comes back', (tester) async {
    await _launch(tester);
    await _setNetwork(tester, NetworkMode.flaky);
    for (var i = 1; i <= 6; i++) {
      await _logVisit(tester, shop: 'Shop $i', outcome: 'No order');
    }
    await _pumpUntil(tester, _badges('Not synced'), timeout: const Duration(seconds: 30));

    // Drop the signal, then bring it back. Visits that failed should not sit
    // out their backoff once the phone is online again.
    await _setNetwork(tester, NetworkMode.offline);
    await _setNetwork(tester, NetworkMode.online);
    await _pumpUntil(tester, find.text('All visits synced'), timeout: const Duration(seconds: 15));
  });

  _appTest('a shop photo is attached, shown and kept after a restart', (tester) async {
    await _launch(tester);

    await tester.tap(find.text('Log visit'));
    await _settle(tester);
    await tester.tap(find.text('Gallery'));
    await _settle(tester);
    expect(find.text('Photo attached'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'e.g. Sharma General Store'), 'Photo Shop');
    await tester.tap(find.text('Order placed'));
    await _settle(tester);
    await tester.tap(find.text('Save visit'));
    await _pumpUntil(tester, find.text('Photo Shop'));

    final visit = (await _visits()).single;
    expect(visit.photoFileName, isNotNull);
    expect(find.byType(Image), findsWidgets);

    await _restart(tester);
    expect(find.text('Photo Shop'), findsOneWidget);
    final cardImage = find.descendant(of: find.byKey(ValueKey(visit.id)), matching: find.byType(Image));
    expect(cardImage, findsOneWidget, reason: 'the photo file should still be on disk after a restart');
  });
}

// ---------------------------------------------------------------------------
// Helpers

/// A test that always leaves the app idle and unmounted, so nothing from it
/// (an upload, a snackbar, a retry timer) runs on into the next test.
void _appTest(String description, Future<void> Function(WidgetTester tester) body) {
  testWidgets(description, (tester) async {
    try {
      await body(tester);
    } finally {
      await _quiesce(tester);
      await _shutDown();
    }
  });
}

Finder _badges(String label) => find.descendant(of: find.byType(SyncStatusBadge), matching: find.text(label));

/// Lets in-flight work finish, then unmounts the app.
Future<void> _quiesce(WidgetTester tester) async {
  if (Get.isRegistered<NetworkSimulator>()) Get.find<NetworkSimulator>().mode = NetworkMode.offline;
  final end = DateTime.now().add(const Duration(seconds: 10));
  while (Get.isRegistered<VisitSyncEngine>() && Get.find<VisitSyncEngine>().isRunning && DateTime.now().isBefore(end)) {
    await _settle(tester, const Duration(milliseconds: 100));
  }
  // Let any snackbar animate out, so the page isn't torn down mid-animation.
  final context = Get.context;
  if (context != null && context.mounted) ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
  await _settle(tester, const Duration(milliseconds: 800));
  await tester.pumpWidget(const SizedBox());
  await _settle(tester, const Duration(milliseconds: 100));
}

Future<void> _launch(WidgetTester tester) async {
  await InitialBinding.init();
  await tester.pumpWidget(const Id8nxApp());
  await _settle(tester);
}

/// Simulates killing and reopening the app: everything in memory is dropped
/// and rebuilt from what is on disk.
Future<void> _restart(WidgetTester tester, {bool offline = false}) async {
  await _quiesce(tester);
  await _shutDown();
  await InitialBinding.init();
  if (offline) Get.find<NetworkSimulator>().mode = NetworkMode.offline;
  await tester.pumpWidget(const Id8nxApp());
  await _settle(tester);
}

Future<void> _shutDown() async {
  await Get.deleteAll(force: true);
  Get.reset();
  await Hive.close();
}

Future<List<Visit>> _visits() => Get.find<VisitRepository>().getVisits();

Future<void> _logVisit(WidgetTester tester, {required String shop, required String outcome, String note = ''}) async {
  await tester.tap(find.text('Log visit'));
  await _settle(tester);
  await tester.enterText(find.widgetWithText(TextFormField, 'e.g. Sharma General Store'), shop);
  await tester.tap(find.text(outcome));
  if (note.isNotEmpty) {
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Stock levels, who you met, what to follow up on…'),
      note,
    );
  }
  await _settle(tester);
  await tester.tap(find.text('Save visit'));
  await _settle(tester, const Duration(milliseconds: 600));
}

Future<void> _setNetwork(WidgetTester tester, NetworkMode mode) async {
  // Through the UI: the pill opens the simulator sheet.
  final pill = find.text(Get.find<NetworkSimulator>().mode == NetworkMode.offline ? 'Offline' : 'Online');
  await tester.tap(pill.first);
  await _settle(tester);
  await tester.tap(find.text(mode.label).last);
  await _settle(tester);
  await tester.tapAt(const Offset(20, 60)); // dismiss the sheet
  await _settle(tester);
}

/// Pumps frames for [duration] in real time. The app has repeating timers
/// and spinners, so pumpAndSettle would never return.
Future<void> _settle(WidgetTester tester, [Duration duration = const Duration(milliseconds: 400)]) async {
  final end = DateTime.now().add(duration);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 50));
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
}

Future<void> _pumpUntil(WidgetTester tester, Finder finder, {Duration timeout = const Duration(seconds: 10)}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await _settle(tester, const Duration(milliseconds: 200));
    if (finder.evaluate().isNotEmpty) return;
  }
  fail('Timed out after $timeout waiting for $finder');
}

/// Returns a real image file, as the gallery would.
class _FakeImagePicker extends ImagePickerPlatform {
  // 1×1 PNG.
  static final _png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  );

  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async {
    final file = File('${Directory.systemTemp.path}/shop_${DateTime.now().microsecondsSinceEpoch}.png');
    await file.writeAsBytes(_png);
    return XFile(file.path);
  }
}
