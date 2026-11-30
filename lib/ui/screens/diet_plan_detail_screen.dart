import 'package:excise/app/app_scope.dart';
import 'package:excise/app/theme.dart';
import 'package:excise/data/models/nutrition_models.dart';
import 'package:excise/ui/screens/diet_plan_editor_screen.dart';
import 'package:flutter/material.dart';

/// 饮食计划详情：目标、结构、备注、平均营养、按天与餐次。
class DietPlanDetailScreen extends StatefulWidget {
  final String planId;

  const DietPlanDetailScreen({super.key, required this.planId});

  @override
  State<DietPlanDetailScreen> createState() => _DietPlanDetailScreenState();
}

class _DietPlanDetailScreenState extends State<DietPlanDetailScreen> {
  DietPlan? _plan;
  bool _loading = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load();
  }

  void _load() {
    final plan = AppScope.of(context).dietPlans.getPlan(widget.planId);
    setState(() {
      _plan = plan;
      _loading = false;
    });
  }

  Future<void> _edit() async {
    final plan = _plan;
    if (plan == null) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DietPlanEditorScreen(initialPlan: plan),
      ),
    );
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final plan = _plan;
    return Scaffold(
      backgroundColor: AppTheme.bgMain,
      appBar: AppBar(
        title: const Text('饮食计划详情'),
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.textPrimary,
        actions: [
          if (plan != null)
            TextButton(
              onPressed: _edit,
              child: const Text(
                '编辑',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.primary),
              ),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : plan == null
              ? const Center(
                  child: Text('计划不存在', style: TextStyle(fontSize: 14, color: AppTheme.textTertiary)),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                  children: [
                    _headerCard(plan),
                    if (plan.note.trim().isNotEmpty) ...[
                      const SizedBox(height: 12),
                      _noteCard(plan.note),
                    ],
                    const SizedBox(height: 22),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text(
                          '按天安排',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                        ),
                        const Spacer(),
                        Text(
                          '${plan.days.length} 天',
                          style: const TextStyle(fontSize: 12, color: AppTheme.textTertiary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (plan.days.isEmpty)
                      _emptyDays()
                    else
                      for (final day in plan.days) ...[
                        _dayCard(day),
                        const SizedBox(height: 10),
                      ],
                  ],
                ),
    );
  }

  Widget _headerCard(DietPlan plan) {
    final avg = plan.averageDaily;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.divider.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            plan.name,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _tag(plan.goal.label, AppTheme.accent),
              _tag(plan.structure.label, AppTheme.accentWarm),
              _tag(plan.calorieLabel, AppTheme.primary),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            '平均每日营养',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textTertiary),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _macroTile('热量', avg.effectiveCalories, 'kcal')),
              const SizedBox(width: 8),
              Expanded(child: _macroTile('蛋白', avg.protein, 'g')),
              const SizedBox(width: 8),
              Expanded(child: _macroTile('碳水', avg.carbs, 'g')),
              const SizedBox(width: 8),
              Expanded(child: _macroTile('脂肪', avg.fat, 'g')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tag(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }

  Widget _macroTile(String label, int value, String unit) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value > 0 ? '$value' : '—',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
        ),
        const SizedBox(height: 2),
        Text(
          value > 0 ? '$label $unit' : label,
          style: const TextStyle(fontSize: 10, color: AppTheme.textTertiary),
        ),
      ],
    );
  }

  Widget _noteCard(String note) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.divider.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '备注',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textTertiary),
          ),
          const SizedBox(height: 6),
          Text(
            note,
            style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary, height: 1.6),
          ),
        ],
      ),
    );
  }

  Widget _dayCard(DietDay day) {
    final macros = day.effective;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.divider.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  day.label.isEmpty ? '未命名' : day.label,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                ),
              ),
              Text(
                macros.effectiveCalories > 0 ? '${macros.effectiveCalories} kcal' : '目标待设置',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textTertiary),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            _macroLine(macros),
            style: const TextStyle(fontSize: 11, color: AppTheme.textTertiary),
          ),
          const SizedBox(height: 8),
          if (day.meals.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text('还没有餐次', style: TextStyle(fontSize: 12, color: AppTheme.textTertiary)),
            )
          else
            for (final meal in day.meals) _mealRow(meal),
        ],
      ),
    );
  }

  String _macroLine(DietMacros macros) {
    final parts = <String>[
      if (macros.protein > 0) '蛋白 ${macros.protein}g',
      if (macros.carbs > 0) '碳水 ${macros.carbs}g',
      if (macros.fat > 0) '脂肪 ${macros.fat}g',
    ];
    return parts.isEmpty ? '蛋白 / 碳水 / 脂肪 待设置' : parts.join(' · ');
  }

  Widget _mealRow(DietMeal meal) {
    final detail = <String>[
      if (meal.time.isNotEmpty) meal.time,
      if (meal.items.trim().isNotEmpty) meal.items.trim().replaceAll('\n', ' '),
      if (meal.macros.effectiveCalories > 0) '${meal.macros.effectiveCalories} kcal',
    ];
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.bgMain,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 58,
            child: Text(
              meal.name.isEmpty ? '餐次' : meal.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              detail.isEmpty ? '未填写' : detail.join(' · '),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: AppTheme.textTertiary, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyDays() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.divider.withValues(alpha: 0.45)),
      ),
      child: const Column(
        children: [
          Icon(Icons.calendar_today_outlined, size: 32, color: AppTheme.textTertiary),
          SizedBox(height: 8),
          Text('还没有安排', style: TextStyle(fontSize: 13, color: AppTheme.textTertiary)),
        ],
      ),
    );
  }
}
