import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import 'package:share_plus/share_plus.dart';
import '../../../../config/theme/app_colors.dart';

import '../../utils/excel_template_generator.dart';
import '../../utils/excel_parser.dart';
import '../../../groups/data/models/group_model.dart';
import '../../../groups/presentation/widgets/group_multi_select.dart';

class ImportExcelStudentsScreen extends StatefulWidget {
  final String teacherId;
  final String? groupId;
  final String? groupName;

  const ImportExcelStudentsScreen({
    super.key,
    required this.teacherId,
    this.groupId,
    this.groupName,
  });

  @override
  State<ImportExcelStudentsScreen> createState() =>
      _ImportExcelStudentsScreenState();
}

class _ImportExcelStudentsScreenState extends State<ImportExcelStudentsScreen> {
  File? _selectedFile;
  bool _isLoading = false;
  int? _totalStudents;
  int? _createdCount;
  int? _linkedCount;
  int? _failedCount;
  List<String>? _errors;

  /// مجموعة (أو أكتر) بتتطبق على كل طلاب الشيت.
  List<GroupModel> _selectedGroups = const [];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('استيراد من Excel'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Instructions Card
            _buildInstructionsCard(),

            const SizedBox(height: 24),

            // File Picker
            if (_selectedFile == null)
              _buildFilePicker()
            else
              _buildSelectedFile(),

            const SizedBox(height: 24),

            // Import Results
            if (_totalStudents != null) _buildImportResults(),

            const SizedBox(height: 24),

            // مجموعات الشيت كله — اختيار واحد بيتطبق على كل الطلاب
            if (_selectedFile != null && _totalStudents == null)
              GroupMultiSelect(
                teacherId: widget.teacherId,
                selected: _selectedGroups,
                onChanged: (groups) => setState(() => _selectedGroups = groups),
                title: 'مجموعات الشيت',
                subtitle: 'الاختيار هنا بيتطبق على كل طالب في الملف',
              ),

            const SizedBox(height: 24),

            // Import Button
            if (_selectedFile != null && _totalStudents == null)
              ElevatedButton(
                onPressed: _isLoading ? null : _handleImport,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            color: AppColors.primary, strokeWidth: 2),
                      )
                    : const Text(
                        'بدء الاستيراد',
                        style: TextStyle(fontSize: 16),
                      ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInstructionsCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.info_outline,
                    color: Colors.blue[700],
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'تعليمات الاستيراد',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildInstructionItem('1', 'قم بتحميل نموذج Excel من الزر أدناه'),
            _buildInstructionItem('2', 'املأ بيانات الطلاب في النموذج'),
            _buildInstructionItem('3', 'تأكد من صحة البيانات قبل الرفع'),
            _buildInstructionItem('4', 'اختر الملف من جهازك'),

            const SizedBox(height: 16),

            // Download Template Button
            OutlinedButton.icon(
              onPressed: _downloadTemplate,
              icon: const Icon(Icons.download),
              label: const Text('تحميل نموذج Excel'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInstructionItem(String number, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                number,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[700],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilePicker() {
    return InkWell(
      onTap: _pickFile,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(
          color: Colors.grey[50],
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.grey[300]!,
            width: 2,
            style: BorderStyle.solid,
          ),
        ),
        child: Column(
          children: [
            Icon(
              Icons.cloud_upload,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'اضغط لاختيار ملف Excel',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'الصيغ المدعومة: .xlsx, .xls',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[500],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectedFile() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green[50],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.insert_drive_file,
                color: Colors.green[700],
                size: 32,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _selectedFile!.path.split('/').last,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _getFileSize(_selectedFile!),
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () {
                setState(() {
                  _selectedFile = null;
                  _totalStudents = null;
                  _createdCount = null;
                  _linkedCount = null;
                  _failedCount = null;
                  _errors = null;
                });
              },
              icon: const Icon(Icons.close),
              color: Colors.red,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImportResults() {
    final hasErrors = _failedCount != null && _failedCount! > 0;

    return Card(
      elevation: 2,
      color: hasErrors ? Colors.orange[50] : Colors.green[50],
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  hasErrors ? Icons.warning : Icons.check_circle,
                  color: hasErrors ? Colors.orange[700] : Colors.green[700],
                  size: 32,
                ),
                const SizedBox(width: 12),
                const Text(
                  'نتائج الاستيراد',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildResultItem('إجمالي الطلاب', '$_totalStudents', Colors.blue),
            _buildResultItem(
                'طلاب جدد (تم إنشاؤهم)', '$_createdCount', Colors.green),
            _buildResultItem(
                'طلاب تم ربطهم (موجودين)', '$_linkedCount', Colors.teal),
            if (hasErrors) _buildResultItem('فشل', '$_failedCount', Colors.red),
            if (_errors != null && _errors!.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 16),
              Text(
                'الأخطاء:',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[700],
                ),
              ),
              const SizedBox(height: 8),
              ..._errors!.map((error) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.error_outline,
                          size: 16,
                          color: Colors.red[700],
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            error,
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[700],
                            ),
                          ),
                        ),
                      ],
                    ),
                  )),
            ],
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                final successCount = (_createdCount ?? 0) + (_linkedCount ?? 0);
                Navigator.pop(context, successCount);
              },
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('تم'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultItem(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[700],
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  String _getFileSize(File file) {
    final bytes = file.lengthSync();
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx', 'xls'],
      );

      if (result != null && result.files.single.path != null) {
        setState(() {
          _selectedFile = File(result.files.single.path!);
        });
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ خطأ في اختيار الملف: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _downloadTemplate() async {
    try {
      setState(() => _isLoading = true);

      // Generate template file
      final templateFile = await ExcelTemplateGenerator.generateTemplate();

      if (!mounted) return;

      // Share the file
      await Share.shareXFiles(
        [XFile(templateFile.path)],
        subject: 'قالب استيراد الطلاب',
        text: 'استخدم هذا القالب لاستيراد بيانات الطلاب',
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✓ تم تحميل القالب'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ خطأ في تحميل القالب: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleImport() async {
    if (_selectedFile == null) return;

    setState(() => _isLoading = true);

    try {
      // 1. Parse Excel file
      final parseResult = await ExcelParser.parseFile(_selectedFile!);

      if (parseResult.students.isEmpty) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              parseResult.errors.isNotEmpty
                  ? parseResult.errors.first
                  : 'لم يتم العثور على بيانات صالحة في الملف',
            ),
            backgroundColor: Colors.red,
          ),
        );

        setState(() => _isLoading = false);
        return;
      }

      // 2. Import students to Firestore
      final importResult = await ExcelParser.importStudents(
        students: parseResult.students,
        teacherId: widget.teacherId,
        groupId: widget.groupId,
        groupName: widget.groupName,
        groups: _selectedGroups,
      );

      if (!mounted) return;

      // 3. Update UI with results
      setState(() {
        _totalStudents = importResult.totalStudents;
        _createdCount = importResult.createdCount;
        _linkedCount = importResult.linkedCount;
        _failedCount = importResult.failedCount;
        _errors = importResult.errors;
      });

      // 4. Show success/error message
      if (importResult.isComplete) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '✓ تم استيراد جميع الطلاب بنجاح\n'
              'جدد: ${importResult.createdCount} | مربوطين: ${importResult.linkedCount}',
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '⚠️ تم الاستيراد بأخطاء\n'
              'نجح: ${importResult.successCount} | فشل: ${importResult.failedCount}',
            ),
            backgroundColor: Colors.orange,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ حدث خطأ: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}
