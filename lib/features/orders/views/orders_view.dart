import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_layout.dart';
import '../../../core/market/market_price_format.dart';
import '../../../core/widgets/app_surface.dart';
import '../controllers/orders_controller.dart';
import '../models/executed_order.dart';
import '../widgets/order_details.dart';

enum _DateFilter { today, custom }

class OrdersView extends GetView<OrdersController> {
  const OrdersView({super.key});

  Future<void> _selectDate(BuildContext context, OrdersController orders,
      _DateFilter selection) async {
    if (selection == _DateFilter.today) {
      orders.selectPeriod(null);
      return;
    }
    final now = DateTime.now();
    final previous = orders.customPeriod;
    final selectionRange = await showDateRangePicker(
      context: context,
      firstDate: orders
          .firstSelectableDate(DateTime(now.year - 1, now.month, now.day)),
      lastDate: now,
      initialDateRange: previous == null
          ? null
          : DateTimeRange(start: previous.start, end: previous.end),
      builder: (context, picker) {
        final keyboardInsets = MediaQuery.viewInsetsOf(context);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppLayout.space16),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 480,
                  maxHeight: 540 + keyboardInsets.vertical,
                ),
                child: DatePickerTheme(
                  data: DatePickerTheme.of(context).copyWith(
                    rangePickerBackgroundColor: AppColors.surface,
                    rangePickerShape: const RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.all(Radius.circular(AppLayout.radius16)),
                    ),
                  ),
                  child: picker!,
                ),
              ),
            ),
          ),
        );
      },
    );
    if (selectionRange != null && context.mounted) {
      orders
          .selectPeriod((start: selectionRange.start, end: selectionRange.end));
    }
  }

  @override
  Widget build(BuildContext context) {
    final orders = controller;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Padding(
          padding: const EdgeInsets.all(AppLayout.space16),
          child: NestedScrollView(
            headerSliverBuilder: (context, _) => [
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                            child: Text('Order History',
                                style: AppTextStyles.pageTitle)),
                        PopupMenuButton<_DateFilter>(
                          tooltip: 'Filter orders by date',
                          position: PopupMenuPosition.under,
                          icon: const Icon(Icons.calendar_today_outlined,
                              color: AppColors.brand),
                          onSelected: (selection) =>
                              _selectDate(context, orders, selection),
                          itemBuilder: (context) {
                            final isToday = orders.customPeriod == null;
                            return [
                              CheckedPopupMenuItem(
                                checked: isToday,
                                value: _DateFilter.today,
                                child: const Text('Today'),
                              ),
                              CheckedPopupMenuItem(
                                checked: !isToday,
                                value: _DateFilter.custom,
                                child: const Text('Custom dates'),
                              ),
                            ];
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: AppLayout.space8),
                    Obx(() => _PeriodSummary(
                        period: orders.customPeriod, pnl: orders.periodPnl)),
                    const SizedBox(height: AppLayout.space8),
                    Obx(() => SegmentedButton<OrderFilter>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(
                                value: OrderFilter.all, label: Text('All')),
                            ButtonSegment(
                                value: OrderFilter.buy, label: Text('Buy')),
                            ButtonSegment(
                                value: OrderFilter.sell, label: Text('Sell')),
                          ],
                          selected: {orders.filter},
                          onSelectionChanged: (selection) =>
                              orders.select(selection.single),
                          style: ButtonStyle(
                            side: const WidgetStatePropertyAll(
                                BorderSide(color: AppColors.border)),
                            backgroundColor: WidgetStateProperty.resolveWith(
                              (states) => states.contains(WidgetState.selected)
                                  ? AppColors.softAccent
                                  : AppColors.surface,
                            ),
                            foregroundColor: WidgetStateProperty.resolveWith(
                              (states) => states.contains(WidgetState.selected)
                                  ? AppColors.brand
                                  : AppColors.primaryText,
                            ),
                          ),
                        )),
                    const SizedBox(height: AppLayout.space16),
                  ],
                ),
              ),
            ],
            body: Obx(() {
              final account = orders.repository.account;
              if (account == null) {
                return Center(
                    child: Text(orders.repository.loadError ??
                        'Loading order history…'));
              }
              final visible = orders.visibleOrders;
              if (visible.isEmpty) {
                return Center(
                  child: SingleChildScrollView(
                    primary: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.receipt_long_outlined,
                            color: AppColors.brand, size: 30),
                        const SizedBox(height: AppLayout.space8),
                        Text(
                          orders.filter == OrderFilter.all
                              ? (account.orders.isEmpty
                                  ? 'No orders yet'
                                  : 'No orders for these dates')
                              : 'No ${orders.filter.name} orders yet',
                          style: AppTextStyles.sectionTitle,
                        ),
                        if (orders.filter == OrderFilter.all &&
                            account.orders.isEmpty)
                          const Text('Executed trades will appear here.',
                              style: TextStyle(color: AppColors.secondaryText)),
                      ],
                    ),
                  ),
                );
              }
              return ClipRRect(
                borderRadius: BorderRadius.circular(AppLayout.radius16),
                child: ListView.separated(
                  key: ValueKey(orders.customPeriod),
                  itemCount: visible.length,
                  itemBuilder: (context, index) => _OrderRow(
                    key: ValueKey(visible[index].id),
                    order: visible[index],
                  ),
                  separatorBuilder: (context, _) => const Divider(height: 1),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _PeriodSummary extends StatelessWidget {
  const _PeriodSummary({required this.period, required this.pnl});

  final OrderPeriod? period;
  final BigInt? pnl;

  @override
  Widget build(BuildContext context) {
    final dates = MaterialLocalizations.of(context);
    final range = period;
    final String label;
    if (range == null) {
      label = 'Today';
    } else {
      final start = dates.formatShortDate(range.start);
      final end = dates.formatShortDate(range.end);
      label = start == end ? start : '$start – $end';
    }
    final paise = pnl;
    final amount = paise == null
        ? 'Unavailable'
        : '${paise.sign > 0 ? '+' : ''}${MarketPriceFormat.exactInr(paise)}';
    return AppSurface(
      padding: const EdgeInsets.symmetric(
          horizontal: AppLayout.space16, vertical: AppLayout.space8),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppLayout.space8,
        runSpacing: 4,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Realized P&L', style: AppTextStyles.sectionTitle),
              Text(label,
                  style: AppTextStyles.label
                      .copyWith(color: AppColors.secondaryText)),
            ],
          ),
          Text(amount, style: AppTextStyles.profitLoss(paise?.sign ?? 0)),
        ],
      ),
    );
  }
}

class _OrderRow extends StatelessWidget {
  const _OrderRow({super.key, required this.order});
  final ExecutedOrder order;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.surface,
      child: Padding(
        padding: const EdgeInsets.all(AppLayout.space16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: AppLayout.space8,
              runSpacing: AppLayout.space8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(order.symbol, style: AppTextStyles.sectionTitle),
                OrderSideBadge(order.side),
                Text(
                  order.status.name.toUpperCase(),
                  style: AppTextStyles.label.copyWith(color: AppColors.brand),
                ),
              ],
            ),
            Text(order.companyName,
                style: const TextStyle(
                    color: AppColors.secondaryText, fontSize: 12)),
            const Divider(height: AppLayout.space24),
            OrderDetails(order: order, compact: true),
          ],
        ),
      ),
    );
  }
}
