/// Turns a live income amount into a small, relatable everyday milestone.
String incomeEquivalence(double cents) {
  if (cents < 990) {
    final remaining = ((990 - cents).clamp(0, 990) / 100).toStringAsFixed(1);
    return '再赚 ¥$remaining，就是一杯瑞幸';
  }
  if (cents < 2000) return '约等于 1 杯瑞幸';
  if (cents < 4000) return '约等于 1 杯星巴克';
  if (cents < 6000) return '约等于 1 顿工作餐';
  if (cents < 10000) return '约等于 1 张电影票';

  final coffees = (cents / 2000).floor();
  return '约等于 $coffees 杯星巴克';
}
