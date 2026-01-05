import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class StatusChip extends StatelessWidget {
  final String label;
  final bool isActive;
  final Color? color;

  const StatusChip({
    super.key,
    required this.label,
    this.isActive = false,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    // For LIVE status, use orange accent; otherwise use success or text color
    final chipColor = color ?? (isActive && label.toUpperCase() == 'LIVE' 
        ? AppTheme.accent 
        : (isActive ? AppTheme.success : AppTheme.textTertiary));
    final backgroundColor = chipColor.withValues(alpha: 0.15);
    final borderColor = chipColor.withValues(alpha: 0.3);
    
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spacing12,
        vertical: AppTheme.spacing6,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        border: Border.all(
          color: borderColor,
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isActive)
            Container(
              width: 6,
              height: 6,
              margin: const EdgeInsets.only(right: AppTheme.spacing6),
              decoration: BoxDecoration(
                color: chipColor,
                shape: BoxShape.circle,
              ),
            ),
          Text(
            label,
            style: TextStyle(
              color: chipColor,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

