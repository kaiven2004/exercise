import 'package:excise/app/app_scope.dart';
import 'package:excise/data/foods/food_data.dart';
import 'package:excise/data/models/food_models.dart';
import 'package:excise/data/repositories/recipe_repository.dart';
import 'package:excise/ui/screens/diet_plan_list_screen.dart';
import 'package:excise/ui/screens/recipe_list_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('食物库数据', () {
    test('id 唯一、数值非负、分类齐全', () {
      final ids = kFoods.map((f) => f.id).toSet();
      expect(ids.length, kFoods.length);
      for (final food in kFoods) {
        expect(food.name, isNotEmpty);
        expect(food.calories, greaterThanOrEqualTo(0));
        expect(food.protein, greaterThanOrEqualTo(0));
        expect(food.carbs, greaterThanOrEqualTo(0));
        expect(food.fat, greaterThanOrEqualTo(0));
      }
      final categories = kFoods.map((f) => f.category).toSet();
      for (final category in FoodCategory.values) {
        expect(categories, contains(category), reason: '缺少分类 ${category.label}');
      }
    });

    test('搜索支持名称与别名', () {
      final chicken = foodById('chicken_breast');
      expect(chicken, isNotNull);
      expect(chicken!.matches('鸡胸'), isTrue);
      expect(chicken.matches('鸡腿'), isFalse);

      final tomato = foodById('tomato')!;
      expect(tomato.matches('西红柿'), isTrue);
      expect(kFoods.where((f) => f.matches('番茄')).length, 1);
    });
  });

  group('菜谱计算', () {
    test('按配料克数换算热量与营养素', () {
      final chicken = foodById('chicken_breast')!;
      final ingredient = RecipeIngredient.fromFood(chicken, 200);

      expect(ingredient.calories, closeTo(266, 0.01));
      expect(ingredient.protein, closeTo(49.2, 0.01));
      expect(ingredient.carbs, closeTo(1.2, 0.01));
      expect(ingredient.fat, closeTo(6.4, 0.01));
    });

    test('整份菜谱汇总、每 100g 与 JSON 往返', () {
      final chicken = RecipeIngredient.fromFood(foodById('chicken_breast')!, 200);
      final rice = RecipeIngredient.fromFood(foodById('white_rice')!, 150);
      final recipe = Recipe(
        id: 'recipe_test',
        name: '鸡胸肉饭',
        note: '训练后吃',
        ingredients: [chicken, rice],
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 2),
      );

      expect(recipe.totalGrams, 350);
      expect(recipe.caloriesKcal, 440); // 266 + 174
      expect(recipe.totalGramsRounded, 350);
      expect(recipe.caloriesPer100g, closeTo(440 / 350 * 100, 0.01));
      expect(recipe.macros.protein, 53); // 49.2 + 3.9

      final restored = Recipe.fromJson(recipe.toJson());
      expect(restored.name, '鸡胸肉饭');
      expect(restored.note, '训练后吃');
      expect(restored.ingredients.length, 2);
      expect(restored.ingredients.first.grams, 200);
      expect(restored.caloriesKcal, 440);
    });
  });

  group('菜谱仓库', () {
    test('保存、更新、删除', () async {
      SharedPreferences.setMockInitialValues({});
      final repo = LocalRecipeRepository();
      await repo.init();

      final recipe = Recipe(
        id: 'recipe_repo',
        name: '测试菜谱',
        ingredients: [RecipeIngredient.fromFood(foodById('egg')!, 100)],
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      );
      await repo.saveRecipe(recipe);
      expect(repo.getRecipes().length, 1);
      expect(repo.getRecipe('recipe_repo')?.name, '测试菜谱');

      await repo.saveRecipe(recipe.copyWith(name: '改名菜谱', updatedAt: DateTime(2026, 1, 2)));
      expect(repo.getRecipes().length, 1);
      expect(repo.getRecipe('recipe_repo')?.name, '改名菜谱');

      await repo.deleteRecipe('recipe_repo');
      expect(repo.getRecipe('recipe_repo'), isNull);
      expect(repo.getRecipes(), isEmpty);
    });
  });

  group('食物与菜谱页面', () {
    testWidgets('食物库可以搜索并按克数换算', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final services = await AppServices.create();

      await tester.pumpWidget(
        AppScope(
          services: services,
          child: const MaterialApp(home: DietPlanListScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('食物库'), findsOneWidget);
      await tester.tap(find.text('食物库'));
      await tester.pumpAndSettle();

      expect(find.text('天然食物 · 点任意食物可按克数换算热量'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('food_search_input')), '鸡胸肉');
      await tester.pumpAndSettle();

      expect(find.text('共 1 种'), findsOneWidget);
      await tester.tap(find.text('鸡胸肉').last);
      await tester.pumpAndSettle();

      expect(find.text('按重量换算'), findsOneWidget);
      await tester.tap(find.text('200g'));
      await tester.pump();
      expect(find.text('266'), findsOneWidget);
      expect(find.text('蛋白 49.2g · 碳水 1.2g · 脂肪 6.4g'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('新建菜谱后按配料自动算热量', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final services = await AppServices.create();

      await tester.pumpWidget(
        AppScope(
          services: services,
          child: const MaterialApp(home: RecipeListScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('还没有菜谱'), findsOneWidget);
      await tester.tap(find.text('新建菜谱'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('recipe_name')), '鸡胸肉饭');
      await tester.tap(find.text('添加配料').first);
      await tester.pumpAndSettle();

      expect(find.text('选择食物'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('food_search_input')), '鸡胸');
      await tester.pumpAndSettle();
      await tester.tap(find.text('鸡胸肉'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('200g'));
      await tester.pump();
      await tester.tap(find.text('添加'));
      await tester.pumpAndSettle();

      expect(find.text('鸡胸肉'), findsOneWidget);
      expect(find.text('266'), findsOneWidget);

      await tester.tap(find.text('保存'));
      await tester.pumpAndSettle();

      expect(find.text('鸡胸肉饭'), findsOneWidget);
      expect(services.recipes.getRecipes().length, 1);
      expect(services.recipes.getRecipes().first.caloriesKcal, 266);

      await tester.tap(find.text('鸡胸肉饭'));
      await tester.pumpAndSettle();

      expect(find.text('菜谱详情'), findsOneWidget);
      expect(find.text('鸡胸肉'), findsOneWidget);
      expect(find.text('266'), findsOneWidget);
      expect(find.text('266 kcal'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}
