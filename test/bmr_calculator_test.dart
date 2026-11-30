import 'package:excise/app/app_scope.dart';
import 'package:excise/data/services/bmr_calculator.dart';
import 'package:excise/ui/screens/diet_plan_list_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('基础代谢计算', () {
    test('男性 Mifflin-St Jeor 公式结果', () {
      final result = calculateBmr(
        gender: Gender.male,
        age: 30,
        heightCm: 180,
        weightKg: 80,
        activity: ActivityLevel.sedentary,
      );

      expect(result, isNotNull);
      // 10×80 + 6.25×180 − 5×30 + 5 = 1780
      expect(result!.bmrKcal, 1780);
      expect(result.tdeeKcal, 2136);
    });

    test('女性公式比男性低 166 kcal', () {
      final male = calculateBmr(
        gender: Gender.male,
        age: 30,
        heightCm: 180,
        weightKg: 80,
        activity: ActivityLevel.sedentary,
      )!;
      final female = calculateBmr(
        gender: Gender.female,
        age: 30,
        heightCm: 180,
        weightKg: 80,
        activity: ActivityLevel.sedentary,
      )!;

      expect(male.bmr - female.bmr, 166);
      expect(female.bmrKcal, 1614);
      expect(female.tdeeKcal, 1937);
    });

    test('活动系数与参考热量区间', () {
      final result = calculateBmr(
        gender: Gender.male,
        age: 30,
        heightCm: 180,
        weightKg: 80,
        activity: ActivityLevel.moderate,
      )!;

      expect(result.tdeeKcal, 2759);
      expect(result.fatLossLow, 2207);
      expect(result.fatLossHigh, 2483);
      expect(result.maintainKcal, 2759);
      expect(result.gainLow, 2897);
      expect(result.gainHigh, 3173);
      expect(result.proteinLow, 128);
      expect(result.proteinHigh, 176);
    });

    test('输入超出合理范围时返回 null', () {
      BmrResult? run({int age = 30, int height = 180, int weight = 80}) => calculateBmr(
            gender: Gender.male,
            age: age,
            heightCm: height,
            weightKg: weight,
            activity: ActivityLevel.moderate,
          );

      expect(run(age: 9), isNull);
      expect(run(age: 101), isNull);
      expect(run(height: 99), isNull);
      expect(run(height: 251), isNull);
      expect(run(weight: 29), isNull);
      expect(run(weight: 301), isNull);
      expect(run(), isNotNull);
    });
  });

  testWidgets('从饮食页进入计算器并实时更新结果', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final services = await AppServices.create();

    await tester.pumpWidget(
      AppScope(
        services: services,
        child: const MaterialApp(home: DietPlanListScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('基础代谢计算器'), findsOneWidget);
    await tester.tap(find.text('基础代谢计算器'));
    await tester.pumpAndSettle();

    expect(find.text('活动水平'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('bmr_age')), '30');
    await tester.enterText(find.byKey(const Key('bmr_height')), '180');
    await tester.enterText(find.byKey(const Key('bmr_weight')), '80');
    await tester.pump();

    // 默认中度活动 ×1.55；先切到久坐和女性，再滚动看结果。
    await tester.tap(find.text('久坐 · ×1.2'));
    await tester.pump();
    await tester.tap(find.text('女'));
    await tester.pump();

    await tester.drag(find.byType(ListView), const Offset(0, -350));
    await tester.pumpAndSettle();

    expect(find.text('1614'), findsOneWidget);
    expect(find.text('1937'), findsOneWidget);
    expect(find.text('1549–1743 kcal'), findsOneWidget);

    await tester.tap(find.text('清空'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -350));
    await tester.pumpAndSettle();
    expect(find.text('填好年龄、身高、体重后自动计算'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
