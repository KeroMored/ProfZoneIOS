// ignore_for_file: avoid_print, use_super_parameters, deprecated_member_use

import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../config/theme/app_colors.dart';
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
      appBar: AppBar(
        toolbarHeight: context.isMobile ? context.h(8) : context.h(7),
        title: Text(
          'الفيديوهات',
          style: TextStyle(fontSize: context.isMobile ? context.f(5) : context.f(4.5)),
        ),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, size: context.isMobile ? context.icon(6) : context.icon(5)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : widget.studentGroupIds.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.video_library_outlined, size: 80, color: Colors.grey[400]),
                      const SizedBox(height: 16),
                      Text(
                        'لست مشتركاً في أي مجموعات بعد',
                        style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                )
              : _teachers.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.video_library_outlined, size: 80, color: Colors.grey[400]),
                          const SizedBox(height: 16),
                          Text(
                            'لا توجد فيديوهات متاحة حالياً',
                            style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _loadTeachers,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _teachers.length,
                        itemBuilder: (context, index) {
                          final teacher = _teachers[index];
                          return _buildTeacherCard(teacher);
                        },
                      ),
                    ),
    );
  }

  Widget _buildTeacherCard(Map<String, dynamic> teacher) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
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
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: AppColors.primary.withOpacity(0.1),
                backgroundImage: teacher['photoUrl'] != null
                    ? NetworkImage(teacher['photoUrl'])
                    : null,
                child: teacher['photoUrl'] == null
                    ? Text(
                        teacher['name'][0].toUpperCase(),
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      teacher['name'],
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (teacher['subject'].isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        teacher['subject'],
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                size: 18,
                color: Colors.grey[400],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

