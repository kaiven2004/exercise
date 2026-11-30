import 'package:excise/app/app_scope.dart';
import 'package:excise/app/theme.dart';
import 'package:excise/data/models/nutrition_models.dart';
import 'package:excise/data/repositories/diet_plan_repository.dart';
import 'package:excise/ui/screens/bmr_calculator_screen.dart';
import 'package:excise/ui/screens/diet_plan_detail_screen.dart';
import 'package:excise/ui/screens/diet_plan_editor_screen.dart';
import 'package:excise/ui/screens/food_library_screen.dart';
import 'package:excise/ui/screens/recipe_list_screen.dart';
import 'package:flutter/material.dart';

/// 饮食计划列表：骨架模板 + 我的饮食计划。
///
/// 只搭结构，所有热量和营养素都留给用户填。
class DietPlanListScreen extends StatefulWidget {
  const DietPlanListScreen({super.key});

  @override
  State<DietPlanListScreen> createState() => _DietPlanListScreenState();
}

class _DietPlanListScreenState extends State<DietPlanListScreen> {
  LocalDietPlanRepository? _repo;
  List<DietPlan> _plans = const [];
  bool _loading = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final repo = AppScope.of(context).dietPlans;
    if (identical(repo, _repo)) return;
    _repo = repo;
    _loadPlans();
  }

  Future<void> _loadPlans() async {
    await _repo?.init();
    if (!mounted) return;
    setState(() {
      _plans = _repo?.getPlans() ?? const [];
      _loading = false;
    });
  }

  String _newId(String prefix) => 'diet_${prefix}_${DateTime.now().millisecondsSinceEpoch}';

  Future<void> _usePreset(DietPreset preset) async {
    final repo = _repo;
    if (repo == null) return;
    final now = DateTime.now();
    final plan = preset.build(planId: _newId(preset.id), now: now);
    await repo.savePlan(plan);
    if (!mounted) return;
    await _openEditor(plan);
  }

  Future<void> _createPlan() async {
    final plan = buildBlankDietPlan(id: _newId('custom'));
    await _openEditor(plan);
  }

  Future<void> _openEditor(DietPlan plan) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DietPlanEditorScreen(initialPlan: plan),
      ),
    );
    if (mounted) _loadPlans();
  }

  Future<void> _openDetail(DietPlan plan) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DietPlanDetailScreen(planId: plan.id),
      ),
    );
    if (mounted) _loadPlans();
  }

  Future<void> _openCalculator() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const BmrCalculatorScreen()),
    );
  }

  Future<void> _openFoodLibrary() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const FoodLibraryScreen()),
    );
  }

  Future<void> _openRecipes() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const RecipeListScreen()),
    );
  }

  Future<void> _duplicatePlan(DietPlan plan) async {
    final copy = await _repo?.duplicatePlan(plan);
    if (!mounted) return;
    _loadPlans();
    if (copy != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已复制「${plan.name}」')),
      );
    }
  }

  Future<void> _deletePlan(DietPlan plan) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除饮食计划'),
        content: Text('确定要删除「${plan.name}」吗？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('删除', style: TextStyle(color: AppTheme.accentRed)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _repo?.deletePlan(plan.id);
    if (mounted) _loadPlans();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgMain,
      appBar: AppBar(
        title: const Text('饮食计划'),
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.textPrimary,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
              children: [
                _toolsCard(),
                const SizedBox(height: 20),
                _sectionHeader('骨架模板', '数值留空，之后自己填'),
                const SizedBox(height: 10),
                _presetRow(),
                const SizedBox(height: 24),
                _sectionHeader('我的饮食计划', '${_plans.length} 个'),
                const SizedBox(height: 10),
                if (_plans.isEmpty)
                  _emptyPlans()
                else
                  for (final plan in _plans) ...[
                    _planCard(plan),
                    const SizedBox(height: 10),
                  ],
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createPlan,
        backgroundColor: AppTheme.accentWarm,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded, size: 20),
        label: const Text('新建饮食计划'),
      ),
    );
  }

  Widget _toolsCard() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.divider.withValues(alpha: 0.45)),
      ),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            _toolRow(
              icon: Icons.calculate_rounded,
              color: AppTheme.primary,
              title: '基础代谢计算器',
              subtitle: '先算 BMR 与每日消耗，再决定吃多少',
              onTap: _openCalculator,
            ),
            _toolDivider(),
            _toolRow(
              icon: Icons.restaurant_menu_rounded,
              color: AppTheme.accent,
              title: '食物库',
              subtitle: '查天然食物每 100g 的热量',
              onTap: _openFoodLibrary,
            ),
            _toolDivider(),
            _toolRow(
              icon: Icons.menu_book_rounded,
              color: AppTheme.accentWarm,
              title: '我的菜谱',
              subtitle: '配料 + 克数，自动算总热量',
              onTap: _openRecipes,
            ),
          ],
        ),
      ),
    );
  }

  Widget _toolDivider() => Divider(
        height: 0.5,
        indent: 64,
        color: AppTheme.divider.withValues(alpha: 0.5),
      );

  Widget _toolRow({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 20, color: color),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 11, color: AppTheme.textTertiary),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, size: 20, color: AppTheme.textTertiary),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(String title, String subtitle) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
        const Spacer(),
        Text(subtitle, style: const TextStyle(fontSize: 12, color: AppTheme.textTertiary)),
      ],
    );
  }

  Widget _presetRow() {
    return SizedBox(
      height: 156,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: kDietPresets.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final preset = kDietPresets[index];
          return _PresetCard(
            preset: preset,
            accent: [AppTheme.accent, AppTheme.accentWarm, AppTheme.accentPurple, AppTheme.accentTeal][index % 4],
            onUse: () => _usePreset(preset),
          );
        },
      ),
    );
  }

  Widget _planCard(DietPlan plan) {
    final mealCount = plan.days.fold<int>(0, (sum, day) => sum + day.meals.length);
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () => _openDetail(plan),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 6, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.divider.withValues(alpha: 0.45)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppTheme.accentWarm.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(Icons.restaurant_menu_rounded, size: 17, color: AppTheme.accentWarm),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          plan.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${plan.goal.label} · ${plan.structure.label}',
                          style: const TextStyle(fontSize: 11, color: AppTheme.textTertiary),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_horiz_rounded, size: 20, color: AppTheme.textTertiary),
                    tooltip: '更多',
                    onSelected: (value) {
                      if (value == 'edit') _openEditor(plan);
                      if (value == 'duplicate') _duplicatePlan(plan);
                      if (value == 'delete') _deletePlan(plan);
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(value: 'edit', child: Text('编辑')),
                      PopupMenuItem(value: 'duplicate', child: Text('复制')),
                      PopupMenuItem(value: 'delete', child: Text('删除')),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                '${plan.calorieLabel} · ${plan.days.length} 天 · $mealCount 餐',
                style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: plan.days.take(5).map((day) => Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.bgMain,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    day.label.isEmpty ? '未命名' : day.label,
                    style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                  ),
                )).toList(),
              ),
              if (plan.days.length > 5)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '+${plan.days.length - 5} 天',
                    style: const TextStyle(fontSize: 11, color: AppTheme.textTertiary),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyPlans() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.divider.withValues(alpha: 0.45)),
      ),
      child: Column(
        children: [
          const Icon(Icons.restaurant_outlined, size: 38, color: AppTheme.textTertiary),
          const SizedBox(height: 10),
          const Text('还没有饮食计划', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
          const SizedBox(height: 4),
          const Text(
            '用上面的骨架模板开始，或新建一个空计划',
            style: TextStyle(fontSize: 12, color: AppTheme.textTertiary),
          ),
        ],
      ),
    );
  }
}

class _PresetCard extends StatelessWidget {
  final DietPreset preset;
  final Color accent;
  final VoidCallback onUse;

  const _PresetCard({required this.preset, required this.accent, required this.onUse});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 208,
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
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
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(color: accent.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(9)),
                child: Icon(Icons.restaurant_rounded, size: 16, color: accent),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  preset.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            preset.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: AppTheme.textTertiary, height: 1.4),
          ),
          const Spacer(),
          Text(
            '${preset.dayLabels.length} 天 · ${preset.mealNames.length} 餐/天',
            style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 32,
            child: FilledButton(
              onPressed: onUse,
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
              ),
              child: const Text('使用模板', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }
}
