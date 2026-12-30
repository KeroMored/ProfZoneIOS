import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../students/data/models/student_model.dart';
import '../../../../config/theme/app_colors.dart';
import '../../../../shared/widgets/teacher/teacher_ui.dart';
import '../../../../shared/widgets/teacher/teacher_controls.dart';

class TransferStudentScreen extends StatefulWidget {
  final String targetGroupId;
  final String targetGroupName;
  final String teacherId;

  const TransferStudentScreen({
    super.key,
    required this.targetGroupId,
    required this.targetGroupName,
    required this.teacherId,
  });

  @override
  State<TransferStudentScreen> createState() => _TransferStudentScreenState();
}

enum TransferMode { move, copy }

extension TransferModeExtension on TransferMode {
  String get displayName {
    switch (this) {
      case TransferMode.move:
        return 'نقل';
      case TransferMode.copy:
        return 'إضافة';
    }
  }

  String get description {
    switch (this) {
      case TransferMode.move:
        return 'نقل الطالب من المجموعة الحالية';
      case TransferMode.copy:
        return 'إضافة الطالب مع بقائه في المجموعة الحالية';
    }
  }

  IconData get icon {
    switch (this) {
      case TransferMode.move:
        return Icons.swap_horiz;
      case TransferMode.copy:
        return Icons.person_add;
    }
  }
}

