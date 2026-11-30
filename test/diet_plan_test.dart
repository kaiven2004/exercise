import 'package:excise/app/app_scope.dart';
import 'package:excise/data/models/nutrition_models.dart';
import 'package:excise/data/repositories/diet_plan_repository.dart';
import 'package:excise/ui/screens/custom_plan_list_screen.dart';
import 'package:excise/ui/screens/diet_plan_list_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('饮食计划模型', () {
    test('JSON 往返保留数值与结构', () {
      final plan = kDietPresets
          .firstWhere((p) => p.id == 'carb_cycle')
          .build(planId: 'plan_json', now: DateTime(2026, 1, 2));
      final firstDay = plan.days.first.copyWith(
        target: const DietMacros(calories: 2200, protein: 180, carbs: 260, fat: 60),
        meals: [
          const DietMeal(
            id: 'm1',
            name: '早餐',
            time: '07:30',
            items: '燕麦 50g\n鸡蛋 2 个',
            macros: DietMacros(calories: 500, protein: 30, carbs: 60, fat: 15),
          ),
        ],
      );
      final filled = plan.copyWith(
        name: '测试碳循环',
        note: '高碳日放在练腿日',
        days: [firstDay, ...plan.days.skip(1)],
      );

      final restored = DietPlan.fromJson(filled.toJson());

      expect(restored.id, 'plan_json');
      expect(restored.name, '测试碳循环');
      expect(restored.goal, DietGoal.fatLoss);
      expect(restored.structure, DietStructure.carbCycle);
      expect(restored.note, '高碳日放在练腿日');
      expect(restored.days.length, 7);
      expect(restored.days.first.target.calories, 2200);
      expect(restored.days.first.meals.first.items, '燕麦 50g\n鸡蛋 2 个');
      expect(restored.days.first.meals.first.macros.carbs, 60);
      expect(restored.averageDaily.calories, (2200 / 7).round());
    });

    test('目标留空时回落到餐次合计', () {
      const day = DietDay(
        id: 'd1',
        label: '每日',
        meals: [
          DietMeal(id: 'm1', name: '早餐', macros: DietMacros(protein: 30, carbs: 40, fat: 10)),
          DietMeal(id: 'm2', name: '午餐', macros: DietMacros(protein: 40, carbs: 60, fat: 15)),
        ],
      );

      expect(day.target.isEmpty, isTrue);
      expect(day.effective.protein, 70);
      expect(day.effective.carbs, 100);
      expect(day.effective.fat, 25);
      // 未填热量时按 4/4/9 折算。
      expect(day.effective.effectiveCalories, 70 * 4 + 100 * 4 + 25 * 9);
    });

    test('骨架模板天数与餐次正确，数值全部留空', () {
      final byId = {for (final p in kDietPresets) p.id: p};
      expect(byId['fat_loss']!.build(planId: 'a').days.length, 1);
      expect(byId['carb_cycle']!.build(planId: 'b').days.length, 7);
      expect(byId['carb_taper']!.build(planId: 'c').days.length, 4);
      expect(byId['blank']!.build(planId: 'd').days.length, 1);

      final cycle = byId['carb_cycle']!.build(planId: 'e');
      expect(cycle.days.map((d) => d.label).toList(), [
        '高碳日',
        '中碳日',
        '低碳日',
        '中碳日',
        '低碳日',
        '中碳日',
        '高碳日',
      ]);
      for (final day in cycle.days) {
        expect(day.target.isEmpty, isTrue);
        expect(day.meals.length, 4);
        for (final meal in day.meals) {
          expect(meal.macros.isEmpty, isTrue);
          expect(meal.items, isEmpty);
        }
      }
      expect(cycle.calorieLabel, '热量待设置');
    });

    test('复制计划会重排内部 id 并改名', () {
      final plan = kDietPresets.first.build(planId: 'origin', now: DateTime(2026, 1, 1));
      final copy = plan.duplicated(newId: 'copy', now: DateTime(2026, 1, 2));

      expect(copy.name, '${plan.name} (副本)');
      expect(copy.days.length, plan.days.length);
      expect(copy.days.first.id, 'copy_d0');
      expect(copy.days.first.id, isNot(plan.days.first.id));
      expect(copy.days.first.meals.first.id, isNot(plan.days.first.meals.first.id));
    });
  });

  group('饮食计划仓库', () {
    test('保存、复制、删除', () async {
      SharedPreferences.setMockInitialValues({});
      final repo = LocalDietPlanRepository();
      await repo.init();

      final plan = kDietPresets.first.build(planId: 'diet_repo', now: DateTime(2026, 1, 1));
      await repo.savePlan(plan);
      expect(repo.getPlans().length, 1);
      expect(repo.getPlan('diet_repo')?.name, '减脂计划');

      final copy = await repo.duplicatePlan(plan);
      expect(copy, isNotNull);
      expect(repo.getPlans().length, 2);
      final ids = repo.getPlans().map((p) => p.id).toSet();
      expect(ids.length, 2);

      await repo.savePlan(plan.copyWith(name: '减脂计划 2'));
      expect(repo.getPlan('diet_repo')?.name, '减脂计划 2');
      expect(repo.getPlans().length, 2);

      await repo.deletePlan('diet_repo');
      expect(repo.getPlan('diet_repo'), isNull);
      expect(repo.getPlans().length, 1);
    });

    test('坏数据不影响其他计划读取', () async {
      final good = kDietPresets.first.build(planId: 'diet_good', now: DateTime(2026, 1, 1));
      SharedPreferences.setMockInitialValues({
        'diet_plans': ['not json', '{"id":"diet_good"}'],
      });
      final broken = LocalDietPlanRepository();
      await broken.init();

      // 第二条虽然是残缺 JSON，但字段都有默认值，不应抛错。
      expect(broken.getPlans().length, 1);
      expect(broken.getPlans().first.id, 'diet_good');
      expect(good.name, '减脂计划');
    });
  });

  group('饮食计划页面', () {
    testWidgets('使用骨架模板后可以保存并查看详情', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await initializeDateFormatting('zh_CN', null);
      final services = await AppServices.create();

      await tester.pumpWidget(
        AppScope(
          services: services,
          child: const MaterialApp(home: DietPlanListScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('骨架模板'), findsOneWidget);
      expect(find.text('我的饮食计划'), findsOneWidget);
      expect(find.text('还没有饮食计划'), findsOneWidget);

      await tester.tap(find.text('使用模板').first);
      await tester.pumpAndSettle();

      expect(find.text('编辑饮食计划'), findsOneWidget);
      await tester.tap(find.text('保存'));
      await tester.pumpAndSettle();

      final plans = services.dietPlans.getPlans();
      expect(plans.length, 1);
      expect(plans.first.name, '减脂计划');
      expect(plans.first.days.length, 1);
      expect(find.text('减脂计划'), findsWidgets);

      await tester.ensureVisible(find.text('减脂计划').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('减脂计划').last);
      await tester.pumpAndSettle();

      expect(find.text('饮食计划详情'), findsOneWidget);
      expect(find.text('平均每日营养'), findsOneWidget);
      expect(find.text('目标待设置'), findsOneWidget);
      expect(find.text('每日'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('计划 Tab 顶部可以进入饮食板块', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await initializeDateFormatting('zh_CN', null);
      final services = await AppServices.create();

      await tester.pumpWidget(
        AppScope(
          services: services,
          child: const MaterialApp(home: CustomPlanListScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('饮食计划'), findsOneWidget);
      await tester.tap(find.text('饮食计划'));
      await tester.pumpAndSettle();

      expect(find.text('骨架模板'), findsOneWidget);
      expect(find.text('我的饮食计划'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}
