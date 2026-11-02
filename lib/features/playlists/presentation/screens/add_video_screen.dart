// ignore_for_file: use_super_parameters

import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../config/theme/app_colors.dart';
import '../../data/models/video_model.dart'; // ✅ إضافة VideoModel
import '../cubit/videos_cubit.dart';
import '../cubit/videos_state.dart';

class AddVideoScreen extends StatefulWidget {
  final String teacherId;
  final String playlistId;
  final VideoModel? videoToEdit; // ✅ للتعديل

  const AddVideoScreen({
    Key? key,
    required this.teacherId,
    required this.playlistId,
    this.videoToEdit, // ✅ للتعديل
  }) : super(key: key);

  @override
  State<AddVideoScreen> createState() => _AddVideoScreenState();
}

class _AddVideoScreenState extends State<AddVideoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _urlController = TextEditingController();
  final _descriptionController = TextEditingController();
  bool _isSubmitting = false;

  // ✅ للتعديل
  bool get isEditing => widget.videoToEdit != null;

  @override
  void initState() {
    super.initState();
    // ✅ ملء البيانات للتعديل
    if (isEditing) {
      final video = widget.videoToEdit!;
      _titleController.text = video.title;
      _urlController.text = video.youtubeUrl;
      _descriptionController.text = video.description;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _urlController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<VideosCubit, VideosState>(
      listener: (context, state) {
        if (state is VideoCreated || state is VideoUpdated) { // ✅ إضافة VideoUpdated
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(isEditing ? 'تم تحديث الفيديو بنجاح' : 'تم إضافة الفيديو بنجاح'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context, true);
        } else if (state is VideosError) {
          setState(() => _isSubmitting = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: Colors.red,
            ),
          );
        }
      },
      child: Scaffold(
        backgroundColor: Colors.grey[50],
        appBar: AppBar(
          toolbarHeight: context.isMobile ? context.h(8) : context.h(7),
          title: Text(
            isEditing ? 'تعديل الفيديو' : 'إضافة فيديو جديد',
            style: TextStyle(fontSize: context.isMobile ? context.f(5) : context.f(4.5)),
          ),
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, size: context.isMobile ? context.icon(6) : context.icon(5)),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Info Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.orange[50],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.orange[200]!),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.orange[700]),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'تأكد أن الفيديو على يوتيوب محدد كـ Unlisted',
                          style: TextStyle(
                            color: Colors.orange[900],
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Title Field
                _buildSectionTitle('معلومات الفيديو'),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _titleController,
                  decoration: InputDecoration(
                    labelText: 'عنوان الفيديو *',
                    hintText: 'مثال: الدرس الأول',
                    prefixIcon: const Icon(Icons.title),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'عنوان الفيديو مطلوب';
                    }
                    if (value.trim().length > 100) {
                      return 'العنوان يجب ألا يزيد عن 100 حرف';
                    }
                    return null;
                  },
                  maxLength: 100,
                ),
                const SizedBox(height: 16),
                
                // YouTube URL Field
                TextFormField(
                  controller: _urlController,
                  decoration: InputDecoration(
                    labelText: 'رابط اليوتيوب *',
                    hintText: 'https://www.youtube.com/watch?v=...',
                    prefixIcon: const Icon(Icons.link),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'رابط الفيديو مطلوب';
                    }
                    
                    final youtubeRegex = RegExp(
                      r'^(https?://)?(www\.)?(youtube\.com/watch\?v=|youtu\.be/)[\w-]+',
                      caseSensitive: false,
                    );
                    
                    if (!youtubeRegex.hasMatch(value.trim())) {
                      return 'رابط يوتيوب غير صحيح';
                    }
                    return null;
                  },
                  keyboardType: TextInputType.url,
                ),
                const SizedBox(height: 16),
                
                // Description Field (Optional)
                TextFormField(
                  controller: _descriptionController,
                  decoration: InputDecoration(
                    labelText: 'وصف الفيديو (اختياري)',
                    hintText: 'اكتب وصف مختصر للفيديو...',
                    prefixIcon: const Icon(Icons.description),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    alignLabelWithHint: true,
                  ),
                  maxLines: 3,
                  maxLength: 500,
                ),
                
                const SizedBox(height: 24),

                // YouTube Format Examples
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.blue[200]!),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.lightbulb_outline, color: Colors.blue[700], size: 20),
                          const SizedBox(width: 8),
                          Text(
                            'أمثلة للروابط المقبولة:',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue[900],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '• https://youtube.com/watch?v=ABC123',
                        style: TextStyle(fontSize: 12, color: Colors.blue[800]),
                      ),
                      Text(
                        '• https://youtu.be/ABC123',
                        style: TextStyle(fontSize: 12, color: Colors.blue[800]),
                      ),
                      Text(
                        '• https://www.youtube.com/watch?v=ABC123',
                        style: TextStyle(fontSize: 12, color: Colors.blue[800]),
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 32),
                
                // Submit Button
                ElevatedButton(
                  onPressed: _isSubmitting ? null : _handleSubmit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 56),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 2,
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : Text(
                          isEditing ? 'حفظ التعديلات' : 'إضافة الفيديو', // ✅ نص ديناميكي
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: Colors.black87,
      ),
    );
  }

  void _handleSubmit() {
    if (_formKey.currentState!.validate()) {
      setState(() => _isSubmitting = true);
      
      if (isEditing) {
        // ✅ تحديث فيديو موجود
        context.read<VideosCubit>().updateVideoDetails(
          teacherId: widget.teacherId,
          playlistId: widget.playlistId,
          videoId: widget.videoToEdit!.id,
          title: _titleController.text.trim(),
          youtubeUrl: _urlController.text.trim(),
          description: _descriptionController.text.trim(),
        );
      } else {
        // ✅ إنشاء فيديو جديد
        context.read<VideosCubit>().createVideo(
          teacherId: widget.teacherId,
          playlistId: widget.playlistId,
          title: _titleController.text.trim(),
          youtubeUrl: _urlController.text.trim(),
          description: _descriptionController.text.trim(),
          durationSeconds: null,
        );
      }
    }
  }
}

