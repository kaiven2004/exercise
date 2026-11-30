import 'package:excise/app/app_scope.dart';
import 'package:excise/app/theme.dart';
import 'package:excise/data/models/food_models.dart';
import 'package:excise/ui/screens/recipe_editor_screen.dart';
import 'package:excise/ui/widgets/food_format.dart';
import 'package:flutter/material.dart';

/// 菜谱详情：总热量、总重、每 100g 和配料明细。
class RecipeDetailScreen extends StatefulWidget {
  final String recipeId;

  const RecipeDetailScreen({super.key, required this.recipeId});

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  Recipe? _recipe;
  bool _loading = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load();
  }

  void _load() {
    final recipe = AppScope.of(context).recipes.getRecipe(widget.recipeId);
    setState(() {
      _recipe = recipe;
      _loading = false;
    });
  }

  Future<void> _edit() async {
    final recipe = _recipe;
    if (recipe == null) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RecipeEditorScreen(recipe: recipe),
      ),
    );
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final recipe = _recipe;
    return Scaffold(
      backgroundColor: AppTheme.bgMain,
      appBar: AppBar(
        title: const Text('菜谱详情'),
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.textPrimary,
        actions: [
          if (recipe != null)
            TextButton(
              onPressed: _edit,
              child: const Text(
                '编辑',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.primary),
              ),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : recipe == null
              ? const Center(
                  child: Text('菜谱不存在', style: TextStyle(fontSize: 14, color: AppTheme.textTertiary)),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                  children: [
                    _headerCard(recipe),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        const Text(
                          '配料',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                        ),
                        const Spacer(),
                        Text(
                          '${recipe.ingredients.length} 种',
                          style: const TextStyle(fontSize: 12, color: AppTheme.textTertiary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (recipe.ingredients.isEmpty)
                      _emptyIngredients()
                    else
                      for (final ingredient in recipe.ingredients) ...[
                        _ingredientRow(ingredient),
                        const SizedBox(height: 8),
                      ],
                    const SizedBox(height: 8),
                    const Text(
                      '按食物库每 100g 估算，实际热量随品牌、做法和调料用量变化。',
                      style: TextStyle(fontSize: 11, color: AppTheme.textTertiary, height: 1.5),
                    ),
                  ],
                ),
    );
  }

  Widget _headerCard(Recipe recipe) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.divider.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            recipe.name,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
          ),
          if (recipe.note.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              recipe.note,
              style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary, height: 1.5),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '${recipe.caloriesKcal}',
                style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700, color: AppTheme.accentWarm),
              ),
              const SizedBox(width: 4),
              const Text('kcal', style: TextStyle(fontSize: 11, color: AppTheme.textTertiary)),
              const Spacer(),
              Text(
                '总重 ${formatFoodGrams(recipe.totalGrams)}',
                style: const TextStyle(fontSize: 12, color: AppTheme.textTertiary),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _macroTile('蛋白', recipe.protein)),
              Expanded(child: _macroTile('碳水', recipe.carbs)),
              Expanded(child: _macroTile('脂肪', recipe.fat)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('每 100g', style: TextStyle(fontSize: 10, color: AppTheme.textTertiary)),
                    const SizedBox(height: 2),
                    Text(
                      '${recipe.caloriesPer100g.round()} kcal',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _macroTile(String label, double value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 10, color: AppTheme.textTertiary)),
        const SizedBox(height: 2),
        Text(
          '${formatFoodValue(value)}g',
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
        ),
      ],
    );
  }

  Widget _ingredientRow(RecipeIngredient ingredient) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.divider.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  ingredient.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                ),
              ),
              Text(
                formatFoodGrams(ingredient.grams),
                style: const TextStyle(fontSize: 11, color: AppTheme.textTertiary),
              ),
              const SizedBox(width: 10),
              Text(
                '${ingredient.calories.round()} kcal',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            '蛋白 ${formatFoodValue(ingredient.protein)}g · 碳水 ${formatFoodValue(ingredient.carbs)}g · 脂肪 ${formatFoodValue(ingredient.fat)}g',
            style: const TextStyle(fontSize: 10, color: AppTheme.textTertiary),
          ),
        ],
      ),
    );
  }

  Widget _emptyIngredients() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.divider.withValues(alpha: 0.45)),
      ),
      child: const Column(
        children: [
          Icon(Icons.restaurant_outlined, size: 30, color: AppTheme.textTertiary),
          SizedBox(height: 6),
          Text('没有配料', style: TextStyle(fontSize: 12, color: AppTheme.textTertiary)),
        ],
      ),
    );
  }
}
