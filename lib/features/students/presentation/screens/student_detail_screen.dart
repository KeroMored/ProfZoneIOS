import 'dart:async';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../config/theme/app_colors.dart';
import '../../data/models/student_model.dart';
import 'student_attendance_history_screen.dart';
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
  Stream<QuerySnapshot<Map<String, dynamic>>>? _groupsStream;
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
        .snapshots();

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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(
          'بيانات الطالب',
          style: TextStyle(fontSize: context.isMobile ? context.f(5) : context.f(4.5)),
        ),
        toolbarHeight: context.isMobile ? context.h(8) : context.h(7),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, size: context.isMobile ? context.icon(6) : context.icon(5)),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          // زرار التعديل
          if (_student != null)
            IconButton(
              icon: Icon(Icons.edit_rounded, size: context.isMobile ? context.icon(6) : context.icon(5)),
              tooltip: 'تعديل البيانات',
              onPressed: () => _showEditDialog(_student!),
            ),
        ],
      ),
      body: _buildBody(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isSharing ? null : _shareQRCode,
        icon: _isSharing
            ? SizedBox(
                width: context.isMobile ? context.icon(5) : context.icon(4.5),
                height: context.isMobile ? context.icon(5) : context.icon(4.5),
                child: const CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
              )
            : Icon(Icons.share, size: context.isMobile ? context.icon(5) : context.icon(4.5)),
        label: Text(
          _isSharing ? 'جاري المشاركة...' : 'مشاركة QR Code',
          style: TextStyle(fontSize: context.isMobile ? context.f(3.8) : context.f(3.5)),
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
    return SingleChildScrollView(
      padding: EdgeInsets.all(context.w(4)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Profile Card
          _buildProfileCard(student),
          
          const SizedBox(height: 16),
          
          // Groups Card - Show student's groups
          _buildGroupsCard(student),
          
          const SizedBox(height: 16),
          
          // QR Code Card
          _buildQRCodeCard(student),
          
          const SizedBox(height: 16),
          
          // Contact Info Card
          _buildContactCard(student),
          
          const SizedBox(height: 16),
          
          // Attendance History Button
          _buildAttendanceHistoryButton(student),
          
          const SizedBox(height: 80), // Space for FAB
        ],
      ),
    );
  }

  Widget _buildProfileCard(StudentModel student) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // Avatar
            CircleAvatar(
              radius: 50,
              backgroundColor: Theme.of(context).primaryColor.withValues(alpha: 0.1),
              backgroundImage: student.profilePhotoUrl != null
                  ? NetworkImage(student.profilePhotoUrl!)
                  : null,
              child: student.profilePhotoUrl == null
                  ? Icon(
                      Icons.person,
                      size: 50,
                      color: Theme.of(context).primaryColor,
                    )
                  : null,
            ),
            
            const SizedBox(height: 20),
            
            // Name
            Text(
              student.name,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            
            const SizedBox(height: 8),
            
            // Student Code Badge
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Theme.of(context).primaryColor.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.badge,
                    size: 20,
                    color: Theme.of(context).primaryColor,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    student.studentCode,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).primaryColor,
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ),
            ),
            
            if (student.grade.isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.school,
                    size: 18,
                    color: Colors.grey[600],
                  ),
                  const SizedBox(width: 6),
                  Text(
                    student.grade,
                    style: TextStyle(
                      fontSize: 15,
                      color: Colors.grey[700],
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildGroupsCard(StudentModel student) {
    return StreamBuilder<QuerySnapshot>(
      stream: _groupsStream,
      builder: (context, snapshot) {
        if (snapshot.hasError || !snapshot.hasData) {
          return const SizedBox.shrink();
        }

        // الرابط اللي من غير مجموعة مش بيتمثل كـ«مجموعة من غير اسم».
        // بنعرض المجموعات الحقيقية بس، ولو مفيش ولا واحدة بنقول مفيش مجموعة.
        final links = snapshot.data!.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>?;
          final name = (data?['groupName'] as String? ?? '').trim();
          final id = (data?['groupId'] as String? ?? '').trim();
          return name.isNotEmpty && id.isNotEmpty;
        }).toList();

        if (links.isEmpty) {
          return Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.group_outlined,
                        color: Colors.grey[600],
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'المجموعات',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[800],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'الطالب غير مضاف لأي مجموعة حالياً',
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

        return Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.group,
                      color: Theme.of(context).primaryColor,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'المجموعات',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Theme.of(context).primaryColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${links.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ...links.map((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final groupName = data['groupName'] as String? ?? 'مجموعة';
                  final grade = data['grade'] as String? ?? '';
                  
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Theme.of(context).primaryColor.withValues(alpha: 0.1),
                          Theme.of(context).primaryColor.withValues(alpha: 0.05),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Theme.of(context).primaryColor.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Theme.of(context).primaryColor,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.class_,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                groupName,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (grade.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  grade,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        Icon(
                          Icons.check_circle,
                          color: Colors.green[600],
                          size: 20,
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildQRCodeCard(StudentModel student) {
    // QR Data format: studentId|studentName|studentCode (required by scanner)
    final qrData = '${student.id}|${student.name}|${student.studentCode}';
    
    return RepaintBoundary(
      key: _qrKey,
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        color: Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(
                    Icons.qr_code_2,
                    color: Theme.of(context).primaryColor,
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'QR Code الطالب',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 24),
              
              // QR Code
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey[300]!, width: 2),
                ),
                child: QrImageView(
                  data: qrData,
                  version: QrVersions.auto,
                  size: 200,
                  backgroundColor: Colors.white,
                  errorCorrectionLevel: QrErrorCorrectLevel.H,
                ),
              ),
              
              const SizedBox(height: 16),
              
              // Student Code Display
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Theme.of(context).primaryColor.withValues(alpha: 0.1),
                      Theme.of(context).primaryColor.withValues(alpha: 0.05),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Theme.of(context).primaryColor.withValues(alpha: 0.3),
                    width: 2,
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.badge,
                          size: 18,
                          color: Theme.of(context).primaryColor,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'كود الطالب',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context).primaryColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      student.studentCode,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'monospace',
                        letterSpacing: 0,
                        color: Theme.of(context).primaryColor,
                      ),
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 12),
              
              Text(
                'امسح QR Code للتحضير السريع',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey[600],
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContactCard(StudentModel student) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.contact_phone,
                  color: Theme.of(context).primaryColor,
                  size: 24,
                ),
                const SizedBox(width: 12),
                const Text(
                  'معلومات الاتصال',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 20),
            
            // Student Phone with Call & WhatsApp buttons
            _buildPhoneRow(
              icon: Icons.phone,
              label: 'هاتف الطالب',
              phone: student.phone,
            ),
            
            const SizedBox(height: 16),
            
            // Parent Phone with Call & WhatsApp buttons
            _buildPhoneRow(
              icon: Icons.phone_in_talk,
              label: 'هاتف ولي الأمر',
              phone: student.parentPhone,
            ),
            
            if (student.address != null && student.address!.isNotEmpty) ...[
              const SizedBox(height: 16),
              _buildInfoRow(
                icon: Icons.location_on,
                label: 'العنوان',
                value: student.address!,
              ),
            ],
            
            if (student.school != null && student.school!.isNotEmpty) ...[
              const SizedBox(height: 16),
              _buildInfoRow(
                icon: Icons.school,
                label: 'المدرسة',
                value: student.school!,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAttendanceHistoryButton(StudentModel student) {
    return ElevatedButton(
      onPressed: () => _navigateToAttendanceHistory(student),
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        elevation: 2,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.event_available,
            size: 24,
          ),
          const SizedBox(width: 12),
          const Text(
            'حضور الطالب',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhoneRow({
    required IconData icon,
    required String label,
    required String phone,
  }) {
    if (phone.isEmpty) {
      return _buildInfoRow(icon: icon, label: label, value: 'غير متوفر');
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: Colors.grey[600]),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                phone,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        // WhatsApp Button
        InkWell(
          onTap: () => _openWhatsApp(phone),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF25D366).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: const Color(0xFF25D366).withValues(alpha: 0.3),
              ),
            ),
            child: Icon(
              FontAwesomeIcons.whatsapp.data,
              color: const Color(0xFF25D366),
              size: 20,
            ),
          ),
        ),
        const SizedBox(width: 8),
        // Call Button
        InkWell(
          onTap: () => _makePhoneCall(phone),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.blue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: Colors.blue.withValues(alpha: 0.3),
              ),
            ),
            child: const Icon(
              Icons.call,
              color: Colors.blue,
              size: 20,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: Colors.grey[600]),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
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

