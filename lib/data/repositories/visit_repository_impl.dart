import 'package:uuid/uuid.dart';

import '../../domain/entities/visit.dart';
import '../../domain/entities/visit_outcome.dart';
import '../../domain/repositories/visit_repository.dart';
import '../datasources/local/visit_local_data_source.dart';

class VisitRepositoryImpl implements VisitRepository {
  VisitRepositoryImpl({required VisitLocalDataSource local, Uuid uuid = const Uuid(), DateTime Function()? clock})
    : _local = local,
      _uuid = uuid,
      _clock = clock ?? DateTime.now;

  final VisitLocalDataSource _local;
  final Uuid _uuid;
  final DateTime Function() _clock;

  @override
  Stream<List<Visit>> watchVisits() => _local.watchAll();

  @override
  Future<List<Visit>> getVisits() => _local.readAll();

  @override
  Future<Visit?> getVisit(String id) => _local.read(id);

  @override
  Future<Visit> logVisit({
    required String shopName,
    required VisitOutcome outcome,
    required String note,
    String? photoFileName,
  }) async {
    final visit = Visit(
      id: _uuid.v4(),
      shopName: shopName.trim(),
      outcome: outcome,
      note: note.trim(),
      createdAt: _clock(),
      photoFileName: photoFileName,
    );
    await _local.write(visit);
    return visit;
  }

  @override
  Future<void> saveVisit(Visit visit) => _local.write(visit);
}
