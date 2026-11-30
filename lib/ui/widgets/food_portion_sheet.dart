import 'package:excise/app/theme.dart';
import 'package:excise/data/models/food_models.dart';
import 'package:excise/ui/widgets/food_format.dart';
import 'package:excise/ui/widgets/food_search_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 食物换算：输入克数，实时显示热量和三大营养素。
///
/// 传入 [actionLabel] 时底部会出现确认按钮，并向上一页返回克数。
class FoodPortionSheet extends StatefulWidget {
  final FoodItem food;
  final double initialGrams;
  final String? actionLabel;

  const FoodPortionSheet({
    super.key,
    required this.food,
    this.initialGrams = 100,
    this.actionLabel,
  });

  @override
  State<FoodPortionSheet> createState() => _FoodPortionSheetState();
}

class _FoodPortionSheetState extends State<FoodPortionSheet> {
  late final TextEditingController _gramsController;

  @override
  void initState() {
    super.initState();
    _gramsController = TextEditingController(text: formatFoodValue(widget.initialGrams));
  }

  @override
  void dispose() {
    _gramsController.dispose();
    super.dispose();
  }

  double get _grams {
    final value = double.tryParse(_gramsController.text.trim()) ?? 0;
    return value < 0 ? 0 : value;
  }

  void _setGrams(int grams) {
    _gramsController.text = '$grams';
    _gramsController.selection = TextSelection.collapsed(offset: _gramsController.text.length);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final food = widget.food;
    final grams = _grams;
    final color = foodCategoryColor(food.category);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(foodCategoryIcon(food.category), size: 19, color: color),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          food.name,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${food.category.label}${food.note.isEmpty ? '' : ' · ${food.note}'}',
                          style: const TextStyle(fontSize: 11, color: AppTheme.textTertiary),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, size: 20, color: AppTheme.textTertiary),
                    tooltip: '关闭',
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: AppTheme.bgMain,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(child: _per100Tile('热量', formatFoodValue(food.calories), 'kcal')),
                    Expanded(child: _per100Tile('蛋白', formatFoodValue(food.protein), 'g')),
                    Expanded(child: _per100Tile('碳水', formatFoodValue(food.carbs), 'g')),
                    Expanded(child: _per100Tile('脂肪', formatFoodValue(food.fat), 'g')),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                '按重量换算',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 6),
              TextField(
                key: const Key('food_grams'),
                controller: _gramsController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: '100',
                  suffixText: 'g',
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [50, 100, 150, 200]
                    .map((grams) => _QuickChip(
                          text: '${grams}g',
                          selected: _grams == grams.toDouble(),
                          onTap: () => _setGrams(grams),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          '${(food.caloriesFor(grams)).round()}',
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: AppTheme.primary),
                        ),
                        const SizedBox(width: 4),
                        const Text('kcal', style: TextStyle(fontSize: 11, color: AppTheme.textTertiary)),
                        const Spacer(),
                        Text(
                          formatFoodGrams(grams),
                          style: const TextStyle(fontSize: 11, color: AppTheme.textTertiary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '蛋白 ${formatFoodValue(food.proteinFor(grams))}g · 碳水 ${formatFoodValue(food.carbsFor(grams))}g · 脂肪 ${formatFoodValue(food.fatFor(grams))}g',
                      style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
              if (widget.actionLabel != null) ...[
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: FilledButton(
                    onPressed: grams <= 0 ? null : () => Navigator.pop(context, grams),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.primary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: Text(
                      widget.actionLabel!,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              const Text(
                '数值按可食部每 100g 估算，品种、品牌和做法不同会有偏差。',
                style: TextStyle(fontSize: 10, color: AppTheme.textTertiary, height: 1.5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _per100Tile(String label, String value, String unit) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: AppTheme.textTertiary),
        ),
        const SizedBox(height: 2),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: value,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
              ),
              TextSpan(
                text: ' $unit',
                style: const TextStyle(fontSize: 9, color: AppTheme.textTertiary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuickChip extends StatelessWidget {
  final String text;
  final bool selected;
  final VoidCallback onTap;

  const _QuickChip({required this.text, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primary.withValues(alpha: 0.1) : AppTheme.bgMain,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppTheme.primary : AppTheme.divider.withValues(alpha: 0.5),
          ),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: selected ? AppTheme.primary : AppTheme.textSecondary,
          ),
        ),
      ),
    );
  }
}
