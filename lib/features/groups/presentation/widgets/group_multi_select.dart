import 'package:flutter/material.dart';

import '../../../../config/theme/app_colors.dart';
import '../../data/models/group_model.dart';
import '../../data/teacher_groups_cache.dart';

/// اختيار مجموعات الطالب (واحدة أو أكتر، أو ولا واحدة).
///
/// بيستخدم [TeacherGroupsCache] فالمجموعات بتظهر فورًا من الكاش، وأي
/// مجموعة جديدة بتتعمل بتظهر هنا على طول من غير ما الشاشة تتعاد.
class GroupMultiSelect extends StatefulWidget {
  final String teacherId;
  final List<GroupModel> selected;
  final ValueChanged<List<GroupModel>> onChanged;
  final String title;
  final String subtitle;

  const GroupMultiSelect({
    super.key,
    required this.teacherId,
    required this.selected,
    required this.onChanged,
    this.title = 'المجموعات',
    this.subtitle = 'اختياري — سيبها فاضية لو عايز تضيفه من غير مجموعة',
  });

  @override
  State<GroupMultiSelect> createState() => _GroupMultiSelectState();
}

class _GroupMultiSelectState extends State<GroupMultiSelect> {
  List<GroupModel> _groups = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _groups = TeacherGroupsCache.instance.cached(widget.teacherId) ?? const [];
    _loading = _groups.isEmpty;
    TeacherGroupsCache.instance.revision.addListener(_onCacheChanged);
    _load();
  }

  @override
  void dispose() {
    TeacherGroupsCache.instance.revision.removeListener(_onCacheChanged);
    super.dispose();
  }

  void _onCacheChanged() {
    if (!mounted) return;
    final cached = TeacherGroupsCache.instance.cached(widget.teacherId);
    if (cached == null) return;
    setState(() {
      _groups = cached;
      _loading = false;
    });
  }

  Future<void> _load() async {
    final groups = await TeacherGroupsCache.instance.load(widget.teacherId);
    if (!mounted) return;
    setState(() {
      _groups = groups;
      _loading = false;
    });
  }

  bool _isSelected(GroupModel group) =>
      widget.selected.any((g) => g.id == group.id);

  /// «الصف الثالث الثانوي - السبت - 4:30 م»
  /// أسماء المجموعات عند المدرس بتتكرر (نفس الصف)، فاليوم والوقت هما اللي
  /// بيفرّقوا بينها. لو الاسم أصلًا فيه اليوم مانكررهوش.
  String _groupLabel(GroupModel group) {
    final parts = <String>[group.name.trim()];
    final day = group.dayOfWeek.trim();
    final time = group.time.trim();

    final nameHasDay =
        day.isNotEmpty && parts.first.toLowerCase().contains(day.toLowerCase());

    if (day.isNotEmpty && !nameHasDay) parts.add(day);
    if (time.isNotEmpty) parts.add(time);

    return parts.where((p) => p.isNotEmpty).join(' - ');
  }

  void _toggle(GroupModel group) {
    final next = [...widget.selected];
    if (_isSelected(group)) {
      next.removeWhere((g) => g.id == group.id);
    } else {
      next.add(group);
    }
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Row(
              children: [
                const Icon(Icons.groups_rounded,
                    color: AppColors.primary, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (widget.selected.isNotEmpty)
                  Text(
                    '${widget.selected.length} مختارة',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              widget.subtitle,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ),
          const SizedBox(height: 6),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else if (_groups.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
              child: Text(
                'مفيش مجموعات لسه — تقدر تضيف الطالب وتعمله مجموعة بعدين',
                style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
              ),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 240),
              child: ListView.builder(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                itemCount: _groups.length,
                itemBuilder: (context, index) {
                  final group = _groups[index];
                  final selected = _isSelected(group);
                  return CheckboxListTile(
                    value: selected,
                    onChanged: (_) => _toggle(group),
                    dense: true,
                    controlAffinity: ListTileControlAffinity.leading,
                    activeColor: AppColors.primary,
                    title: Text(
                      _groupLabel(group),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: group.grade.isEmpty
                        ? null
                        : Text(
                            group.grade,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                  );
                },
              ),
            ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}
