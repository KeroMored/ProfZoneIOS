import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../config/theme/app_colors.dart';
import '../../data/models/student_model.dart';
import 'student_attendance_history_screen.dart';
import '../widgets/student_detail_body.dart';
import 'add_single_student_screen.dart';
import '../../../../core/services/student_export_service.dart';

class StudentDetailScreen extends StatefulWidget {
  final String studentId;
  final String teacherId;

  const StudentDetailScreen({
    super.key,
    required this.studentId,
    required this.teacherId,
  });

  @override
  State<StudentDetailScreen> createState() => _StudentDetailScreenState();
}

class _StudentDetailScreenState extends State<StudentDetailScreen> {
  final GlobalKey _qrKey = GlobalKey();
  bool _isSharing = false;
  StudentModel? _cachedStudent; // نحفظ بيانات الطالب هنا

  /// اشتراك واحد على مستند الطالب. قبل كده كانت الشاشة بتعمل اتنين
  /// StreamBuilder على نفس المستند (زرار التعديل + الجسم) وكل واحد بيعمل
  /// اشتراك لوحده مع كل rebuild.
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _studentSub;
  Stream<List<StudentGroupEntry>>? _groupsStream;
  List<StudentGroupEntry>? _groups;
  StreamSubscription<List<StudentGroupEntry>>? _groupsSub;

  /// جدول كل مجموعة (اليوم والساعة) بيتقرأ مرة واحدة وبيتخزن هنا.
  final Map<String, Future<({String day, String time})>> _scheduleCache = {};
  StudentModel? _student;
  String? _studentError;
  bool _studentLoaded = false;

  @override
  void initState() {
    super.initState();
    // ستريم المجموعات بيتعمل مرة واحدة هنا بدل ما يتعمل جوه build
    _groupsStream = FirebaseFirestore.instance
        .collection('teacher_student_links')
        .where('studentId', isEqualTo: widget.studentId)
        .where('teacherId', isEqualTo: widget.teacherId)
        .limit(20) // ✅ Most students are in 1-5 groups, 20 is safe limit
        .snapshots()
        .asyncMap(_resolveGroups);

    _groupsSub = _groupsStream!.listen((groups) {
      if (!mounted) return;
      setState(() => _groups = groups);
    });

    _studentSub = FirebaseFirestore.instance
        .collection('students')
        .doc(widget.studentId)
        .snapshots()
        .listen(
      (doc) {
        if (!mounted) return;
        setState(() {
          _studentLoaded = true;
          _studentError = null;
          _student = doc.exists ? StudentModel.fromFirestore(doc) : null;
          _cachedStudent = _student;
        });
      },
      onError: (Object error) {
        if (!mounted) return;
        setState(() {
          _studentLoaded = true;
          _studentError = error.toString();
        });
      },
    );
  }

  @override
  void dispose() {
    _studentSub?.cancel();
    _groupsSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 0,
        toolbarHeight: context.h(7.5),
        title: const Text(
          'بيانات الطالب',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: AppColors.textPrimary,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (_student != null)
            IconButton(
              icon: const Icon(
                Icons.edit_rounded,
                size: 20,
                color: AppColors.primary,
              ),
              tooltip: 'تعديل البيانات',
              onPressed: () => _showEditDialog(_student!),
            ),
        ],
      ),
      body: _buildBody(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isSharing ? null : _shareQRCode,
        backgroundColor: AppColors.primary,
        elevation: 2,
        icon: _isSharing
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : const Icon(Icons.share_rounded, size: 18, color: Colors.white),
        label: Text(
          _isSharing ? 'جاري المشاركة...' : 'مشاركة الكود',
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_studentError != null) {
      return _buildErrorState(_studentError!);
    }
    if (!_studentLoaded) {
      return Center(child: CircularProgressIndicator(color: AppColors.primary));
    }
    final student = _student;
    if (student == null) {
      return _buildNotFoundState();
    }
    return _buildContent(student);
  }

  Widget _buildContent(StudentModel student) {
    return StudentDetailBody(
      student: student,
      groups: _groups ?? const <StudentGroupEntry>[],
      qrKey: _qrKey,
      onCall: _makePhoneCall,
      onWhatsApp: _openWhatsApp,
      onOpenAttendance: () => _navigateToAttendanceHistory(student),
    );
  }

  Future<List<StudentGroupEntry>> _resolveGroups(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) async {
    final entries = <StudentGroupEntry>[];
    for (final doc in snapshot.docs) {
      final data = doc.data();
      final name = (data['groupName'] as String? ?? '').trim();
      final id = (data['groupId'] as String? ?? '').trim();
      // الرابط اللي من غير مجموعة مش بيتمثل كـ«مجموعة من غير اسم».
      if (name.isEmpty || id.isEmpty) continue;
      final schedule = await _scheduleFor(id);
      entries.add(StudentGroupEntry(
        name: name,
        dayOfWeek: schedule.day,
        time: schedule.time,
      ));
    }
    return entries;
  }

