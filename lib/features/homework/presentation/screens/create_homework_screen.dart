// ignore_for_file: deprecated_member_use

import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../data/models/homework_model.dart';
import '../cubit/homework_cubit.dart';
import '../cubit/homework_state.dart';

class CreateHomeworkScreen extends StatefulWidget {
  final String teacherId;
  final String teacherName;
  final HomeworkModel? homework;

  const CreateHomeworkScreen({
    super.key,
    required this.teacherId,
    required this.teacherName,
    this.homework,
  });

  @override
  State<CreateHomeworkScreen> createState() => _CreateHomeworkScreenState();
}

class _CreateHomeworkScreenState extends State<CreateHomeworkScreen> {
  final _formKey = GlobalKey<FormState>();
  final _cubit = getIt<HomeworkCubit>();
  final _imagePicker = ImagePicker();

  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late DateTime _deadline;
  late HomeworkAssignmentType _assignmentType;

  List<String> _selectedStudentIds = [];
  List<String> _selectedGroupIds = [];
  int? _selectedGrade;
  List<AttachmentModel> _attachments = [];
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.homework?.title ?? '');
    _descriptionController = TextEditingController(
      text: widget.homework?.description ?? '',
    );
    _deadline = widget.homework?.deadline ?? DateTime.now().add(const Duration(days: 7));
    _assignmentType = widget.homework?.assignmentType ?? HomeworkAssignmentType.singleGroup;
    
    if (widget.homework != null) {
      _selectedStudentIds = List.from(widget.homework!.studentIds);
      _selectedGroupIds = List.from(widget.homework!.groupIds);
      _selectedGrade = widget.homework!.grade;
      _attachments = List.from(widget.homework!.attachments);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: context.isMobile ? context.h(8) : context.h(7),
          title: Text(
            widget.homework != null ? 'Edit Homework' : 'Create Homework',
            style: TextStyle(fontSize: context.isMobile ? context.f(5) : context.f(4.5)),
          ),
          leading: IconButton(
            icon: Icon(Icons.close, size: context.isMobile ? context.icon(6) : context.icon(5)),
            onPressed: () => context.pop(),
          ),
        ),
        body: BlocConsumer<HomeworkCubit, HomeworkState>(
          listener: (context, state) {
            if (state is HomeworkCreated) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Homework created successfully'),
                  backgroundColor: Colors.green,
                ),
              );
              context.pop();
            } else if (state is HomeworkUpdated) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Homework updated successfully'),
                  backgroundColor: Colors.green,
                ),
              );
              context.pop();
            } else if (state is HomeworkError) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.message),
                  backgroundColor: Colors.red,
                ),
              );
            } else if (state is FileUploadInProgress) {
              setState(() => _isUploading = true);
            } else if (state is FileUploaded) {
              setState(() => _isUploading = false);
            }
          },
          builder: (context, state) {
            final isLoading = state is HomeworkLoading;

            return Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeaderCard(),
                    const SizedBox(height: 16),
                    _buildTitleField(),
                    const SizedBox(height: 16),
                    _buildDescriptionField(),
                    const SizedBox(height: 16),
                    _buildDeadlineField(),
                    const SizedBox(height: 24),
                    _buildAssignmentTypeSection(),
                    const SizedBox(height: 24),
                    _buildAttachmentsSection(),
                    const SizedBox(height: 32),
                    _buildActionButtons(isLoading),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeaderCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.primary.withOpacity(0.8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.book,
              color: Colors.white,
              size: 32,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.homework != null ? 'Edit Assignment' : 'New Assignment',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Fill in the details below',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTitleField() {
    return TextFormField(
      controller: _titleController,
      decoration: InputDecoration(
        labelText: 'Title',
        hintText: 'Enter homework title',
        prefixIcon: const Icon(Icons.title),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        filled: true,
        fillColor: Colors.grey[50],
      ),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Please enter title';
        }
        return null;
      },
      textCapitalization: TextCapitalization.words,
    );
  }

  Widget _buildDescriptionField() {
    return TextFormField(
      controller: _descriptionController,
      decoration: InputDecoration(
        labelText: 'Description',
        hintText: 'Enter homework description and instructions',
        prefixIcon: const Icon(Icons.description),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        filled: true,
        fillColor: Colors.grey[50],
      ),
      maxLines: 4,
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Please enter description';
        }
        return null;
      },
      textCapitalization: TextCapitalization.sentences,
    );
  }

  Widget _buildDeadlineField() {
    return InkWell(
      onTap: _selectDeadline,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey[300]!),
          borderRadius: BorderRadius.circular(12),
          color: Colors.grey[50],
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_today, color: AppColors.primary),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Deadline',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    DateFormat('EEEE, MMM d, y - h:mm a').format(_deadline),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildAssignmentTypeSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Assign To',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 12),
        _buildAssignmentTypeOption(
          HomeworkAssignmentType.singleStudent,
          'Single Student',
          Icons.person,
          Colors.purple,
        ),
        _buildAssignmentTypeOption(
          HomeworkAssignmentType.multipleStudents,
          'Multiple Students',
          Icons.people,
          Colors.indigo,
        ),
        _buildAssignmentTypeOption(
          HomeworkAssignmentType.singleGroup,
          'Single Group',
          Icons.group,
          Colors.blue,
        ),
        _buildAssignmentTypeOption(
          HomeworkAssignmentType.multipleGroups,
          'Multiple Groups',
          Icons.groups,
          Colors.cyan,
        ),
        _buildAssignmentTypeOption(
          HomeworkAssignmentType.entireGrade,
          'Entire Grade',
          Icons.school,
          Colors.teal,
        ),
        if (_assignmentType == HomeworkAssignmentType.entireGrade) ...[
          const SizedBox(height: 16),
          _buildGradeSelector(),
        ],
      ],
    );
  }

  Widget _buildAssignmentTypeOption(
    HomeworkAssignmentType type,
    String label,
    IconData icon,
    Color color,
  ) {
    final isSelected = _assignmentType == type;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () => setState(() => _assignmentType = type),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isSelected ? color.withOpacity(0.1) : Colors.grey[50],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? color : Colors.grey[300]!,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isSelected ? color.withOpacity(0.2) : Colors.grey[200],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icon,
                  color: isSelected ? color : Colors.grey[600],
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                    color: isSelected ? color : Colors.grey[800],
                  ),
                ),
              ),
              if (isSelected)
                Icon(Icons.check_circle, color: color, size: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGradeSelector() {
    return DropdownButtonFormField<int>(
      value: _selectedGrade,
      decoration: InputDecoration(
        labelText: 'Select Grade',
        prefixIcon: const Icon(Icons.school),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        filled: true,
        fillColor: Colors.grey[50],
      ),
      items: List.generate(12, (index) => index + 1)
          .map((grade) => DropdownMenuItem(
                value: grade,
                child: Text('Grade $grade'),
              ))
          .toList(),
      validator: (value) {
        if (_assignmentType == HomeworkAssignmentType.entireGrade &&
            value == null) {
          return 'Please select grade';
        }
        return null;
      },
      onChanged: (value) => setState(() => _selectedGrade = value),
    );
  }

  Widget _buildAttachmentsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Attachments',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _isUploading ? null : _pickImage,
                icon: const Icon(Icons.image),
                label: const Text('Add Image'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.all(16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _isUploading ? null : _pickPDF,
                icon: const Icon(Icons.picture_as_pdf),
                label: const Text('Add PDF'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.all(16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
        if (_isUploading) ...[
          const SizedBox(height: 16),
          const LinearProgressIndicator(),
          const SizedBox(height: 8),
          const Text(
            'Uploading file...',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
        if (_attachments.isNotEmpty) ...[
          const SizedBox(height: 16),
          ..._attachments.map((attachment) => _buildAttachmentItem(attachment)),
        ],
      ],
    );
  }

  Widget _buildAttachmentItem(AttachmentModel attachment) {
    final isImage = attachment.type == 'image';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isImage ? Colors.blue[50] : Colors.red[50],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              isImage ? Icons.image : Icons.picture_as_pdf,
              color: isImage ? Colors.blue : Colors.red,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  attachment.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  _formatFileSize(attachment.size),
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 20),
            onPressed: () {
              setState(() {
                _attachments.remove(attachment);
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(bool isLoading) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: isLoading ? null : () => context.pop(),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.all(16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Cancel'),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          flex: 2,
          child: ElevatedButton(
            onPressed: isLoading || _isUploading ? null : _saveHomework,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              padding: const EdgeInsets.all(16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                  )
                : Text(
                    widget.homework != null ? 'Update Homework' : 'Create Homework',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Future<void> _selectDeadline() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _deadline,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (pickedDate != null && mounted) {
      final pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(_deadline),
      );

      if (pickedTime != null) {
        setState(() {
          _deadline = DateTime(
            pickedDate.year,
            pickedDate.month,
            pickedDate.day,
            pickedTime.hour,
            pickedTime.minute,
          );
        });
      }
    }
  }

  Future<void> _pickImage() async {
    final result = await _imagePicker.pickImage(source: ImageSource.gallery);
    if (result != null) {
      final file = File(result.path);
      final attachment = await _cubit.uploadImage(file);
      if (attachment != null) {
        setState(() {
          _attachments.add(attachment);
        });
      }
    }
  }

  Future<void> _pickPDF() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );

    if (result != null && result.files.single.path != null) {
      final file = File(result.files.single.path!);
      final attachment = await _cubit.uploadPDF(file);
      if (attachment != null) {
        setState(() {
          _attachments.add(attachment);
        });
      }
    }
  }

  void _saveHomework() {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();

      if (widget.homework != null) {
        _cubit.updateHomework(
          widget.homework!.copyWith(
            title: _titleController.text,
            description: _descriptionController.text,
            deadline: _deadline,
            assignmentType: _assignmentType,
            studentIds: _selectedStudentIds,
            groupIds: _selectedGroupIds,
            grade: _selectedGrade,
            attachments: _attachments,
          ),
        );
      } else {
        _cubit.createHomework(
          teacherId: widget.teacherId,
          teacherName: widget.teacherName,
          title: _titleController.text,
          description: _descriptionController.text,
          deadline: _deadline,
          assignmentType: _assignmentType,
          studentIds: _selectedStudentIds,
          groupIds: _selectedGroupIds,
          grade: _selectedGrade,
          attachments: _attachments,
        );
      }
    }
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

