/// 食物数值的显示格式：整数不带小数点，小数保留一位。
String formatFoodValue(double value) {
  if (value == value.roundToDouble()) return value.round().toString();
  return value.toStringAsFixed(1);
}

String formatFoodGrams(double grams) => '${formatFoodValue(grams)}g';

String formatFoodKcal(double kcal) => '${kcal.round()} kcal';

/// 每 100g 的三大营养素摘要。
String formatPer100g(double protein, double carbs, double fat) =>
    '蛋白 ${formatFoodValue(protein)} · 碳水 ${formatFoodValue(carbs)} · 脂肪 ${formatFoodValue(fat)}';
