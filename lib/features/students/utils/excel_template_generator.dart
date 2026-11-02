import 'dart:io';
import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';

/// مولد قالب Excel لاستيراد الطلاب
/// القالب يحتوي على الأعمدة المطلوبة فقط بترتيب محدد
class ExcelTemplateGenerator {
  /// توليد قالب Excel فارغ مع الأعمدة المطلوبة
  static Future<File> generateTemplate() async {
    final excel = Excel.createExcel();
    final sheet = excel['الطلاب'];

    // تنسيق الheader
    final headerStyle = CellStyle(
      bold: true,
      fontSize: 12,
      backgroundColorHex: ExcelColor.fromHexString('#4285F4'),
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
    );

    // الأعمدة المطلوبة بالترتيب
    final headers = [
      'الاسم *',
      'رقم التليفون',
      'رقم ولي الأمر',
      'كود الطالب',
      'الصف',
    ];

    // إضافة الheaders
    for (int i = 0; i < headers.length; i++) {
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0),
      );
      cell.value = TextCellValue(headers[i]);
      cell.cellStyle = headerStyle;
    }

    // إضافة صف مثال (اختياري)
    final exampleData = [
      'محمد أحمد',
      '01012345678',
      '01098765432',
      '100000',
      'الصف الأول الثانوي',
    ];

    for (int i = 0; i < exampleData.length; i++) {
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 1),
      );
      cell.value = TextCellValue(exampleData[i]);
    }

    // إضافة ملاحظات في صف منفصل
    final notesStyle = CellStyle(
      italic: true,
      fontSize: 10,
      fontColorHex: ExcelColor.fromHexString('#666666'),
    );

    sheet.merge(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 3),
      CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: 3),
    );

    final notesCell = sheet.cell(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 3),
    );
    notesCell.value = TextCellValue(
      'ملاحظات:\n'
      '• الاسم: مطلوب\n'
      '• كود الطالب: اختياري - إذا كان الطالب موجود، أدخل كوده (6 أرقام)\n'
      '• إذا ترك الكود فارغاً، سيتم إنشاء طالب جديد تلقائياً\n'
      '• احذف الصف المثال قبل الرفع',
    );
    notesCell.cellStyle = notesStyle;

    // حفظ الملف
    final directory = await getApplicationDocumentsDirectory();
    final filePath = '${directory.path}/students_template.xlsx';
    final file = File(filePath);

    final bytes = excel.encode();
    if (bytes != null) {
      await file.writeAsBytes(bytes);
    }

    return file;
  }

  /// توليد template بصيغة bytes (للمشاركة مباشرة)
  static List<int>? generateTemplateBytes() {
    final excel = Excel.createExcel();
    final sheet = excel['الطلاب'];

    // Header style
    final headerStyle = CellStyle(
      bold: true,
      fontSize: 12,
      backgroundColorHex: ExcelColor.fromHexString('#4285F4'),
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
    );

    // Headers
    final headers = [
      'الاسم *',
      'رقم التليفون',
      'رقم ولي الأمر',
      'كود الطالب',
      'الصف',
    ];

    for (int i = 0; i < headers.length; i++) {
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0),
      );
      cell.value = TextCellValue(headers[i]);
      cell.cellStyle = headerStyle;
    }

    // Example row
    final exampleData = [
      'محمد أحمد',
      '01012345678',
      '01098765432',
      '100000',
      'الصف الأول الثانوي',
    ];

    for (int i = 0; i < exampleData.length; i++) {
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 1),
      );
      cell.value = TextCellValue(exampleData[i]);
    }

    return excel.encode();
  }
}
