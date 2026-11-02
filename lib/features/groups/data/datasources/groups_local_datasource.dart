import 'package:drift/drift.dart';
import '../../../../core/database/app_database.dart';
import '../models/group_model.dart';

abstract class GroupsLocalDataSource {
  // Cache Management
  Future<void> cacheGroup(GroupModel group);
  Future<void> cacheGroups(List<GroupModel> groups);
  Future<void> updateCache(GroupModel group);
  Future<void> deleteCachedGroup(String groupId);
  Future<void> clearCache();
  
  // Queries
  Future<List<GroupModel>> getCachedGroups(String teacherId);
  Future<List<GroupModel>> getTodayGroups(String teacherId, String dayOfWeek);
  Future<GroupModel?> getCachedGroup(String groupId);
  Future<bool> hasCachedGroups(String teacherId);
  Future<DateTime?> getLastCacheUpdate(String teacherId);
}

class GroupsLocalDataSourceImpl implements GroupsLocalDataSource {
  final AppDatabase db;

  GroupsLocalDataSourceImpl({required this.db});

  @override
  Future<void> cacheGroup(GroupModel group) async {
    await db.into(db.groupsCache).insert(
      _groupToCompanion(group),
      mode: InsertMode.insertOrReplace,
    );
  }

  @override
  Future<void> cacheGroups(List<GroupModel> groups) async {
    await db.transaction(() async {
      for (final group in groups) {
        await db.into(db.groupsCache).insert(
          _groupToCompanion(group),
          mode: InsertMode.insertOrReplace,
        );
      }
    });
  }

  @override
  Future<void> updateCache(GroupModel group) async {
    await (db.update(db.groupsCache)
          ..where((tbl) => tbl.groupId.equals(group.id)))
        .write(_groupToCompanion(group));
  }

  @override
  Future<void> deleteCachedGroup(String groupId) async {
    await (db.delete(db.groupsCache)
          ..where((tbl) => tbl.groupId.equals(groupId)))
        .go();
  }

  @override
  Future<void> clearCache() async {
    await db.delete(db.groupsCache).go();
  }

  @override
  Future<List<GroupModel>> getCachedGroups(String teacherId) async {
    final results = await (db.select(db.groupsCache)
          ..where((tbl) => tbl.teacherId.equals(teacherId))
          ..where((tbl) => tbl.isActive.equals(true))
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
        .get();
    
    return results.map((row) => _rowToGroupModel(row)).toList();
  }

  @override
  Future<List<GroupModel>> getTodayGroups(
    String teacherId,
    String dayOfWeek,
  ) async {
    final results = await (db.select(db.groupsCache)
          ..where((tbl) => tbl.teacherId.equals(teacherId))
          ..where((tbl) => tbl.dayOfWeek.equals(dayOfWeek))
          ..where((tbl) => tbl.isActive.equals(true))
          ..orderBy([(t) => OrderingTerm.asc(t.time)]))
        .get();
    
    return results.map((row) => _rowToGroupModel(row)).toList();
  }

  @override
  Future<GroupModel?> getCachedGroup(String groupId) async {
    final result = await (db.select(db.groupsCache)
          ..where((tbl) => tbl.groupId.equals(groupId)))
        .getSingleOrNull();
    
    return result != null ? _rowToGroupModel(result) : null;
  }

  @override
  Future<bool> hasCachedGroups(String teacherId) async {
    final result = await (db.select(db.groupsCache)
          ..where((tbl) => tbl.teacherId.equals(teacherId))
          ..limit(1))
        .getSingleOrNull();
    
    return result != null;
  }

  @override
  Future<DateTime?> getLastCacheUpdate(String teacherId) async {
    final result = await (db.select(db.groupsCache)
          ..where((tbl) => tbl.teacherId.equals(teacherId))
          ..orderBy([(t) => OrderingTerm.desc(t.cachedAt)])
          ..limit(1))
        .getSingleOrNull();
    
    return result?.cachedAt;
  }

  // Helper methods
  GroupsCacheCompanion _groupToCompanion(GroupModel group) {
    return GroupsCacheCompanion(
      groupId: Value(group.id),
      name: Value(group.name),
      teacherId: Value(group.teacherId),
      grade: Value(group.grade),
      subject: Value(group.subject),
      dayOfWeek: Value(group.dayOfWeek),
      time: Value(group.time),
      description: Value(group.description),
      studentCount: Value(group.studentCount),
      pricePerMonth: Value(group.pricePerMonth),
      isActive: Value(group.isActive),
      createdAt: Value(group.createdAt),
      updatedAt: Value(group.updatedAt),
      cachedAt: Value(DateTime.now()),
    );
  }

  GroupModel _rowToGroupModel(GroupsCacheData row) {
    return GroupModel(
      id: row.groupId,
      name: row.name,
      teacherId: row.teacherId,
      grade: row.grade,
      subject: row.subject,
      dayOfWeek: row.dayOfWeek,
      time: row.time,
      description: row.description,
      studentIds: const [], // Not cached - loaded separately if needed
      isActive: row.isActive,
      isArchived: false,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      studentCount: row.studentCount,
      pricePerMonth: row.pricePerMonth,
      totalStudents: row.studentCount,
      totalSessions: 0,
      attendanceRate: 0.0,
      homeworkCount: 0,
      totalRevenue: 0.0,
      homeworkCompletionRate: 0.0,
    );
  }
}
