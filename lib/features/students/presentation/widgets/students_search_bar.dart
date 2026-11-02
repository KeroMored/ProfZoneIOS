import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';

import '../../../../config/theme/app_colors.dart';

class StudentsSearchBar extends StatefulWidget {
  final Function(String) onSearch;

  const StudentsSearchBar({
    super.key,
    required this.onSearch,
  });

  @override
  State<StudentsSearchBar> createState() => _StudentsSearchBarState();
}

class _StudentsSearchBarState extends State<StudentsSearchBar> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      color: AppColors.surface,
      child: TextField(
        controller: _controller,
        decoration: InputDecoration(
          hintText: 'Search by name, phone, or code...',
          prefixIcon: const Icon(Icons.search, color: AppColors.textSecondary),
          suffixIcon: _controller.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, color: AppColors.textSecondary),
                  onPressed: () {
                    _controller.clear();
                    widget.onSearch('');
                    setState(() {});
                  },
                )
              : null,
          filled: true,
          fillColor: AppColors.background,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
        ),
        onChanged: (value) {
          setState(() {});
          widget.onSearch(value);
        },
      ),
    );
  }
}
