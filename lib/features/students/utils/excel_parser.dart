import 'dart:io';
import 'package:excel/excel.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

import '../data/models/student_model.dart';

/// نتيجة قراءة وتحليل Excel
class ExcelParseResult {
  final List<StudentImportData> students;
  final List<String> errors;
  final int totalRows;
  final int validRows;
  final int errorRows;

  ExcelParseResult({
    required this.students,
    required this.errors,
    required this.totalRows,
    required this.validRows,
    required this.errorRows,
  });
}

/// بيانات طالب من Excel
class StudentImportData {
  final String name;
  final String phone;
  final String parentPhone;
  final String? studentCode; // اختياري - لو موجود هنربطه، لو مش موجود هننشئه
  final String grade;
  final int rowNumber;

  StudentImportData({
    required this.name,
    required this.phone,
    required this.parentPhone,
    this.studentCode,
    required this.grade,
    required this.rowNumber,
  });

  bool get hasCode => studentCode != null && studentCode!.isNotEmpty;
}

/// محلل ملفات Excel للطلاب
class ExcelParser {
  /// قراءة وتحليل ملف Excel
  static Future<ExcelParseResult> parseFile(File file) async {
    final students = <StudentImportData>[];
    final errors = <String>[];

    try {
      final bytes = await file.readAsBytes();
      final excel = Excel.decodeBytes(bytes);

      // Get first sheet
      final sheetName = excel.tables.keys.first;
      final sheet = excel.tables[sheetName];

      if (sheet == null) {
        errors.add('الملف فارغ أو تالف');
        return ExcelParseResult(
          students: [],
          errors: errors,
          totalRows: 0,
          validRows: 0,
          errorRows: 1,
        );
      }

      int totalRows = 0;
      int validRows = 0;
      int errorRows = 0;

      // Skip header row (row 0)
      for (int i = 1; i < sheet.maxRows; i++) {
        final row = sheet.rows[i];
        totalRows++;

        // تخطي الصفوف الفارغة
        if (_isEmptyRow(row)) {
          continue;
        }

        // Parse row
        try {
          final studentData = _parseRow(row, i + 1); // i+1 for display (1-indexed)

          if (studentData != null) {
            students.add(studentData);
            validRows++;
          } else {
            errors.add('السطر ${i + 1}: بيانات غير صحيحة');
            errorRows++;
          }
        } catch (e) {
          errors.add('السطر ${i + 1}: $e');
          errorRows++;
        }
      }

      return ExcelParseResult(
        students: students,
        errors: errors,
        totalRows: totalRows,
        validRows: validRows,
        errorRows: errorRows,
      );
    } catch (e) {
      errors.add('خطأ في قراءة الملف: $e');
      return ExcelParseResult(
        students: [],
        errors: errors,
        totalRows: 0,
        validRows: 0,
        errorRows: 1,
      );
    }
  }

  /// تحليل صف واحد
  static StudentImportData? _parseRow(List<Data?> row, int rowNumber) {
    // التأكد من وجود بيانات كافية
    if (row.length < 3) {
      throw Exception('عدد الأعمدة غير كافٍ');
    }

    // العمود 0: الاسم (مطلوب)
    final name = _getCellValue(row, 0)?.trim() ?? '';
    if (name.isEmpty) {
      throw Exception('الاسم مطلوب');
    }

    // العمود 1: رقم التليفون (اختياري)
    final phone = _getCellValue(row, 1)?.trim() ?? '';

    // العمود 2: رقم ولي الأمر (اختياري)
    final parentPhone = _getCellValue(row, 2)?.trim() ?? '';

    // العمود 3: كود الطالب (اختياري - مهم!)
    final studentCode = _getCellValue(row, 3)?.trim();

    // التحقق من صحة الكود إذا كان موجود
    if (studentCode != null && studentCode.isNotEmpty) {
      if (studentCode.length != 6 || !RegExp(r'^\d{6}$').hasMatch(studentCode)) {
        throw Exception('كود الطالب يجب أن يكون 6 أرقام');
      }
    }

    // العمود 4: الصف (اختياري)
    final grade = _getCellValue(row, 4)?.trim() ?? '';

    return StudentImportData(
      name: name,
      phone: phone,
      parentPhone: parentPhone,
      studentCode: studentCode,
      grade: grade,
      rowNumber: rowNumber,
    );
  }

  /// الحصول على قيمة خلية
  static String? _getCellValue(List<Data?> row, int index) {
    if (index >= row.length) return null;

    final cell = row[index];
    if (cell == null) return null;

    final value = cell.value;
    if (value == null) return null;

    if (value is TextCellValue) {
      return value.value.toString();
    } else if (value is IntCellValue) {
      return value.value.toString();
    } else if (value is DoubleCellValue) {
      return value.value.toString();
    } else if (value is DateCellValue) {
      return value.toString();
    }

    return null;
  }

  /// التحقق من أن الصف فارغ
  static bool _isEmptyRow(List<Data?> row) {
    for (final cell in row) {
      final value = cell?.value;
      if (value != null) {
        if (value is TextCellValue && value.value.toString().trim().isNotEmpty) {
          return false;
        } else if (value is IntCellValue || value is DoubleCellValue) {
          return false;
        }
      }
    }
    return true;
  }

