import 'package:hive_ce/hive.dart';

import '../../../domain/entities/visit.dart';
import '../../models/visit_model.dart';

/// Visit storage on the phone.
abstract interface class VisitLocalDataSource {
  Future<List<Visit>> readAll();
  Future<Visit?> read(String id);
  Future<void> write(Visit visit);

  /// Emits the full list right away, then again after every write.
  Stream<List<Visit>> watchAll();
}

/// Hive-backed storage: one record per visit, keyed by id.
///
/// Every write goes to disk before the returned future completes, so a visit
/// survives the app being killed right after it is saved.
class HiveVisitLocalDataSource implements VisitLocalDataSource {
  HiveVisitLocalDataSource(this._box);

  static const String boxName = 'visits';

  /// Opens (or creates) the visits box. Call `Hive.init` / `Hive.initFlutter` first.
  static Future<HiveVisitLocalDataSource> open() async => HiveVisitLocalDataSource(await Hive.openBox<Map>(boxName));

  final Box<Map> _box;

  @override
  Future<List<Visit>> readAll() async => _snapshot();

  @override
  Future<Visit?> read(String id) async {
    final map = _box.get(id);
    return map == null ? null : VisitModel.fromMap(map);
  }

  @override
  Future<void> write(Visit visit) async {
    await _box.put(visit.id, VisitModel.toMap(visit));
    await _box.flush();
  }

  @override
  Stream<List<Visit>> watchAll() => Stream.multi((controller) {
    controller.add(_snapshot());
    final subscription = _box.watch().listen(
      (_) => controller.add(_snapshot()),
      onError: controller.addError,
      onDone: controller.close,
    );
    controller.onCancel = subscription.cancel;
  });

  List<Visit> _snapshot() => _box.values.map(VisitModel.fromMap).toList();
}
