// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../config/theme/app_colors.dart';
import '../../../core/utils/responsive_helper.dart';

/// Premium animated button with scale animation and loading state
class AnimatedButton extends StatefulWidget {
  final VoidCallback onPressed;
  final String label;
  final IconData? icon;
  final bool isLoading;
  final bool isFullWidth;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final double? height;
  final EdgeInsetsGeometry? padding;

  const AnimatedButton({
    super.key,
    required this.onPressed,
    required this.label,
    this.icon,
    this.isLoading = false,
    this.isFullWidth = false,
    this.backgroundColor,
    this.foregroundColor,
    this.height,
    this.padding,
  });

  @override
  State<AnimatedButton> createState() => _AnimatedButtonState();
}

class _AnimatedButtonState extends State<AnimatedButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: widget.isLoading
          ? null
          : (_) {
              setState(() => _isPressed = true);
              _controller.forward();
              HapticFeedback.mediumImpact();
            },
      onTapUp: widget.isLoading
          ? null
          : (_) {
              setState(() => _isPressed = false);
              _controller.reverse();
              widget.onPressed();
            },
      onTapCancel: () {
        setState(() => _isPressed = false);
        _controller.reverse();
      },
      child: AnimatedScale(
        scale: _isPressed ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeInOut,
        child: Container(
          width: widget.isFullWidth ? double.infinity : null,
          height: widget.height ?? context.h(7),
          padding: widget.padding ??
              EdgeInsets.symmetric(
                horizontal: context.w(5),
                vertical: context.h(1.5),
              ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                widget.backgroundColor ?? AppColors.primary,
                (widget.backgroundColor ?? AppColors.primary)
                    .withOpacity(0.8),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(context.w(3)),
            boxShadow: [
              BoxShadow(
                color:
                    (widget.backgroundColor ?? AppColors.primary).withOpacity(0.3),
                blurRadius: context.w(3),
                offset: Offset(0, context.h(0.5)),
              ),
            ],
          ),
          child: widget.isLoading
              ? Center(
                  child: SizedBox(
                    height: context.w(6),
                    width: context.w(6),
                    child: const CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.5,
                    ),
                  ),
                )
              : Row(
                  mainAxisSize: widget.isFullWidth ? MainAxisSize.max : MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.icon != null) ...[
                      Icon(
                        widget.icon,
                        color: widget.foregroundColor ?? Colors.white,
                        size: context.icon(5),
                      ),
                      SizedBox(width: context.w(2)),
                    ],
                    Text(
                      widget.label,
                      style: TextStyle(
                        fontSize: context.f(4),
                        fontWeight: FontWeight.bold,
                        color: widget.foregroundColor ?? Colors.white,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Outlined animated button variant
class AnimatedOutlinedButton extends StatefulWidget {
  final VoidCallback onPressed;
  final String label;
  final IconData? icon;
  final bool isLoading;
  final bool isFullWidth;
  final Color? borderColor;
  final Color? foregroundColor;

  const AnimatedOutlinedButton({
    super.key,
    required this.onPressed,
    required this.label,
    this.icon,
    this.isLoading = false,
    this.isFullWidth = false,
    this.borderColor,
    this.foregroundColor,
  });

  @override
  State<AnimatedOutlinedButton> createState() => _AnimatedOutlinedButtonState();
}

class _AnimatedOutlinedButtonState extends State<AnimatedOutlinedButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: widget.isLoading
          ? null
          : (_) {
              setState(() => _isPressed = true);
              HapticFeedback.lightImpact();
            },
      onTapUp: widget.isLoading
          ? null
          : (_) {
              setState(() => _isPressed = false);
              widget.onPressed();
            },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedScale(
        scale: _isPressed ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeInOut,
        child: Container(
          width: widget.isFullWidth ? double.infinity : null,
          height: context.h(7),
          padding: EdgeInsets.symmetric(
            horizontal: context.w(5),
            vertical: context.h(1.5),
          ),
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(context.w(3)),
            border: Border.all(
              color: widget.borderColor ?? AppColors.primary,
              width: context.w(0.5),
            ),
          ),
          child: widget.isLoading
              ? Center(
                  child: SizedBox(
                    height: context.w(6),
                    width: context.w(6),
                    child: CircularProgressIndicator(
                      color: widget.foregroundColor ?? AppColors.primary,
                      strokeWidth: 2.5,
                    ),
                  ),
                )
              : Row(
                  mainAxisSize:
                      widget.isFullWidth ? MainAxisSize.max : MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.icon != null) ...[
                      Icon(
                        widget.icon,
                        color: widget.foregroundColor ?? AppColors.primary,
                        size: context.icon(5),
                      ),
                      SizedBox(width: context.w(2)),
                    ],
                    Text(
                      widget.label,
                      style: TextStyle(
                        fontSize: context.f(4),
                        fontWeight: FontWeight.bold,
                        color: widget.foregroundColor ?? AppColors.primary,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
