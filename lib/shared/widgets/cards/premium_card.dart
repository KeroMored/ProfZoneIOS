// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/utils/responsive_helper.dart';
import '../../../config/theme/app_colors.dart';

/// Premium card with hover effects, animations, and depth
class PremiumCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;
  final double? elevation;
  final Color? backgroundColor;
  final BorderRadius? borderRadius;
  final bool showHoverEffect;
  final Gradient? gradient;

  const PremiumCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding,
    this.elevation,
    this.backgroundColor,
    this.borderRadius,
    this.showHoverEffect = true,
    this.gradient,
  });

  @override
  State<PremiumCard> createState() => _PremiumCardState();
}

class _PremiumCardState extends State<PremiumCard>
    with SingleTickerProviderStateMixin {
  bool _isHovered = false;
  bool _isPressed = false;
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.98).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final padding = widget.padding ?? EdgeInsets.all(context.w(4));
    final borderRadius = widget.borderRadius ?? BorderRadius.circular(context.w(3));
    
    return MouseRegion(
      onEnter: widget.showHoverEffect ? (_) => _setHovered(true) : null,
      onExit: widget.showHoverEffect ? (_) => _setHovered(false) : null,
      child: GestureDetector(
        onTapDown: widget.onTap == null
            ? null
            : (_) {
                setState(() => _isPressed = true);
                _controller.forward();
                HapticFeedback.lightImpact();
              },
        onTapUp: widget.onTap == null
            ? null
            : (_) {
                setState(() => _isPressed = false);
                _controller.reverse();
                widget.onTap!();
              },
        onTapCancel: () {
          setState(() => _isPressed = false);
          _controller.reverse();
        },
        child: ScaleTransition(
          scale: _scaleAnimation,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            decoration: BoxDecoration(
              color: widget.backgroundColor ?? Colors.white,
              gradient: widget.gradient,
              borderRadius: borderRadius,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(_getElevation()),
                  blurRadius: _getBlurRadius(),
                  offset: Offset(0, _getOffset()),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: widget.onTap,
                borderRadius: borderRadius,
                child: Padding(
                  padding: padding,
                  child: widget.child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _setHovered(bool value) {
    setState(() => _isHovered = value);
  }

  double _getElevation() {
    if (_isPressed) return 0.05;
    if (_isHovered) return 0.15;
    return widget.elevation ?? 0.08;
  }

  double _getBlurRadius() {
    if (_isPressed) return 8;
    if (_isHovered) return 24;
    return 12;
  }

  double _getOffset() {
    if (_isPressed) return 2;
    if (_isHovered) return 8;
    return 4;
  }
}

/// Gradient card variant
class GradientCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final List<Color> gradientColors;
  final AlignmentGeometry begin;
  final AlignmentGeometry end;

  const GradientCard({
    super.key,
    required this.child,
    this.onTap,
    required this.gradientColors,
    this.begin = Alignment.topLeft,
    this.end = Alignment.bottomRight,
  });

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      onTap: onTap,
      gradient: LinearGradient(
        colors: gradientColors,
        begin: begin,
        end: end,
      ),
      child: child,
    );
  }
}

/// Glassmorphism card
class GlassCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double opacity;

  const GlassCard({
    super.key,
    required this.child,
    this.onTap,
    this.opacity = 0.1,
  });

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      onTap: onTap,
      backgroundColor: AppColors.background.withOpacity(opacity),
      child: child,
    );
  }
}
