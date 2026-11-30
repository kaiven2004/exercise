import 'package:excise/app/app_scope.dart';
import 'package:excise/app/theme.dart';
import 'package:excise/data/models/food_models.dart';
import 'package:excise/data/repositories/recipe_repository.dart';
import 'package:excise/ui/screens/recipe_detail_screen.dart';
import 'package:excise/ui/screens/recipe_editor_screen.dart';
import 'package:excise/ui/widgets/food_format.dart';
import 'package:flutter/material.dart';

/// 我的菜谱：把常吃的搭配存下来，按配料克数自动算热量。
class RecipeListScreen extends StatefulWidget {
  const RecipeListScreen({super.key});

  @override
  State<RecipeListScreen> createState() => _RecipeListScreenState();
}

class _RecipeListScreenState extends State<RecipeListScreen> {
  LocalRecipeRepository? _repo;
  List<Recipe> _recipes = const [];
  bool _loading = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final repo = AppScope.of(context).recipes;
    if (identical(repo, _repo)) return;
    _repo = repo;
    _loadRecipes();
  }

  Future<void> _loadRecipes() async {
    await _repo?.init();
    if (!mounted) return;
    setState(() {
      _recipes = _repo?.getRecipes() ?? const [];
      _loading = false;
    });
  }

  Future<void> _openEditor({Recipe? recipe}) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RecipeEditorScreen(recipe: recipe, onSaved: _loadRecipes),
      ),
    );
    if (mounted) _loadRecipes();
  }

  Future<void> _openDetail(Recipe recipe) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RecipeDetailScreen(recipeId: recipe.id),
      ),
    );
    if (mounted) _loadRecipes();
  }

  Future<void> _deleteRecipe(Recipe recipe) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除菜谱'),
        content: Text('确定要删除「${recipe.name}」吗？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('删除', style: TextStyle(color: AppTheme.accentRed)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _repo?.deleteRecipe(recipe.id);
    if (mounted) _loadRecipes();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgMain,
      appBar: AppBar(
        title: const Text('我的菜谱'),
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.textPrimary,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
              children: [
                Row(
                  children: [
                    const Text(
                      '菜谱',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                    ),
                    const Spacer(),
                    Text(
                      '${_recipes.length} 个',
                      style: const TextStyle(fontSize: 12, color: AppTheme.textTertiary),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (_recipes.isEmpty)
                  _emptyRecipes()
                else
                  for (final recipe in _recipes) ...[
                    _recipeCard(recipe),
                    const SizedBox(height: 10),
                  ],
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        backgroundColor: AppTheme.accentWarm,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded, size: 20),
        label: const Text('新建菜谱'),
      ),
    );
  }

  Widget _recipeCard(Recipe recipe) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () => _openDetail(recipe),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 6, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.divider.withValues(alpha: 0.45)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppTheme.accentWarm.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.menu_book_rounded, size: 18, color: AppTheme.accentWarm),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          recipe.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${recipe.ingredients.length} 种配料 · 总重 ${formatFoodGrams(recipe.totalGrams)}',
                          style: const TextStyle(fontSize: 11, color: AppTheme.textTertiary),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${recipe.caloriesKcal}',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                        ),
                        const Text('kcal', style: TextStyle(fontSize: 9, color: AppTheme.textTertiary)),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_horiz_rounded, size: 20, color: AppTheme.textTertiary),
                    tooltip: '更多',
                    onSelected: (value) {
                      if (value == 'edit') _openEditor(recipe: recipe);
                      if (value == 'delete') _deleteRecipe(recipe);
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(value: 'edit', child: Text('编辑')),
                      PopupMenuItem(value: 'delete', child: Text('删除')),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                '蛋白 ${formatFoodValue(recipe.protein)}g · 碳水 ${formatFoodValue(recipe.carbs)}g · 脂肪 ${formatFoodValue(recipe.fat)}g · 每 100g ${recipe.caloriesPer100g.round()} kcal',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyRecipes() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.divider.withValues(alpha: 0.45)),
      ),
      child: const Column(
        children: [
          Icon(Icons.menu_book_outlined, size: 38, color: AppTheme.textTertiary),
          SizedBox(height: 10),
          Text('还没有菜谱', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
          SizedBox(height: 4),
          Text(
            '把常吃的搭配存下来，按配料和克数自动算热量',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppTheme.textTertiary),
          ),
        ],
      ),
    );
  }
}
