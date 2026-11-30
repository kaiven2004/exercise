import 'nutrition_models.dart';

/// 食物分类。天然食物按来源粗分，够筛选就行。
enum FoodCategory {
  staple('谷薯'),
  meat('肉蛋'),
  seafood('水产'),
  dairy('豆奶'),
  vegetable('蔬菜'),
  fruit('水果'),
  nutFat('坚果油脂'),
  other('其他');

  const FoodCategory(this.label);

  final String label;

  static FoodCategory fromName(String? name) =>
      FoodCategory.values.firstWhere((e) => e.name == name, orElse: () => FoodCategory.other);
}

/// 食物条目，营养值均按「每 100g 可食部」记录。
class FoodItem {
  final String id;
  final String name;
  final FoodCategory category;

  /// 别名，用于搜索，例如「西红柿」对应番茄。
  final List<String> aliases;

  final double calories;
  final double protein;
  final double carbs;
  final double fat;

  /// 备注，例如「熟重」「生重」。
  final String note;

  const FoodItem({
    required this.id,
    required this.name,
    required this.category,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    this.aliases = const [],
    this.note = '',
  });

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    if (name.toLowerCase().contains(q)) return true;
    return aliases.any((alias) => alias.toLowerCase().contains(q));
  }

  double caloriesFor(double grams) => calories * grams / 100;
  double proteinFor(double grams) => protein * grams / 100;
  double carbsFor(double grams) => carbs * grams / 100;
  double fatFor(double grams) => fat * grams / 100;
}

/// 菜谱里的一条配料。保存加入时的营养快照，食物库调整后旧菜谱不会被改动。
class RecipeIngredient {
  final String foodId;
  final String name;
  final double grams;
  final double caloriesPer100g;
  final double proteinPer100g;
  final double carbsPer100g;
  final double fatPer100g;

  const RecipeIngredient({
    required this.foodId,
    required this.name,
    required this.grams,
    required this.caloriesPer100g,
    required this.proteinPer100g,
    required this.carbsPer100g,
    required this.fatPer100g,
  });

  factory RecipeIngredient.fromFood(FoodItem food, double grams) => RecipeIngredient(
        foodId: food.id,
        name: food.name,
        grams: grams,
        caloriesPer100g: food.calories,
        proteinPer100g: food.protein,
        carbsPer100g: food.carbs,
        fatPer100g: food.fat,
      );

  double get calories => caloriesPer100g * grams / 100;
  double get protein => proteinPer100g * grams / 100;
  double get carbs => carbsPer100g * grams / 100;
  double get fat => fatPer100g * grams / 100;

  RecipeIngredient copyWith({double? grams}) => RecipeIngredient(
        foodId: foodId,
        name: name,
        grams: grams ?? this.grams,
        caloriesPer100g: caloriesPer100g,
        proteinPer100g: proteinPer100g,
        carbsPer100g: carbsPer100g,
        fatPer100g: fatPer100g,
      );

  Map<String, dynamic> toJson() => {
        'foodId': foodId,
        'name': name,
        'grams': grams,
        'caloriesPer100g': caloriesPer100g,
        'proteinPer100g': proteinPer100g,
        'carbsPer100g': carbsPer100g,
        'fatPer100g': fatPer100g,
      };

  factory RecipeIngredient.fromJson(Map<String, dynamic> json) => RecipeIngredient(
        foodId: json['foodId'] as String? ?? '',
        name: json['name'] as String? ?? '',
        grams: _readDouble(json['grams']),
        caloriesPer100g: _readDouble(json['caloriesPer100g']),
        proteinPer100g: _readDouble(json['proteinPer100g']),
        carbsPer100g: _readDouble(json['carbsPer100g']),
        fatPer100g: _readDouble(json['fatPer100g']),
      );
}

/// 自定义菜谱：名称、备注和一组带克数的配料。
class Recipe {
  final String id;
  final String name;
  final String note;
  final List<RecipeIngredient> ingredients;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Recipe({
    required this.id,
    required this.name,
    required this.ingredients,
    required this.createdAt,
    required this.updatedAt,
    this.note = '',
  });

  double get totalGrams =>
      ingredients.fold(0, (sum, item) => sum + item.grams);

  double get calories =>
      ingredients.fold(0, (sum, item) => sum + item.calories);

  double get protein =>
      ingredients.fold(0, (sum, item) => sum + item.protein);

  double get carbs =>
      ingredients.fold(0, (sum, item) => sum + item.carbs);

  double get fat =>
      ingredients.fold(0, (sum, item) => sum + item.fat);

  int get totalGramsRounded => totalGrams.round();
  int get caloriesKcal => calories.round();

  /// 成品每 100g 的热量，方便和食物库对照。
  double get caloriesPer100g =>
      totalGrams <= 0 ? 0 : calories / totalGrams * 100;

  DietMacros get macros => DietMacros(
        calories: caloriesKcal,
        protein: protein.round(),
        carbs: carbs.round(),
        fat: fat.round(),
      );

  Recipe copyWith({
    String? name,
    String? note,
    List<RecipeIngredient>? ingredients,
    DateTime? updatedAt,
  }) =>
      Recipe(
        id: id,
        name: name ?? this.name,
        note: note ?? this.note,
        ingredients: ingredients ?? this.ingredients,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'note': note,
        'ingredients': ingredients.map((e) => e.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Recipe.fromJson(Map<String, dynamic> json) => Recipe(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        note: json['note'] as String? ?? '',
        ingredients: (json['ingredients'] as List<dynamic>? ?? const [])
            .map((e) => RecipeIngredient.fromJson(e as Map<String, dynamic>))
            .toList(),
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
        updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? DateTime.now(),
      );
}

double _readDouble(dynamic value) => (value as num?)?.toDouble() ?? 0;
