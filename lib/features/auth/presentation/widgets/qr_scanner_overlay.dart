import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';
import '../../../../config/theme/app_colors.dart';

class QRScannerOverlay extends StatelessWidget {
  const QRScannerOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ColorFiltered(
          colorFilter: const ColorFilter.mode(
            Colors.black54,
            BlendMode.srcOut,
          ),
          child: Stack(
            children: [
              Container(
                decoration: const BoxDecoration(
                  color: Colors.black,
                  backgroundBlendMode: BlendMode.dstOut,
                ),
              ),
              Align(
                alignment: Alignment.center,
                child: Container(
                  height: context.w(75),
                  width: context.w(75),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(context.w(6)),
                  ),
                ),
              ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.center,
          child: Container(
            height: context.w(75),
            width: context.w(75),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white, width: context.w(0.75)),
              borderRadius: BorderRadius.circular(context.w(6)),
            ),
            child: Stack(
              children: [
                _buildCorner(context, Alignment.topLeft, true, true),
                _buildCorner(context, Alignment.topRight, false, true),
                _buildCorner(context, Alignment.bottomLeft, true, false),
                _buildCorner(context, Alignment.bottomRight, false, false),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCorner(BuildContext context, Alignment alignment, bool isLeft, bool isTop) {
    return Align(
      alignment: alignment,
      child: Container(
        height: context.w(12.5),
        width: context.w(12.5),
        decoration: BoxDecoration(
          border: Border(
            top: isTop
                ? BorderSide(color: Colors.green, width: context.w(1.25))
                : BorderSide.none,
            bottom: !isTop
                ? BorderSide(color: Colors.green, width: context.w(1.25))
                : BorderSide.none,
            left: isLeft
                ? BorderSide(color: Colors.green, width: context.w(1.25))
                : BorderSide.none,
            right: !isLeft
                ? BorderSide(color: Colors.green, width: context.w(1.25))
                : BorderSide.none,
          ),
          borderRadius: BorderRadius.only(
            topLeft: (isLeft && isTop) ? Radius.circular(context.w(6)) : Radius.zero,
            topRight: (!isLeft && isTop) ? Radius.circular(context.w(6)) : Radius.zero,
            bottomLeft: (isLeft && !isTop) ? Radius.circular(context.w(6)) : Radius.zero,
            bottomRight: (!isLeft && !isTop) ? Radius.circular(context.w(6)) : Radius.zero,
          ),
        ),
      ),
    );
  }
}