  /// استيراد الطلاب إلى Firestore
  /// يتحقق من الكود: لو موجود يربط، لو مش موجود ينشئ جديد
  static Future<ImportResult> importStudents({
    required List<StudentImportData> students,
    required String teacherId,
    String? groupId,
    String? groupName,
  }) async {
    int successCount = 0;
    int linkedCount = 0; // طلاب تم ربطهم (كانوا موجودين)
    int createdCount = 0; // طلاب تم إنشاؤهم (جدد)
    final errors = <String>[];

    for (final studentData in students) {
      try {
        StudentModel? existingStudent;

        // 1. تحقق لو في كود موجود
        if (studentData.hasCode) {
          existingStudent = await _findStudentByCode(studentData.studentCode!);
        }

        String studentId;

        if (existingStudent != null) {
          // 2. الطالب موجود - نربطه فقط
          studentId = existingStudent.id;
          linkedCount++;
        } else {
          // 3. طالب جديد - ننشئه
          studentId = await _createNewStudent(studentData);
          createdCount++;
        }

        // 4. ربط الطالب بالمدرس والمجموعة
        await _linkStudentToTeacher(
          studentId: studentId,
          teacherId: teacherId,
          groupId: groupId,
          groupName: groupName,
          studentData: studentData,
        );

        successCount++;
      } catch (e) {
        errors.add('السطر ${studentData.rowNumber}: $e');
      }
    }

    // 5. تحديث عدد الطلاب في المجموعة
    if (groupId != null && groupId.isNotEmpty && successCount > 0) {
      await FirebaseFirestore.instance.collection('groups').doc(groupId).update({
        'studentCount': FieldValue.increment(successCount),
      });
    }

    return ImportResult(
      totalStudents: students.length,
      successCount: successCount,
      linkedCount: linkedCount,
      createdCount: createdCount,
      failedCount: students.length - successCount,
      errors: errors,
    );
  }

  /// البحث عن طالب بالكود
  static Future<StudentModel?> _findStudentByCode(String code) async {
    // Since document ID is now the studentCode, directly get it
    final doc = await FirebaseFirestore.instance
        .collection('students')
        .doc(code)
        .get();

    if (!doc.exists) return null;

    return StudentModel.fromFirestore(doc);
  }

  /// إنشاء طالب جديد
  static Future<String> _createNewStudent(StudentImportData data) async {
    // Generate unique student code
    final code = await _generateStudentCode();

    // Use studentCode as document ID
    final student = StudentModel(
      id: code, // Use code as ID
      name: data.name,
      phone: data.phone,
      parentPhone: data.parentPhone,
      grade: data.grade,
      gender: StudentGender.male,
      studentCode: code,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    await FirebaseFirestore.instance
        .collection('students')
        .doc(code) // Use code as document ID
        .set(student.toFirestore());

    return code; // Return code as student ID
  }

  /// توليد كود طالب جديد
  static Future<String> _generateStudentCode() async {
    final counterRef =
        FirebaseFirestore.instance.collection('counters').doc('studentCode');

    final newCode = await FirebaseFirestore.instance.runTransaction<String>(
      (transaction) async {
        final counterDoc = await transaction.get(counterRef);

        int currentValue;
        if (!counterDoc.exists) {
          currentValue = 100000;
          transaction.set(counterRef, {
            'value': currentValue,
            'lastUpdated': FieldValue.serverTimestamp(),
          });
        } else {
          currentValue = (counterDoc.data()?['value'] as int? ?? 100000);

          if (currentValue >= 999999) {
            throw Exception('تم استنفاد جميع أكواد الطلاب');
          }

          currentValue++;
          transaction.update(counterRef, {
            'value': currentValue,
            'lastUpdated': FieldValue.serverTimestamp(),
          });
        }

        return currentValue.toString();
      },
    );

    return newCode;
  }

  /// ربط طالب بمدرس ومجموعة
  static Future<void> _linkStudentToTeacher({
    required String studentId,
    required String teacherId,
    String? groupId,
    String? groupName,
    required StudentImportData studentData,
  }) async {
    // Check if already linked to THIS SPECIFIC GROUP
    // A student can be in multiple groups with the same teacher
    final existingLinkQuery = FirebaseFirestore.instance
        .collection('teacher_student_links')
        .where('teacherId', isEqualTo: teacherId)
        .where('studentId', isEqualTo: studentId);
    
    // If groupId is provided, check for that specific group
    final existingLink = await (groupId != null && groupId.isNotEmpty
        ? existingLinkQuery.where('groupId', isEqualTo: groupId).limit(1).get()
        : existingLinkQuery.limit(1).get());

    if (existingLink.docs.isNotEmpty) {
      // Already linked to this group - skip
      return;
    }

    // Get teacher info for denormalization
    final teacherDoc = await FirebaseFirestore.instance
        .collection('teachers')
        .doc(teacherId)
        .get();
    
    final teacherData = teacherDoc.data();
    final teacherName = teacherData?['name'] as String? ?? '';
    final subject = teacherData?['subject'] as String? ?? '';

    final linkId = const Uuid().v4();
    final link = TeacherStudentLink(
      id: linkId,
      teacherId: teacherId,
      studentId: studentId,
      groupId: groupId ?? '',
      linkedAt: DateTime.now(),
      isActive: true,
      studentName: studentData.name,
      studentPhone: studentData.phone,
      studentGrade: studentData.grade,
      teacherName: teacherName,
      subject: subject,
      groupName: groupName ?? '',
    );

    await FirebaseFirestore.instance
        .collection('teacher_student_links')
        .doc(linkId)
        .set(link.toFirestore());
  }
}

/// نتيجة الاستيراد
class ImportResult {
  final int totalStudents;
  final int successCount;
  final int linkedCount; // طلاب موجودين تم ربطهم
  final int createdCount; // طلاب جدد تم إنشاؤهم
  final int failedCount;
  final List<String> errors;

  ImportResult({
    required this.totalStudents,
    required this.successCount,
    required this.linkedCount,
    required this.createdCount,
    required this.failedCount,
    required this.errors,
  });

  bool get hasErrors => failedCount > 0;
  bool get isComplete => failedCount == 0;
}
