import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/trade_route.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_layout.dart';
import '../../../core/market/controllers/market_controller.dart';
import '../../../core/widgets/app_surface.dart';
import '../widgets/market_overview.dart';
import '../widgets/stock_row.dart';

class MarketsView extends StatefulWidget {
  const MarketsView({super.key});

  @override
  State<MarketsView> createState() => _MarketsViewState();
}

class _MarketsViewState extends State<MarketsView> {
  final _search = TextEditingController();
  final _query = ''.obs;
  late final _market = Get.find<MarketController>();

  @override
  void dispose() {
    _search.dispose();
    _query.close();
    super.dispose();
  }

  void _clearSearch() {
    _search.clear();
    _query.value = '';
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const PortfolioSnapshot(),
                    const SizedBox(height: AppLayout.space16),
                    _searchField(),
                  ],
                ),
              ),
            ),
            Obx(_buildResults),
          ],
        ),
      ),
    );
  }

  Widget _searchField() {
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppLayout.radius12)),
      borderSide: BorderSide(color: AppColors.border),
    );

    return TextField(
      controller: _search,
      onChanged: (value) => _query.value = value,
      textInputAction: TextInputAction.search,
      autocorrect: false,
      style: AppTextStyles.body,
      decoration: InputDecoration(
        labelText: 'Search stocks',
        hintText: 'Symbol or company name',
        isDense: true,
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(vertical: AppLayout.space8),
        prefixIcon: const Icon(Icons.search, size: 20),
        suffixIcon: Obx(
          () => _query.value.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  tooltip: 'Clear search',
                  onPressed: _clearSearch,
                  icon: const Icon(Icons.close, size: 18),
                ),
        ),
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: const BorderSide(color: AppColors.brand),
        ),
      ),
    );
  }

  Widget _buildResults() {
    final query = _query.value.trim().toLowerCase();
    final matches = query.isEmpty
        ? _market.stocks
        : _market.stocks
            .where((stock) =>
                stock.symbol.toLowerCase().contains(query) ||
                stock.companyName.toLowerCase().contains(query))
            .toList(growable: false);
    final indices = {
      for (var index = 0; index < matches.length; index++)
        ValueKey(matches[index].symbol): index,
    };

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      sliver: SliverMainAxisGroup(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppLayout.space8),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppLayout.space8,
                runSpacing: AppLayout.space8,
                children: [
                  const Text('NSE Equities', style: AppTextStyles.sectionTitle),
                  Text(
                    '${matches.length} ${matches.length == 1 ? 'instrument' : 'instruments'}',
                    style: AppTextStyles.label
                        .copyWith(color: AppColors.secondaryText),
                  ),
                ],
              ),
            ),
          ),
          if (matches.isEmpty)
            const SliverToBoxAdapter(
              child: AppSurface(child: Text('No matching stocks')),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final stock = matches[index];
                  return _StockSurface(
                    key: ValueKey(stock.symbol),
                    first: index == 0,
                    last: index == matches.length - 1,
                    child: StockRow(
                      quote: _market.requireQuote(stock.symbol),
                      onTap: () => TradeRoute.open(stock.symbol),
                    ),
                  );
                },
                childCount: matches.length,
                findChildIndexCallback: (key) => indices[key],
              ),
            ),
        ],
      ),
    );
  }
}

class _StockSurface extends StatelessWidget {
  const _StockSurface({
    super.key,
    required this.first,
    required this.last,
    required this.child,
  });

  final bool first;
  final bool last;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const radius = Radius.circular(AppLayout.radius12);
    const border = BorderSide(color: AppColors.border);
    final corners = BorderRadius.vertical(
      top: first ? radius : Radius.zero,
      bottom: last ? radius : Radius.zero,
    );
    return ClipRRect(
      borderRadius: corners,
      child: DecoratedBox(
        decoration: const BoxDecoration(color: AppColors.surface),
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            border: Border(
              top: first ? border : BorderSide.none,
              left: border,
              right: border,
              bottom: border,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}
