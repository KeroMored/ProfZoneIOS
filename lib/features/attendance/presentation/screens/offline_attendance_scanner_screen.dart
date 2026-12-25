// ignore_for_file: avoid_print, use_build_context_synchronously

import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../data/datasources/attendance_local_datasource.dart';
import 'attendance_list_screen.dart';
import '../../../../core/di/injection.dart';
import '../widgets/student_search_dialog.dart';

class OfflineAttendanceScannerScreen extends StatefulWidget {
  final String groupId;
  final String groupName;
  final String teacherId;
  final String? existingSessionId; // NEW: للحصص القديمة

  const OfflineAttendanceScannerScreen({
    super.key,
    required this.groupId,
    required this.groupName,
    required this.teacherId,
    this.existingSessionId, // NEW
  });

  @override
  State<OfflineAttendanceScannerScreen> createState() =>
      _OfflineAttendanceScannerScreenState();
}

class _OfflineAttendanceScannerScreenState
    extends State<OfflineAttendanceScannerScreen> {
  final MobileScannerController _scannerController = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );

  late final AttendanceLocalDataSource _localDataSource;
  String? _sessionId;

  int _attendanceCount = 0;
  bool _isProcessing = false;
  bool _isInitializing = true;
  List<Map<String, dynamic>> _cachedStudents = []; // قائمة الطلاب للبحث

  @override
  void initState() {
    super.initState();
    _localDataSource = getIt<AttendanceLocalDataSource>();
    
    print('🚀 Scanner initialized for group: ${widget.groupId}');
    
    // تحميل قائمة الطلاب للبحث
    _loadStudentsToCache();
    
    // إذا في session موجود، استخدمه مباشرة
    if (widget.existingSessionId != null) {
      print('✅ Using existing session: ${widget.existingSessionId}');
      _sessionId = widget.existingSessionId;
      _isInitializing = false;
      _loadLocalCount();
    } else {
      // خلاف ذلك، check للحصة النشطة
      print('🔍 Checking for active session...');
      _checkForActiveSession();
    }
  }

  Future<void> _loadStudentsToCache() async {
    try {
      print('📥 Loading students for on-device search...');

      // ✅ الشاشة دي هي اللي بتملّي الكاش بنفسها: get() الافتراضي بيقرا من
      // السيرفر لو فيه نت (وبيحفظ النتيجة في الكاش)، ولو مفيش نت بيرجع من
      // الكاش. قبل كده كانت بتقرا من الكاش بس، وكان لازم حد تاني يملّيه —
      // ولما قايمة الطلاب بقت صفحة صفحة مبقاش فيه حاجة بتملّيه لكل المجموعات.
      // كده البحث بالاسم شغال أوفلاين مهما كان الطريق اللي دخلت منه.
      final snapshot = await FirebaseFirestore.instance
          .collection('teacher_student_links')
          .where('groupId', isEqualTo: widget.groupId)
          .where('teacherId', isEqualTo: widget.teacherId)
          .get();
      
      if (snapshot.docs.isNotEmpty) {
        setState(() {
          _cachedStudents = snapshot.docs.map((doc) => doc.data()).toList();
        });
        print('✅ Loaded ${_cachedStudents.length} students from CACHE (0 reads)');
      } else {
        print('⚠️ Cache is empty - students need to be loaded first time online');
        setState(() {
          _cachedStudents = [];
        });
      }
    } catch (e) {
      print('❌ Error loading from cache: $e');
      setState(() {
        _cachedStudents = [];
      });
    }
  }

  Future<void> _checkForActiveSession() async {
    try {
      print('🔍 Checking for active session for group: ${widget.groupId}');
      
      // Check if there's an active session for this group TODAY
      final activeSession = await _localDataSource.getActiveSession(widget.groupId);

      if (activeSession != null) {
        print('✅ Found active session: ${activeSession.id}');
        
        if (!mounted) {
          print('⚠️ Widget not mounted, aborting');
          return;
        }
        
        // Check if this session still has unsynced records
        final count = await _localDataSource.getSessionAttendanceCount(activeSession.id);
        print('📊 Session has $count attendance records');
        
        // Resume session anyway (even if count = 0 after sync)
        setState(() {
          _sessionId = activeSession.id;
          _isInitializing = false;
        });
        
        await _loadLocalCount();
        print('✅ Scanner ready with existing session');
      } else {
        print('🆕 No active session found, creating new one');
        await _initSession();
      }
    } catch (e, stackTrace) {
      print('❌ Error in _checkForActiveSession: $e');
      print('Stack trace: $stackTrace');
      
      if (mounted) {
        setState(() => _isInitializing = false);
        _showMessage('❌ خطأ في بدء الحصة: ${e.toString()}', Colors.red);
        
        // Try to init new session as fallback
        Future.delayed(const Duration(seconds: 1), () {
          if (mounted && _sessionId == null) {
            _initSession();
          }
        });
      }
    }
  }

  Future<void> _initSession() async {
    try {
      print('🔄 Initializing session for group: ${widget.groupId}');
      _sessionId = await _localDataSource.createOrResumeSession(
        groupId: widget.groupId,
        groupName: widget.groupName,
        teacherId: widget.teacherId,
        sessionDate: DateTime.now(),
      );
      
      print('✅ Session initialized: $_sessionId');
      
      if (mounted) {
        setState(() => _isInitializing = false);
        await _loadLocalCount();
      }
    } catch (e) {
      print('❌ Error initializing session: $e');
      if (mounted) {
        setState(() => _isInitializing = false);
        _showMessage('❌ خطأ في إنشاء الحصة', Colors.red);
      }
    }
  }

  Future<void> _loadLocalCount() async {
    if (_sessionId == null) return;
    
    try {
      final count = await _localDataSource.getSessionAttendanceCount(_sessionId!);
      if (mounted) {
        setState(() {
          _attendanceCount = count;
        });
      }
    } catch (e) {
      print('⚠️ Error loading local count: $e');
      // Silent fail for count loading - just set to 0
      if (mounted) {
        setState(() {
          _attendanceCount = 0;
        });
      }
    }
  }

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  Future<void> _showStudentSearchDialog() async {
    if (_cachedStudents.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚠️ قائمة الطلاب غير متوفرة. حاول مرة أخرى'),
          backgroundColor: Colors.orange,
        ),
      );
      // حاول تحميل الطلاب
      await _loadStudentsToCache();
      return;
    }

    await showDialog(
      context: context,
      builder: (context) => StudentSearchDialog(
        students: _cachedStudents,
        onStudentSelected: _markAttendanceManually,
      ),
    );
  }

  Future<void> _markAttendanceManually(Map<String, dynamic> student) async {
    if (_isProcessing) {
      print('⚠️ Already processing attendance');
      return;
    }

    if (_sessionId == null) {
      print('❌ No active session');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('❌ لا توجد حصة نشطة'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isProcessing = true);

    try {
      final studentId = student['studentId'] as String;
      final studentName = student['studentName'] as String;
      final studentCode = student['studentCode'] as String? ?? '';

      print('👤 Manual attendance for: $studentName ($studentId)');

      // حفظ السجل في الـ local database
      await _localDataSource.recordAttendance(
        sessionId: _sessionId!,
        studentId: studentId,
        studentName: studentName,
        studentCode: studentCode,
      );

      // تحديث العداد
      await _loadLocalCount();

      if (mounted) {
        HapticFeedback.mediumImpact();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('✅ تم تحضير $studentName'),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      print('❌ Error in manual attendance: $e');
      if (mounted) {
        HapticFeedback.heavyImpact();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ خطأ في التحضير: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isInitializing) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: const Center(
          child: CircularProgressIndicator(color: Colors.white),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        toolbarHeight: context.isMobile ? context.h(8) : context.h(7),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.groupName,
              style: TextStyle(fontSize: context.isMobile ? context.f(4) : context.f(3.5)),
            ),
            Text(
              DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()),
              style: TextStyle(fontSize: context.isMobile ? context.f(3) : context.f(2.5), color: Colors.white70),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.search, size: context.isMobile ? context.icon(6) : context.icon(5)),
            onPressed: _showStudentSearchDialog,
            tooltip: 'بحث عن طالب',
          ),
          IconButton(
            icon: Icon(Icons.close, size: context.isMobile ? context.icon(6) : context.icon(5)),
            onPressed: () => Navigator.pop(context),
            tooltip: 'حفظ وخروج',
          ),
        ],
      ),
      body: Stack(
        children: [
          // QR Scanner
          MobileScanner(
            controller: _scannerController,
            onDetect: _onQRDetected,
          ),

          // Overlay
          _buildOverlay(),

          // Counter
          Positioned(
            top: 20,
            left: 0,
            right: 0,
            child: _buildCounter(),
          ),

          // Bottom Buttons
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _buildBottomButtons(),
          ),
        ],
      ),
    );
  }

  Widget _buildOverlay() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.transparent,
        border: Border.all(color: Colors.white.withValues(alpha: 0.5), width: 2),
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
    );
  }

  Widget _buildCounter() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 32),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.green,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.check_circle, color: Colors.white),
          const SizedBox(width: 12),
          Text(
            'تم تحضير $_attendanceCount طالب',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomButtons() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.8),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ElevatedButton.icon(
              onPressed: _showAttendanceList,
              icon: const Icon(Icons.list),
              label: const Text('عرض الحضور الكامل'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 50),
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _attendanceCount > 0 ? _syncAttendance : null,
              icon: const Icon(Icons.cloud_upload),
              label: const Text('مزامنة الآن'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 50),
                backgroundColor: _attendanceCount > 0 ? Colors.green : Colors.grey,
                foregroundColor: Colors.white,
                disabledBackgroundColor: Colors.grey,
                disabledForegroundColor: Colors.white70,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _onQRDetected(BarcodeCapture capture) async {
    if (_isProcessing) return;

    final List<Barcode> barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;

    final String? code = barcodes.first.rawValue;
    if (code == null || code.isEmpty) return;

    setState(() => _isProcessing = true);

    try {
      // Parse QR Code (format: studentId|studentName|studentCode)
      final parts = code.split('|');
      if (parts.length >= 3) {
        final studentId = parts[0];
        final studentName = parts[1];
        final studentCode = parts[2];

        // Guard against null session
        if (_sessionId == null) {
          print('❌ Session is null');
          _showMessage('❌ خطأ - لا توجد حصة نشطة', Colors.red);
          setState(() => _isProcessing = false);
          return;
        }

        // Check if already scanned
        final exists = await _localDataSource.isStudentScanned(
          _sessionId!,
          studentId,
        );

        if (exists) {
          _showMessage('⚠️ $studentName تم تسجيل حضوره مسبقاً', Colors.orange);
        } else {
          // Save to SQLite
          await _localDataSource.recordAttendance(
            sessionId: _sessionId!,
            studentId: studentId,
            studentName: studentName,
            studentCode: studentCode,
          );

          // Update UI
          await _loadLocalCount();

          // Success feedback
          HapticFeedback.mediumImpact();
          _showMessage('✓ $studentName - تم التسجيل', Colors.green);
        }
      } else {
        print('⚠️ Invalid QR code format: $code');
        _showMessage('❌ رمز QR غير صحيح', Colors.red);
      }
    } catch (e, stackTrace) {
      print('❌ Error in _onQRDetected: $e');
      print('Stack trace: $stackTrace');
      _showMessage('❌ خطأ في قراءة الكود', Colors.red);
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  void _showMessage(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showAttendanceList() {
    if (!mounted || _sessionId == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AttendanceListScreen(
          sessionId: _sessionId!,
          groupName: widget.groupName,
        ),
      ),
    );
  }

  Future<void> _syncAttendance() async {
    if (!mounted || _sessionId == null) return;
    
    // Show loading dialog
    final dialogContext = context;
    showDialog(
      context: dialogContext,
      barrierDismissible: false,
      builder: (context) => WillPopScope(
        onWillPop: () async => false,
        child: const Center(
          child: Card(
            child: Padding(
              padding: EdgeInsets.all(20.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('جاري المزامنة...'),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    try {
      // Sync to Firestore
      await _localDataSource.syncSession(_sessionId!);

      // Close loading dialog safely
      if (mounted && Navigator.canPop(dialogContext)) {
        Navigator.pop(dialogContext);
      }
      
      if (!mounted) return;
      
      // Reload count (will be 0 after successful sync because records are deleted)
      await _loadLocalCount();
      
      // Show success message
      if (mounted) {
        _showMessage('✓ تم المزامنة بنجاح', Colors.green);
        
        // Optional: Navigate back after sync
        // Uncomment if you want to close scanner after sync
        // Future.delayed(const Duration(seconds: 1), () {
        //   if (mounted) Navigator.pop(context);
        // });
      }
    } catch (e) {
      print('❌ Sync error: $e');
      
      // Close loading dialog safely
      if (mounted && Navigator.canPop(dialogContext)) {
        Navigator.pop(dialogContext);
      }
      
      if (!mounted) return;
      
      _showMessage('❌ فشل المزامنة - سيتم المحاولة لاحقاً', Colors.red);
    }
  }
}

