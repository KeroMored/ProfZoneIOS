import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../../../config/theme/app_colors.dart';

/// Dialog للبحث عن الطلاب بالاسم أو الكود
/// يشتغل offline من الـ cache المحمل مسبقاً
class StudentSearchDialog extends StatefulWidget {
  final List<Map<String, dynamic>> students;
  final Function(Map<String, dynamic>) onStudentSelected;

  const StudentSearchDialog({
    super.key,
    required this.students,
    required this.onStudentSelected,
  });

  @override
  State<StudentSearchDialog> createState() => _StudentSearchDialogState();
}

class _StudentSearchDialogState extends State<StudentSearchDialog> {
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> get _filteredStudents {
    if (_searchQuery.isEmpty) {
      return widget.students;
    }

    final query = _searchQuery.toLowerCase().trim();
    
    return widget.students.where((student) {
      final name = (student['studentName'] as String? ?? '').toLowerCase();
      final code = (student['studentCode'] as String? ?? '').toLowerCase();
      
      return name.contains(query) || code.contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filteredList = _filteredStudents;
    
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(context.w(4)),
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.8,
          maxWidth: context.isMobile ? double.infinity : 600,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: EdgeInsets.all(context.w(4)),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(context.w(4)),
                  topRight: Radius.circular(context.w(4)),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.search,
                    color: Colors.white,
                    size: context.icon(6),
                  ),
                  SizedBox(width: context.w(3)),
                  Expanded(
                    child: Text(
                      'بحث عن طالب',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: context.f(5),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.close,
                      color: Colors.white,
                      size: context.icon(6),
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // Search Field
            Padding(
              padding: EdgeInsets.all(context.w(4)),
              child: TextField(
                controller: _searchController,
                autofocus: true,
                textDirection: TextDirection.rtl,
                decoration: InputDecoration(
                  hintText: 'اكتب اسم الطالب أو الكود...',
                  hintStyle: TextStyle(
                    fontSize: context.f(3.8),
                    color: Colors.grey[400],
                  ),
                  prefixIcon: Icon(
                    Icons.search,
                    color: AppColors.primary,
                    size: context.icon(5.5),
                  ),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: Icon(
                            Icons.clear,
                            size: context.icon(5),
                          ),
                          onPressed: () {
                            setState(() {
                              _searchController.clear();
                              _searchQuery = '';
                            });
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.grey[100],
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(context.w(3)),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(context.w(3)),
                    borderSide: BorderSide(color: Colors.grey[300]!),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(context.w(3)),
                    borderSide: BorderSide(color: AppColors.primary, width: 2),
                  ),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: context.w(4),
                    vertical: context.h(2),
                  ),
                ),
                style: TextStyle(
                  fontSize: context.f(4),
                  color: Colors.black87,
                ),
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                  });
                },
              ),
            ),

            // Results Count
            Padding(
              padding: EdgeInsets.symmetric(horizontal: context.w(4)),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: context.icon(4.5),
                    color: Colors.grey[600],
                  ),
                  SizedBox(width: context.w(2)),
                  Text(
                    'النتائج: ${filteredList.length} طالب',
                    style: TextStyle(
                      fontSize: context.f(3.5),
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),

            SizedBox(height: context.h(1)),
            Divider(height: 1, color: Colors.grey[300]),

            // Students List
            Expanded(
              child: filteredList.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                      padding: EdgeInsets.symmetric(vertical: context.h(1)),
                      itemCount: filteredList.length,
                      itemBuilder: (context, index) {
                        final student = filteredList[index];
                        return _buildStudentTile(student);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStudentTile(Map<String, dynamic> student) {
    final name = student['studentName'] as String? ?? 'بدون اسم';
    final code = student['studentCode'] as String? ?? '';
    final grade = student['studentGrade'] as String? ?? '';

    return InkWell(
      onTap: () {
        widget.onStudentSelected(student);
        Navigator.pop(context);
      },
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: context.w(4),
          vertical: context.h(1.5),
        ),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: Colors.grey[200]!),
          ),
        ),
        child: Row(
          children: [
            // Avatar
            Container(
              width: context.w(12),
              height: context.w(12),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  name.isNotEmpty ? name[0] : '؟',
                  style: TextStyle(
                    fontSize: context.f(5),
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),

            SizedBox(width: context.w(3)),

            // Student Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: TextStyle(
                      fontSize: context.f(4),
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: context.h(0.5)),
                  Row(
                    children: [
                      if (code.isNotEmpty) ...[
                        Icon(
                          Icons.qr_code,
                          size: context.icon(4),
                          color: Colors.grey[600],
                        ),
                        SizedBox(width: context.w(1)),
                        Text(
                          code,
                          style: TextStyle(
                            fontSize: context.f(3.2),
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                      if (grade.isNotEmpty) ...[
                        SizedBox(width: context.w(3)),
                        Icon(
                          Icons.school,
                          size: context.icon(4),
                          color: Colors.grey[600],
                        ),
                        SizedBox(width: context.w(1)),
                        Text(
                          grade,
                          style: TextStyle(
                            fontSize: context.f(3.2),
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),

            // Arrow Icon
            Icon(
              Icons.arrow_back_ios,
              size: context.icon(4.5),
              color: AppColors.primary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(context.w(8)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min, // ✅ Prevent overflow
          children: [
            Icon(
              Icons.search_off,
              size: context.icon(15),
              color: Colors.grey[400],
            ),
            SizedBox(height: context.h(2)),
            Text(
              'لا توجد نتائج',
              style: TextStyle(
                fontSize: context.f(4.5),
                fontWeight: FontWeight.bold,
                color: Colors.grey[600],
              ),
            ),
            SizedBox(height: context.h(1)),
            Text(
              _searchQuery.isEmpty
                  ? 'ابدأ الكتابة للبحث عن طالب'
                  : 'لم يتم العثور على طالب بهذا الاسم أو الكود',
              style: TextStyle(
                fontSize: context.f(3.5),
                color: Colors.grey[500],
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
