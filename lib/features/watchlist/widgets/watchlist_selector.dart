import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_layout.dart';
import '../models/watchlist_config.dart';

class WatchlistSelector extends StatefulWidget {
  const WatchlistSelector({
    super.key,
    required this.selected,
    required this.options,
    required this.onSelect,
  });

  final Watchlist selected;
  final List<Watchlist> options;
  final ValueChanged<String> onSelect;

  @override
  State<WatchlistSelector> createState() => _WatchlistSelectorState();
}

class _WatchlistSelectorState extends State<WatchlistSelector> {
  bool _expanded = false;

  void _setExpanded(bool expanded) {
    void update() {
      if (mounted && _expanded != expanded) {
        setState(() => _expanded = expanded);
      }
    }

    // Flutter can close the menu while rebuilding after a viewport resize.
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => update());
    } else {
      update();
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    const radius = Radius.circular(AppLayout.radius12);
    const shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(radius),
      side: BorderSide(color: AppColors.border),
    );

    return LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth;
      return MenuAnchor(
        consumeOutsideTap: true,
        crossAxisUnconstrained: false,
        onOpen: () => _setExpanded(true),
        onClose: () => _setExpanded(false),
        style: MenuStyle(
          alignment: AlignmentDirectional.bottomStart,
          visualDensity: VisualDensity.standard,
          backgroundColor: const WidgetStatePropertyAll(AppColors.surface),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          elevation: const WidgetStatePropertyAll(2),
          side:
              const WidgetStatePropertyAll(BorderSide(color: AppColors.border)),
          shape: WidgetStatePropertyAll(
            shape.copyWith(
                borderRadius: const BorderRadius.vertical(bottom: radius)),
          ),
          padding: const WidgetStatePropertyAll(EdgeInsets.all(4)),
          minimumSize: WidgetStatePropertyAll(Size(width, 0)),
          maximumSize: WidgetStatePropertyAll(Size(width, 288)),
        ),
        menuChildren: [
          for (final option in widget.options)
            MenuItemButton(
              style: MenuItemButton.styleFrom(
                visualDensity: VisualDensity.standard,
                minimumSize: Size(width - AppLayout.space8, 48),
                foregroundColor: option.id == selected.id
                    ? AppColors.brand
                    : AppColors.primaryText,
                backgroundColor: option.id == selected.id
                    ? AppColors.softAccent
                    : AppColors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppLayout.radius12),
                ),
              ),
              trailingIcon: option.id == selected.id
                  ? const Icon(Icons.check, size: 18)
                  : null,
              onPressed: () => widget.onSelect(option.id),
              child: _label(option),
            ),
        ],
        builder: (context, controller, child) => Semantics(
          label: 'Select watchlist',
          expanded: _expanded,
          child: OutlinedButton(
            key: const ValueKey('watchlist-selector'),
            style: OutlinedButton.styleFrom(
              minimumSize: Size(width, 48),
              visualDensity: VisualDensity.standard,
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppLayout.space16,
                AppLayout.space8,
                12,
                AppLayout.space8,
              ),
              backgroundColor: AppColors.surface,
              foregroundColor: AppColors.primaryText,
              shape: _expanded
                  ? shape.copyWith(
                      borderRadius: const BorderRadius.vertical(top: radius))
                  : shape,
            ),
            onPressed: () {
              if (controller.isOpen) {
                controller.close();
              } else {
                controller.open();
              }
            },
            child: Row(
              children: [
                const Icon(Icons.bookmark_border,
                    color: AppColors.brand, size: 19),
                const SizedBox(width: AppLayout.space8),
                Expanded(child: _label(selected)),
                const SizedBox(width: AppLayout.space8),
                Icon(
                  _expanded
                      ? Icons.keyboard_arrow_up
                      : Icons.keyboard_arrow_down,
                  color: AppColors.secondaryText,
                  size: 24,
                ),
              ],
            ),
          ),
        ),
      );
    });
  }

  static Widget _label(Watchlist list) => Text(
        '${list.name} (${list.symbols.length})',
        style: AppTextStyles.sectionTitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
}
