import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import '../../../../core/utils/responsive_helper.dart';

import '../../../../config/theme/app_colors.dart';
import '../../data/models/dashboard_stats_model.dart';
import 'advertisement_card.dart';

class AdvertisementsSlider extends StatefulWidget {
  final List<Advertisement> advertisements;

  const AdvertisementsSlider({
    super.key,
    required this.advertisements,
  });

  @override
  State<AdvertisementsSlider> createState() => _AdvertisementsSliderState();
}

class _AdvertisementsSliderState extends State<AdvertisementsSlider> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    if (widget.advertisements.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Announcements',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
        ),
        const SizedBox(height: 16),
        CarouselSlider(
          options: CarouselOptions(
            height: 200,
            autoPlay: widget.advertisements.length > 1,
            autoPlayInterval: const Duration(seconds: 5),
            enlargeCenterPage: true,
            viewportFraction: 0.9,
            onPageChanged: (index, reason) {
              setState(() {
                _currentIndex = index;
              });
            },
          ),
          items: widget.advertisements.map((ad) {
            return AdvertisementCard(ad: ad);
          }).toList(),
        ),
        if (widget.advertisements.length > 1) ...[
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: widget.advertisements.asMap().entries.map((entry) {
              return Container(
                width: _currentIndex == entry.key ? 24 : 8,
                height: 8,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color: _currentIndex == entry.key
                      ? AppColors.primary
                      : AppColors.border,
                ),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }
}

