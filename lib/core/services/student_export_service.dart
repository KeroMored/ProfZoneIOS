import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'dart:ui' as ui;

/// خدمة تصدير بيانات الطلاب إلى PDF أو Excel
class StudentExportService {
  
  /// توليد PDF يحتوي على QR codes للطلاب
  /// كل صفحة تحتوي على: QR code + اسم الطالب + لوجو ProfZone
  static Future<File> generateStudentQRCodesPDF({
    required List<StudentExportData> students,
    required String groupName,
  }) async {
    print('📄 Starting PDF generation for ${students.length} students');
    
    if (students.isEmpty) {
      throw Exception('No students provided for PDF generation');
    }

    final pdf = pw.Document();
    
    // تحميل الخط العربي Noto Sans Arabic (أفضل دعم للعربي)
    pw.Font? arabicFontBold;
    try {
      final fontBoldData = await rootBundle.load('assets/fonts/NotoSansArabic_Condensed-Bold.ttf');
      arabicFontBold = pw.Font.ttf(fontBoldData);
      
      print('✅ Noto Sans Arabic font loaded successfully');
    } catch (e) {
      print('❌ Could not load Noto Sans Arabic font: $e');
      throw Exception('Failed to load NotoSansArabic_Condensed-Bold.ttf. Make sure it exists in assets/fonts/');
    }
    
    // تحميل صورة الكارنيه كـ template
    pw.ImageProvider? cardTemplate;
    try {
      final cardData = await rootBundle.load('assets/images/studentCard.png');
      cardTemplate = pw.MemoryImage(cardData.buffer.asUint8List());
      print('✅ Student card template loaded successfully');
    } catch (e) {
      print('❌ Could not load student card template: $e');
      throw Exception('Failed to load student card template. Make sure studentCard.png exists in assets/images/');
    }

    // إنشاء صفحة لكل طالب
    int successCount = 0;
    int failCount = 0;
    
    for (final student in students) {
      try {
        // توليد QR code للطالب - نفس الفورمات بتاع صفحة الطالب
        final qrData = '${student.studentId}|${student.studentName}|${student.studentCode}';
        
        print('🔄 Generating QR for: ${student.studentName} (Data: $qrData)');
        final qrImage = await _generateQRImageBytes(qrData);
        
        if (qrImage.isEmpty) {
          print('⚠️ Empty QR image for ${student.studentName}');
          failCount++;
          continue;
        }
        
        pdf.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            margin: pw.EdgeInsets.all(40), // margin حوالين الكارنيه
            build: (pw.Context context) {
              return pw.Stack(
                children: [
                  // الصورة الأساسية للكارنيه (background)
                  pw.Positioned.fill(
                    child: pw.Image(
                      cardTemplate!,
                      fit: pw.BoxFit.contain,
                    ),
                  ),
                  
                  // اسم الطالب - فوق كود الطالب بشوية (على الكارنيه)
                  // المساحة: 60% من العرض (نسيب 20% من كل ناحية)
                  pw.Positioned(
                    top: 320,
                    left: 0,
                    right: 0,
                    child: pw.Center(
                      child: pw.Container(
                        width: 300, // 60% تقريباً من عرض الكارنيه
                        child: pw.Text(
                          student.studentName,
                          style: pw.TextStyle(
                            fontSize: 24,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.black,
                            font: arabicFontBold,
                            lineSpacing: -2, // مسافة سالبة بين السطرين
                            height: 0.85, // ارتفاع السطر - أقل من 1 يقرب السطور من بعض
                          ),
                          textAlign: pw.TextAlign.center,
                          textDirection: pw.TextDirection.rtl,
                          maxLines: 2, // لو الاسم طويل ينزل سطر تاني
                        ),
                      ),
                    ),
                  ),
                  
                  // كود الطالب - نزلناه لتحت شوية
                  pw.Positioned(
                    top: 430,
                    left: 60,
                    right: 60,
                    child: pw.Text(
                      student.studentCode,
                      style: pw.TextStyle(
                        fontSize: 28,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColor.fromHex('#ec8345'),
                        font: arabicFontBold,
                        letterSpacing: 4,
                      ),
                      textAlign: pw.TextAlign.center,
                    ),
                  ),
                  
                  // QR Code - صغرناه ونزلناه لتحت وجيبناه يمين شوية
                  pw.Positioned(
                    top: 490, // نزلناه لتحت شوية
                    left: 180, // جيبناه يمين شوية (كان 150)
                    child: pw.Container(
                      width: 140, // صغرناه (كان 160)
                      height: 140, // صغرناه (كان 160)
                      child: pw.Image(
                        pw.MemoryImage(qrImage),
                        fit: pw.BoxFit.contain,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        );
        
        successCount++;
        print('✅ Page created for: ${student.studentName}');
      } catch (e, stackTrace) {
        print('❌ Failed to create page for ${student.studentName}: $e');
        print('Stack trace: $stackTrace');
        failCount++;
      }
    }

    print('📊 PDF Generation Summary: Success=$successCount, Failed=$failCount');
    
    if (successCount == 0) {
      throw Exception('Failed to generate any QR codes. All ${students.length} students failed.');
    }

    // حفظ PDF
    final directory = await getApplicationDocumentsDirectory();
    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final fileName = 'QR_Codes_${groupName.replaceAll(' ', '_')}_$timestamp.pdf';
    final file = File('${directory.path}/$fileName');
    
    print('💾 Saving PDF to: ${file.path}');
    final pdfBytes = await pdf.save();
    await file.writeAsBytes(pdfBytes);
    
    print('✅ PDF saved successfully: ${file.path} (${pdfBytes.length} bytes)');
    
    if (failCount > 0) {
      print('⚠️ Warning: $failCount students failed to generate');
    }
    
    return file;
  }

  /// توليد QR code لطالب واحد
  static Future<File> generateSingleStudentQRCodePDF({
    required StudentExportData student,
  }) async {
    return generateStudentQRCodesPDF(
      students: [student],
      groupName: student.groupName,
    );
  }

  /// توليد صورة QR code كـ bytes
  static Future<Uint8List> _generateQRImageBytes(String data) async {
    try {
      // Validate QR data first
      if (data.isEmpty) {
        throw Exception('QR data is empty');
      }

      final qrValidationResult = QrValidator.validate(
        data: data,
        version: QrVersions.auto,
        errorCorrectionLevel: QrErrorCorrectLevel.H,
      );

      if (qrValidationResult.status != QrValidationStatus.valid) {
        print('❌ QR validation failed: ${qrValidationResult.status}');
        throw Exception('QR validation failed: ${qrValidationResult.status}');
      }

      final qrCode = qrValidationResult.qrCode;
      if (qrCode == null) {
        throw Exception('QR code is null after validation');
      }

      final painter = QrPainter.withQr(
        qr: qrCode,
        gapless: true,
        color: const Color(0xFF000000),
        emptyColor: const Color(0xFFFFFFFF),
      );

      // رسم QR code على canvas - حجم متوسط لجودة كويسة وسرعة أحسن
      final size = 512.0; // حجم متوسط - كفاية جداً للـ QR code
      final pictureRecorder = ui.PictureRecorder();
      final canvas = Canvas(pictureRecorder);
      
      // رسم خلفية بيضاء أولاً
      final paint = Paint()..color = const Color(0xFFFFFFFF);
      canvas.drawRect(Rect.fromLTWH(0, 0, size, size), paint);
      
      // رسم QR code
      painter.paint(canvas, Size(size, size));
      
      final picture = pictureRecorder.endRecording();
      final image = await picture.toImage(size.toInt(), size.toInt());
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      
      if (byteData == null) {
        throw Exception('Failed to convert QR code to bytes');
      }
      
      final bytes = byteData.buffer.asUint8List();
      print('✅ QR code generated successfully: ${bytes.length} bytes');
      return bytes;
    } catch (e, stackTrace) {
      print('❌ Error generating QR code: $e');
      print('Stack trace: $stackTrace');
      // في حالة الفشل، نرمي exception بدل ما نرجع array فارغ
      rethrow;
    }
  }

  /// تصدير بيانات الطلاب إلى Excel
  static Future<File> generateStudentsExcel({
    required List<StudentExportData> students,
    required String groupName,
  }) async {
    final excel = Excel.createExcel();
    final sheet = excel['بيانات الطلاب'];

    // تنسيق العنوان
    final headerStyle = CellStyle(
      bold: true,
      fontSize: 12,
      backgroundColorHex: ExcelColor.fromHexString('#4285F4'),
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
    );

    // العناوين
    final headers = [
      'الاسم',
      'كود الطالب',
      'التليفون',
      'ولي الأمر',
      'الصف الدراسي',
      'المجموعة',
      'إجمالي الحصص',
      'حاضر',
      'غائب',
      'متأخر',
      'نسبة الحضور %',
    ];

    for (int i = 0; i < headers.length; i++) {
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0),
      );
      cell.value = TextCellValue(headers[i]);
      cell.cellStyle = headerStyle;
    }

    // صف معلومات المجموعة
    sheet.merge(
      CellIndex.indexByString('A2'),
      CellIndex.indexByString('K2'),
    );
    final groupInfoCell = sheet.cell(CellIndex.indexByString('A2'));
    groupInfoCell.value = TextCellValue(
      'المجموعة: $groupName | التاريخ: ${DateFormat('yyyy-MM-dd').format(DateTime.now())}',
    );
    groupInfoCell.cellStyle = CellStyle(
      bold: true,
      fontSize: 11,
      backgroundColorHex: ExcelColor.fromHexString('#E8F0FE'),
      horizontalAlign: HorizontalAlign.Center,
    );

    // إضافة بيانات الطلاب
    int rowIndex = 3;
    for (final student in students) {
      final rowData = [
        student.studentName,
        student.studentCode,
        student.studentPhone,
        student.parentPhone,
        student.studentGrade,
        student.groupName,
        student.totalSessions.toString(),
        student.presentCount.toString(),
        student.absentCount.toString(),
        student.lateCount.toString(),
        '${student.attendanceRate.toStringAsFixed(1)}%',
      ];

      for (int i = 0; i < rowData.length; i++) {
        final cell = sheet.cell(
          CellIndex.indexByColumnRow(columnIndex: i, rowIndex: rowIndex),
        );
        cell.value = TextCellValue(rowData[i]);

        // لون متبادل للصفوف
        if (rowIndex % 2 == 0) {
          cell.cellStyle = CellStyle(
            backgroundColorHex: ExcelColor.fromHexString('#F9F9F9'),
          );
        }
      }

      rowIndex++;
    }

    // صف الملخص
    rowIndex++;
    final summaryRow = rowIndex;
    sheet.merge(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: summaryRow),
      CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: summaryRow),
    );

    final summaryCell = sheet.cell(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: summaryRow),
    );
    summaryCell.value = TextCellValue('إجمالي عدد الطلاب: ${students.length}');
    summaryCell.cellStyle = CellStyle(
      bold: true,
      fontSize: 11,
      backgroundColorHex: ExcelColor.fromHexString('#E8F0FE'),
      horizontalAlign: HorizontalAlign.Center,
    );

    // حفظ الملف
    final directory = await getApplicationDocumentsDirectory();
    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final fileName = 'طلاب_${groupName.replaceAll(' ', '_')}_$timestamp.xlsx';
    final filePath = '${directory.path}/$fileName';

    final file = File(filePath);
    final bytes = excel.encode();

    if (bytes != null) {
      await file.writeAsBytes(bytes);
      return file;
    } else {
      throw Exception('فشل في إنشاء ملف Excel');
    }
  }

  /// مشاركة ملف
  static Future<void> shareFile(File file, {String? subject, String? text}) async {
    await Share.shareXFiles(
      [XFile(file.path)],
      subject: subject,
      text: text,
    );
  }
}

/// بيانات الطالب للتصدير
class StudentExportData {
  final String studentId;
  final String studentName;
  final String studentCode;
  final String studentPhone;
  final String parentPhone;
  final String studentGrade;
  final String groupName;
  final int totalSessions;
  final int presentCount;
  final int absentCount;
  final int lateCount;
  final double attendanceRate;

  const StudentExportData({
    required this.studentId,
    required this.studentName,
    this.studentCode = '',
    this.studentPhone = '',
    this.parentPhone = '',
    this.studentGrade = '',
    this.groupName = '',
    this.totalSessions = 0,
    this.presentCount = 0,
    this.absentCount = 0,
    this.lateCount = 0,
    this.attendanceRate = 0.0,
  });
}
