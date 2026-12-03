abstract final class MarketPriceFormat {
  static final _thousands = RegExp(r'\B(?=(?:\d{2})*\d{3}$)');

  static String inr(int paise) {
    final absolute = paise.abs();
    final rupees = (absolute ~/ 100).toString();
    final fraction = (absolute % 100).toString().padLeft(2, '0');
    return _formatInr(rupees, fraction, negative: paise < 0);
  }

  static String exactInr(BigInt paise) {
    final digits = paise.abs().toString().padLeft(3, '0');
    final boundary = digits.length - 2;
    return _formatInr(
      digits.substring(0, boundary),
      digits.substring(boundary),
      negative: paise.isNegative,
    );
  }

  static String _formatInr(String rupees, String fraction,
      {required bool negative}) {
    final grouped = rupees.replaceAll(_thousands, ',');
    return '${negative ? '-' : ''}₹$grouped.$fraction';
  }

  static String change(int paise, double percent) {
    final amount = '${paise > 0 ? '+' : ''}${inr(paise)}';
    final magnitude = percent.abs().toStringAsFixed(2);
    final sign = magnitude == '0.00' ? '' : (percent < 0 ? '-' : '+');
    return '$amount ($sign$magnitude%)';
  }
}
