import 'package:excise/app/theme.dart';
import 'package:excise/data/models/food_models.dart';
import 'package:excise/ui/widgets/food_portion_sheet.dart';
import 'package:excise/ui/widgets/food_search_list.dart';
import 'package:flutter/material.dart';

/// 天然食物库：查看每 100g 热量，点进去可按克数换算。
class FoodLibraryScreen extends StatelessWidget {
  const FoodLibraryScreen({super.key});

  Future<void> _showPortion(BuildContext context, FoodItem food) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => FoodPortionSheet(food: food),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgMain,
      appBar: AppBar(
        title: const Text('食物库'),
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.textPrimary,
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
            child: const Text(
              '天然食物 · 点任意食物可按克数换算热量',
              style: TextStyle(fontSize: 11, color: AppTheme.textTertiary),
            ),
          ),
          Expanded(
            child: FoodSearchList(
              onSelect: (food) => _showPortion(context, food),
            ),
          ),
        ],
      ),
    );
  }
}
