import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../shared/widgets/loading/advanced_shimmer_widgets.dart' show ShimmerListItem;
import '../../../../config/theme/app_colors.dart';

class StudentAttendanceHistoryScreen extends StatefulWidget {
  final String studentId;
  final bool showAppBar;
  final String? studentName;
  final String? parentPhone;

  const StudentAttendanceHistoryScreen({
    super.key,
    required this.studentId,
    this.showAppBar = false,
    this.studentName,
    this.parentPhone,
  });

  @override
  State<StudentAttendanceHistoryScreen> createState() =>
      _StudentAttendanceHistoryScreenState();
}

class _StudentAttendanceHistoryScreenState
    extends State<StudentAttendanceHistoryScreen> {
  final ScrollController _scrollController = ScrollController();
  final List<Map<String, dynamic>> _attendanceRecords = [];
  DocumentSnapshot? _lastDocument;
  bool _isLoading = false;
  bool _hasMore = true;
  static const int _pageSize = 10;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      if (!_isLoading && _hasMore) {
        _loadMore();
      }
    }
  }

  Future<void> _loadInitialData() async {
    setState(() => _isLoading = true);

    try {
      final query = FirebaseFirestore.instance
          .collection('attendance_records')
          .where('studentId', isEqualTo: widget.studentId)
          .orderBy('markedAt', descending: true)
          .limit(_pageSize);

      final snapshot = await query.get();

      if (snapshot.docs.isNotEmpty) {
        _lastDocument = snapshot.docs.last;

        for (var doc in snapshot.docs) {
          final data = doc.data();
          
          String teacherName = 'غير معروف';
          String subject = '';
          String groupName = 'غير معروف';
          
          // Try to get denormalized data first
          if (data.containsKey('teacherName') && 
              data['teacherName'] != null && 
              data['teacherName'].toString().isNotEmpty &&
              data['teacherName'] != 'غير معروف') {
            teacherName = data['teacherName'];
          }
          
          if (data.containsKey('subject') && data['subject'] != null) {
            subject = data['subject'];
          }
          
          if (data.containsKey('groupName') && data['groupName'] != null) {
            groupName = data['groupName'];
          }
          
          // ✅ If teacherName or subject is missing and teacherId exists, fetch from teachers collection
          if ((teacherName == 'غير معروف' || subject.isEmpty) && 
              data.containsKey('teacherId') && 
              data['teacherId'] != null) {
            try {
              final teacherDoc = await FirebaseFirestore.instance
                  .collection('teachers')
                  .doc(data['teacherId'])
                  .get();
              
              if (teacherDoc.exists) {
                final teacherData = teacherDoc.data()!;
                
                // Get teacher name
                if (teacherName == 'غير معروف' && teacherData.containsKey('name')) {
                  teacherName = teacherData['name'];
                }
                
                // Get subjects array and join with comma
                if (subject.isEmpty && teacherData.containsKey('subjects')) {
                  final subjectsData = teacherData['subjects'];
                  if (subjectsData is List && subjectsData.isNotEmpty) {
                    subject = subjectsData.join(', ');
                  }
                }
              }
            } catch (e) {
              debugPrint('⚠️ Error fetching teacher data: $e');
            }
          }
          
          // If still missing groupName, try to get from session
          if (groupName == 'غير معروف') {
            try {
              final sessionDoc = await FirebaseFirestore.instance
                  .collection('attendance_sessions')
                  .doc(data['sessionId'])
                  .get();

              if (sessionDoc.exists) {
                final sessionData = sessionDoc.data()!;
                if (sessionData.containsKey('groupName')) {
                  groupName = sessionData['groupName'] ?? 'غير معروف';
                }
                // Also get teacher name from session if still missing
                if (teacherName == 'غير معروف' && sessionData.containsKey('teacherName')) {
                  teacherName = sessionData['teacherName'] ?? 'غير معروف';
                }
                if (subject.isEmpty && sessionData.containsKey('subject')) {
                  subject = sessionData['subject'] ?? '';
                }
              }
            } catch (e) {
              debugPrint('⚠️ Error fetching session data: $e');
            }
          }
          
          _attendanceRecords.add({
            'recordId': doc.id,
            'sessionId': data['sessionId'],
            'groupName': groupName,
            'teacherName': teacherName,
            'subject': subject,
            'markedAt': (data['markedAt'] as Timestamp).toDate(),
            'sessionDate': data['sessionDate'] != null 
                ? (data['sessionDate'] as Timestamp).toDate()
                : (data['markedAt'] as Timestamp).toDate(),
            'status': data['status'] ?? 'present',
          });
        }

        setState(() {
          _hasMore = snapshot.docs.length == _pageSize;
          _isLoading = false;
        });
      } else {
        setState(() {
          _hasMore = false;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطأ في تحميل البيانات: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _loadMore() async {
    if (_lastDocument == null) return;

    setState(() => _isLoading = true);

    try {
      final query = FirebaseFirestore.instance
          .collection('attendance_records')
          .where('studentId', isEqualTo: widget.studentId)
          .orderBy('markedAt', descending: true)
          .startAfterDocument(_lastDocument!)
          .limit(_pageSize);

      final snapshot = await query.get();

      if (snapshot.docs.isNotEmpty) {
        _lastDocument = snapshot.docs.last;

        for (var doc in snapshot.docs) {
          final data = doc.data();
          
          String teacherName = 'غير معروف';
          String subject = '';
          String groupName = 'غير معروف';
          
          // Try to get denormalized data first
          if (data.containsKey('teacherName') && 
              data['teacherName'] != null && 
              data['teacherName'].toString().isNotEmpty &&
              data['teacherName'] != 'غير معروف') {
            teacherName = data['teacherName'];
          }
          
          if (data.containsKey('subject') && data['subject'] != null) {
            subject = data['subject'];
          }
          
          if (data.containsKey('groupName') && data['groupName'] != null) {
            groupName = data['groupName'];
          }
          
          // ✅ If teacherName or subject is missing and teacherId exists, fetch from teachers collection
          if ((teacherName == 'غير معروف' || subject.isEmpty) && 
              data.containsKey('teacherId') && 
              data['teacherId'] != null) {
            try {
              final teacherDoc = await FirebaseFirestore.instance
                  .collection('teachers')
                  .doc(data['teacherId'])
                  .get();
              
              if (teacherDoc.exists) {
                final teacherData = teacherDoc.data()!;
                
                // Get teacher name
                if (teacherName == 'غير معروف' && teacherData.containsKey('name')) {
                  teacherName = teacherData['name'];
                }
                
                // Get subjects array and join with comma
                if (subject.isEmpty && teacherData.containsKey('subjects')) {
                  final subjectsData = teacherData['subjects'];
                  if (subjectsData is List && subjectsData.isNotEmpty) {
                    subject = subjectsData.join(', ');
                  }
                }
              }
            } catch (e) {
              debugPrint('⚠️ Error fetching teacher data: $e');
            }
          }
          
          // If still missing groupName, try to get from session
          if (groupName == 'غير معروف') {
            try {
              final sessionDoc = await FirebaseFirestore.instance
                  .collection('attendance_sessions')
                  .doc(data['sessionId'])
                  .get();

              if (sessionDoc.exists) {
                final sessionData = sessionDoc.data()!;
                if (sessionData.containsKey('groupName')) {
                  groupName = sessionData['groupName'] ?? 'غير معروف';
                }
                // Also get teacher name from session if still missing
                if (teacherName == 'غير معروف' && sessionData.containsKey('teacherName')) {
                  teacherName = sessionData['teacherName'] ?? 'غير معروف';
                }
                if (subject.isEmpty && sessionData.containsKey('subject')) {
                  subject = sessionData['subject'] ?? '';
                }
              }
            } catch (e) {
              debugPrint('⚠️ Error fetching session data: $e');
            }
          }
          
          _attendanceRecords.add({
            'recordId': doc.id,
            'sessionId': data['sessionId'],
            'groupName': groupName,
            'teacherName': teacherName,
            'subject': subject,
            'markedAt': (data['markedAt'] as Timestamp).toDate(),
            'sessionDate': data['sessionDate'] != null 
                ? (data['sessionDate'] as Timestamp).toDate()
                : (data['markedAt'] as Timestamp).toDate(),
            'status': data['status'] ?? 'present',
          });
        }

        setState(() {
          _hasMore = snapshot.docs.length == _pageSize;
          _isLoading = false;
        });
      } else {
        setState(() {
          _hasMore = false;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطأ في تحميل المزيد: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _refresh() async {
    setState(() {
      _attendanceRecords.clear();
      _lastDocument = null;
      _hasMore = true;
    });
    await _loadInitialData();
  }

  Future<void> _shareAttendanceReport() async {
    if (widget.parentPhone == null || widget.parentPhone!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('رقم ولي الأمر غير متوفر'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_attendanceRecords.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('لا يوجد سجل حضور لمشاركته'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    try {
      // جلب آخر 10 حصص فقط
      final last10Records = _attendanceRecords.take(10).toList();
      
      // إنشاء رسالة التقرير
      final studentName = widget.studentName ?? 'الطالب';
      String message = 'مساء الخير \n';
      message += '📊 *تقرير حضور الطالب: $studentName*\n';
      message += '━━━━━━━━━━━━━━━━━━━━\n\n';
      message += '📅 *آخر ${last10Records.length} حصص:*\n\n';

      final dateFormat = DateFormat('dd/MM/yyyy', 'ar');
      final timeFormat = DateFormat('hh:mm a', 'ar');

      for (int i = 0; i < last10Records.length; i++) {
        final record = last10Records[i];
        final sessionDate = record['sessionDate'] as DateTime;
        final markedAt = record['markedAt'] as DateTime;
        final status = record['status'] as String;
        
        // رمز الحالة
        String statusEmoji;
        String statusText;
        switch (status.toLowerCase()) {
          case 'present':
            statusEmoji = '✅';
            statusText = 'حاضر';
            break;
          case 'absent':
            statusEmoji = '❌';
            statusText = 'غائب';
            break;
          case 'late':
            statusEmoji = '⏰';
            statusText = 'متأخر';
            break;
          case 'excused':
            statusEmoji = 'ℹ️';
            statusText = 'بعذر';
            break;
          default:
            statusEmoji = '❓';
            statusText = status;
        }

        message += '*${i + 1}.* ${record['subject'] ?? 'المادة'}\n';
        message += '   👨‍🏫 المدرس: ${record['teacherName']}\n';
        message += '   📅 التاريخ: ${dateFormat.format(sessionDate)}\n';
        message += '   $statusEmoji الحالة: *$statusText*\n\n';
      }

      message += '━━━━━━━━━━━━━━━━━━━━\n';

      // استخدام الـ function المتظبطة من student_detail_screen
      await _openWhatsAppWithMessage(widget.parentPhone!, message);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطأ في إرسال التقرير: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // استخدام نفس الـ function المتظبطة
  Future<void> _openWhatsAppWithMessage(String phone, String message) async {
    try {
      // تنظيف الرقم
      final cleanPhone = phone.replaceAll(RegExp(r'[^\d+]'), '');
      String formattedPhone = cleanPhone;
      
      // تنسيق الرقم المصري
      if (!cleanPhone.startsWith('+')) {
        if (cleanPhone.startsWith('0')) {
          formattedPhone = '+20${cleanPhone.substring(1)}';
        } else if (cleanPhone.startsWith('20')) {
          formattedPhone = '+$cleanPhone';
        } else {
          formattedPhone = '+20$cleanPhone';
        }
      }

      // إنشاء رابط واتساب مع الرسالة
      final encodedMessage = Uri.encodeComponent(message);
      final url = Uri.parse('https://wa.me/$formattedPhone?text=$encodedMessage');

      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else {
        throw Exception('لا يمكن فتح واتساب');
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ خطأ: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = RefreshIndicator(
      onRefresh: _refresh,
      child: _attendanceRecords.isEmpty && !_isLoading
          ? _buildEmptyState()
          : AnimationLimiter(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(16),
                itemCount: _attendanceRecords.length + (_hasMore ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == _attendanceRecords.length) {
                    return _buildLoadingIndicator();
                  }

                  final record = _attendanceRecords[index];
                  return AnimationConfiguration.staggeredList(
                    position: index,
                    duration: const Duration(milliseconds: 375),
                    child: SlideAnimation(
                      horizontalOffset: index.isOdd ? 50.0 : -50.0,
                      child: FadeInAnimation(
                        child: _buildAttendanceCard(record, index),
                      ),
                    ),
                  );
                },
              ),
            ),
    );

    // إذا كانت الصفحة مستقلة، نضيف Scaffold مع AppBar
    if (widget.showAppBar) {
      return Scaffold(
        backgroundColor: const Color(0xFFFBFAF7),
        appBar: AppBar(
          backgroundColor: const Color(0xFFEF8A38),
          elevation: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'سجل الحضور',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              if (widget.studentName != null)
                Text(
                  widget.studentName!,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Colors.white70,
                    fontWeight: FontWeight.w500,
                  ),
                ),
            ],
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
            onPressed: () => Navigator.of(context).pop(),
          ),
          actions: [
            // زرار مشاركة التقرير على واتساب
            if (widget.parentPhone != null && widget.parentPhone!.isNotEmpty)
              IconButton(
                icon: const Icon(
                  Icons.share,
                  color: Colors.white,
                  size: 24,
                ),
                tooltip: 'مشاركة التقرير مع ولي الأمر',
                onPressed: _shareAttendanceReport,
              ),
            // عدد الحضور
            Container(
              margin: const EdgeInsets.only(left: 16, top: 8, bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surface.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.3),
                  width: 1.5,
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.event_available_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${_attendanceRecords.length}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        body: content,
      );
    }

    // إذا كانت كـ Tab، نرجع المحتوى فقط
    return content;
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.assignment_outlined,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'لا يوجد سجل حضور',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'سجل حضورك سيظهر هنا',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingIndicator() {
    return Padding(
      padding: EdgeInsets.all(16),
      child: Column(
        children: List.generate(
          5,
          (index) => Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: ShimmerListItem(),
          ),
        ),
      ),
    );
  }

  Widget _buildAttendanceCard(Map<String, dynamic> record, int index) {
    final dateFormat = DateFormat('dd/MM/yyyy', 'ar');
    final timeFormat = DateFormat('hh:mm a', 'ar');
    final sessionDate = record['sessionDate'] as DateTime;
    final markedAt = record['markedAt'] as DateTime;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              // يمكن إضافة تفاصيل أكثر هنا
            },
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header: Subject Name & Status
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          record['subject'].toString().isNotEmpty 
                              ? record['subject']
                              : 'المادة غير محددة',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F1E33),
                            letterSpacing: 0,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 12),
                      _buildStatusBadge(record['status']),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Teacher Name - بارز ومميز
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: [
                          const Color(0xFFEF8A38).withValues(alpha: 0.1),
                          const Color(0xFFEF8A38).withValues(alpha: 0.05),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFFEF8A38).withValues(alpha: 0.2),
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEF8A38).withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.person_rounded,
                            size: 22,
                            color: Color(0xFFEF8A38),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'المدرس',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w500,
                                  letterSpacing: 0,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                record['teacherName'],
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF0F1E33),
                                  letterSpacing: 0,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Date & Time Info Chips
                  Row(
                    children: [
                      Expanded(
                        child: _buildInfoChip(
                          icon: Icons.calendar_today_rounded,
                          label: 'تاريخ الحصة',
                          value: dateFormat.format(sessionDate),
                          color: const Color(0xFF3E6E9E),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildInfoChip(
                          icon: Icons.access_time_rounded,
                          label: 'وقت الحضور',
                          value: timeFormat.format(markedAt),
                          color: const Color(0xFF28808A),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoChip({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 16,
                color: color,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 10,
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: color,
              letterSpacing: 0,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color color;
    String text;
    IconData icon;

    switch (status.toLowerCase()) {
      case 'present':
        color = const Color(0xFF28808A);
        text = 'حاضر';
        icon = Icons.check_circle_rounded;
        break;
      case 'absent':
        color = const Color(0xFFCE4B3F);
        text = 'غائب';
        icon = Icons.cancel_rounded;
        break;
      case 'late':
        color = const Color(0xFFEF8A38);
        text = 'متأخر';
        icon = Icons.schedule_rounded;
        break;
      case 'excused':
        color = const Color(0xFF3E6E9E);
        text = 'بعذر';
        icon = Icons.info_rounded;
        break;
      default:
        color = Colors.grey;
        text = status;
        icon = Icons.help_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withValues(alpha: 0.4),
          width: 1.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: color,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

