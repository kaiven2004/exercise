import 'dart:math' as math;

/// 饮食计划目标。
enum DietGoal {
  fatLoss('减脂'),
  muscleGain('增肌'),
  maintain('维持'),
  custom('自定义');

  const DietGoal(this.label);

  final String label;

  static DietGoal fromName(String? name) =>
      DietGoal.values.firstWhere((e) => e.name == name, orElse: () => DietGoal.custom);
}

/// 饮食计划结构，决定「按天怎么排碳水」。
enum DietStructure {
  balanced('常规三餐'),
  carbCycle('碳循环'),
  carbTaper('碳水渐降'),
  custom('自定义');

  const DietStructure(this.label);

  final String label;

  static DietStructure fromName(String? name) =>
      DietStructure.values.firstWhere((e) => e.name == name, orElse: () => DietStructure.custom);
}

/// 一组营养数值。热量单位 kcal，三大营养素单位 g。
class DietMacros {
  final int calories;
  final int protein;
  final int carbs;
  final int fat;

  const DietMacros({
    this.calories = 0,
    this.protein = 0,
    this.carbs = 0,
    this.fat = 0,
  });

  static const zero = DietMacros();

  bool get isEmpty => calories == 0 && protein == 0 && carbs == 0 && fat == 0;

  /// 没填热量时，用 4/4/9 折算。
  int get caloriesFromMacros => protein * 4 + carbs * 4 + fat * 9;

  int get effectiveCalories => calories > 0 ? calories : caloriesFromMacros;

  DietMacros operator +(DietMacros other) => DietMacros(
        calories: calories + other.calories,
        protein: protein + other.protein,
        carbs: carbs + other.carbs,
        fat: fat + other.fat,
      );

  DietMacros copyWith({int? calories, int? protein, int? carbs, int? fat}) => DietMacros(
        calories: calories ?? this.calories,
        protein: protein ?? this.protein,
        carbs: carbs ?? this.carbs,
        fat: fat ?? this.fat,
      );

  Map<String, dynamic> toJson() => {
        'calories': calories,
        'protein': protein,
        'carbs': carbs,
        'fat': fat,
      };

  factory DietMacros.fromJson(Map<String, dynamic>? json) {
    if (json == null) return zero;
    return DietMacros(
      calories: (json['calories'] as num?)?.toInt() ?? 0,
      protein: (json['protein'] as num?)?.toInt() ?? 0,
      carbs: (json['carbs'] as num?)?.toInt() ?? 0,
      fat: (json['fat'] as num?)?.toInt() ?? 0,
    );
  }
}

/// 一餐。`items` 用自由文本记录食材与份量，先不做食物库。
class DietMeal {
  final String id;
  final String name;
  final String time;
  final String items;
  final DietMacros macros;

  const DietMeal({
    required this.id,
    required this.name,
    this.time = '',
    this.items = '',
    this.macros = DietMacros.zero,
  });

  DietMeal copyWith({String? name, String? time, String? items, DietMacros? macros}) => DietMeal(
        id: id,
        name: name ?? this.name,
        time: time ?? this.time,
        items: items ?? this.items,
        macros: macros ?? this.macros,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'time': time,
        'items': items,
        'macros': macros.toJson(),
      };

  factory DietMeal.fromJson(Map<String, dynamic> json) => DietMeal(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        time: json['time'] as String? ?? '',
        items: json['items'] as String? ?? '',
        macros: DietMacros.fromJson(json['macros'] as Map<String, dynamic>?),
      );
}

/// 一天（或一个循环日/一周）的安排。
class DietDay {
  final String id;

  /// 例如「高碳日」「第 2 周」「每日」。
  final String label;

  /// 计划目标值；留空则回落到餐次合计。
  final DietMacros target;
  final List<DietMeal> meals;

  const DietDay({
    required this.id,
    required this.label,
    this.target = DietMacros.zero,
    this.meals = const [],
  });

