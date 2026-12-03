import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_layout.dart';
import '../../../core/widgets/app_surface.dart';
import '../controllers/trade_controller.dart';
import '../models/trade_estimate.dart';

class QuantityControl extends StatefulWidget {
  const QuantityControl({super.key, required this.ticket});

  final TradeController ticket;

  @override
  State<QuantityControl> createState() => _QuantityControlState();
}

class _QuantityControlState extends State<QuantityControl> {
  late final _text = TextEditingController(text: widget.ticket.input);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _setQuantity(int value) {
    final text = value.toString();
    _text.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    widget.ticket.setQuantity(text);
  }

  @override
  Widget build(BuildContext context) {
    return AppSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Quantity', style: AppTextStyles.sectionTitle),
          const SizedBox(height: AppLayout.space8),
          Obx(() {
            final quantity = widget.ticket.quantity;
            final count = quantity.value;
            final error = quantity.error;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton.outlined(
                      tooltip: 'Decrease quantity',
                      onPressed: count != null && count > 1
                          ? () => _setQuantity(count - 1)
                          : null,
                      icon: const Icon(Icons.remove),
                    ),
                    const SizedBox(width: AppLayout.space8),
                    Expanded(
                      child: TextField(
                        controller: _text,
                        onChanged: widget.ticket.setQuantity,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.financial,
                        decoration: InputDecoration(
                          labelText: 'Order quantity',
                          isDense: true,
                          filled: true,
                          fillColor: AppColors.background,
                          contentPadding:
                              const EdgeInsets.all(AppLayout.space8),
                          border: const OutlineInputBorder(
                            borderRadius: BorderRadius.all(
                              Radius.circular(AppLayout.radius12),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: const BorderRadius.all(
                              Radius.circular(AppLayout.radius12),
                            ),
                            borderSide: BorderSide(
                              color: error == null
                                  ? AppColors.border
                                  : AppColors.loss,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppLayout.space8),
                    IconButton.outlined(
                      tooltip: 'Increase quantity',
                      onPressed: count == TradeEstimate.maxQuantity
                          ? null
                          : () => _setQuantity(count == null ? 1 : count + 1),
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppLayout.space8),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(error,
                          style: const TextStyle(color: AppColors.loss)),
                    ),
                  ),
                const SizedBox(height: AppLayout.space8),
                Wrap(
                  spacing: AppLayout.space8,
                  children: [
                    for (final preset in const [1, 5, 10, 25])
                      ChoiceChip(
                        label: Text('$preset'),
                        selected: count == preset,
                        showCheckmark: false,
                        selectedColor: AppColors.softAccent,
                        onSelected: (_) => _setQuantity(preset),
                      ),
                  ],
                ),
              ],
            );
          }),
        ],
      ),
    );
  }
}
