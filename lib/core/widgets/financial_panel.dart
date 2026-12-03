import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_layout.dart';

/// A dark surface for the primary financial readout on a screen.
class FinancialPanel extends StatelessWidget {
  const FinancialPanel({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.pine,
        borderRadius: BorderRadius.all(Radius.circular(AppLayout.radius16)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppLayout.space16),
        child: child,
      ),
    );
  }
}
