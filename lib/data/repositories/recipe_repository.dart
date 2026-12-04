import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/food_models.dart';

/// 自定义菜谱本地仓库。菜谱里的配料保存了营养快照，不依赖食物库后续改动。
class LocalRecipeRepository extends ChangeNotifier {
  static const _key = 'recipes';
  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  /// 导入备份后让页面重新读取菜谱。
  void reload() => notifyListeners();

  List<Recipe> getRecipes() {
    final jsons = _prefs?.getStringList(_key) ?? [];
    final recipes = <Recipe>[];
    for (final s in jsons) {
      try {
        recipes.add(Recipe.fromJson(jsonDecode(s) as Map<String, dynamic>));
      } catch (_) {
        // 单条坏数据不应该让整个菜谱页打不开。
      }
    }
    recipes.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return recipes;
  }

  Recipe? getRecipe(String id) {
    for (final recipe in getRecipes()) {
      if (recipe.id == id) return recipe;
    }
    return null;
  }

  Future<void> saveRecipe(Recipe recipe) async {
    if (_prefs == null) return;
    final recipes = getRecipes();
    final index = recipes.indexWhere((r) => r.id == recipe.id);
    if (index >= 0) {
      recipes[index] = recipe;
    } else {
      recipes.add(recipe);
    }
    await _prefs!.setStringList(
      _key,
      recipes.map((r) => jsonEncode(r.toJson())).toList(),
    );
    notifyListeners();
  }

  Future<void> deleteRecipe(String id) async {
    if (_prefs == null) return;
    final recipes = getRecipes()..removeWhere((r) => r.id == id);
    await _prefs!.setStringList(
      _key,
      recipes.map((r) => jsonEncode(r.toJson())).toList(),
    );
    notifyListeners();
  }
}