  /// يوم وساعة المجموعة من مستند المجموعة نفسه، وبتتقرأ مرة واحدة لكل مجموعة.
  Future<({String day, String time})> _scheduleFor(String groupId) {
    return _scheduleCache.putIfAbsent(groupId, () async {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('groups')
            .doc(groupId)
            .get();
        final data = doc.data();
        if (data == null) return (day: '', time: '');
        return (
          day: (data['dayOfWeek'] as String? ?? '').trim(),
          time: (data['time'] as String? ?? '').trim(),
        );
      } catch (_) {
        return (day: '', time: '');
      }
    });
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 80,
              color: Colors.red[300],
            ),
            const SizedBox(height: 16),
            const Text(
              'حدث خطأ',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotFoundState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.person_off,
              size: 80,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            const Text(
              'الطالب غير موجود',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'تم حذف بيانات هذا الطالب',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _shareQRCode() async {
    // التأكد إن عندنا بيانات الطالب
    if (_cachedStudent == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('❌ برجاء الانتظار حتى يتم تحميل بيانات الطالب'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isSharing = true);

    // عرض رسالة بسيطة
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              ),
              const SizedBox(width: 12),
              const Text('⏳ جاري إنشاء الكارنيه...'),
            ],
          ),
          duration: const Duration(seconds: 10),
          backgroundColor: AppColors.primary,
        ),
      );
    }

    try {
      final student = _cachedStudent!;

      // جلب معلومات المجموعة (إن وجدت)
      String groupName = '';
      int totalSessions = 0;
      int presentCount = 0;
      int absentCount = 0;
      int lateCount = 0;
      double attendanceRate = 0.0;

      try {
        final linksSnapshot = await FirebaseFirestore.instance
            .collection('teacher_student_links')
            .where('studentId', isEqualTo: widget.studentId)
            .where('teacherId', isEqualTo: widget.teacherId)
            .limit(1)
            .get()
            .timeout(
              const Duration(seconds: 5), // timeout بعد 5 ثواني
              onTimeout: () {
                print('⚠️ Timeout fetching group info');
                throw TimeoutException('انتهت مهلة جلب بيانات المجموعة');
              },
            );

        if (linksSnapshot.docs.isNotEmpty) {
          final linkData = linksSnapshot.docs.first.data();
          groupName = linkData['groupName'] as String? ?? '';
          totalSessions = linkData['totalSessions'] as int? ?? 0;
          presentCount = linkData['presentCount'] as int? ?? 0;
          absentCount = linkData['absentCount'] as int? ?? 0;
          lateCount = linkData['lateCount'] as int? ?? 0;
          attendanceRate = (linkData['attendanceRate'] as num?)?.toDouble() ?? 0.0;
        }
      } catch (e) {
        print('⚠️ Could not fetch group info: $e');
        // نكمل بدون بيانات المجموعة - مش مشكلة
      }

      // إنشاء بيانات التصدير
      final studentData = StudentExportData(
        studentId: student.id,
        studentName: student.name,
        studentCode: student.studentCode,
        studentPhone: student.phone,
        parentPhone: student.parentPhone,
        studentGrade: student.grade,
        groupName: groupName,
        totalSessions: totalSessions,
        presentCount: presentCount,
        absentCount: absentCount,
        lateCount: lateCount,
        attendanceRate: attendanceRate,
      );

      // توليد PDF احترافي
      final pdfFile = await StudentExportService.generateSingleStudentQRCodePDF(
        student: studentData,
      );

      // مشاركة الملف
      await StudentExportService.shareFile(
        pdfFile,
        subject: 'QR Code - ${student.name}',
        text: 'بيانات الطالب:\n'
            'الاسم: ${student.name}\n'
            'كود الطالب: ${student.studentCode}\n'
            'رقم الهاتف: ${student.phone}\n\n'
            'امسح QR Code للتحضير السريع',
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ حدث خطأ في المشاركة: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSharing = false);
      }
    }
  }

  void _navigateToAttendanceHistory(StudentModel student) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StudentAttendanceHistoryScreen(
          studentId: student.id,
          showAppBar: true,
          studentName: student.name,
          parentPhone: student.parentPhone,
        ),
      ),
    );
  }

  void _showEditDialog(StudentModel student) {
    // Navigate to edit screen instead of showing dialog
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddSingleStudentScreen(
          teacherId: widget.teacherId,
          existingStudent: student,
        ),
      ),
    ).then((updated) {
      // Refresh data if student was updated
      if (updated != null && mounted) {
        setState(() {
          // Trigger rebuild to fetch updated data from StreamBuilder
        });
      }
    });
  }

  Future<void> _openWhatsApp(String phone) async {
    try {
      final cleanPhone = phone.replaceAll(RegExp(r'[^\d+]'), '');
      String formattedPhone = cleanPhone;
      if (!cleanPhone.startsWith('+')) {
        if (cleanPhone.startsWith('0')) formattedPhone = '+20${cleanPhone.substring(1)}';
        else if (cleanPhone.startsWith('20')) formattedPhone = '+$cleanPhone';
        else formattedPhone = '+20$cleanPhone';
      }
      final url = Uri.parse('https://wa.me/$formattedPhone');
      if (await canLaunchUrl(url)) await launchUrl(url, mode: LaunchMode.externalApplication);
      else throw Exception('?? ???? ??? ??????');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('? ???: $e'), backgroundColor: Colors.red));
    }
  }

  Future<void> _makePhoneCall(String phone) async {
    try {
      final cleanPhone = phone.replaceAll(RegExp(r'[^\d+]'), '');
      final url = Uri.parse('tel:$cleanPhone');
      if (await canLaunchUrl(url)) await launchUrl(url);
      else throw Exception('?? ???? ????? ????????');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('? ???: $e'), backgroundColor: Colors.red));
    }
  }
}
