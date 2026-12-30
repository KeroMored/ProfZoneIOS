import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/group_model.dart';
import '../../data/teacher_groups_cache.dart';

import '../../data/repositories/groups_repository_impl.dart';
import '../../../../core/utils/date_utils_arabic.dart';
import 'groups_state.dart';

class GroupsCubit extends Cubit<GroupsState> {
  final GroupsRepository repository;

  GroupsCubit({required this.repository}) : super(GroupsInitial());

  String? _currentTeacherId;
  String? _currentGrade;
  GroupStatus? _currentStatus;
  DocumentSnapshot? _lastDocument;
  static const int _pageSize = 10; // عدد المجموعات في كل صفحة

  /// المجموعات اللي معروضة دلوقتي على الشاشة (لو فيه).
  ({List<GroupModel> groups, bool hasMore, DocumentSnapshot? lastDocument})
      _currentGroups() {
    final current = state;
    if (current is GroupsLoaded) {
      return (
        groups: current.groups,
        hasMore: current.hasMore,
        lastDocument: current.lastDocument,
      );
    }
    if (current is GroupsLoadingMore) {
      return (
        groups: current.currentGroups,
        hasMore: true,
        lastDocument: null,
      );
    }
    return (groups: const <GroupModel>[], hasMore: false, lastDocument: null);
  }

  Future<void> loadGroups({
    required String teacherId,
    String? grade,
    GroupStatus? status,
  }) async {
    // بنفضل عرض المجموعات القديمة لحد ما النتيجة الجديدة توصل، بدل ما
    // الصفحة تروح لشاشة "إنشاء مجموعة" كأن مفيش مجموعات.
    final previous = _currentGroups();
    emit(GroupsLoading(previousGroups: previous.groups));

    _currentTeacherId = teacherId;
    _currentGrade = grade;
    _currentStatus = status;
    _lastDocument = null; // reset pagination

    final result = await repository.getGroups(
      teacherId: teacherId,
      grade: grade,
      status: status,
      limit: _pageSize,
      lastDocument: null,
    );

    result.fold(
      (failure) {
        // لو فيه مجموعات معروضة، منحولهاش لشاشة خطأ ولا لشاشة فاضية.
        if (previous.groups.isNotEmpty) {
          emit(GroupsLoaded(
            groups: previous.groups,
            hasMore: previous.hasMore,
            lastDocument: previous.lastDocument,
          ));
        } else {
          emit(GroupsError(failure.message));
        }
      },
      (data) {
        final (groups, lastDoc) = data;
        _lastDocument = lastDoc;

        emit(GroupsLoaded(
          groups: groups,
          hasMore: groups.length >= _pageSize,
          lastDocument: lastDoc,
        ));
      },
    );
  }

  Future<void> loadMoreGroups() async {
    final currentState = state;

    // لو مش GroupsLoaded أو مفيش مجموعات أكتر، متعملش حاجة
    if (currentState is! GroupsLoaded || !currentState.hasMore) {
      return;
    }

    // لو بنحمل دلوقتي، متعملش duplicate request
    if (state is GroupsLoadingMore) {
      return;
    }

    // لو مفيش lastDocument، متقدرش تحمل أكتر
    if (_lastDocument == null) {
      return;
    }

    emit(GroupsLoadingMore(currentState.groups));

    final result = await repository.getGroups(
      teacherId: _currentTeacherId!,
      grade: _currentGrade,
      status: _currentStatus,
      limit: _pageSize,
      lastDocument: _lastDocument,
    );

    result.fold(
      (failure) {
        // لو فشل التحميل، نرجع للـ state السابق
        emit(GroupsLoaded(
          groups: currentState.groups,
          hasMore: currentState.hasMore,
          lastDocument: currentState.lastDocument,
        ));
      },
      (data) {
        final (newGroups, lastDoc) = data;
        _lastDocument = lastDoc;
        final allGroups = [...currentState.groups, ...newGroups];

        emit(GroupsLoaded(
          groups: allGroups,
          hasMore: newGroups.length >= _pageSize,
          lastDocument: lastDoc,
        ));
      },
    );
  }

  Future<void> createGroup({
    required String teacherId,
    required String name,
    required String grade,
    String? description,
  }) async {
    emit(GroupCreating());

    final result = await repository.createGroup(
      teacherId: teacherId,
      name: name,
      grade: grade,
      description: description,
    );

    result.fold(
      (failure) => emit(GroupsError(failure.message)),
      (group) {
        emit(GroupCreated(group));
        // تحديث كاش شاشات الإضافة فورًا عشان المجموعة الجديدة تظهر فيها
        TeacherGroupsCache.instance.upsert(group);
        loadGroups(teacherId: teacherId);
      },
    );
  }

  Future<void> createGroupWithDetails({
    required String teacherId,
    required String name,
    required String grade,
    required String dayOfWeek,
    required String time,
    String? description,
  }) async {
    emit(GroupCreating());

    final result = await repository.createGroupWithDetails(
      teacherId: teacherId,
      name: name,
      grade: grade,
      dayOfWeek: dayOfWeek,
      time: time,
      description: description,
    );

    result.fold(
      (failure) => emit(GroupsError(failure.message)),
      (group) {
        emit(GroupCreated(group));
        // تحديث كاش شاشات الإضافة فورًا عشان المجموعة الجديدة تظهر فيها
        TeacherGroupsCache.instance.upsert(group);
        loadGroups(teacherId: teacherId);
      },
    );
  }

