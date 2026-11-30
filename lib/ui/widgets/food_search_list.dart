import 'package:excise/app/theme.dart';
import 'package:excise/data/foods/food_data.dart';
import 'package:excise/data/models/food_models.dart';
import 'package:excise/ui/widgets/food_format.dart';
import 'package:flutter/material.dart';

/// 食物搜索 + 分类筛选 + 列表。食物库和菜谱选料共用。
class FoodSearchList extends StatefulWidget {
  final ValueChanged<FoodItem> onSelect;
  final String hintText;

  const FoodSearchList({
    super.key,
    required this.onSelect,
    this.hintText = '搜索食物，如鸡胸肉',
  });

  @override
  State<FoodSearchList> createState() => _FoodSearchListState();
}

class _FoodSearchListState extends State<FoodSearchList> {
  final _searchController = TextEditingController();
  String _query = '';
  FoodCategory? _category;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<FoodItem> get _visibleFoods {
    return kFoods.where((food) {
      if (_category != null && food.category != _category) return false;
      return food.matches(_query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final foods = _visibleFoods;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
          child: TextField(
            key: const Key('food_search_input'),
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onChanged: (value) => setState(() => _query = value),
            decoration: InputDecoration(
              hintText: widget.hintText,
              prefixIcon: const Icon(Icons.search, size: 19, color: AppTheme.textTertiary),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close, size: 17, color: AppTheme.textTertiary),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                    ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
              filled: true,
              fillColor: AppTheme.bgGrouped,
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
              isDense: true,
            ),
          ),
        ),
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: FoodCategory.values.length + 1,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (context, index) {
              final category = index == 0 ? null : FoodCategory.values[index - 1];
              final active = _category == category;
              return ChoiceChip(
                label: Text(category?.label ?? '全部'),
                selected: active,
                onSelected: (_) => setState(() => _category = category),
                labelStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                  color: active ? Colors.white : AppTheme.textSecondary,
                ),
                selectedColor: AppTheme.primary,
                backgroundColor: Colors.white,
                side: BorderSide(
                  color: active ? AppTheme.primary : AppTheme.divider.withValues(alpha: 0.5),
                ),
                visualDensity: VisualDensity.compact,
                showCheckmark: false,
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Row(
            children: [
              Text(
                '共 ${foods.length} 种',
                style: const TextStyle(fontSize: 11, color: AppTheme.textTertiary),
              ),
              const Spacer(),
              const Text(
                '每 100g 可食部',
                style: TextStyle(fontSize: 11, color: AppTheme.textTertiary),
              ),
            ],
          ),
        ),
        Expanded(
          child: foods.isEmpty
              ? _empty()
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  itemCount: foods.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final food = foods[index];
                    return _FoodRow(food: food, onTap: () => widget.onSelect(food));
                  },
                ),
        ),
      ],
    );
  }

  Widget _empty() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.search_off_rounded, size: 40, color: AppTheme.textTertiary),
          SizedBox(height: 8),
          Text('没有找到食物', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textSecondary)),
          SizedBox(height: 3),
          Text('换个关键词或分类试试', style: TextStyle(fontSize: 11, color: AppTheme.textTertiary)),
        ],
      ),
    );
  }
}

class _FoodRow extends StatelessWidget {
  final FoodItem food;
  final VoidCallback onTap;

  const _FoodRow({required this.food, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = foodCategoryColor(food.category);
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.divider.withValues(alpha: 0.45)),
          ),
          child: Row(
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
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            food.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                          ),
                        ),
                        if (food.note.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(
                              color: AppTheme.bgMain,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              food.note,
                              style: const TextStyle(fontSize: 9, color: AppTheme.textTertiary),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      formatPer100g(food.protein, food.carbs, food.fat),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10, color: AppTheme.textTertiary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatFoodValue(food.calories),
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                  ),
                  const Text(
                    'kcal / 100g',
                    style: TextStyle(fontSize: 9, color: AppTheme.textTertiary),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Color foodCategoryColor(FoodCategory category) {
  switch (category) {
    case FoodCategory.staple:
      return AppTheme.accentWarm;
    case FoodCategory.meat:
      return AppTheme.accentRed;
    case FoodCategory.seafood:
      return AppTheme.accentTeal;
    case FoodCategory.dairy:
      return AppTheme.primary;
    case FoodCategory.vegetable:
      return AppTheme.accent;
    case FoodCategory.fruit:
      return AppTheme.accentPurple;
    case FoodCategory.nutFat:
      return const Color(0xFFB07D3B);
    case FoodCategory.other:
      return AppTheme.textTertiary;
  }
}

IconData foodCategoryIcon(FoodCategory category) {
  switch (category) {
    case FoodCategory.staple:
      return Icons.grain_rounded;
    case FoodCategory.meat:
      return Icons.egg_alt_rounded;
    case FoodCategory.seafood:
      return Icons.set_meal_rounded;
    case FoodCategory.dairy:
      return Icons.local_drink_rounded;
    case FoodCategory.vegetable:
      return Icons.eco_rounded;
    case FoodCategory.fruit:
      return Icons.local_florist_rounded;
    case FoodCategory.nutFat:
      return Icons.water_drop_rounded;
    case FoodCategory.other:
      return Icons.category_rounded;
  }
}
