import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';

abstract final class AppTextStyles {
  static const pageTitle = TextStyle(
    fontSize: 22,
    height: 1.2,
    letterSpacing: -0.4,
    fontWeight: FontWeight.w700,
  );

  static const routeTitle = TextStyle(
    color: AppColors.primaryText,
    fontSize: 18,
    height: 1.25,
    fontWeight: FontWeight.w600,
  );

  static const sectionTitle = TextStyle(
    fontSize: 15,
    height: 1.3,
    fontWeight: FontWeight.w600,
  );

  static const body = TextStyle(fontSize: 14, height: 1.5);

  static const label = TextStyle(fontSize: 12, fontWeight: FontWeight.w600);

  static const metricLabel = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    letterSpacing: .25,
    color: AppColors.pineMuted,
  );

  static const financial = TextStyle(
    color: AppColors.primaryText,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static final featuredAmount = financial.copyWith(
    color: AppColors.surface,
    fontSize: 26,
    height: 1.2,
    letterSpacing: -.5,
  );

  static TextStyle profitLoss(num change, {bool onPine = false}) =>
      financial.copyWith(
        color: switch (change) {
          > 0 => onPine ? AppColors.pineGain : AppColors.profit,
          < 0 => onPine ? AppColors.pineLoss : AppColors.loss,
          _ => onPine ? AppColors.pineMuted : AppColors.neutralData,
        },
      );
}