class _TransferStudentScreenState extends State<TransferStudentScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _isScanning = false;
  Map<String, dynamic>? _scannedStudent;
  String _searchQuery = ''; // Store the actual search query
  bool _hasSearched = false; // Track if user has performed a search
  TransferMode _selectedMode = TransferMode.move; // Default to move for backward compatibility

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _performSearch() {
    setState(() {
      _searchQuery = _searchController.text.trim();
      _hasSearched = true;
    });
  }

  void _clearSearch() {
    setState(() {
      _searchController.clear();
      _searchQuery = '';
      _hasSearched = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: AppColors.textPrimary,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'إضافة / نقل طالب',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              'إلى: ${widget.targetGroupName}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: AppColors.divider),
        ),
      ),
      body: Column(
        children: [
          // Search Bar with QR Button
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TeacherSearchBar(
              controller: _searchController,
              onSearch: _performSearch,
              onClear: _clearSearch,
              showClear: _searchQuery.isNotEmpty,
              hint: 'ابحث عن طالب بالاسم...',
              extraAction: TeacherSquareAction(
                size: context.h(6).clamp(46.0, 54.0),
                icon: _isScanning
                    ? Icons.close_rounded
                    : Icons.qr_code_scanner_rounded,
                tooltip: 'مسح QR',
                onTap: _toggleQRScanner,
              ),
            ),
          ),

          // Content
          Expanded(
            child: _isScanning
                ? _buildQRScanner()
                : _scannedStudent != null
                    ? _buildStudentDetails()
                    : _buildSearchResults(),
          ),
        ],
      ),
    );
  }

  Widget _buildQRScanner() {
    return Stack(
      children: [
        MobileScanner(
          onDetect: _onQRDetected,
        ),
        
        // Overlay
        Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.5),
              width: 2,
            ),
          ),
          child: Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.green, width: 3),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        
        // Instructions
        Positioned(
          top: 32,
          left: 0,
          right: 0,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 32),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'وجّه الكاميرا نحو QR Code الطالب',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStudentDetails() {
    final student = _scannedStudent!;
    final studentName = student['name'] ?? 'غير معروف';
    final currentGroup = student['currentGroup'] ?? 'غير محدد';
    final phone = student['phone'] ?? '';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Student Card
          TeacherSurfaceCard(
            rail: false,
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        gradient: TeacherUi.tint(AppColors.primary),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.16),
                        ),
                      ),
                      child: const Icon(
                        Icons.person_rounded,
                        size: 22,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            studentName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                              height: 1.25,
                            ),
                          ),
                          if (phone.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              phone,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(height: 1, color: AppColors.divider),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildInfoBlock(
                        'المجموعة الحالية',
                        currentGroup,
                        TeacherTone.warm,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.arrow_back_rounded,
                      size: 16,
                      color: AppColors.textDisabled,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildInfoBlock(
                        'النقل إلى',
                        widget.targetGroupName,
                        TeacherTone.accent,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Transfer Mode Selection
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'اختر طريقة الإضافة:',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  // Move Option
                  _buildModeOption(TransferMode.move),
                  const SizedBox(height: 8),
                  
                  // Copy Option
                  _buildModeOption(TransferMode.copy),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Action Buttons
          Row(
            children: [
              Expanded(
                child: TeacherButton(
                  label: 'إلغاء',
                  style: TeacherButtonStyle.ghost,
                  onPressed: _cancel,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: TeacherButton(
                  label: _selectedMode == TransferMode.move
                      ? 'نقل للمجموعة'
                      : 'إضافة للمجموعة',
                  icon: _selectedMode == TransferMode.move
                      ? Icons.swap_horiz_rounded
                      : Icons.add_rounded,
                  onPressed: _transferStudent,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchResults() {
    // Show initial state if no search has been performed
    if (!_hasSearched) {
      return const TeacherEmptyState(
        icon: Icons.search_rounded,
        title: 'ابحث عن طالب أو امسح QR',
        subtitle: 'اكتب اسم الطالب واضغط بحث،\nأو اضغط على أيقونة QR لمسح الكود',
        tone: TeacherTone.neutral,
      );
    }

    // Show empty state if search query is empty after clicking search
    if (_searchQuery.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search,
              size: 80,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'أدخل كلمة للبحث',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey[600],
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'اكتب اسم الطالب أو رقم الهاتف',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[500],
              ),
            ),
          ],
        ),
      );
    }

    // Perform actual search in Firestore
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('teacher_student_links')
          .where('teacherId', isEqualTo: widget.teacherId)
          .where('isActive', isEqualTo: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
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
                  '${snapshot.error}',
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

        final allDocs = snapshot.data?.docs ?? [];
        
        // Filter by search query (client-side filtering)
        final filteredDocs = allDocs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final name = (data['studentName'] as String? ?? '').toLowerCase();
          final phone = (data['studentPhone'] as String? ?? '');
          
          final query = _searchQuery.toLowerCase();
          
          return name.contains(query) || phone.contains(query);
        }).toList();

        if (filteredDocs.isEmpty) {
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
                  'جرب البحث بكلمات أخرى',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[500],
                  ),
                ),
              ],
            ),
          );
        }

        // Display search results
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: filteredDocs.length,
          itemBuilder: (context, index) {
            final link = TeacherStudentLink.fromFirestore(filteredDocs[index]);
            
            // Don't show students already in target group
            if (link.groupId == widget.targetGroupId) {
              return const SizedBox.shrink();
            }
            
            return _buildStudentResultCard(link);
          },
        );
      },
    );
  }

  Widget _buildStudentResultCard(TeacherStudentLink link) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TeacherStudentCard(
        name: link.studentName,
        phone: link.studentPhone,
        group: link.groupName,
        grade: link.studentGrade,
        onTap: () => _selectStudent(link),
      ),
    );
  }

  void _selectStudent(TeacherStudentLink link) {
    setState(() {
      _scannedStudent = {
        'id': link.studentId,
        'name': link.studentName,
        'phone': link.studentPhone,
        'currentGroup': link.groupName.isNotEmpty ? link.groupName : 'غير محدد',
        'linkId': link.id,
      };
    });
  }

  void _toggleQRScanner() {
    setState(() {
      _isScanning = !_isScanning;
      if (!_isScanning) {
        _scannedStudent = null;
      }
      // Reset search when opening scanner
      if (_isScanning) {
        _hasSearched = false;
        _searchQuery = '';
      }
    });
  }

  void _onQRDetected(BarcodeCapture capture) async {
    final List<Barcode> barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;

    final String? code = barcodes.first.rawValue;
    if (code == null || code.isEmpty) return;

    // Parse QR Code (format: studentId|studentName|studentCode)
    final parts = code.split('|');
    if (parts.length >= 3) {
      final studentId = parts[0];
      
      // Fetch student link data
      try {
        final linksQuery = await FirebaseFirestore.instance
            .collection('teacher_student_links')
            .where('teacherId', isEqualTo: widget.teacherId)
            .where('studentId', isEqualTo: studentId)
            .where('isActive', isEqualTo: true)
            .limit(1)
            .get();

        if (linksQuery.docs.isEmpty) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('❌ الطالب غير موجود في قائمة طلابك'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }

        final link = TeacherStudentLink.fromFirestore(linksQuery.docs.first);
        
        setState(() {
          _isScanning = false;
          _scannedStudent = {
            'id': studentId,
            'name': parts[1],
            'code': parts[2],
            'currentGroup': link.groupName.isNotEmpty ? link.groupName : 'غير محدد',
            'phone': link.studentPhone,
            'linkId': link.id,
          };
        });
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ حدث خطأ: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _cancel() {
    setState(() {
      _scannedStudent = null;
      _searchController.clear();
    });
  }

  Widget _buildInfoBlock(String label, String value, TeacherTone tone) {
    final color = tone.color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.14)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: color.withValues(alpha: 0.85),
              height: 1.2,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeOption(TransferMode mode) {
    final isSelected = _selectedMode == mode;
    final color = AppColors.primary;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedMode = mode;
          });
        },
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          decoration: BoxDecoration(
            color: isSelected ? color.withValues(alpha: 0.07) : AppColors.surface,
            border: Border.all(
              color: isSelected ? color.withValues(alpha: 0.55) : AppColors.border,
              width: isSelected ? 1.6 : 1,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? color.withValues(alpha: 0.12)
                        : AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    mode.icon,
                    size: 20,
                    color: isSelected ? color : AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        mode.displayName,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: isSelected ? color : AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        mode.description,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  isSelected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  size: 20,
                  color: isSelected ? color : AppColors.textDisabled,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _transferStudent() async {
    if (_scannedStudent == null) return;

    try {
      final linkId = _scannedStudent!['linkId'] as String;
      final studentId = _scannedStudent!['id'] as String;
      final studentName = _scannedStudent!['name'] as String;
      
      // Check if student already exists in target group
      final existingLink = await FirebaseFirestore.instance
          .collection('teacher_student_links')
          .where('teacherId', isEqualTo: widget.teacherId)
          .where('studentId', isEqualTo: studentId)
          .where('groupId', isEqualTo: widget.targetGroupId)
          .where('isActive', isEqualTo: true)
          .limit(1)
          .get();

      if (existingLink.docs.isNotEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('⚠️ الطالب موجود بالفعل في هذه المجموعة'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      if (_selectedMode == TransferMode.move) {
        // MOVE: Update existing link with new group
        final linkDoc = await FirebaseFirestore.instance
            .collection('teacher_student_links')
            .doc(linkId)
            .get();
        
        final oldGroupId = linkDoc.data()?['groupId'] as String?;
        
        // Update the teacher_student_link with new group
        await FirebaseFirestore.instance
            .collection('teacher_student_links')
            .doc(linkId)
            .update({
          'groupId': widget.targetGroupId,
          'groupName': widget.targetGroupName,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        // Atomically decrement studentCount in old group (if exists)
        if (oldGroupId != null && oldGroupId.isNotEmpty) {
          await FirebaseFirestore.instance
              .collection('groups')
              .doc(oldGroupId)
              .update({
            'studentCount': FieldValue.increment(-1),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
        
        // Atomically increment studentCount in new group
        await FirebaseFirestore.instance
            .collection('groups')
            .doc(widget.targetGroupId)
            .update({
          'studentCount': FieldValue.increment(1),
          'updatedAt': FieldValue.serverTimestamp(),
        });

      } else {
        // COPY: Create new link for the target group
        final existingLinkDoc = await FirebaseFirestore.instance
            .collection('teacher_student_links')
            .doc(linkId)
            .get();
        
        final existingLinkData = existingLinkDoc.data()!;
        
        // Create new link with same student data but different group
        await FirebaseFirestore.instance
            .collection('teacher_student_links')
            .add({
          'teacherId': widget.teacherId,
          'studentId': studentId,
          'groupId': widget.targetGroupId,
          'linkedAt': FieldValue.serverTimestamp(),
          'isActive': true,
          
          // Copy student data
          'studentName': existingLinkData['studentName'],
          'studentPhone': existingLinkData['studentPhone'],
          'studentGrade': existingLinkData['studentGrade'],
          'studentPhotoUrl': existingLinkData['studentPhotoUrl'],
          
          // Copy teacher data
          'teacherName': existingLinkData['teacherName'],
          'subject': existingLinkData['subject'],
          
          // Set new group data
          'groupName': widget.targetGroupName,
          
          // Reset stats for new group
          'totalSessions': 0,
          'presentCount': 0,
          'absentCount': 0,
          'lateCount': 0,
          'excusedCount': 0,
          'attendanceRate': 0.0,
          'totalHomework': 0,
          'completedHomework': 0,
          'pendingHomework': 0,
          'overdueHomework': 0,
          'totalPaid': 0.0,
          'pendingPayments': 0.0,
          'totalAmount': 0.0,
        });
        
        // Increment studentCount in target group only
        await FirebaseFirestore.instance
            .collection('groups')
            .doc(widget.targetGroupId)
            .update({
          'studentCount': FieldValue.increment(1),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      if (!mounted) return;
      
      Navigator.pop(context, true); // Return true to indicate success
      
      final actionText = _selectedMode == TransferMode.move ? 'نقل' : 'إضافة';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '✓ تم $actionText $studentName إلى ${widget.targetGroupName}',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ حدث خطأ: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

