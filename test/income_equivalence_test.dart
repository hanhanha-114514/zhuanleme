import 'package:flutter_test/flutter_test.dart';
import 'package:zhuanleme/domain/income_equivalence.dart';

void main() {
  test('uses familiar milestones at the requested price points', () {
    expect(incomeEquivalence(990), '约等于 1 杯瑞幸');
    expect(incomeEquivalence(2000), '约等于 1 杯星巴克');
    expect(incomeEquivalence(4000), '约等于 1 顿工作餐');
  });

  test('shows progress toward the first milestone', () {
    expect(incomeEquivalence(900), '再赚 ¥0.9，就是一杯瑞幸');
  });
}
