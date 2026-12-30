import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/di/injection.dart';
import 'datasources/groups_local_datasource.dart';
import 'models/group_model.dart';

/// كاش مجموعات المدرس.
///
/// الهدف: شاشات إضافة الطالب تفتح والمجموعات ظاهرة على طول، من غير ما
/// تستنى الشبكة. الترتيب:
///   1) الذاكرة (أسرع، نفس الجلسة).
///   2) كاش الداتابيز المحلي (بيفضل بعد قفل التطبيق).
///   3) Firestore في الخلفية، وبعد ما يرجع بيحدّث الذاكرة والكاش المحلي
///      وبينبّه الشاشات المفتوحة عن طريق [revision].
///
/// أي مجموعة بتتعمل أو بتتعدّل من التطبيق لازم تتمرر على [upsert] عشان
/// تظهر فورًا في شاشات الإضافة من غير reload.
class TeacherGroupsCache {
  TeacherGroupsCache._();

  static final TeacherGroupsCache instance = TeacherGroupsCache._();

  final Map<String, List<GroupModel>> _memory = {};
  final Map<String, Future<List<GroupModel>>> _running = {};

  /// بيتزوّد مع كل تحديث، والشاشات بتسمع عليه عشان ترسم من جديد.
  final ValueNotifier<int> revision = ValueNotifier<int>(0);

  List<GroupModel>? cached(String teacherId) => _memory[teacherId];

  /// بترجّع المتاح فورًا (لو موجود) وبتحدّث في الخلفية.
  Future<List<GroupModel>> load(String teacherId, {bool force = false}) async {
    if (teacherId.isEmpty) return const [];

    final memory = _memory[teacherId];
    if (memory != null && !force) {
      _refresh(teacherId);
      return memory;
    }

    if (memory == null) {
      final local = await _readLocal(teacherId);
      if (local.isNotEmpty && _memory[teacherId] == null) {
        _memory[teacherId] = local;
        revision.value++;
      }
    }

    _refresh(teacherId);
    return _memory[teacherId] ?? const [];
  }

  /// تحديث فوري بعد إنشاء/تعديل مجموعة من التطبيق.
  Future<void> upsert(GroupModel group) async {
    final list = [...(_memory[group.teacherId] ?? const <GroupModel>[])];
    final index = list.indexWhere((g) => g.id == group.id);
    if (index == -1) {
      list.add(group);
    } else {
      list[index] = group;
    }
    list.sort((a, b) => a.name.compareTo(b.name));
    _memory[group.teacherId] = list;
    revision.value++;

    try {
      final local = getIt<GroupsLocalDataSource>();
      await local.cacheGroup(group);
    } catch (_) {
      // الكاش المحلي مش شرط — الذاكرة كفاية للجلسة الحالية
    }
  }

  /// بعد حذف/أرشفة مجموعة.
  Future<void> remove(String teacherId, String groupId) async {
    final list = [...(_memory[teacherId] ?? const <GroupModel>[])]
      ..removeWhere((g) => g.id == groupId);
    _memory[teacherId] = list;
    revision.value++;

    try {
      final local = getIt<GroupsLocalDataSource>();
      await local.deleteCachedGroup(groupId);
    } catch (_) {}
  }

  Future<void> _refresh(String teacherId) {
    final running = _running[teacherId];
    if (running != null) return running;
    final future =
        _fetchRemote(teacherId).whenComplete(() => _running.remove(teacherId));
    _running[teacherId] = future;
    return future;
  }

  Future<List<GroupModel>> _fetchRemote(String teacherId) async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('groups')
          .where('teacherId', isEqualTo: teacherId)
          .limit(300)
          .get();

      final groups = snapshot.docs
          .map((doc) => GroupModel.fromFirestore(doc))
          .where((group) => group.isActive && !group.isArchived)
          .toList()
        ..sort((a, b) => a.name.compareTo(b.name));

      _memory[teacherId] = groups;
      revision.value++;

      try {
        final local = getIt<GroupsLocalDataSource>();
        await local.cacheGroups(groups);
      } catch (_) {}

      return groups;
    } catch (_) {
      return _memory[teacherId] ?? const [];
    }
  }

  Future<List<GroupModel>> _readLocal(String teacherId) async {
    try {
      final local = getIt<GroupsLocalDataSource>();
      return await local.getCachedGroups(teacherId);
    } catch (_) {
      return const [];
    }
  }
}
