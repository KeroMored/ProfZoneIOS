import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../config/theme/app_colors.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../../../shared/widgets/student/student_ui.dart';
import '../../data/models/student_model.dart';

/// سطر مجموعة في صفحة الطالب: الاسم + اليوم + الساعة.
class StudentGroupEntry {
  final String name;
  final String dayOfWeek;
  final String time;

  const StudentGroupEntry({
    required this.name,
    required this.dayOfWeek,
    required this.time,
  });
}

/// جسم صفحة بيانات الطالب في النظام الجديد: كارت هوية صغير، معلومات التواصل،
/// المجموعات (كل مجموعة ومعاها يومها وساعتها)، الكود، وزرار الحضور.
class StudentDetailBody extends StatelessWidget {
  final StudentModel student;
  final List<StudentGroupEntry> groups;
  final GlobalKey qrKey;
  final void Function(String phone) onCall;
  final void Function(String phone) onWhatsApp;
  final VoidCallback onOpenAttendance;

  const StudentDetailBody({
    super.key,
    required this.student,
    required this.groups,
    required this.qrKey,
    required this.onCall,
    required this.onWhatsApp,
    required this.onOpenAttendance,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.fromLTRB(
        context.w(4),
        context.h(1.2),
        context.w(4),
        context.h(13),
      ),
      children: [
        // الاسم الأول
        _identityCard(context),
        SizedBox(height: context.h(1.5)),

        // بعد كده معلومات التواصل
        _contactCard(context),
        SizedBox(height: context.h(1.5)),

        // وبعدين المجموعات والكود تحت
        _groupsCard(),
        SizedBox(height: context.h(1.5)),
        _qrCard(context),
        SizedBox(height: context.h(1.5)),

        StudentActionButton(
          icon: Icons.event_available_rounded,
          label: 'حضور الطالب',
          color: AppColors.primary,
          onPressed: onOpenAttendance,
        ),
      ],
    );
  }

  /// كارت الهوية: صورة صغيرة + الاسم + الكود والصف في شرائح.
  Widget _identityCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: StudentUi.card(),
      child: Row(
        children: [
          CircleAvatar(
            radius: 27,
            backgroundColor: AppColors.primary.withValues(alpha: 0.08),
            backgroundImage: student.profilePhotoUrl != null
                ? NetworkImage(student.profilePhotoUrl!)
                : null,
            child: student.profilePhotoUrl == null
                ? const Icon(Icons.person, size: 26, color: AppColors.primary)
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  student.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 7),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _metaPill(
                      icon: Icons.badge_outlined,
                      label: student.studentCode,
                      color: AppColors.primary,
                    ),
                    if (student.grade.isNotEmpty)
                      _metaPill(
                        icon: Icons.school_outlined,
                        label: student.grade,
                        color: AppColors.textSecondary,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _metaPill({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: color,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _roundIconButton({
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, size: 17, color: color),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- contact

  Widget _contactCard(BuildContext context) {
    return StudentInfoCard(
      icon: Icons.call_outlined,
      title: 'معلومات التواصل',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _contactRow(label: 'هاتف الطالب', phone: student.phone),
          const SizedBox(height: 10),
          _contactRow(label: 'هاتف ولي الأمر', phone: student.parentPhone),
          if (student.address != null && student.address!.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            _infoRow(
              icon: Icons.location_on_outlined,
              label: 'العنوان',
              value: student.address!,
            ),
          ],
          if (student.school != null && student.school!.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            _infoRow(
              icon: Icons.apartment_outlined,
              label: 'المدرسة',
              value: student.school!,
            ),
          ],
        ],
      ),
    );
  }

  Widget _contactRow({required String label, required String phone}) {
    final hasPhone = phone.trim().isNotEmpty;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                hasPhone ? phone : 'غير متوفر',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: hasPhone ? FontWeight.w600 : FontWeight.w500,
                  color:
                      hasPhone ? AppColors.textPrimary : AppColors.textSecondary,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
        if (hasPhone) ...[
          _roundIconButton(
            icon: Icons.call_rounded,
            color: AppColors.accent,
            onPressed: () => onCall(phone),
          ),
          const SizedBox(width: 8),
          _roundIconButton(
            icon: FontAwesomeIcons.whatsapp.data,
            color: const Color(0xFF25D366),
            onPressed: () => onWhatsApp(phone),
          ),
        ],
      ],
    );
  }

  Widget _infoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: AppColors.textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ----------------------------------------------------------------- groups

  /// كل مجموعة على بعضها: اسمها، وتحتها اليوم والساعة.
  Widget _groupsCard() {
    return StudentInfoCard(
      icon: Icons.groups_outlined,
      title: 'المجموعات',
      child: groups.isEmpty
          ? const Text(
              'الطالب مش مضاف لأي مجموعة حاليًا',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < groups.length; i++) ...[
                  _groupRow(groups[i]),
                  if (i != groups.length - 1) const SizedBox(height: 8),
                ],
              ],
            ),
    );
  }

  Widget _groupRow(StudentGroupEntry group) {
    final hasDay = group.dayOfWeek.isNotEmpty;
    final hasTime = group.time.isNotEmpty;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            group.name,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 6),
          if (!hasDay && !hasTime)
            const Text(
              'مفيش ميعاد متسجل للمجموعة',
              style: TextStyle(
                fontSize: 11.5,
                color: AppColors.textSecondary,
                height: 1.2,
              ),
            )
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (hasDay)
                  _metaPill(
                    icon: Icons.calendar_today_rounded,
                    label: group.dayOfWeek,
                    color: AppColors.primary,
                  ),
                if (hasTime)
                  _metaPill(
                    icon: Icons.schedule_rounded,
                    label: group.time,
                    color: AppColors.secondaryDeep,
                  ),
              ],
            ),
        ],
      ),
    );
  }

  // --------------------------------------------------------------------- QR

  Widget _qrCard(BuildContext context) {
    // QR Data format: studentId|studentName|studentCode (required by scanner)
    final qrData = '${student.id}|${student.name}|${student.studentCode}';
    return StudentInfoCard(
      icon: Icons.qr_code_2,
      title: 'كود الطالب',
      child: Column(
        children: [
          Center(
            child: RepaintBoundary(
              key: qrKey,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: QrImageView(
                  data: qrData,
                  version: QrVersions.auto,
                  size: 150,
                  backgroundColor: Colors.white,
                  errorCorrectionLevel: QrErrorCorrectLevel.H,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            student.studentCode,
            textDirection: TextDirection.ltr,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'امسح الكود للتحضير السريع',
            style: TextStyle(
              fontSize: 11.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
