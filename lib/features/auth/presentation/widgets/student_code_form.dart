import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../core/widgets/inputs/text_field_widget.dart';
import '../cubit/auth_cubit.dart';

class StudentCodeForm extends StatefulWidget {
  const StudentCodeForm({super.key});

  @override
  State<StudentCodeForm> createState() => _StudentCodeFormState();
}

class _StudentCodeFormState extends State<StudentCodeForm> {
  final _formKey = GlobalKey<FormState>();
  final _studentCodeController = TextEditingController();
  bool _bindDevice = true;

  @override
  void dispose() {
    _studentCodeController.dispose();
    super.dispose();
  }

  void _handleLogin() {
    if (_formKey.currentState!.validate()) {
      context.read<AuthCubit>().signInWithStudentCode(
            _studentCodeController.text.trim(),
            _bindDevice,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Icon
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.secondary,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              Icons.school,
              size: 48,
              color: Colors.white,
            ),
          ),
          
          const SizedBox(height: 32),
          
          // Title
          const Text(
            'تسجيل دخول الطالب',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          
          const SizedBox(height: 8),
          
          const Text(
            'أدخل كود الطالب الخاص بك',
            style: TextStyle(
              fontSize: 16,
              color: AppColors.textSecondary,
            ),
          ),
          
          const SizedBox(height: 32),
          
          // Student Code Field
          CustomTextField(
            controller: _studentCodeController,
            labelText: 'كود الطالب',
            hintText: 'أدخل كود الطالب',
            keyboardType: TextInputType.text,
            prefixIcon: const Icon(Icons.badge_outlined),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'من فضلك أدخل كود الطالب';
              }
              if (value.length < 6) {
                return 'كود الطالب غير صحيح';
              }
              return null;
            },
          ),
          
          const SizedBox(height: 16),
          
          // Remember Device Checkbox
          Row(
            children: [
              Checkbox(
                value: _bindDevice,
                onChanged: (value) {
                  setState(() {
                    _bindDevice = value ?? true;
                  });
                },
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _bindDevice = !_bindDevice;
                    });
                  },
                  child: const Text(
                    'تذكر هذا الجهاز (ربط الحساب بالجهاز)',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 24),
          
          // Login Button
          ElevatedButton(
            onPressed: _handleLogin,
            child: const Text('تسجيل الدخول'),
          ),
        ],
      ),
    );
  }
}

