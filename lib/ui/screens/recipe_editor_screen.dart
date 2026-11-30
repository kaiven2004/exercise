import 'package:excise/app/app_scope.dart';
import 'package:excise/app/theme.dart';
import 'package:excise/data/foods/food_data.dart';
import 'package:excise/data/models/food_models.dart';
import 'package:excise/ui/widgets/food_format.dart';
import 'package:excise/ui/widgets/food_pickers.dart';
import 'package:flutter/material.dart';

/// 菜谱编辑器：选食物、填克数，自动汇总热量和三大营养素。
class RecipeEditorScreen extends StatefulWidget {
  final Recipe? recipe;
  final VoidCallback? onSaved;

  const RecipeEditorScreen({super.key, this.recipe, this.onSaved});

  @override
  State<RecipeEditorScreen> createState() => _RecipeEditorScreenState();
}

class _RecipeEditorScreenState extends State<RecipeEditorScreen> {
  late final TextEditingController _name;
  late final TextEditingController _note;
  late List<RecipeIngredient> _ingredients;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.recipe?.name ?? '');
    _note = TextEditingController(text: widget.recipe?.note ?? '');
    _ingredients = List<RecipeIngredient>.of(widget.recipe?.ingredients ?? const []);
  }

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _addIngredient() async {
    final food = await pickFood(context);
    if (food == null || !mounted) return;
    final grams = await askFoodGrams(context, food);
    if (grams == null || !mounted) return;
    setState(() => _ingredients.add(RecipeIngredient.fromFood(food, grams)));
  }

  Future<void> _editIngredient(int index) async {
    final ingredient = _ingredients[index];
    final known = foodById(ingredient.foodId);
    final food = FoodItem(
      id: ingredient.foodId,
      name: ingredient.name,
      category: known?.category ?? FoodCategory.other,
      calories: ingredient.caloriesPer100g,
      protein: ingredient.proteinPer100g,
      carbs: ingredient.carbsPer100g,
      fat: ingredient.fatPer100g,
    );
    final grams = await askFoodGrams(
      context,
      food,
      initialGrams: ingredient.grams,
      actionLabel: '保存',
    );
    if (grams == null || !mounted) return;
    setState(() => _ingredients[index] = ingredient.copyWith(grams: grams));
  }

  Future<void> _save() async {
    if (_saving) return;
    if (_ingredients.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('至少添加一种配料')),
      );
      return;
    }
    setState(() => _saving = true);
    final now = DateTime.now();
    final base = widget.recipe;
    final recipe = Recipe(
      id: base?.id ?? 'recipe_${now.millisecondsSinceEpoch}',
      name: _name.text.trim().isEmpty ? '未命名菜谱' : _name.text.trim(),
      note: _note.text.trim(),
      ingredients: List.of(_ingredients),
      createdAt: base?.createdAt ?? now,
      updatedAt: now,
    );
    await AppScope.of(context).recipes.saveRecipe(recipe);
    if (!mounted) return;
    widget.onSaved?.call();
    Navigator.pop(context);
  }

  double _sum(double Function(RecipeIngredient item) value) =>
      _ingredients.fold(0, (sum, item) => sum + value(item));

  @override
  Widget build(BuildContext context) {
    final totalGrams = _sum((item) => item.grams);
    final kcal = _sum((item) => item.calories);
    return Scaffold(
      backgroundColor: AppTheme.bgMain,
      appBar: AppBar(
        title: Text(widget.recipe == null ? '新建菜谱' : '编辑菜谱'),
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.textPrimary,
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: const Text(
              '保存',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.primary),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          const Text(
            '菜谱名称',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 6),
          TextField(
            key: const Key('recipe_name'),
            controller: _name,
            decoration: const InputDecoration(hintText: '例如：鸡胸肉糙米饭'),
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 14),
          const Text(
            '备注',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _note,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(hintText: '做法、份量说明……可以留空'),
          ),
          const SizedBox(height: 16),
          _summaryCard(totalGrams, kcal),
          const SizedBox(height: 20),
          Row(
            children: [
              const Text(
                '配料',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
              ),
              const SizedBox(width: 6),
              Text(
                '${_ingredients.length} 种',
                style: const TextStyle(fontSize: 11, color: AppTheme.textTertiary),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: _addIngredient,
                icon: const Icon(Icons.add_rounded, size: 17),
                label: const Text('添加配料', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (_ingredients.isEmpty)
            _emptyIngredients()
          else
            for (var i = 0; i < _ingredients.length; i++) ...[
              _ingredientRow(i),
              const SizedBox(height: 8),
            ],
          const SizedBox(height: 8),
          SizedBox(
            height: 42,
            child: OutlinedButton.icon(
              onPressed: _addIngredient,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('添加配料'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.primary,
                side: const BorderSide(color: AppTheme.divider),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            '热量按食物库每 100g 估算；调料用量少时可以忽略，或单独加一条。',
            style: TextStyle(fontSize: 11, color: AppTheme.textTertiary, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _summaryCard(double totalGrams, double kcal) {
    final protein = _sum((item) => item.protein);
    final carbs = _sum((item) => item.carbs);
    final fat = _sum((item) => item.fat);
    final per100g = totalGrams <= 0 ? 0.0 : kcal / totalGrams * 100;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.divider.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '${kcal.round()}',
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: AppTheme.accentWarm),
              ),
              const SizedBox(width: 4),
              const Text('kcal', style: TextStyle(fontSize: 11, color: AppTheme.textTertiary)),
              const Spacer(),
              Text(
                '总重 ${formatFoodGrams(totalGrams)}',
                style: const TextStyle(fontSize: 11, color: AppTheme.textTertiary),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _macroTile('蛋白', protein)),
              Expanded(child: _macroTile('碳水', carbs)),
              Expanded(child: _macroTile('脂肪', fat)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('每 100g', style: TextStyle(fontSize: 10, color: AppTheme.textTertiary)),
                    const SizedBox(height: 2),
                    Text(
                      '${per100g.round()} kcal',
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

  Widget _ingredientRow(int index) {
    final ingredient = _ingredients[index];
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: () => _editIngredient(index),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.divider.withValues(alpha: 0.45)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ingredient.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${formatFoodGrams(ingredient.grams)} · 蛋白 ${formatFoodValue(ingredient.protein)}g · 碳水 ${formatFoodValue(ingredient.carbs)}g · 脂肪 ${formatFoodValue(ingredient.fat)}g',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10, color: AppTheme.textTertiary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${ingredient.calories.round()} kcal',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
              ),
              IconButton(
                onPressed: () => setState(() => _ingredients.removeAt(index)),
                icon: const Icon(Icons.close_rounded, size: 17, color: AppTheme.textTertiary),
                tooltip: '删除配料',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyIngredients() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.divider.withValues(alpha: 0.45)),
      ),
      child: const Column(
        children: [
          Icon(Icons.restaurant_outlined, size: 30, color: AppTheme.textTertiary),
          SizedBox(height: 6),
          Text('还没有配料', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textSecondary)),
          SizedBox(height: 2),
          Text('添加食物并填克数，热量会自己算', style: TextStyle(fontSize: 10, color: AppTheme.textTertiary)),
        ],
      ),
    );
  }
}
