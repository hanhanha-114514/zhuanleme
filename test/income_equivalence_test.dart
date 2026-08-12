import 'package:flutter_test/flutter_test.dart';
import 'package:zhuanleme/domain/income_equivalence.dart';

void main() {
  test('uses familiar milestones at the requested price points', () {
    expect(incomeEquivalence(990), '约等于一杯瑞幸');
    expect(incomeEquivalence(2000), '约等于一杯星巴克');
    expect(incomeEquivalence(4000), '约等于一顿工作餐');
    expect(incomeEquivalence(12000), '约等于一顿小火锅');
    expect(incomeEquivalence(350000), '约等于一部新手机');
    expect(incomeEquivalence(600000), '约等于一台轻薄笔记本');
  });

  test('shows progress toward the first milestone', () {
    expect(incomeEquivalence(900), '再赚 ¥0.9，就是一杯瑞幸');
  });
}
