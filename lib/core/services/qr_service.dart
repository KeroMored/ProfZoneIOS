import 'dart:typed_data';

import 'package:qr_flutter/qr_flutter.dart';
import 'package:flutter/material.dart';
import 'dart:ui' as ui;

import '../utils/logger.dart';

class QrService {
  Future<Uint8List?> generateQrImage({
    required String data,
    int size = 300,
    Color? foregroundColor,
    Color? backgroundColor,
  }) async {
    try {
      final qrPainter = QrPainter(
        data: data,
        version: QrVersions.auto,
        eyeStyle: QrEyeStyle(
          eyeShape: QrEyeShape.square,
          color: foregroundColor ?? Colors.black,
        ),
        dataModuleStyle: QrDataModuleStyle(
          dataModuleShape: QrDataModuleShape.square,
          color: foregroundColor ?? Colors.black,
        ),
        gapless: true,
      );

      final pictureRecorder = ui.PictureRecorder();
      final canvas = Canvas(pictureRecorder);
      qrPainter.paint(canvas, Size(size.toDouble(), size.toDouble()));
      final picture = pictureRecorder.endRecording();
      final image = await picture.toImage(size, size);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);

      if (byteData == null) return null;
      
      AppLogger.info('QR code generated successfully');
      return byteData.buffer.asUint8List();
    } catch (e) {
      AppLogger.error('Failed to generate QR code', e);
      return null;
    }
  }

  String generateLoginQrData({
    required String userId,
    required String userType,
    required int timestamp,
  }) {
    return 'mallawi_login:$userId:$userType:$timestamp';
  }

  String generateAttendanceQrData({
    required String sessionId,
    required String teacherId,
    required int timestamp,
  }) {
    return 'mallawi_attendance:$sessionId:$teacherId:$timestamp';
  }

  ({String? type, Map<String, String>? data}) parseQrData(String qrData) {
    try {
      final parts = qrData.split(':');
      if (parts.isEmpty) return (type: null, data: null);

      final type = parts[0];
      final data = <String, String>{};

      if (type == 'mallawi_login' && parts.length >= 4) {
        data['userId'] = parts[1];
        data['userType'] = parts[2];
        data['timestamp'] = parts[3];
      } else if (type == 'mallawi_attendance' && parts.length >= 4) {
        data['sessionId'] = parts[1];
        data['teacherId'] = parts[2];
        data['timestamp'] = parts[3];
      }

      return (type: type, data: data);
    } catch (e) {
      AppLogger.error('Failed to parse QR data', e);
      return (type: null, data: null);
    }
  }

  bool validateQrTimestamp(String timestamp, {int validityMinutes = 5}) {
    try {
      final qrTimestamp = int.parse(timestamp);
      final now = DateTime.now().millisecondsSinceEpoch;
      final difference = now - qrTimestamp;
      final minutes = difference / (1000 * 60);

      return minutes <= validityMinutes;
    } catch (e) {
      AppLogger.error('Failed to validate QR timestamp', e);
      return false;
    }
  }
}
