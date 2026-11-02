// ignore_for_file: avoid_print

import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../../config/theme/app_colors.dart';
import '../../data/models/playlist_model.dart';
import '../widgets/student_playlist_card.dart';

/// Screen يعرض بلاي ليستات المدرس للطالب
/// بناءً على Access Type فقط (بدون علاقة بالمجموعات)
class TeacherPlaylistsForStudentScreen extends StatefulWidget {
  final String teacherId;
  final String teacherName;

  const TeacherPlaylistsForStudentScreen({
    Key? key,
    required this.teacherId,
    required this.teacherName,
  }) : super(key: key);

  @override
  State<TeacherPlaylistsForStudentScreen> createState() =>
      _TeacherPlaylistsForStudentScreenState();
}

class _TeacherPlaylistsForStudentScreenState
    extends State<TeacherPlaylistsForStudentScreen> {
  List<PlaylistModel> _playlists = [];
  bool _isLoading = true;
  bool _isLoadingStudent = true;
  String? _currentStudentId;
  List<String> _enrolledTeacherIds = [];

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  /// تحميل البيانات مرة واحدة فقط
  Future<void> _initialize() async {
    setState(() {
      _isLoading = true;
      _isLoadingStudent = true;
    });

    // تحميل بيانات الطالب أولاً
    await _loadCurrentStudent();
    
    // ثم تحميل البلاي ليستات
    await _loadPlaylists();
  }

  /// تحميل بيانات الطالب الحالي مرة واحدة فقط
  /// إذا لم يكن هناك مستخدم مسجل، المستخدم يعتبر ضيف
  Future<void> _loadCurrentStudent() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      
      if (user == null) {
        // المستخدم ضيف (غير مسجل دخول)
        print('👤 User is a GUEST (not logged in)');
        setState(() {
          _currentStudentId = null;
          _enrolledTeacherIds = [];
          _isLoadingStudent = false;
        });
        return;
      }

      print('👤 Current Firebase User: ${user.uid}');

      // جلب معلومات الطالب من users collection
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .where('currentAuthUid', isEqualTo: user.uid)
          .where('role', isEqualTo: 'student')
          .limit(1)
          .get();

      if (userDoc.docs.isNotEmpty) {
        final userData = userDoc.docs.first.data();
        final studentId = userData['studentId'] as String?;
        print('✅ Student ID: $studentId');

        // جلب المدرسين المشترك معاهم
        if (studentId != null) {
          final links = await FirebaseFirestore.instance
              .collection('teacher_student_links')
              .where('studentId', isEqualTo: studentId)
              .get();

          final teacherIds = links.docs
              .map((doc) => doc.data()['teacherId'] as String?)
              .where((id) => id != null && id.isNotEmpty)
              .cast<String>()
              .toSet()
              .toList();

          print('📚 Enrolled with ${teacherIds.length} teachers');
          print('Teachers: $teacherIds');

          // تحديث الـ state مرة واحدة فقط
          setState(() {
            _currentStudentId = studentId;
            _enrolledTeacherIds = teacherIds;
            _isLoadingStudent = false;
          });
        } else {
          // مسجل دخول لكن بدون student ID (حالة غريبة)
          print('⚠️ Logged in but no studentId - treating as guest');
          setState(() {
            _currentStudentId = null;
            _enrolledTeacherIds = [];
            _isLoadingStudent = false;
          });
        }
      } else {
        // مسجل دخول لكن مش طالب - يعتبر ضيف
        print('👤 Logged in but not a student - treating as GUEST');
        setState(() {
          _currentStudentId = null;
          _enrolledTeacherIds = [];
          _isLoadingStudent = false;
        });
      }
    } catch (e, stackTrace) {
      print('❌ Error loading student: $e');
      print('Stack: $stackTrace');
      // في حالة الخطأ، نعتبره ضيف عشان ما نمنعش الوصول
      setState(() {
        _currentStudentId = null;
        _enrolledTeacherIds = [];
        _isLoadingStudent = false;
      });
    }
  }

  /// تحميل البلاي ليستات من Firestore مرة واحدة
  Future<void> _loadPlaylists() async {
    // انتظر بيانات الطالب تخلص الأول
    if (_isLoadingStudent) {
      print('⏳ Waiting for student data...');
      return;
    }

    print('🎬 ========== Loading Playlists ==========');
    print('📊 Teacher ID: ${widget.teacherId}');
    print('👤 Student ID: $_currentStudentId');
    print('📚 Enrolled Teachers: $_enrolledTeacherIds');

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('teachers')
          .doc(widget.teacherId)
          .collection('playlists')
          .orderBy('createdAt', descending: true)
          .get();

      print('📋 Found ${snapshot.docs.length} playlists');

      final playlists = snapshot.docs.map((doc) {
        final playlist = PlaylistModel.fromFirestore(doc);
        print('📺 Playlist: ${playlist.title}');
        print('   - Access: ${playlist.accessType.name}');
        print('   - Teacher ID: ${playlist.teacherId}');
        print('   - Is Enrolled: ${_enrolledTeacherIds.contains(playlist.teacherId)}');
        return playlist;
      }).toList();

      setState(() {
        _playlists = playlists;
        _isLoading = false;
      });

      print('✅ Loaded ${_playlists.length} playlists successfully');
      print('🔐 Access check will use: enrolled=${_enrolledTeacherIds.contains(widget.teacherId)}');
    } catch (e, stackTrace) {
      print('❌ Error loading playlists: $e');
      print('Stack: $stackTrace');

      setState(() {
        _isLoading = false;
      });
    }
  }

  /// إعادة تحميل البيانات من الأول (للـ RefreshIndicator)
  Future<void> _refresh() async {
    await _initialize();
  }

  @override
  Widget build(BuildContext context) {
    // تحديد نوع المستخدم
    final isGuest = _currentStudentId == null;
    final isEnrolledStudent = !isGuest && _enrolledTeacherIds.contains(widget.teacherId);
    
    print('🔍 User Type: ${isGuest ? "GUEST" : "STUDENT"}');
    print('🔍 Is Enrolled: $isEnrolledStudent');
    
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: context.isMobile ? context.h(8) : context.h(7),
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            size: context.isMobile ? context.icon(6) : context.icon(5),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'فيديوهات الشرح',
              style: TextStyle(
                fontSize: context.isMobile ? context.f(4.5) : context.f(4),
              ),
            ),
            Text(
              widget.teacherName,
              style: TextStyle(
                fontSize: context.isMobile ? context.f(3.5) : context.f(3),
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),
        elevation: 0,
        actions: [
          // Show user status badge
          Padding(
            padding: EdgeInsets.all(context.w(2)),
            child: Chip(
              avatar: Icon(
                isGuest ? Icons.person_outline : Icons.person,
                size: context.isMobile ? context.icon(4) : context.icon(3.5),
                color: Colors.white,
              ),
              label: Text(
                isGuest ? 'ضيف' : 'طالب',
                style: TextStyle(
                  fontSize: context.isMobile ? context.f(3) : context.f(2.6),
                  color: Colors.white,
                ),
              ),
              backgroundColor: isGuest ? Colors.orange : AppColors.primary,
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _playlists.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.video_library_outlined,
                        size: 80,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'لا توجد فيديوهات متاحة حالياً',
                        style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _playlists.length,
                    itemBuilder: (context, index) {
                      final playlist = _playlists[index];
                      
                      // Print access info for debugging
                      print('🎯 Building card for: ${playlist.title}');
                      print('   User type: ${isGuest ? "GUEST" : "STUDENT"}');
                      print('   Is enrolled: $isEnrolledStudent');
                      print('   Access type: ${playlist.accessType.name}');
                      
                      return StudentPlaylistCard(
                        playlist: playlist,
                        studentId: _currentStudentId ?? '',
                        studentGroupIds: _enrolledTeacherIds,
                        teacherName: widget.teacherName,
                        isGuest: isGuest,
                        isEnrolledStudent: isEnrolledStudent,
                        onSubscriptionChanged: () {
                          // Reload playlists after successful subscription
                          setState(() {
                            _isLoading = true;
                          });
                          _loadPlaylists();
                        },
                      );
                    },
                  ),
                ),
    );
  }
}

