import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/exam_model.dart';

abstract class ExamsLocalDataSource {
  Future<void> cacheDraftExam(ExamModel exam);
  Future<ExamModel?> getDraftExam(String examId);
  Future<List<ExamModel>> getAllDraftExams(String teacherId);
  Future<void> deleteDraftExam(String examId);
  Future<void> clearAllDrafts(String teacherId);
}

class ExamsLocalDataSourceImpl implements ExamsLocalDataSource {
  final SharedPreferences sharedPreferences;

  static const String _draftExamsPrefix = 'DRAFT_EXAM_';
  static const String _teacherDraftsKey = 'TEACHER_DRAFT_EXAMS_';

  ExamsLocalDataSourceImpl({required this.sharedPreferences});

  @override
  Future<void> cacheDraftExam(ExamModel exam) async {
    // Save individual exam
    final examJson = json.encode(exam.toJson());
    await sharedPreferences.setString('$_draftExamsPrefix${exam.id}', examJson);

    // Update teacher's draft list
    final teacherKey = '$_teacherDraftsKey${exam.teacherId}';
    final draftIds = sharedPreferences.getStringList(teacherKey) ?? [];
    
    if (!draftIds.contains(exam.id)) {
      draftIds.add(exam.id);
      await sharedPreferences.setStringList(teacherKey, draftIds);
    }
  }

  @override
  Future<ExamModel?> getDraftExam(String examId) async {
    final examJsonString = sharedPreferences.getString('$_draftExamsPrefix$examId');
    
    if (examJsonString == null) return null;

    try {
      final examJson = json.decode(examJsonString) as Map<String, dynamic>;
      return ExamModel.fromJson(examJson);
    } catch (e) {
      return null;
    }
  }

  @override
  Future<List<ExamModel>> getAllDraftExams(String teacherId) async {
    final teacherKey = '$_teacherDraftsKey$teacherId';
    final draftIds = sharedPreferences.getStringList(teacherKey) ?? [];

    final drafts = <ExamModel>[];
    
    for (final examId in draftIds) {
      final exam = await getDraftExam(examId);
      if (exam != null) {
        drafts.add(exam);
      }
    }

    return drafts;
  }

  @override
  Future<void> deleteDraftExam(String examId) async {
    await sharedPreferences.remove('$_draftExamsPrefix$examId');
    
    // Remove from all teacher lists (we don't know which teacher)
    final keys = sharedPreferences.getKeys();
    for (final key in keys) {
      if (key.startsWith(_teacherDraftsKey)) {
        final draftIds = sharedPreferences.getStringList(key) ?? [];
        if (draftIds.contains(examId)) {
          draftIds.remove(examId);
          await sharedPreferences.setStringList(key, draftIds);
        }
      }
    }
  }

  @override
  Future<void> clearAllDrafts(String teacherId) async {
    final teacherKey = '$_teacherDraftsKey$teacherId';
    final draftIds = sharedPreferences.getStringList(teacherKey) ?? [];

    // Delete all individual exams
    for (final examId in draftIds) {
      await sharedPreferences.remove('$_draftExamsPrefix$examId');
    }

    // Clear teacher's list
    await sharedPreferences.remove(teacherKey);
  }
}
