import 'package:excise/app/theme.dart';
import 'package:excise/data/models/food_models.dart';
import 'package:excise/ui/widgets/food_portion_sheet.dart';
import 'package:excise/ui/widgets/food_search_list.dart';
import 'package:flutter/material.dart';

/// 从食物库选一种食物，返回选中的食物。
Future<FoodItem?> pickFood(BuildContext context) {
  return showModalBottomSheet<FoodItem>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetContext) => SizedBox(
      height: MediaQuery.sizeOf(sheetContext).height * 0.85,
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 8, 4),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      '选择食物',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    icon: const Icon(Icons.close_rounded, size: 20, color: AppTheme.textTertiary),
                    tooltip: '关闭',
                  ),
                ],
              ),
            ),
            Expanded(
              child: FoodSearchList(
                onSelect: (food) => Navigator.pop(sheetContext, food),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// 输入这份食物的克数，返回克数。
Future<double?> askFoodGrams(
  BuildContext context,
  FoodItem food, {
  double initialGrams = 100,
  String actionLabel = '添加',
}) {
  return showModalBottomSheet<double>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => FoodPortionSheet(
      food: food,
      initialGrams: initialGrams,
      actionLabel: actionLabel,
    ),
  );
}
