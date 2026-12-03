import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'bindings/market_binding.dart';
import 'bindings/trading_binding.dart';
import 'routes/app_pages.dart';
import 'theme/app_theme.dart';

class TradeFlowApp extends StatefulWidget {
  const TradeFlowApp({super.key});

  @override
  State<TradeFlowApp> createState() => _TradeFlowAppState();
}

class _TradeFlowAppState extends State<TradeFlowApp> {
  final _marketBinding = MarketBinding();
  final _tradingBinding = TradingBinding();

  @override
  void dispose() {
    _tradingBinding.dispose();
    _marketBinding.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'TradeFlow',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      themeMode: ThemeMode.light,
      initialBinding: BindingsBuilder(() {
        _marketBinding.dependencies();
        _tradingBinding.dependencies();
      }),
      initialRoute: AppPages.home,
      getPages: AppPages.pages,
    );
  }
}
