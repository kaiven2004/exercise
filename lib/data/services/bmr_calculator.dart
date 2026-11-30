/// 基础代谢（BMR）与每日总消耗（TDEE）估算。
///
/// 采用 Mifflin-St Jeor 公式，只依赖性别、年龄、身高、体重和活动水平。
enum Gender {
  male('男'),
  female('女');

  const Gender(this.label);

  final String label;
}

enum ActivityLevel {
  sedentary('久坐', 1.2, '几乎不运动，久坐办公'),
  light('轻度活动', 1.375, '每周训练 1–3 次'),
  moderate('中度活动', 1.55, '每周训练 3–5 次'),
  active('高度活动', 1.725, '每周训练 6–7 次'),
  veryActive('极高活动', 1.9, '体力工作或一天两练');

  const ActivityLevel(this.label, this.factor, this.description);

  final String label;
  final double factor;
  final String description;
}

/// 计算结果，同时给出减脂、维持、增肌的参考热量区间。
class BmrResult {
  const BmrResult({
    required this.bmr,
    required this.tdee,
    required this.weightKg,
  });

  final double bmr;
  final double tdee;
  final int weightKg;

  int get bmrKcal => bmr.round();
  int get tdeeKcal => tdee.round();

  /// 减脂：在 TDEE 基础上留 10%–20% 缺口。
  int get fatLossLow => (tdee * 0.80).round();
  int get fatLossHigh => (tdee * 0.90).round();

  /// 维持：直接按 TDEE。
  int get maintainKcal => tdee.round();

  /// 增肌：在 TDEE 基础上加 5%–15%。
  int get gainLow => (tdee * 1.05).round();
  int get gainHigh => (tdee * 1.15).round();

  /// 蛋白参考：1.6–2.2 g/kg。
  int get proteinLow => (weightKg * 1.6).round();
  int get proteinHigh => (weightKg * 2.2).round();
}

/// 输入超出合理范围时返回 null，避免算出误导性的结果。
BmrResult? calculateBmr({
  required Gender gender,
  required int age,
  required int heightCm,
  required int weightKg,
  required ActivityLevel activity,
}) {
  if (age < 10 || age > 100) return null;
  if (heightCm < 100 || heightCm > 250) return null;
  if (weightKg < 30 || weightKg > 300) return null;

  final base = 10.0 * weightKg + 6.25 * heightCm - 5.0 * age;
  final bmr = gender == Gender.male ? base + 5 : base - 161;
  if (bmr <= 0) return null;

  return BmrResult(
    bmr: bmr,
    tdee: bmr * activity.factor,
    weightKg: weightKg,
  );
}
