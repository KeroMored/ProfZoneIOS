import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../shared/widgets/loading/advanced_shimmer_widgets.dart' show ShimmerStudentCard;
import '../../../../shared/widgets/animations/staggered_animations.dart';
import '../../data/models/student_model.dart';
import 'student_detail_screen.dart';

class TeacherStudentsScreen extends StatefulWidget {
  final String teacherId;

  const TeacherStudentsScreen({
    super.key,
    required this.teacherId,
  });

  @override
  State<TeacherStudentsScreen> createState() => _TeacherStudentsScreenState();
}

class _TeacherStudentsScreenState extends State<TeacherStudentsScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  
  String _searchQuery = '';

  /// الستريم بيتعمل مرة واحدة هنا. قبل كده كان بيتعمل جوه build، فكل
  /// rebuild (كتابة في البحث، فتح شيت، تغيير حالة) كان بيلغي الـ listener
  /// ويعمل واحد جديد على نفس الكويري.
  late final Stream<QuerySnapshot> _studentsStream;

  @override
  void initState() {
    super.initState();
    // Removed the listener to prevent instant search
    _studentsStream = _getStudentsStream();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }
  
  void _performSearch() {
    setState(() {
      _searchQuery = _searchController.text.trim();
    });
  }
  
  void _clearSearch() {
    setState(() {
      _searchController.clear();
      _searchQuery = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Search Bar
        Container(
          padding: EdgeInsets.all(context.w(4)),
          color: Colors.white,
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  style: TextStyle(fontSize: context.isMobile ? context.f(3.8) : context.f(3.5)),
                  decoration: InputDecoration(
                    hintText: 'ابحث عن طالب...',
                    hintStyle: TextStyle(fontSize: context.isMobile ? context.f(3.8) : context.f(3.5)),
                    prefixIcon: Icon(Icons.search, size: context.isMobile ? context.icon(5.5) : context.icon(5)),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.clear, size: context.isMobile ? context.icon(5) : context.icon(4.5)),
                            onPressed: _clearSearch,
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(context.w(3)),
                    ),
                    filled: true,
                    fillColor: Colors.grey[50],
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: context.w(4),
                      vertical: context.h(1.5),
                    ),
                  ),
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _performSearch(),
                ),
              ),
              SizedBox(width: context.w(2)),
              ElevatedButton.icon(
                onPressed: _performSearch,
                icon: Icon(Icons.search, size: context.isMobile ? context.icon(5) : context.icon(4.5)),
                label: Text(
                  'بحث',
                  style: TextStyle(fontSize: context.isMobile ? context.f(3.8) : context.f(3.5)),
                ),
                style: ElevatedButton.styleFrom(
                  padding: EdgeInsets.symmetric(
                    horizontal: context.w(4),
                    vertical: context.h(1.5),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(context.w(3)),
                  ),
                  minimumSize: Size(0, context.h(6)),
                ),
              ),
            ],
          ),
        ),
        
        // Students List
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: _studentsStream,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _buildErrorState(snapshot.error.toString());
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return ListView(
                  padding: EdgeInsets.all(context.w(4)),
                  children: List.generate(
                    6,
                    (index) => Padding(
                      padding: EdgeInsets.only(bottom: context.h(1.5)),
                      child: ShimmerStudentCard(),
                    ),
                  ),
                );
              }

              final docs = snapshot.data?.docs ?? [];

              if (docs.isEmpty) {
                return _buildEmptyState();
              }

              // Filter by search query
              final filteredDocs = docs.where((doc) {
                if (_searchQuery.isEmpty) return true;
                
                final data = doc.data() as Map<String, dynamic>;
                final name = (data['studentName'] as String? ?? '').toLowerCase();
                final phone = (data['studentPhone'] as String? ?? '');
                
                return name.contains(_searchQuery.toLowerCase()) ||
                       phone.contains(_searchQuery);
              }).toList();

              if (filteredDocs.isEmpty) {
                return _buildNoResultsState();
              }

              return RefreshIndicator(
                onRefresh: () async {
                  setState(() {});
                },
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: filteredDocs.length,
                  itemBuilder: (context, index) {
                    final link = TeacherStudentLink.fromFirestore(filteredDocs[index]);
                    return StaggeredListAnimation(
                      index: index,
                      child: _buildStudentCard(link),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.people_outline,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'لا يوجد طلاب بعد',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'استخدم زر + بالأسفل لإضافة طلاب',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoResultsState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'لا توجد نتائج',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'حاول البحث بكلمات أخرى',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 80,
            color: Colors.red[300],
          ),
          const SizedBox(height: 16),
          Text(
            'حدث خطأ',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            error,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildStudentCard(TeacherStudentLink link) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white,
              Colors.grey.shade50,
            ],
          ),
          boxShadow: [
            // Lateral shadow
            BoxShadow(
              color: Theme.of(context).primaryColor.withValues(alpha: 0.08),
              blurRadius: 8,
              offset: const Offset(-4, 0),
            ),
            BoxShadow(
              color: Theme.of(context).primaryColor.withValues(alpha: 0.08),
              blurRadius: 8,
              offset: const Offset(4, 0),
            ),
            // Bottom shadow
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: InkWell(
          onTap: () => _viewStudentDetails(link),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Student Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        link.studentName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.phone,
                            size: 14,
                            color: Colors.grey[600],
                          ),
                          const SizedBox(width: 4),
                          Text(
                            link.studentPhone,
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                   
                   
                    ],
                  ),
                ),
                
                // Arrow
                Icon(
                  Icons.arrow_forward_ios,
                  size: 18,
                  color: Colors.grey[400],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }


  Stream<QuerySnapshot> _getStudentsStream() {
    return FirebaseFirestore.instance
        .collection('teacher_student_links')
        .where('teacherId', isEqualTo: widget.teacherId)
        .where('isActive', isEqualTo: true)
        .orderBy('studentName')
        .snapshots();
  }




  void _viewStudentDetails(TeacherStudentLink link) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StudentDetailScreen(
          studentId: link.studentId,
          teacherId: widget.teacherId,
        ),
      ),
    );
  }
}