  DietMacros get mealTotals =>
      meals.fold(DietMacros.zero, (sum, meal) => sum + meal.macros);

  /// 目标优先，逐项回落到餐次合计。
  DietMacros get effective => DietMacros(
        calories: target.calories > 0 ? target.calories : mealTotals.calories,
        protein: target.protein > 0 ? target.protein : mealTotals.protein,
        carbs: target.carbs > 0 ? target.carbs : mealTotals.carbs,
        fat: target.fat > 0 ? target.fat : mealTotals.fat,
      );

  DietDay copyWith({String? label, DietMacros? target, List<DietMeal>? meals}) => DietDay(
        id: id,
        label: label ?? this.label,
        target: target ?? this.target,
        meals: meals ?? this.meals,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'target': target.toJson(),
        'meals': meals.map((m) => m.toJson()).toList(),
      };

  factory DietDay.fromJson(Map<String, dynamic> json) => DietDay(
        id: json['id'] as String? ?? '',
        label: json['label'] as String? ?? '',
        target: DietMacros.fromJson(json['target'] as Map<String, dynamic>?),
        meals: (json['meals'] as List<dynamic>? ?? const [])
            .map((e) => DietMeal.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

/// 一份饮食计划。存本地，先不做账号同步。
class DietPlan {
  final String id;
  final String name;
  final DietGoal goal;
  final DietStructure structure;

  /// 备注：适用人群、执行要点、复称频率等。
  final String note;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<DietDay> days;

  const DietPlan({
    required this.id,
    required this.name,
    required this.goal,
    required this.structure,
    required this.createdAt,
    required this.updatedAt,
    this.note = '',
    this.days = const [],
  });

  /// 各天有效热量区间，用于列表摘要。
  String get calorieLabel {
    final values = days
        .map((d) => d.effective.effectiveCalories)
        .where((c) => c > 0)
        .toList();
    if (values.isEmpty) return '热量待设置';
    final min = values.reduce(math.min);
    final max = values.reduce(math.max);
    return min == max ? '$min kcal' : '$min–$max kcal';
  }

  /// 全天平均营养，详情页顶部用。
  DietMacros get averageDaily {
    if (days.isEmpty) return DietMacros.zero;
    var total = DietMacros.zero;
    for (final day in days) {
      total = total + day.effective;
    }
    return DietMacros(
      calories: (total.calories / days.length).round(),
      protein: (total.protein / days.length).round(),
      carbs: (total.carbs / days.length).round(),
      fat: (total.fat / days.length).round(),
    );
  }

  DietPlan copyWith({
    String? name,
    DietGoal? goal,
    DietStructure? structure,
    String? note,
    List<DietDay>? days,
    DateTime? updatedAt,
  }) =>
      DietPlan(
        id: id,
        name: name ?? this.name,
        goal: goal ?? this.goal,
        structure: structure ?? this.structure,
        note: note ?? this.note,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        days: days ?? this.days,
      );

  /// 复制一份，内部 id 全部重排，避免和原计划冲突。
  DietPlan duplicated({required String newId, DateTime? now}) {
    final at = now ?? DateTime.now();
    return DietPlan(
      id: newId,
      name: '$name (副本)',
      goal: goal,
      structure: structure,
      note: note,
      createdAt: at,
      updatedAt: at,
      days: [
        for (var i = 0; i < days.length; i++)
          DietDay(
            id: '${newId}_d$i',
            label: days[i].label,
            target: days[i].target,
            meals: [
              for (var j = 0; j < days[i].meals.length; j++)
                DietMeal(
                  id: '${newId}_d${i}_m$j',
                  name: days[i].meals[j].name,
                  time: days[i].meals[j].time,
                  items: days[i].meals[j].items,
                  macros: days[i].meals[j].macros,
                ),
            ],
          ),
      ],
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'goal': goal.name,
        'structure': structure.name,
        'note': note,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'days': days.map((d) => d.toJson()).toList(),
      };

  factory DietPlan.fromJson(Map<String, dynamic> json) => DietPlan(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        goal: DietGoal.fromName(json['goal'] as String?),
        structure: DietStructure.fromName(json['structure'] as String?),
        note: json['note'] as String? ?? '',
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
        updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? DateTime.now(),
        days: (json['days'] as List<dynamic>? ?? const [])
            .map((e) => DietDay.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

/// 骨架模板：只给结构和餐次名称，所有数值留空。
class DietPreset {
  final String id;
  final String name;
  final String description;
  final DietGoal goal;
  final DietStructure structure;
  final String note;
  final List<String> dayLabels;
  final List<String> mealNames;

  const DietPreset({
    required this.id,
    required this.name,
    required this.description,
    required this.goal,
    required this.structure,
    required this.dayLabels,
    this.mealNames = const ['早餐', '午餐', '晚餐', '加餐'],
    this.note = '',
  });

  DietPlan build({required String planId, DateTime? now}) {
    final at = now ?? DateTime.now();
    return DietPlan(
      id: planId,
      name: name,
      goal: goal,
      structure: structure,
      note: note,
      createdAt: at,
      updatedAt: at,
      days: [
        for (var i = 0; i < dayLabels.length; i++)
          DietDay(
            id: '${planId}_d$i',
            label: dayLabels[i],
            meals: [
              for (var j = 0; j < mealNames.length; j++)
                DietMeal(id: '${planId}_d${i}_m$j', name: mealNames[j]),
            ],
          ),
      ],
    );
  }
}

const List<String> _defaultMeals = ['早餐', '午餐', '晚餐', '加餐'];

/// 先给四种骨架，等具体方案确定后直接在编辑器里填数值。
const List<DietPreset> kDietPresets = [
  DietPreset(
    id: 'fat_loss',
    name: '减脂计划',
    description: '每日目标与餐次留空，按你的方案填',
    goal: DietGoal.fatLoss,
    structure: DietStructure.balanced,
    dayLabels: ['每日'],
    mealNames: _defaultMeals,
  ),
  DietPreset(
    id: 'carb_cycle',
    name: '碳循环',
    description: '高碳 2 天 / 中碳 3 天 / 低碳 2 天',
    goal: DietGoal.fatLoss,
    structure: DietStructure.carbCycle,
    dayLabels: ['高碳日', '中碳日', '低碳日', '中碳日', '低碳日', '中碳日', '高碳日'],
    mealNames: _defaultMeals,
  ),
  DietPreset(
    id: 'carb_taper',
    name: '碳水渐降',
    description: '按周递减碳水，先排 4 周',
    goal: DietGoal.fatLoss,
    structure: DietStructure.carbTaper,
    dayLabels: ['第 1 周', '第 2 周', '第 3 周', '第 4 周'],
    mealNames: _defaultMeals,
  ),
  DietPreset(
    id: 'blank',
    name: '空白计划',
    description: '从一天四餐开始，结构自己定',
    goal: DietGoal.custom,
    structure: DietStructure.custom,
    dayLabels: ['每日'],
    mealNames: _defaultMeals,
  ),
];

/// 新建计划时的一天默认结构。
DietPlan buildBlankDietPlan({required String id, String name = '新的饮食计划', DateTime? now}) {
  final at = now ?? DateTime.now();
  return DietPlan(
    id: id,
    name: name,
    goal: DietGoal.custom,
    structure: DietStructure.custom,
    createdAt: at,
    updatedAt: at,
    days: [
      DietDay(
        id: '${id}_d0',
        label: '每日',
        meals: [
          for (var j = 0; j < _defaultMeals.length; j++)
            DietMeal(id: '${id}_d0_m$j', name: _defaultMeals[j]),
        ],
      ),
    ],
  );
}
