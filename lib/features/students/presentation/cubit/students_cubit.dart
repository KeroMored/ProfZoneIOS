import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/logger.dart';
import '../../data/models/student_model.dart';
import '../../data/repositories/students_repository_impl.dart';
import 'students_state.dart';

class StudentsCubit extends Cubit<StudentsState> {
  final StudentsRepository repository;

  StudentsCubit({required this.repository}) : super(StudentsInitial());

  DocumentSnapshot? _lastDocument;
  String? _currentSearchQuery;
  StudentStatus? _currentStatusFilter;
  String? _currentGradeFilter;

  /// كل الطلاب اللي اتحمّلوا (قبل فلترة البحث). البحث بيشتغل على اللي
  /// اتحمّل كله، مش على آخر صفحة بس زي قبل كده.
  final List<StudentModel> _loadedStudents = [];

  List<StudentModel> _visibleStudents(String? searchQuery) {
    final query = (searchQuery ?? '').trim().toLowerCase();
    if (query.isEmpty) return List<StudentModel>.unmodifiable(_loadedStudents);
    return _loadedStudents
        .where((student) =>
            student.name.toLowerCase().contains(query) ||
            student.phone.contains(query) ||
            student.studentCode.toLowerCase().contains(query))
        .toList();
  }

  Future<void> loadStudents({
    required String teacherId,
    String? searchQuery,
    StudentStatus? statusFilter,
    String? gradeFilter,
  }) async {
    emit(StudentsLoading());

    _currentSearchQuery = searchQuery;
    _currentStatusFilter = statusFilter;
    _currentGradeFilter = gradeFilter;
    _lastDocument = null;

    try {
      final result = await repository.getStudents(
        teacherId: teacherId,
        searchQuery: searchQuery,
        statusFilter: statusFilter,
        gradeFilter: gradeFilter,
      );

      if (result.failure != null) {
        emit(StudentsError(result.failure!.message));
        return;
      }

      _lastDocument = result.data!.lastDocument;
      _loadedStudents
        ..clear()
        ..addAll(result.data!.students);

      emit(StudentsLoaded(
        students: _visibleStudents(_currentSearchQuery),
        hasMore: result.data!.hasMore,
        total: result.data!.total,
        lastDocument: _lastDocument,
      ));
    } catch (e) {
      AppLogger.error('Failed to load students', e);
      emit(StudentsError('Failed to load students'));
    }
  }

  Future<void> loadMoreStudents(String teacherId) async {
    final currentState = state;
    if (currentState is! StudentsLoaded) return;
    if (!currentState.hasMore) return;

    emit(StudentsLoadingMore(currentState.students));

    try {
      final result = await repository.getStudents(
        teacherId: teacherId,
        startAfter: _lastDocument,
        searchQuery: _currentSearchQuery,
        statusFilter: _currentStatusFilter,
        gradeFilter: _currentGradeFilter,
      );

      if (result.failure != null) {
        emit(currentState);
        return;
      }

      _lastDocument = result.data!.lastDocument;

      final seen = _loadedStudents.map((student) => student.id).toSet();
      _loadedStudents.addAll(
        result.data!.students.where((student) => !seen.contains(student.id)),
      );

      emit(StudentsLoaded(
        students: _visibleStudents(_currentSearchQuery),
        hasMore: result.data!.hasMore,
        total: result.data!.total,
        lastDocument: _lastDocument,
      ));
    } catch (e) {
      AppLogger.error('Failed to load more students', e);
      emit(currentState);
    }
  }

  Future<void> refresh(String teacherId) async {
    await loadStudents(
      teacherId: teacherId,
      searchQuery: _currentSearchQuery,
      statusFilter: _currentStatusFilter,
      gradeFilter: _currentGradeFilter,
    );
  }

  Future<void> createStudent({
    required StudentModel student,
    required String teacherId,
    required String groupId,
  }) async {
    emit(StudentCreating());

    try {
      // ✅ OPTIMIZED: Create student directly (most common case)
      // Firestore .set() will overwrite if exists, so no duplicate error
      final createResult = await repository.createStudent(student);

      if (createResult.failure != null) {
        emit(StudentOperationError(createResult.failure!.message));
        return;
      }

      final studentToLink = createResult.student!;

      // ✅ Check if already linked to this teacher
      final linkCheck = await repository.isStudentLinkedToTeacher(
        teacherId: teacherId,
        studentId: studentToLink.id,
      );

      if (linkCheck.isLinked) {
        emit(StudentOperationError('الطالب مرتبط بحسابك بالفعل'));
        return;
      }

      // ✅ Link student to teacher
      final linkResult = await repository.linkStudentToTeacher(
        teacherId: teacherId,
        studentId: studentToLink.id,
        groupId: groupId,
      );

      if (linkResult.failure != null) {
        emit(StudentOperationError(linkResult.failure!.message));
        return;
      }

      emit(StudentCreated(studentToLink));
    } catch (e) {
      AppLogger.error('Failed to create student', e);
      emit(StudentOperationError('فشل في إضافة الطالب'));
    }
  }

  Future<void> updateStudent(StudentModel student) async {
    emit(StudentUpdating());

    try {
      final result = await repository.updateStudent(student);

      if (result.failure != null) {
        emit(StudentOperationError(result.failure!.message));
        return;
      }

      emit(StudentUpdated());
    } catch (e) {
      AppLogger.error('Failed to update student', e);
      emit(StudentOperationError('Failed to update student'));
    }
  }

  Future<void> archiveStudent(String studentId) async {
    emit(StudentDeleting());

    try {
      final result = await repository.archiveStudent(studentId);

      if (result.failure != null) {
        emit(StudentOperationError(result.failure!.message));
        return;
      }

      emit(StudentDeleted());
    } catch (e) {
      AppLogger.error('Failed to archive student', e);
      emit(StudentOperationError('Failed to archive student'));
    }
  }

  Future<void> deleteStudent(String studentId) async {
    emit(StudentDeleting());

    try {
      final result = await repository.deleteStudent(studentId);

      if (result.failure != null) {
        emit(StudentOperationError(result.failure!.message));
        return;
      }

      emit(StudentDeleted());
    } catch (e) {
      AppLogger.error('Failed to delete student', e);
      emit(StudentOperationError('Failed to delete student'));
    }
  }

  Future<void> unlinkStudent({
    required String teacherId,
    required String studentId,
  }) async {
    emit(StudentDeleting());

    try {
      final result = await repository.unlinkStudentFromTeacher(
        teacherId: teacherId,
        studentId: studentId,
      );

      if (result.failure != null) {
        emit(StudentOperationError(result.failure!.message));
        return;
      }

      emit(StudentDeleted());
    } catch (e) {
      AppLogger.error('Failed to unlink student', e);
      emit(StudentOperationError('Failed to unlink student'));
    }
  }

  Future<String?> generateStudentCode() async {
    try {
      final result = await repository.generateStudentCode();
      return result.code;
    } catch (e) {
      AppLogger.error('Failed to generate student code', e);
      return null;
    }
  }
}
