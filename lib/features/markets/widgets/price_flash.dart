import 'package:flutter/material.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../core/constants/app_colors.dart';

class PriceFlash extends StatefulWidget {
  const PriceFlash({
    super.key,
    required this.ltpPaise,
    required this.previousPaise,
    required this.child,
  });

  final int ltpPaise;
  final int previousPaise;
  final Widget child;

  @override
  State<PriceFlash> createState() => _PriceFlashState();
}

class _PriceFlashState extends State<PriceFlash>
    with SingleTickerProviderStateMixin {
  late final _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 160),
  );
  Color _tint = Colors.transparent;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!TickerMode.of(context)) _fade.stop();
  }

  @override
  void didUpdateWidget(covariant PriceFlash oldWidget) {
    super.didUpdateWidget(oldWidget);
    _flashIfNeeded(oldWidget);
  }

  void _flashIfNeeded(PriceFlash oldWidget) {
    final movement = widget.ltpPaise - widget.previousPaise;
    if (widget.ltpPaise == oldWidget.ltpPaise ||
        movement == 0 ||
        !TickerMode.of(context) ||
        MediaQuery.disableAnimationsOf(context)) {
      return;
    }
    _tint = movement > 0 ? AppColors.profit : AppColors.loss;
    _fade.forward(from: 0);
  }

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _fade,
      child: widget.child,
      builder: (context, child) => DefaultTextStyle.merge(
        style: AppTextStyles.financial.copyWith(
          color: _fade.isAnimating
              ? Color.lerp(_tint, AppColors.primaryText, _fade.value)
              : AppColors.primaryText,
        ),
        child: child!,
      ),
    );
  }
}
