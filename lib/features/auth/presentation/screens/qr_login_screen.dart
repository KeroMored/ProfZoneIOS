import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../config/theme/app_colors.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';

class QRLoginScreen extends StatefulWidget {
  const QRLoginScreen({super.key});

  @override
  State<QRLoginScreen> createState() => _QRLoginScreenState();
}

class _QRLoginScreenState extends State<QRLoginScreen> with WidgetsBindingObserver {
  MobileScannerController? _controller;
  bool _isProcessing = false;
  bool _isCameraInitialized = false;
  bool _permissionDenied = false;
  bool _isRequestingPermission = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _requestCameraPermission();
  }

  Future<void> _requestCameraPermission() async {
    setState(() {
      _isRequestingPermission = true;
      _permissionDenied = false;
    });

    final status = await Permission.camera.request();
    
    if (status.isGranted) {
      debugPrint('✅ Camera permission granted');
      _initializeCamera();
    } else if (status.isDenied) {
      debugPrint('❌ Camera permission denied');
      setState(() {
        _permissionDenied = true;
        _isRequestingPermission = false;
      });
    } else if (status.isPermanentlyDenied) {
      debugPrint('❌ Camera permission permanently denied');
      setState(() {
        _permissionDenied = true;
        _isRequestingPermission = false;
      });
    }
  }

  void _initializeCamera() {
    _controller = MobileScannerController(
      formats: [BarcodeFormat.qrCode],
      facing: CameraFacing.back,
      detectionSpeed: DetectionSpeed.normal,
    );
    
    setState(() {
      _isRequestingPermission = false;
    });
    
    // Start camera and listen for initialization
    _controller!.start().then((_) {
      if (mounted) {
        setState(() {
          _isCameraInitialized = true;
        });
        debugPrint('✅ Camera initialized successfully');
      }
    }).catchError((error) {
      if (mounted) {
        setState(() {
          _isCameraInitialized = false;
          _permissionDenied = true;
        });
        debugPrint('❌ Camera initialization error: $error');
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_controller == null) return;
    
    // Handle app lifecycle for camera
    if (!_controller!.value.isRunning) {
      if (state == AppLifecycleState.resumed) {
        _controller!.start();
      }
    } else {
      if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
        _controller!.stop();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  void _handleQRCode(String? qrCode) {
    if (qrCode == null || qrCode.trim().isEmpty || _isProcessing) return;

    setState(() {
      _isProcessing = true;
    });

    debugPrint('📱 QR Login Screen - Scanned QR Code: "$qrCode"');
    
    // Stop camera to prevent multiple scans
    _controller?.stop();
    
    context.read<AuthCubit>().signInWithQRCode(qrCode);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.close, color: Colors.white),
        ),
        title: const Text(
          'مسح QR Code',
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: BlocConsumer<AuthCubit, AuthState>(
        listener: (context, state) {
          if (state is AuthAuthenticated) {
            if (state.user.isStudent) {
              // Navigate to student home with user data
              context.go('/student-home', extra: state.user);
            }
          } else if (state is AuthError) {
            setState(() {
              _isProcessing = false;
            });

            // Restart camera after error
            if (_isCameraInitialized && _controller != null && !_controller!.value.isRunning) {
              _controller!.start();
            }

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppColors.error,
                duration: const Duration(seconds: 3),
              ),
            );
          }
        },
        builder: (context, state) {
          // Show permission request screen
          if (_isRequestingPermission) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'جاري طلب إذن الكاميرا...',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            );
          }
          
          // Show permission denied screen
          if (_permissionDenied) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.camera_alt_outlined,
                      color: Colors.red,
                      size: 80,
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'إذن الكاميرا مطلوب',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'للمسح الضوئي لـ QR Code، يحتاج التطبيق إلى إذن الوصول للكاميرا',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 16,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 32),
                    ElevatedButton.icon(
                      onPressed: () async {
                        final status = await Permission.camera.status;
                        if (status.isPermanentlyDenied) {
                          // Open app settings
                          openAppSettings();
                        } else {
                          // Request permission again
                          _requestCameraPermission();
                        }
                      },
                      icon: const Icon(Icons.settings),
                      label: const Text('السماح بإذن الكاميرا'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 32,
                          vertical: 16,
                        ),
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextButton.icon(
                      onPressed: () => context.pop(),
                      icon: const Icon(Icons.arrow_back),
                      label: const Text('رجوع'),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
          
          return Stack(
            children: [
              // QR Scanner with error handling
              _controller == null || !_isCameraInitialized
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'جاري تشغيل الكاميرا...',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    )
                  : MobileScanner(
                      controller: _controller!,
                      errorBuilder: (context, error, child) {
                        String errorMessage = 'خطأ في الكاميرا';
                        String errorDetails = 'تأكد من منح التطبيق إذن الوصول للكاميرا من إعدادات الهاتف';
                        
                        if (error.errorCode == MobileScannerErrorCode.permissionDenied) {
                          errorMessage = 'تم رفض إذن الكاميرا';
                          errorDetails = 'يرجى السماح للتطبيق بالوصول للكاميرا من:\nالإعدادات > التطبيقات > ProfZone > الأذونات';
                        } else if (error.errorCode == MobileScannerErrorCode.unsupported) {
                          errorMessage = 'الكاميرا غير مدعومة';
                          errorDetails = 'جهازك لا يدعم وظيفة مسح QR Code';
                        }
                        
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.error_outline,
                                  color: Colors.red,
                                  size: 72,
                                ),
                                const SizedBox(height: 24),
                                Text(
                                  errorMessage,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  errorDetails,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 15,
                                    height: 1.5,
                                  ),
                                ),
                                const SizedBox(height: 32),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    ElevatedButton.icon(
                                      onPressed: () {
                                        // Try to restart camera
                                        _controller?.stop();
                                        _controller?.start();
                                      },
                                      icon: const Icon(Icons.refresh),
                                      label: const Text('إعادة المحاولة'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.primary,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 24,
                                          vertical: 12,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    ElevatedButton.icon(
                                      onPressed: () => context.pop(),
                                      icon: const Icon(Icons.arrow_back),
                                      label: const Text('رجوع'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.textPrimary,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 24,
                                          vertical: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                      onDetect: (capture) {
                        if (_isProcessing) return;
                        
                        final List<Barcode> barcodes = capture.barcodes;
                        for (final barcode in barcodes) {
                          _handleQRCode(barcode.rawValue);
                          break;
                        }
                      },
                    ),

              // Overlay with instructions
              Positioned(
                bottom: 100,
                left: 0,
                right: 0,
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 24),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Text(
                    'ضع الـ QR Code في المنتصف للمسح',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),

              // Scanning Frame
              Center(
                child: Container(
                  width: 250,
                  height: 250,
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: _isProcessing ? AppColors.success : Colors.white,
                      width: 3,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),

              // Loading Indicator
              if (_isProcessing || state is AuthLoading)
                Container(
                  color: Colors.black.withValues(alpha: 0.7),
                  child: const Center(
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

