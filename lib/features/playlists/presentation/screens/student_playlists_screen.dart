// ignore_for_file: avoid_print, use_super_parameters, deprecated_member_use

import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../shared/widgets/student/student_ui.dart';
import 'student_teacher_playlists_screen.dart';

class StudentPlaylistsScreen extends StatefulWidget {
  final String studentId;
  final List<String> studentGroupIds;

  const StudentPlaylistsScreen({
    Key? key,
    required this.studentId,
    required this.studentGroupIds,
  }) : super(key: key);

  @override
  State<StudentPlaylistsScreen> createState() => _StudentPlaylistsScreenState();
}

class _StudentPlaylistsScreenState extends State<StudentPlaylistsScreen> {
  List<Map<String, dynamic>> _teachers = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    print('🚀 ========== StudentPlaylistsScreen initState ==========');
    print('📊 Widget Student ID: ${widget.studentId}');
    print('📊 Widget Student Groups: ${widget.studentGroupIds}');
    _loadTeachers();
  }

  Future<void> _loadTeachers() async {
    print('🎬 ========== StudentPlaylistsScreen: Loading Teachers ==========');
    print('📊 Student ID: ${widget.studentId}');
    print('📊 Student Group IDs: ${widget.studentGroupIds}');
    
    if (widget.studentGroupIds.isEmpty) {
      print('⚠️ No groups found for student!');
      setState(() {
        _isLoading = false;
      });
      return;
    }

    try {
      print('🔍 Fetching teacher_student_links for student: ${widget.studentId}');
      
      final linksSnapshot = await FirebaseFirestore.instance
          .collection('teacher_student_links')
          .where('studentId', isEqualTo: widget.studentId)
          .get();

      print('📋 Found ${linksSnapshot.docs.length} teacher-student links');
      
      if (linksSnapshot.docs.isEmpty) {
        print('⚠️ No teacher_student_links found! Trying alternative query...');
        
        // Alternative: Try getting teachers from groups
        final groupsSnapshot = await FirebaseFirestore.instance
            .collection('groups')
            .where(FieldPath.documentId, whereIn: widget.studentGroupIds)
            .get();
        
        print('📋 Found ${groupsSnapshot.docs.length} groups');
        
        final teacherIdsFromGroups = groupsSnapshot.docs
            .map((doc) => doc.data()['teacherId'] as String?)
            .where((id) => id != null && id.isNotEmpty)
            .toSet()
            .cast<String>()
            .toList();
        
        print('👥 Teacher IDs from groups: $teacherIdsFromGroups');
        
        if (teacherIdsFromGroups.isEmpty) {
          print('❌ No teachers found in groups!');
          setState(() {
            _teachers = [];
            _isLoading = false;
          });
          return;
        }
        
        // Load teachers
        await _loadTeachersFromIds(teacherIdsFromGroups);
        return;
      }

      // Debug: Print all links
      for (var doc in linksSnapshot.docs) {
        final data = doc.data();
        print('🔗 Link: ${doc.id}');
        print('   teacherId: ${data['teacherId']}');
        print('   studentId: ${data['studentId']}');
        print('   groupId: ${data['groupId']}');
      }

      final teacherIds = linksSnapshot.docs
          .map((doc) => doc.data()['teacherId'] as String?)
          .where((id) => id != null && id.isNotEmpty)
          .toSet()
          .cast<String>()
          .toList();

      print('👥 Unique Teacher IDs: $teacherIds (${teacherIds.length} teachers)');

      if (teacherIds.isEmpty) {
        print('❌ No valid teacher IDs found!');
        setState(() {
          _teachers = [];
          _isLoading = false;
        });
        return;
      }

      await _loadTeachersFromIds(teacherIds);
      
    } catch (e, stackTrace) {
      print('❌ ========== ERROR loading teachers ==========');
      print('Error: $e');
      print('Stack trace: $stackTrace');
      
      // Check if it's a Firestore index error
      if (e.toString().contains('index')) {
        print('🔥 FIRESTORE INDEX REQUIRED!');
        print('📝 Create index at: https://console.firebase.google.com/');
        print('📝 Collection: teacher_student_links');
        print('📝 Fields: studentId (Ascending)');
      }
      
      setState(() {
        _isLoading = false;
      });
    }
  }
  
  Future<void> _loadTeachersFromIds(List<String> teacherIds) async {
    print('🔍 Loading teacher data from users collection...');
    print('👥 Teacher IDs to load: $teacherIds');
    
    try {
      final teachersSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where(FieldPath.documentId, whereIn: teacherIds)
          .get();

      print('📊 Found ${teachersSnapshot.docs.length} teacher documents');
      
      if (teachersSnapshot.docs.isEmpty) {
        print('⚠️ No teachers found in users collection! Trying teachers collection...');
        
        // Try teachers collection instead
        final teachersAltSnapshot = await FirebaseFirestore.instance
            .collection('teachers')
            .where(FieldPath.documentId, whereIn: teacherIds)
            .get();
        
        print('📊 Found ${teachersAltSnapshot.docs.length} teachers in teachers collection');
        
        if (teachersAltSnapshot.docs.isEmpty) {
          print('❌ No teachers found in both collections!');
          setState(() {
            _teachers = [];
            _isLoading = false;
          });
          return;
        }
        
        final teachers = teachersAltSnapshot.docs.map((doc) {
          final data = doc.data();
          print('👨‍🏫 Teacher: ${doc.id} - ${data['name']}');
          return {
            'id': doc.id,
            'name': data['name'] as String? ?? 'مدرس',
            'subject': data['subject'] as String? ?? '',
            'photoUrl': data['photoUrl'] as String?,
          };
        }).toList();

        setState(() {
          _teachers = teachers;
          _isLoading = false;
        });
        print('✅ Loaded ${teachers.length} teachers successfully!');
        return;
      }

      final teachers = teachersSnapshot.docs.map((doc) {
        final data = doc.data();
        print('👨‍🏫 Teacher: ${doc.id} - ${data['name']} (${data['subject']})');
        return {
          'id': doc.id,
          'name': data['name'] as String? ?? 'مدرس',
          'subject': data['subject'] as String? ?? '',
          'photoUrl': data['photoUrl'] as String?,
        };
      }).toList();

      setState(() {
        _teachers = teachers;
        _isLoading = false;
      });
      
      print('✅ ========== Loaded ${teachers.length} teachers successfully! ==========');
    } catch (e, stackTrace) {
      print('❌ Error loading teacher data: $e');
      print('Stack trace: $stackTrace');
      setState(() {
        _teachers = [];
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    print('🎨 ========== StudentPlaylistsScreen build ==========');
    print('📊 _isLoading: $_isLoading');
    print('📊 _teachers.length: ${_teachers.length}');
    print('📊 widget.studentGroupIds: ${widget.studentGroupIds}');
    
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: StudentPageHeader.height,
        titleSpacing: 0,
        leadingWidth: 60,
        leading: Center(
          child: Padding(
            padding: const EdgeInsetsDirectional.only(start: 16),
            child: TeacherIconAction(
              icon: Icons.arrow_forward_rounded,
              tooltip: 'رجوع',
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ),
        title: const StudentPageHeader(
          title: 'الفيديوهات',
          subtitle: 'فيديوهات مدرسينك',
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : widget.studentGroupIds.isEmpty
              ? _emptyState(
                  icon: Icons.video_library_outlined,
                  title: 'لسه مشترك في أي مجموعة',
                  subtitle: 'لما تشترك في مجموعة هتلاقي فيديوهات مدرسينك هنا',
                )
              : _teachers.isEmpty
                  ? _emptyState(
                      icon: Icons.video_library_outlined,
                      title: 'مفيش فيديوهات متاحة',
                      subtitle: 'المدرس لسه مضايفش فيديوهات لمجموعتك',
                    )
                  : RefreshIndicator(
                      onRefresh: _loadTeachers,
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                        itemCount: _teachers.length,
                        itemBuilder: (context, index) {
                          final teacher = _teachers[index];
                          return TeacherStagger(
                            index: index,
                            child: _buildTeacherCard(teacher),
                          );
                        },
                      ),
                    ),
    );
  }

  Widget _emptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.06),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 30, color: AppColors.primaryLight),
            ),
            const SizedBox(height: 14),
            Text(title, style: StudentUi.sectionTitle),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: StudentUi.meta,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTeacherCard(Map<String, dynamic> teacher) {
    final photoUrl = teacher['photoUrl'] as String?;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TeacherSurfaceCard(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => StudentTeacherPlaylistsScreen(
                teacherId: teacher['id'],
                teacherName: teacher['name'],
                studentId: widget.studentId,
                studentGroupIds: widget.studentGroupIds,
              ),
            ),
          );
        },
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: photoUrl != null && photoUrl.isNotEmpty
                  ? Image.network(photoUrl, fit: BoxFit.cover)
                  : Center(
                      child: Text(
                        teacher['name'].toString().isEmpty
                            ? '؟'
                            : teacher['name'][0],
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    teacher['name'],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: StudentUi.name,
                  ),
                  if (teacher['subject'].toString().isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      teacher['subject'],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: StudentUi.meta,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 13,
              color: AppColors.textDisabled,
            ),
          ],
        ),
      ),
    );
  }
}
