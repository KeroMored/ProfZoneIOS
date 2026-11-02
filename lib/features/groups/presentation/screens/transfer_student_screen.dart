import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../students/data/models/student_model.dart';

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
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'إضافة/نقل طالب',
              style: TextStyle(fontSize: 18),
            ),
            Text(
              'إلى: ${widget.targetGroupName}',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),
        elevation: 0,
      ),
      body: Column(
        children: [
          // Search Bar with QR Button
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.grey[50],
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'ابحث عن طالب بالاسم...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: _clearSearch,
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _performSearch(),
                  ),
                ),
                const SizedBox(width: 8),
                // Search Button
                ElevatedButton.icon(
                  onPressed: _performSearch,
                  icon: const Icon(Icons.search, size: 20),
                  label: const Text('بحث'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    minimumSize: const Size(0, 48),
                  ),
                ),
                const SizedBox(width: 8),
                // QR Scanner Button
                Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: IconButton(
                    onPressed: _toggleQRScanner,
                    icon: Icon(
                      _isScanning ? Icons.close : Icons.qr_code_scanner,
                      color: Colors.white,
                    ),
                    tooltip: 'مسح QR',
                  ),
                ),
              ],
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
          Card(
            elevation: 4,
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
                    backgroundColor:
                        Theme.of(context).primaryColor.withValues(alpha: 0.1),
                    child: Icon(
                      Icons.person,
                      size: 50,
                      color: Theme.of(context).primaryColor,
                    ),
                  ),
                  
                  const SizedBox(height: 20),
                  
                  // Name
                  Text(
                    studentName,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  
                  const SizedBox(height: 8),
                  
                  // Phone
                  if (phone.isNotEmpty)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.phone, size: 16, color: Colors.grey[600]),
                        const SizedBox(width: 4),
                        Text(
                          phone,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  
                  const SizedBox(height: 24),
                  
                  const Divider(),
                  
                  const SizedBox(height: 16),
                  
                  // Current Group Info
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.orange[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.orange[200]!),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: Colors.orange[700],
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'المجموعة الحالية',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.orange[700],
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                currentGroup,
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.orange[900],
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Target Group Info
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.green[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.green[200]!),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.arrow_forward,
                          color: Colors.green[700],
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'النقل إلى',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.green[700],
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                widget.targetGroupName,
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.green[900],
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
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
                child: OutlinedButton(
                  onPressed: _cancel,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('إلغاء'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton(
                  onPressed: _transferStudent,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(_selectedMode == TransferMode.move 
                      ? 'نقل للمجموعة' 
                      : 'إضافة للمجموعة'),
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
              'ابحث عن طالب أو امسح QR',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey[600],
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'اكتب اسم الطالب واضغط بحث\nأو اضغط على أيقونة QR لمسح الكود',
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
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () => _selectStudent(link),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                backgroundImage: link.studentPhotoUrl != null
                    ? NetworkImage(link.studentPhotoUrl!)
                    : null,
                child: link.studentPhotoUrl == null
                    ? Icon(
                        Icons.person,
                        size: 28,
                        color: Theme.of(context).primaryColor,
                      )
                    : null,
              ),
              
              const SizedBox(width: 16),
              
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
                    Text(
                      link.studentPhone,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.orange[50],
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'المجموعة: ${link.groupName.isNotEmpty ? link.groupName : "غير محدد"}',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.orange[700],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              
              Icon(
                Icons.arrow_forward,
                color: Colors.grey[400],
              ),
            ],
          ),
        ),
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

  Widget _buildModeOption(TransferMode mode) {
    final isSelected = _selectedMode == mode;
    
    return InkWell(
      onTap: () {
        setState(() {
          _selectedMode = mode;
        });
      },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected 
              ? Theme.of(context).primaryColor.withValues(alpha: 0.1)
              : Colors.grey[50],
          border: Border.all(
            color: isSelected 
                ? Theme.of(context).primaryColor
                : Colors.grey[300]!,
            width: 2,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(
              mode.icon,
              color: isSelected 
                  ? Theme.of(context).primaryColor
                  : Colors.grey[600],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    mode.displayName,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isSelected 
                          ? Theme.of(context).primaryColor
                          : Colors.grey[800],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    mode.description,
                    style: TextStyle(
                      fontSize: 12,
                      color: isSelected 
                          ? Theme.of(context).primaryColor.withValues(alpha: 0.7)
                          : Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Icon(
                Icons.check_circle,
                color: Theme.of(context).primaryColor,
              ),
          ],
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

