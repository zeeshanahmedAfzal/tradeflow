import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_layout.dart';

class AppSurface extends StatelessWidget {
  const AppSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppLayout.space16), this.borderRadius,
  });

  final double? borderRadius;
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(borderRadius ?? AppLayout.radius16),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}
