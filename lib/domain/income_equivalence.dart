/// Turns a live income amount into a small, relatable everyday milestone.
String incomeEquivalence(double cents) {
  const milestones = <({int cents, String item})>[
    (cents: 990, item: '一杯瑞幸'),
    (cents: 2000, item: '一杯星巴克'),
    (cents: 3500, item: '一顿工作餐'),
    (cents: 5000, item: '一张电影票'),
    (cents: 8000, item: '一次短途打车'),
    (cents: 12000, item: '一顿小火锅'),
    (cents: 18000, item: '一箱零食'),
    (cents: 25000, item: '一副入门耳机'),
    (cents: 35000, item: '一把机械键盘'),
    (cents: 50000, item: '一双运动鞋'),
    (cents: 80000, item: '一晚品质酒店'),
    (cents: 120000, item: '一次周末短途游'),
    (cents: 200000, item: '一台入门平板'),
    (cents: 350000, item: '一部新手机'),
    (cents: 500000, item: '一台轻薄笔记本'),
  ];
  if (cents < milestones.first.cents) {
    final remaining = ((milestones.first.cents - cents).clamp(0, 990) / 100)
        .toStringAsFixed(1);
    return '再赚 ¥$remaining，就是${milestones.first.item}';
  }
  var selected = milestones.first;
  for (final milestone in milestones) {
    if (cents < milestone.cents) break;
    selected = milestone;
  }
  return '约等于${selected.item}';
}
