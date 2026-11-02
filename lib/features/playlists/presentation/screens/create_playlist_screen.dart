// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../config/theme/app_colors.dart';
import '../../data/models/access_type.dart';
import '../../data/models/playlist_model.dart';
import '../cubit/playlists_cubit.dart';
import '../cubit/playlists_state.dart';

class CreatePlaylistScreen extends StatefulWidget {
  final String teacherId;
  final PlaylistModel? playlistToEdit; // ✅ للتعديل

  const CreatePlaylistScreen({
    super.key,
    required this.teacherId,
    this.playlistToEdit, // ✅ للتعديل
  });

  @override
  State<CreatePlaylistScreen> createState() => _CreatePlaylistScreenState();
}

class _CreatePlaylistScreenState extends State<CreatePlaylistScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  
  AccessType _selectedAccessType = AccessType.FREE_FOR_ALL;
  bool _isSubmitting = false;

  // ✅ للتعديل
  bool get isEditing => widget.playlistToEdit != null;

  @override
  void initState() {
    super.initState();
    // ✅ ملء البيانات للتعديل
    if (isEditing) {
      final playlist = widget.playlistToEdit!;
      _titleController.text = playlist.title;
      _descriptionController.text = playlist.description;
      _selectedAccessType = playlist.accessType;
      if (playlist.price != null && playlist.price! > 0) {
        _priceController.text = playlist.price!.toStringAsFixed(0);
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  bool _isPriceRequired() {
    return _selectedAccessType == AccessType.PAID_FOR_GUESTS_FREE_FOR_ENROLLED ||
           _selectedAccessType == AccessType.PAID_FOR_ALL;
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<PlaylistsCubit, PlaylistsState>(
      listener: (context, state) {
        if (state is PlaylistCreated || state is PlaylistUpdated) { // ✅ إضافة PlaylistUpdated
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(isEditing ? 'تم تحديث البلاي ليست بنجاح' : 'تم إنشاء البلاي ليست بنجاح'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context, true);
        } else if (state is PlaylistsError) {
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
            isEditing ? 'تعديل البلاي ليست' : 'إضافة بلاي ليست جديدة',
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
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.blue[200]!),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.blue[700]),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'أنشئ بلاي ليست جديدة لتنظيم الفيديوهات الخاصة بك',
                          style: TextStyle(
                            color: Colors.blue[900],
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Title Field
                _buildSectionTitle('معلومات البلاي ليست'),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _titleController,
                  decoration: InputDecoration(
                    labelText: 'عنوان البلاي ليست *',
                    hintText: 'مثال: شرح الفصل الأول',
                    prefixIcon: const Icon(Icons.title),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'العنوان مطلوب';
                    }
                    if (value.trim().length > 100) {
                      return 'العنوان يجب ألا يزيد عن 100 حرف';
                    }
                    return null;
                  },
                  maxLength: 100,
                ),
                const SizedBox(height: 16),
                
                // Description Field
                TextFormField(
                  controller: _descriptionController,
                  decoration: InputDecoration(
                    labelText: 'الوصف',
                    hintText: 'وصف تفصيلي للبلاي ليست...',
                    prefixIcon: const Icon(Icons.description),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    alignLabelWithHint: true,
                  ),
                  maxLines: 4,
                  maxLength: 500,
                  validator: (value) {
                    if (value != null && value.length > 500) {
                      return 'الوصف يجب ألا يزيد عن 500 حرف';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                
                // Access Type Section
                _buildSectionTitle('نوع الوصول'),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: Column(
                    children: [
                      _buildAccessTypeOption(
                        AccessType.FREE_FOR_ALL,
                        'مجاني للجميع',
                        'أي شخص يمكنه مشاهدة الفيديوهات',
                        Icons.public,
                      ),
                      Divider(height: 1, color: Colors.grey[300]),
                      _buildAccessTypeOption(
                        AccessType.FREE_FOR_ENROLLED,
                        'مجاني للمشتركين فقط',
                        'الطلاب المسجلين في مجموعاتك فقط',
                        Icons.group,
                      ),
                      Divider(height: 1, color: Colors.grey[300]),
                      _buildAccessTypeOption(
                        AccessType.PAID_FOR_GUESTS_FREE_FOR_ENROLLED,
                        'مدفوع للضيوف - مجاني للمشتركين',
                        'الضيوف يدفعون، المشتركون مجاناً',
                        Icons.monetization_on,
                      ),
                      Divider(height: 1, color: Colors.grey[300]),
                      _buildAccessTypeOption(
                        AccessType.PAID_FOR_ALL,
                        'مدفوع للجميع',
                        'الجميع يحتاج للدفع للوصول',
                        Icons.attach_money,
                      ),
                    ],
                  ),
                ),
                
                // Price Field (conditional)
                if (_isPriceRequired()) ...[
                  const SizedBox(height: 24),
                  _buildSectionTitle('السعر'),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _priceController,
                    decoration: InputDecoration(
                      labelText: 'السعر بالجنيه المصري *',
                      hintText: '0',
                      prefixIcon: const Icon(Icons.attach_money),
                      suffixText: 'ج.م',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    validator: (value) {
                      if (_isPriceRequired()) {
                        if (value == null || value.trim().isEmpty) {
                          return 'السعر مطلوب';
                        }
                        final price = double.tryParse(value);
                        if (price == null || price <= 0) {
                          return 'السعر يجب أن يكون أكبر من صفر';
                        }
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12.0),
                    child: Text(
                      'ملاحظة: سيتم الدفع عن طريق كاش أو InstaPay يدوياً',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
                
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
                          isEditing ? 'حفظ التعديلات' : 'إنشاء البلاي ليست', // ✅ نص ديناميكي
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

  Widget _buildAccessTypeOption(
    AccessType type,
    String title,
    String subtitle,
    IconData icon,
  ) {
    final isSelected = _selectedAccessType == type;
    
    return InkWell(
      onTap: () {
        setState(() {
          _selectedAccessType = type;
          if (!_isPriceRequired()) {
            _priceController.clear();
          }
        });
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary.withOpacity(0.05) : Colors.transparent,
        ),
        child: Row(
          children: [
            Radio<AccessType>(
              value: type,
              groupValue: _selectedAccessType,
              onChanged: (value) {
                setState(() {
                  _selectedAccessType = value!;
                  if (!_isPriceRequired()) {
                    _priceController.clear();
                  }
                });
              },
              activeColor: AppColors.primary,
            ),
            const SizedBox(width: 12),
            Icon(
              icon,
              color: isSelected ? AppColors.primary : Colors.grey[600],
              size: 28,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? AppColors.primary : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleSubmit() {
    if (_formKey.currentState!.validate()) {
      setState(() => _isSubmitting = true);
      
      if (isEditing) {
        // ✅ تحديث بلاي ليست موجودة
        context.read<PlaylistsCubit>().updatePlaylistDetails(
          teacherId: widget.teacherId,
          playlistId: widget.playlistToEdit!.id,
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          accessType: _selectedAccessType,
          price: _isPriceRequired() ? double.parse(_priceController.text) : 0.0,
        );
      } else {
        // ✅ إنشاء بلاي ليست جديدة
        context.read<PlaylistsCubit>().createPlaylist(
          teacherId: widget.teacherId,
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          accessType: _selectedAccessType,
          price: _isPriceRequired() ? double.parse(_priceController.text) : 0.0,
          selectedGroupIds: [], // Not used - access is automatic based on enrollment
        );
      }
    }
  }
}

