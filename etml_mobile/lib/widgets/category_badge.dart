import 'package:flutter/material.dart';

import '../core/theme.dart';

class CategoryBadge extends StatelessWidget {
  const CategoryBadge({
    super.key,
    required this.category,
    this.confidence,
    this.onTap,
    this.compact = false,
    this.selected = false,
    this.showIcon = true,
  });

  final String category;
  final double? confidence;
  final VoidCallback? onTap;
  final bool compact;
  final bool selected;
  final bool showIcon;

  bool get _lowConfidence => confidence != null && confidence! < 0.60;

  @override
  Widget build(BuildContext context) {
    final color = _lowConfidence ? EtmlColors.warning : colorFor(category);
    final percent = confidence == null ? null : (confidence! * 100).round();

    return InkWell(
      onTap: onTap,
      canRequestFocus: onTap != null,
      borderRadius: BorderRadius.circular(99),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 10 : 14,
          // Tappable badges need a finger-sized target.
          vertical: onTap != null ? 12 : (compact ? 5 : 10),
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.09),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: color.withValues(alpha: selected ? 0.72 : 0.34),
            width: selected ? 1.4 : 1,
          ),
        ),
        child: AnimatedSize(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showIcon) ...[
                Icon(iconFor(category), size: compact ? 15 : 17, color: color),
                SizedBox(width: compact ? 6 : 8),
              ],
              Text(
                percent == null ? category : '$category ($percent%)',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (selected || (onTap != null && confidence != null)) ...[
                const SizedBox(width: 6),
                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  size: 16,
                  color: color,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static Color colorFor(String value) {
    return switch (value) {
      'Food' => const Color(0xFF1B7A43),
      'Transport' => EtmlColors.blue,
      'Bills' => const Color(0xFF855600),
      'Shopping' => EtmlColors.violet,
      'Health' => const Color(0xFFB02A5B),
      'Entertainment' => const Color(0xFF0A6788),
      'Education' => EtmlColors.accent,
      _ => const Color(0xFF4F5864),
    };
  }

  static IconData iconFor(String value) {
    return switch (value) {
      'Food' => Icons.restaurant_rounded,
      'Transport' => Icons.directions_car_rounded,
      'Bills' => Icons.bolt_rounded,
      'Shopping' => Icons.shopping_bag_rounded,
      'Health' => Icons.favorite_rounded,
      'Entertainment' => Icons.movie_rounded,
      'Education' => Icons.school_rounded,
      _ => Icons.auto_awesome_rounded,
    };
  }
}
