// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../../../shared/widgets/loading/advanced_shimmer_widgets.dart' show ShimmerSettingsCard, ProfessionalShimmer;
import '../../../auth/data/models/user_model.dart';
import '../cubit/settings_cubit.dart';
import '../cubit/settings_state.dart';

class SettingsScreen extends StatefulWidget {
  final UserModel user;

  const SettingsScreen({
    super.key,
    required this.user,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _cubit = getIt<SettingsCubit>();

  @override
  void initState() {
    super.initState();
    _cubit.loadSettings(widget.user.id);
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: context.isMobile ? context.h(8) : context.h(7),
          title: Text(
            'الإعدادات',
            style: TextStyle(fontSize: context.isMobile ? context.f(5) : context.f(4.5)),
          ),
          leading: IconButton(
            icon: Icon(Icons.arrow_back, size: context.isMobile ? context.icon(6) : context.icon(5)),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: BlocConsumer<SettingsCubit, SettingsState>(
          listener: (context, state) {
            if (state is SettingsError) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.message),
                  backgroundColor: Colors.red,
                ),
              );
            } else if (state is SettingsUpdated) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Settings updated successfully'),
                  backgroundColor: Colors.green,
                ),
              );
            } else if (state is LoggedOut) {
              context.go('/login');
            } else if (state is AccountDeleted) {
              context.go('/login');
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Account deleted successfully'),
                  backgroundColor: Colors.green,
                ),
              );
            }
          },
          builder: (context, state) {
            if (state is SettingsLoading) {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Welcome Card Shimmer - matches actual welcome card layout
                    ProfessionalShimmer(
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 64,
                              height: 64,
                              decoration: const BoxDecoration(
                                color: Colors.grey,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    height: 20,
                                    width: double.infinity,
                                    decoration: BoxDecoration(
                                      color: Colors.grey[300],
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Container(
                                    height: 14,
                                    width: 180,
                                    decoration: BoxDecoration(
                                      color: Colors.grey[300],
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Container(
                                    height: 24,
                                    width: 60,
                                    decoration: BoxDecoration(
                                      color: Colors.grey[300],
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Home Button Shimmer
                    ProfessionalShimmer(
                      child: Container(
                        height: 56,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Logout Button Shimmer
                    ProfessionalShimmer(
                      child: Container(
                        height: 56,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Section Title Shimmer
                    ProfessionalShimmer(
                      child: Container(
                        height: 14,
                        width: 80,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Settings Tiles Shimmer
                    ...List.generate(
                      8,
                      (index) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: ShimmerSettingsCard(),
                      ),
                    ),
                  ],
                ),
              );
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildWelcomeCard(),
                  const SizedBox(height: 16),
                  if (widget.user.isTeacher) _buildHomeButton(),
                  if (widget.user.isTeacher) const SizedBox(height: 16),
                  _buildLogoutButton(),
                  const SizedBox(height: 24),
                  _buildSectionTitle('عام'),
                  _buildSettingsTile(
                    icon: Icons.language,
                    title: 'اللغة',
                    subtitle: 'العربية',
                    onTap: () => _showLanguageDialog(),
                  ),
                  _buildSettingsTile(
                    icon: Icons.palette,
                    title: 'المظهر',
                    subtitle: 'النظام',
                    onTap: () => _showThemeDialog(),
                  ),
                  const SizedBox(height: 24),
                  _buildSectionTitle('الإشعارات'),
                  _buildSettingsTile(
                    icon: Icons.notifications,
                    title: 'إعدادات الإشعارات',
                    subtitle: 'إدارة الإشعارات',
                    onTap: () => context.pushNamed('notificationSettings',
                        extra: widget.user.id),
                  ),
                  const SizedBox(height: 24),
                  if (widget.user.isTeacher) _buildSectionTitle('بيانات الطلاب'),
                  if (widget.user.isTeacher)
                    _buildSettingsTile(
                      icon: Icons.download,
                      title: 'تحميل بيانات الطلاب',
                      subtitle: 'تصدير Excel أو PDF مع QR Codes',
                      onTap: () => context.pushNamed(
                        'downloadStudentData',
                        extra: widget.user.id,
                      ),
                    ),
                  const SizedBox(height: 24),
                  _buildSectionTitle('الأمان والخصوصية'),
                  const SizedBox(height: 24),
                  _buildSectionTitle('الأمان والخصوصية'),
                  _buildSettingsTile(
                    icon: Icons.lock,
                    title: 'الأمان',
                    subtitle: 'البصمة، كلمة المرور',
                    onTap: () => context.pushNamed('securitySettings',
                        extra: widget.user.id),
                  ),
                  _buildSettingsTile(
                    icon: Icons.devices,
                    title: 'إدارة الأجهزة',
                    subtitle: 'إدارة الأجهزة الموثوقة',
                    onTap: () => context.pushNamed('deviceManagement',
                        extra: widget.user.id),
                  ),
                  if (widget.user.role == UserRole.student)
                    _buildSettingsTile(
                      icon: Icons.qr_code_2,
                      title: 'رمز الاستجابة السريعة',
                      subtitle: 'إعادة إنشاء رمز QR',
                      onTap: () => context.pushNamed('qrRegeneration',
                          extra: widget.user.id),
                    ),
                  const SizedBox(height: 24),
                  _buildSectionTitle('معلومات'),
                  _buildSettingsTile(
                    icon: Icons.info_outline,
                    title: 'حول التطبيق',
                    subtitle: 'الإصدار 1.0.0',
                    onTap: () => context.pushNamed('about'),
                  ),
                  _buildSettingsTile(
                    icon: Icons.help_outline,
                    title: 'الدعم الفني',
                    subtitle: 'احصل على المساعدة',
                    onTap: () => context.pushNamed('support'),
                  ),
                  _buildSettingsTile(
                    icon: Icons.privacy_tip_outlined,
                    title: 'سياسة الخصوصية',
                    onTap: () => context.pushNamed('privacyPolicy'),
                  ),
                  _buildSettingsTile(
                    icon: Icons.description_outlined,
                    title: 'شروط الاستخدام',
                    onTap: () => context.pushNamed('terms'),
                  ),
                  const SizedBox(height: 24),
                  _buildSectionTitle('الحساب'),
                  _buildSettingsTile(
                    icon: Icons.delete_forever,
                    title: 'حذف الحساب',
                    subtitle: 'حذف حسابك نهائياً',
                    titleColor: Colors.red,
                    onTap: () => _showDeleteAccountDialog(),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildWelcomeCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primary,
            AppColors.primary.withValues(alpha: 0.7),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                widget.user.name[0].toUpperCase(),
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ' Welcome / ${widget.user.name}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.user.email,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'مدرس',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHomeButton() {
    return ElevatedButton.icon(
      onPressed: () => context.go('/home'),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary.withValues(alpha: 0.1),
        foregroundColor: AppColors.primary,
        minimumSize: const Size(double.infinity, 56),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: AppColors.primary.withValues(alpha: 0.3)),
        ),
      ),
      icon: const Icon(Icons.home),
      label: const Text(
        'الصفحة الرئيسية',
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildLogoutButton() {
    return ElevatedButton.icon(
      onPressed: () => _showLogoutDialog(),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.red[50],
        foregroundColor: Colors.red[700],
        minimumSize: const Size(double.infinity, 56),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Colors.red[300]!),
        ),
      ),
      icon: const Icon(Icons.logout),
      label: const Text(
        'تسجيل الخروج',
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.grey[600],
        ),
      ),
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    String? subtitle,
    Color? titleColor,
    VoidCallback? onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: (titleColor ?? AppColors.primary).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            color: titleColor ?? AppColors.primary,
            size: 24,
          ),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: titleColor,
          ),
        ),
        subtitle: subtitle != null
            ? Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              )
            : null,
        trailing: Icon(
          Icons.chevron_right,
          color: Colors.grey[400],
        ),
      ),
    );
  }

  void _showLanguageDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('اختر اللغة'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile(
              title: const Text('English'),
              value: 'english',
              groupValue: 'arabic',
              onChanged: (value) {
                Navigator.pop(context);
              },
            ),
            RadioListTile(
              title: const Text('العربية'),
              value: 'arabic',
              groupValue: 'arabic',
              onChanged: (value) {
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showThemeDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('اختر المظهر'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile(
              title: const Text('فاتح'),
              value: 'light',
              groupValue: 'system',
              onChanged: (value) {
                Navigator.pop(context);
              },
            ),
            RadioListTile(
              title: const Text('داكن'),
              value: 'dark',
              groupValue: 'system',
              onChanged: (value) {
                Navigator.pop(context);
              },
            ),
            RadioListTile(
              title: const Text('النظام'),
              value: 'system',
              groupValue: 'system',
              onChanged: (value) {
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تسجيل الخروج'),
        content: const Text('هل أنت متأكد من تسجيل الخروج؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _cubit.logout();
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('تسجيل الخروج'),
          ),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف الحساب'),
        content: const Text(
          'هذا الإجراء دائم ولا يمكن التراجع عنه. سيتم حذف جميع بياناتك.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _showConfirmDeleteDialog();
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
  }

  void _showConfirmDeleteDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تأكيد نهائي'),
        content: const Text('اكتب DELETE للتأكيد على حذف الحساب'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _cubit.deleteAccount(widget.user.id);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('تأكيد الحذف'),
          ),
        ],
      ),
    );
  }
}

