import '../../../core/market/market_price_format.dart';

String portfolioMoney(BigInt? paise, {bool signed = false}) {
  if (paise == null) return '—';
  final prefix = signed && paise.sign > 0 ? '+' : '';
  return '$prefix${MarketPriceFormat.exactInr(paise)}';
}

String portfolioPercent(BigInt? basisPoints, {bool signed = false}) {
  if (basisPoints == null) return '—';
  final digits = basisPoints.abs().toString().padLeft(3, '0');
  final boundary = digits.length - 2;
  final prefix = basisPoints.isNegative
      ? '-'
      : (signed && basisPoints.sign > 0 ? '+' : '');
  return '$prefix${digits.substring(0, boundary)}.${digits.substring(boundary)}%';
}