  /// بعد تعديل مجموعة: بنقراها ونحدّث الكاش عشان الاسم الجديد يظهر في
  /// شاشات الإضافة على طول.
  Future<void> _refreshCachedGroup(String groupId) async {
    try {
      final result = await repository.getGroupById(groupId);
      result.fold((_) {}, (group) => TeacherGroupsCache.instance.upsert(group));
    } catch (_) {}
  }

  Future<void> updateGroup(
    String groupId,
    Map<String, dynamic> updates,
  ) async {
    emit(GroupUpdating());

    final result = await repository.updateGroup(groupId, updates);

    result.fold(
      (failure) => emit(GroupsError(failure.message)),
      (_) {
        emit(GroupUpdated());
        _refreshCachedGroup(groupId);
        if (_currentTeacherId != null) {
          loadGroups(
            teacherId: _currentTeacherId!,
            grade: _currentGrade,
            status: _currentStatus,
          );
        }
      },
    );
  }

  Future<void> deleteGroup(String groupId) async {
    emit(GroupDeleting());

    final result = await repository.deleteGroup(groupId);

    result.fold(
      (failure) => emit(GroupsError(failure.message)),
      (_) {
        emit(GroupDeleted());
        if (_currentTeacherId != null) {
          TeacherGroupsCache.instance.remove(_currentTeacherId!, groupId);
          loadGroups(
            teacherId: _currentTeacherId!,
            grade: _currentGrade,
            status: _currentStatus,
          );
        }
      },
    );
  }

  Future<void> archiveGroup(String groupId) async {
    emit(GroupArchiving());

    final result = await repository.archiveGroup(groupId);

    result.fold(
      (failure) => emit(GroupsError(failure.message)),
      (_) {
        emit(GroupArchived());
        if (_currentTeacherId != null) {
          loadGroups(
            teacherId: _currentTeacherId!,
            grade: _currentGrade,
            status: _currentStatus,
          );
        }
      },
    );
  }

  Future<void> unarchiveGroup(String groupId) async {
    emit(GroupArchiving());

    final result = await repository.unarchiveGroup(groupId);

    result.fold(
      (failure) => emit(GroupsError(failure.message)),
      (_) {
        emit(GroupArchived());
        if (_currentTeacherId != null) {
          loadGroups(
            teacherId: _currentTeacherId!,
            grade: _currentGrade,
            status: _currentStatus,
          );
        }
      },
    );
  }

  Future<void> loadGroupDetail(String groupId) async {
    emit(GroupDetailLoading());

    final groupResult = await repository.getGroupById(groupId);

    await groupResult.fold(
      (failure) async => emit(GroupsError(failure.message)),
      (group) async {
        final statsResult = await repository.getGroupStatistics(groupId);

        statsResult.fold(
          (failure) => emit(GroupsError(failure.message)),
          (statistics) => emit(GroupDetailLoaded(
            group: group,
            statistics: statistics,
          )),
        );
      },
    );
  }

  Future<void> loadGrades(String teacherId) async {
    final result = await repository.getGrades(teacherId);

    result.fold(
      (failure) => emit(GroupsError(failure.message)),
      (grades) => emit(GradesLoaded(grades)),
    );
  }

  void filterByGrade(String? grade) {
    _currentGrade = grade;
    if (_currentTeacherId != null) {
      loadGroups(
        teacherId: _currentTeacherId!,
        grade: grade,
        status: _currentStatus,
      );
    }
  }

  void filterByStatus(GroupStatus? status) {
    _currentStatus = status;
    if (_currentTeacherId != null) {
      loadGroups(
        teacherId: _currentTeacherId!,
        grade: _currentGrade,
        status: status,
      );
    }
  }

  void refresh() {
    if (_currentTeacherId != null) {
      loadGroups(
        teacherId: _currentTeacherId!,
        grade: _currentGrade,
        status: _currentStatus,
      );
    }
  }

  // ============ OFFLINE-FIRST: TODAY'S GROUPS ============

  Future<void> loadTodayGroups({
    required String teacherId,
  }) async {
    emit(GroupsLoading(previousGroups: _currentGroups().groups));

    _currentTeacherId = teacherId;

    // Get today's Arabic day name
    final todayDayName = ArabicDateUtils.getTodayArabicDayName();

    final result = await repository.getTodayGroups(
      teacherId: teacherId,
      dayOfWeek: todayDayName,
    );

    result.fold(
      (failure) => emit(GroupsError(failure.message)),
      (groups) {
        emit(GroupsLoaded(
          groups: groups,
          hasMore: false,
          lastDocument: null,
        ));
      },
    );
  }

  Future<void> checkCachedData(String teacherId) async {
    final result = await repository.hasCachedData(teacherId);

    result.fold(
      (failure) => null,
      (hasCache) {
        if (!hasCache) {
          emit(const GroupsError(
              'لا توجد بيانات محلية. يرجى الاتصال بالإنترنت لتحميل البيانات'));
        }
      },
    );
  }
}
