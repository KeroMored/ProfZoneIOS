// ignore_for_file: avoid_print

import 'package:flutter/material.dart';
import 'package:profzone/features/auth/presentation/cubit/auth_cubit.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/di/injection.dart';
import '../cubit/qr_login_cubit.dart';
import '../cubit/qr_login_state.dart';
import '../widgets/qr_scanner_overlay.dart';

class QRScannerScreen extends StatefulWidget {
  final String? returnRoute;
  final Map<String, dynamic>? returnExtra;
  
  const QRScannerScreen({
    super.key,
    this.returnRoute,
    this.returnExtra,
  });

  @override
  State<QRScannerScreen> createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends State<QRScannerScreen> {
  final MobileScannerController cameraController = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: [BarcodeFormat.qrCode],
  );

  bool isProcessing = false;

  @override
  void dispose() {
    cameraController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => QRLoginCubit(
        repository: getIt(),
        localDataSource: getIt(),
      ),
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          toolbarHeight: context.isMobile ? context.h(7) : context.h(6),
          leading: IconButton(
            icon: Icon(
              Icons.close,
              color: Colors.white,
              size: context.isMobile ? context.icon(6.5) : context.icon(5.5),
            ),
            onPressed: () => context.pop(),
          ),
          title: Text(
            'Scan QR Code',
            style: TextStyle(
              color: Colors.white,
              fontSize: context.isMobile ? context.f(4.5) : context.f(4),
            ),
          ),
          actions: [
            IconButton(
              icon: ValueListenableBuilder(
                valueListenable: cameraController,
                builder: (context, state, child) {
                  if (!state.isInitialized || !state.isRunning) {
                    return Icon(
                      Icons.flash_off,
                      color: Colors.white,
                      size: context.isMobile ? context.icon(6) : context.icon(5),
                    );
                  }
                  switch (state.torchState) {
                    case TorchState.off:
                      return Icon(
                        Icons.flash_off,
                        color: Colors.white,
                        size: context.isMobile ? context.icon(6) : context.icon(5),
                      );
                    case TorchState.on:
                      return Icon(
                        Icons.flash_on,
                        color: Colors.white,
                        size: context.isMobile ? context.icon(6) : context.icon(5),
                      );
                    default:
                      return Icon(
                        Icons.flash_off,
                        color: Colors.white,
                        size: context.isMobile ? context.icon(6) : context.icon(5),
                      );
                  }
                },
              ),
              onPressed: () => cameraController.toggleTorch(),
            ),
            IconButton(
              icon: Icon(
                Icons.flip_camera_ios,
                color: Colors.white,
                size: context.isMobile ? context.icon(6) : context.icon(5),
              ),
              onPressed: () => cameraController.switchCamera(),
            ),
          ],
        ),
        body: BlocListener<QRLoginCubit, QRLoginState>(
          listener: (context, state) {
            print('🔔 QR Login State Changed: ${state.runtimeType}');
            
            if (state is QRLoginSuccess) {
              print('✅ QR Login Success! User: ${state.user.name}');
              
              // Stop camera first
              try {
                cameraController.stop();
                print('📷 Camera stopped successfully');
              } catch (e) {
                print('⚠️ Error stopping camera: $e');
              }
              
              // ✅ Update AuthCubit FIRST, then navigate
              try {
                // Get AuthCubit instance
                final authCubit = context.read<AuthCubit>();
                print('✅ Calling checkAuthStatus...');
                authCubit.checkAuthStatus();
                print('✅ checkAuthStatus called');
                
                // Wait a bit for auth state to update, then navigate
                Future.delayed(const Duration(milliseconds: 500), () {
                  if (mounted) {
                    try {
                      print('🚀 Navigating to student home...');
                      context.go('/student-home', extra: state.user);
                    } catch (e) {
                      print('❌ Navigation error: $e');
                      try {
                        context.go('/student-home');
                      } catch (e2) {
                        print('❌ Fallback navigation also failed: $e2');
                      }
                    }
                  }
                });
              } catch (e) {
                print('⚠️ Error with AuthCubit: $e');
                // Navigate anyway
                Future.delayed(const Duration(milliseconds: 300), () {
                  if (mounted) {
                    try {
                      context.go('/student-home', extra: state.user);
                    } catch (e) {
                      context.go('/student-home');
                    }
                  }
                });
              }
            } else if (state is QRLoginError) {
              print('❌ QR Login Error: ${state.message}');
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(state.message),
                    backgroundColor: Colors.red,
                    duration: const Duration(seconds: 4),
                  ),
                );
              }
              setState(() => isProcessing = false);
            } else if (state is QRCodeValidated) {
              print('✅ QR Code Validated: ${state.student.name}');
              setState(() => isProcessing = false);
              _showStudentConfirmation(context, state.student.name);
            }
          },
          child: BlocBuilder<QRLoginCubit, QRLoginState>(
            builder: (context, state) {
              return Stack(
                children: [
                  MobileScanner(
                    controller: cameraController,
                    onDetect: (capture) {
                      if (isProcessing) {
                        print('⏳ Already processing QR code, skipping...');
                        return;
                      }

                      final List<Barcode> barcodes = capture.barcodes;
                      print('📷 Detected ${barcodes.length} barcodes');
                      
                      for (final barcode in barcodes) {
                        if (barcode.rawValue != null) {
                          print('🔍 QR Code Value: ${barcode.rawValue}');
                          setState(() => isProcessing = true);
                          
                          try {
                            context.read<QRLoginCubit>().signInWithQRCode(
                                  barcode.rawValue!,
                                );
                            print('✅ signInWithQRCode called successfully');
                          } catch (e, stackTrace) {
                            print('❌ Error calling signInWithQRCode: $e');
                            print('Stack trace: $stackTrace');
                            setState(() => isProcessing = false);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('خطأ في مسح الكود: $e'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          }
                          break;
                        }
                      }
                    },
                  ),
                  const QRScannerOverlay(),
                  if (state is QRLoginLoading)
                    Container(
                      color: Colors.black54,
                      child: const Center(
                        child: CircularProgressIndicator(
                          color: Colors.white,
                        ),
                      ),
                    ),
                  Positioned(
                    bottom: context.h(5),
                    left: 0,
                    right: 0,
                    child: Column(
                      children: [
                        Text(
                          'Align QR code within the frame',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: context.isMobile ? context.f(4) : context.f(3.5),
                          ),
                        ),
                      
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _showStudentConfirmation(BuildContext context, String studentName) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          'Confirm Login',
          style: TextStyle(
            fontSize: context.isMobile ? context.f(4.5) : context.f(4),
          ),
        ),
        content: Text(
          'Login as $studentName?',
          style: TextStyle(
            fontSize: context.isMobile ? context.f(3.75) : context.f(3.2),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              setState(() => isProcessing = false);
            },
            child: Text(
              'Cancel',
              style: TextStyle(
                fontSize: context.isMobile ? context.f(3.75) : context.f(3.2),
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
            },
            child: Text(
              'Confirm',
              style: TextStyle(
                fontSize: context.isMobile ? context.f(3.75) : context.f(3.2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

