import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../config/theme/app_spacing.dart';
import '../../../../shared/widgets/feedback/success_animation.dart';
import '../../../../core/di/injection.dart';
import '../../data/datasources/attendance_local_datasource.dart';

class AttendanceQRScannerScreen extends StatefulWidget {
  final String sessionId;
  final String teacherId;
  final String groupId;

  const AttendanceQRScannerScreen({
    super.key,
    required this.sessionId,
    required this.teacherId,
    required this.groupId,
  });

  @override
  State<AttendanceQRScannerScreen> createState() =>
      _AttendanceQRScannerScreenState();
}

class _AttendanceQRScannerScreenState
    extends State<AttendanceQRScannerScreen> {
  late MobileScannerController _controller;
  late AttendanceLocalDataSource _attendanceLocalDataSource;
  bool _isProcessing = false;
  bool _showManualSearch = false;
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, String>> _searchResults = [];
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
    );
    _attendanceLocalDataSource = getIt<AttendanceLocalDataSource>();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        toolbarHeight: context.isMobile ? context.h(8) : context.h(7),
        title: Text(
          'Scan Student QR',
          style: TextStyle(
            color: Colors.white,
            fontSize: context.isMobile ? context.f(5) : context.f(4.5),
          ),
        ),
        iconTheme: IconThemeData(
          color: Colors.white,
          size: context.isMobile ? context.icon(6) : context.icon(5),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, size: context.isMobile ? context.icon(6) : context.icon(5)),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            onPressed: () => _controller.toggleTorch(),
            icon: Icon(Icons.flash_on, color: Colors.white, size: context.isMobile ? context.icon(6) : context.icon(5)),
          ),
          IconButton(
            onPressed: () => _controller.switchCamera(),
            icon: Icon(Icons.cameraswitch, color: Colors.white, size: context.isMobile ? context.icon(6) : context.icon(5)),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
          ),
          _buildOverlay(context),
          if (_showManualSearch) _buildManualSearchOverlay(),
          if (_isProcessing)
            Container(
              color: Colors.black87,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(AppRadius.xl),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            'Processing...',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildOverlay(BuildContext context) {
    return Column(
      children: [
        Expanded(
          flex: 2,
          child: Container(
            color: Colors.black54,
          ),
        ),
        Expanded(
          flex: 3,
          child: Row(
            children: [
              Expanded(
                child: Container(
                  color: Colors.black54,
                ),
              ),
              Container(
                width: 250,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: AppColors.primary,
                    width: 3,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.qr_code_scanner,
                      color: Colors.white,
                      size: 80,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Scan Student QR Code',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                          ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Container(
                  color: Colors.black54,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          flex: 2,
          child: Container(
            color: Colors.black54,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    'Position the QR code within the frame',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: Colors.white,
                        ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 24),
                // Manual Search Button
                ElevatedButton.icon(
                  onPressed: () {
                    setState(() => _showManualSearch = true);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.search),
                  label: const Text(
                    'بحث يدوي',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildManualSearchOverlay() {
    return Container(
      color: Colors.black87,
      child: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      setState(() {
                        _showManualSearch = false;
                        _searchController.clear();
                        _searchResults = [];
                      });
                    },
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      autofocus: true,
                      textDirection: TextDirection.rtl,
                      decoration: InputDecoration(
                        hintText: 'ابحث عن اسم الطالب...',
                        hintTextDirection: TextDirection.rtl,
                        prefixIcon: const Icon(Icons.search),
                        filled: true,
                        fillColor: Colors.grey[100],
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                      onChanged: _searchStudents,
                    ),
                  ),
                ],
              ),
            ),
            
            // Search Results
            Expanded(
              child: Container(
                color: Colors.white,
                child: _isSearching
                    ? const Center(
                        child: CircularProgressIndicator(),
                      )
                    : _searchResults.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.person_search,
                                  size: 64,
                                  color: Colors.grey[400],
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  _searchController.text.isEmpty
                                      ? 'ابدأ بكتابة اسم الطالب'
                                      : 'لا توجد نتائج',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: _searchResults.length,
                            itemBuilder: (context, index) {
                              final student = _searchResults[index];
                              final alreadyScanned = 
                                  student['alreadyScanned'] == 'true';
                              
                              return Card(
                                margin: const EdgeInsets.only(bottom: 12),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: alreadyScanned
                                        ? Colors.green.withValues(alpha: 0.1)
                                        : AppColors.primary.withValues(alpha: 0.1),
                                    child: alreadyScanned
                                        ? const Icon(
                                            Icons.check,
                                            color: Colors.green,
                                          )
                                        : Text(
                                            student['name']![0],
                                            style: TextStyle(
                                              color: AppColors.primary,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                  ),
                                  title: Text(
                                    student['name']!,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                    textDirection: TextDirection.rtl,
                                  ),
                                  subtitle: Text(
                                    alreadyScanned
                                        ? 'كود: ${student['code']} - تم التحضير ✓'
                                        : 'كود: ${student['code']}',
                                    textDirection: TextDirection.rtl,
                                    style: TextStyle(
                                      color: alreadyScanned
                                          ? Colors.green
                                          : null,
                                    ),
                                  ),
                                  trailing: alreadyScanned
                                      ? Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.green.withValues(alpha: 0.1),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: const Text(
                                            'تم التحضير',
                                            style: TextStyle(
                                              color: Colors.green,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        )
                                      : ElevatedButton(
                                          onPressed: () =>
                                              _markAttendanceManually(student),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppColors.primary,
                                            foregroundColor: Colors.white,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                          ),
                                          child: const Text('تحضير'),
                                        ),
                                ),
                              );
                            },
                          ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onDetect(BarcodeCapture capture) {
    if (_isProcessing) return;

    final List<Barcode> barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;

    final String? code = barcodes.first.rawValue;
    if (code == null) return;

    setState(() => _isProcessing = true);

    // Process QR code
    _processQRCode(code);
  }

  void _processQRCode(String qrData) async {
    try {
      // Haptic feedback
      HapticFeedback.heavyImpact();
      
      await Future.delayed(const Duration(milliseconds: 800));

      if (mounted) {
        setState(() => _isProcessing = false);
        
        // Show success animation
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => SuccessAnimation(
            message: 'Attendance Marked!',
            onComplete: null,
          ),
        );

        await Future.delayed(const Duration(milliseconds: 1500));
        
        if (mounted) {
          Navigator.of(context).pop();
          Navigator.of(context).pop();
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isProcessing = false);
        HapticFeedback.heavyImpact();
        ErrorSnackBar.show(context, 'Error: ${e.toString()}');
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _searchStudents(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _searchResults = [];
        _isSearching = false;
      });
      return;
    }

    setState(() => _isSearching = true);

    try {
      // Query students from Firestore teacher_students collection
      // Filter by teacherId and groupId
      final querySnapshot = await FirebaseFirestore.instance
          .collection('teacher_students')
          .where('teacherId', isEqualTo: widget.teacherId)
          .where('groupId', isEqualTo: widget.groupId)
          .where('isActive', isEqualTo: true)
          .get();

      final results = <Map<String, String>>[];
      
      for (final doc in querySnapshot.docs) {
        final data = doc.data();
        final studentName = data['studentName'] as String? ?? '';
        final studentCode = data['studentCode'] as String? ?? '';
        final studentId = data['studentId'] as String? ?? '';
        
        // Apply search filter (case-insensitive)
        if (studentName.toLowerCase().contains(query.toLowerCase()) ||
            studentCode.contains(query)) {
          
          // Check if student already scanned in this session
          final alreadyScanned = await _attendanceLocalDataSource
              .isStudentScanned(widget.sessionId, studentId);
          
          results.add({
            'id': studentId,
            'name': studentName,
            'code': studentCode,
            'alreadyScanned': alreadyScanned.toString(),
          });
        }
      }

      if (mounted) {
        setState(() {
          _searchResults = results;
          _isSearching = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _searchResults = [];
          _isSearching = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطأ في البحث: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _markAttendanceManually(Map<String, String> student) {
    // Check if already scanned before processing
    if (student['alreadyScanned'] == 'true') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تم تحضير ${student['name']} مسبقاً'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    
    setState(() => _isProcessing = true);
    
    // Process manual attendance
    _processManualAttendance(student);
  }

  void _processManualAttendance(Map<String, String> student) async {
    try {
      // Check if already scanned (double-check)
      final alreadyScanned = await _attendanceLocalDataSource
          .isStudentScanned(widget.sessionId, student['id']!);
      
      if (alreadyScanned) {
        if (mounted) {
          setState(() => _isProcessing = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('تم تحضير ${student['name']} مسبقاً'),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }

      // Save attendance record to local database
      await _attendanceLocalDataSource.recordAttendance(
        sessionId: widget.sessionId,
        studentId: student['id']!,
        studentName: student['name']!,
        studentCode: student['code']!,
      );

      // Haptic feedback
      HapticFeedback.heavyImpact();

      if (mounted) {
        setState(() {
          _isProcessing = false;
          _showManualSearch = false;
          _searchController.clear();
          _searchResults = [];
        });
        
        // Show success animation
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => SuccessAnimation(
            message: 'تم تحضير ${student['name']}!',
            onComplete: null,
          ),
        );

        await Future.delayed(const Duration(milliseconds: 1500));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isProcessing = false);
        HapticFeedback.heavyImpact();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطأ: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}

