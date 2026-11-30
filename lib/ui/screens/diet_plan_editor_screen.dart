import 'package:excise/app/app_scope.dart';
import 'package:excise/app/theme.dart';
import 'package:excise/data/models/nutrition_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 饮食计划编辑器。
///
/// 只搭结构：名称、目标、结构、备注、按天目标与餐次。具体数值由用户填。
class DietPlanEditorScreen extends StatefulWidget {
  final DietPlan initialPlan;
  final VoidCallback? onSaved;

  const DietPlanEditorScreen({super.key, required this.initialPlan, this.onSaved});

  @override
  State<DietPlanEditorScreen> createState() => _DietPlanEditorScreenState();
}

class _DietPlanEditorScreenState extends State<DietPlanEditorScreen> {
  late final TextEditingController _name;
  late final TextEditingController _note;
  late DietGoal _goal;
  late DietStructure _structure;
  late List<DietDay> _days;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.initialPlan.name);
    _note = TextEditingController(text: widget.initialPlan.note);
    _goal = widget.initialPlan.goal;
    _structure = widget.initialPlan.structure;
    _days = List<DietDay>.of(widget.initialPlan.days);
  }

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final now = DateTime.now();
    final plan = widget.initialPlan.copyWith(
      name: _name.text.trim().isEmpty ? '未命名饮食计划' : _name.text.trim(),
      goal: _goal,
      structure: _structure,
      note: _note.text.trim(),
      days: _days,
      updatedAt: now,
    );
    await AppScope.of(context).dietPlans.savePlan(plan);
    if (!mounted) return;
    widget.onSaved?.call();
    Navigator.pop(context);
  }

  Future<void> _editDay(int index) async {
    final result = await showModalBottomSheet<DietDay>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => DietDayEditorSheet(day: _days[index]),
    );
    if (result != null && mounted) {
      setState(() => _days[index] = result);
    }
  }

  void _addDay() {
    final id = '${widget.initialPlan.id}_d${DateTime.now().microsecondsSinceEpoch}';
    setState(() {
      _days.add(DietDay(id: id, label: '第 ${_days.length + 1} 天'));
    });
  }

  void _removeDay(int index) {
    setState(() => _days.removeAt(index));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgMain,
      appBar: AppBar(
        title: const Text('编辑饮食计划'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: const Text(
              '保存',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.primary),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          _label('计划名称'),
          const SizedBox(height: 6),
          TextField(
            controller: _name,
            decoration: const InputDecoration(hintText: '例如：减脂第一阶段'),
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 18),
          _label('目标'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: DietGoal.values
                .map((g) => _ChoiceChip(
                      text: g.label,
                      selected: _goal == g,
                      onTap: () => setState(() => _goal = g),
                    ))
                .toList(),
          ),
          const SizedBox(height: 18),
          _label('结构'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: DietStructure.values
                .map((s) => _ChoiceChip(
                      text: s.label,
                      selected: _structure == s,
                      onTap: () => setState(() => _structure = s),
                    ))
                .toList(),
          ),
          const SizedBox(height: 18),
          _label('备注'),
          const SizedBox(height: 6),
          TextField(
            controller: _note,
            minLines: 3,
            maxLines: 6,
            decoration: const InputDecoration(
              hintText: '适用人群、执行要点、复称频率……暂时留空也可以',
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              _label('按天安排'),
              const Spacer(),
              Text(
                '${_days.length} 天',
                style: const TextStyle(fontSize: 12, color: AppTheme.textTertiary),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < _days.length; i++) ...[
            _DayRow(
              day: _days[i],
              onTap: () => _editDay(i),
              onDelete: () => _removeDay(i),
            ),
            const SizedBox(height: 8),
          ],
          SizedBox(
            height: 42,
            child: OutlinedButton.icon(
              onPressed: _addDay,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('添加一天'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.primary,
                side: const BorderSide(color: AppTheme.divider),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            '每天可以先只填目标热量和三大营养素；餐次里的食材与克数慢慢补。',
            style: TextStyle(fontSize: 12, color: AppTheme.textTertiary, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _label(String text) => Text(
        text,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
      );
}

class _DayRow extends StatelessWidget {
  final DietDay day;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _DayRow({required this.day, required this.onTap, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final macros = day.effective;
    final parts = <String>[
      if (macros.effectiveCalories > 0) '${macros.effectiveCalories} kcal',
      if (macros.protein > 0) 'P ${macros.protein}',
      if (macros.carbs > 0) 'C ${macros.carbs}',
      if (macros.fat > 0) 'F ${macros.fat}',
    ];
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.divider.withValues(alpha: 0.5)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      day.label,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      parts.isEmpty ? '目标待设置 · ${day.meals.length} 餐' : '${parts.join(' · ')} · ${day.meals.length} 餐',
                      style: const TextStyle(fontSize: 11, color: AppTheme.textTertiary),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onTap,
                icon: const Icon(Icons.edit_outlined, size: 18, color: AppTheme.textTertiary),
                tooltip: '编辑这一天',
              ),
              IconButton(
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppTheme.textTertiary),
                tooltip: '删除这一天',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChoiceChip extends StatelessWidget {
  final String text;
  final bool selected;
  final VoidCallback onTap;

  const _ChoiceChip({required this.text, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primary.withValues(alpha: 0.12) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppTheme.primary : AppTheme.divider,
            width: selected ? 1.2 : 0.8,
          ),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 13,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: selected ? AppTheme.primary : AppTheme.textSecondary,
          ),
        ),
      ),
    );
  }
}

/// 编辑一天：标签 + 目标营养 + 餐次。
class DietDayEditorSheet extends StatefulWidget {
  final DietDay day;

  const DietDayEditorSheet({super.key, required this.day});

  @override
  State<DietDayEditorSheet> createState() => _DietDayEditorSheetState();
}

class _DietDayEditorSheetState extends State<DietDayEditorSheet> {
  late final TextEditingController _label;
  late final TextEditingController _calories;
  late final TextEditingController _protein;
  late final TextEditingController _carbs;
  late final TextEditingController _fat;
  late List<DietMeal> _meals;

  @override
  void initState() {
    super.initState();
    _label = TextEditingController(text: widget.day.label);
    _calories = _numberController(widget.day.target.calories);
    _protein = _numberController(widget.day.target.protein);
    _carbs = _numberController(widget.day.target.carbs);
    _fat = _numberController(widget.day.target.fat);
    _meals = List<DietMeal>.of(widget.day.meals);
  }

  @override
  void dispose() {
    _label.dispose();
    _calories.dispose();
    _protein.dispose();
    _carbs.dispose();
    _fat.dispose();
    super.dispose();
  }

  TextEditingController _numberController(int value) =>
      TextEditingController(text: value == 0 ? '' : '$value');

  int _read(TextEditingController controller) {
    final value = int.tryParse(controller.text.trim()) ?? 0;
    return value < 0 ? 0 : value;
  }

  Future<void> _editMeal(int index) async {
    final result = await showModalBottomSheet<DietMeal>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => DietMealEditorSheet(meal: _meals[index]),
    );
    if (result != null && mounted) {
      setState(() => _meals[index] = result);
    }
  }

  void _addMeal() {
    final id = '${widget.day.id}_m${DateTime.now().microsecondsSinceEpoch}';
    setState(() => _meals.add(DietMeal(id: id, name: '加餐')));
  }

  void _done() {
    final updated = widget.day.copyWith(
      label: _label.text.trim().isEmpty ? '未命名' : _label.text.trim(),
      target: DietMacros(
        calories: _read(_calories),
        protein: _read(_protein),
        carbs: _read(_carbs),
        fat: _read(_fat),
      ),
      meals: _meals,
    );
    Navigator.pop(context, updated);
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.82,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        '编辑这一天',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                      ),
                    ),
                    TextButton(onPressed: _done, child: const Text('完成')),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  children: [
                    const Text('标签', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textSecondary)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _label,
                      decoration: const InputDecoration(hintText: '高碳日 / 第 1 周 / 每日'),
                    ),
                    const SizedBox(height: 16),
                    const Text('每日目标', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textSecondary)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(child: _NumberField(label: '热量', unit: 'kcal', controller: _calories)),
                        const SizedBox(width: 10),
                        Expanded(child: _NumberField(label: '蛋白', unit: 'g', controller: _protein)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(child: _NumberField(label: '碳水', unit: 'g', controller: _carbs)),
                        const SizedBox(width: 10),
                        Expanded(child: _NumberField(label: '脂肪', unit: 'g', controller: _fat)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '留空表示沿用下面餐次的合计。',
                      style: TextStyle(fontSize: 11, color: AppTheme.textTertiary),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        const Text('餐次', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textSecondary)),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: _addMeal,
                          icon: const Icon(Icons.add_rounded, size: 17),
                          label: const Text('添加餐次', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                    if (_meals.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 14),
                        child: Text('还没有餐次', style: TextStyle(fontSize: 12, color: AppTheme.textTertiary)),
                      ),
                    for (var i = 0; i < _meals.length; i++)
                      _MealRow(
                        meal: _meals[i],
                        onTap: () => _editMeal(i),
                        onDelete: () => setState(() => _meals.removeAt(i)),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MealRow extends StatelessWidget {
  final DietMeal meal;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _MealRow({required this.meal, required this.onTap, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final detail = <String>[
      if (meal.time.isNotEmpty) meal.time,
      if (meal.items.trim().isNotEmpty) meal.items.trim().replaceAll('\n', ' '),
      if (meal.macros.effectiveCalories > 0) '${meal.macros.effectiveCalories} kcal',
    ];
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppTheme.bgMain,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        dense: true,
        onTap: onTap,
        title: Text(
          meal.name.isEmpty ? '未命名餐次' : meal.name,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
        ),
        subtitle: Text(
          detail.isEmpty ? '未填写' : detail.join(' · '),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11, color: AppTheme.textTertiary),
        ),
        trailing: IconButton(
          onPressed: onDelete,
          icon: const Icon(Icons.close_rounded, size: 17, color: AppTheme.textTertiary),
          tooltip: '删除',
        ),
      ),
    );
  }
}

/// 编辑一餐。
class DietMealEditorSheet extends StatefulWidget {
  final DietMeal meal;

  const DietMealEditorSheet({super.key, required this.meal});

  @override
  State<DietMealEditorSheet> createState() => _DietMealEditorSheetState();
}

class _DietMealEditorSheetState extends State<DietMealEditorSheet> {
  late final TextEditingController _name;
  late final TextEditingController _time;
  late final TextEditingController _items;
  late final TextEditingController _calories;
  late final TextEditingController _protein;
  late final TextEditingController _carbs;
  late final TextEditingController _fat;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.meal.name);
    _time = TextEditingController(text: widget.meal.time);
    _items = TextEditingController(text: widget.meal.items);
    _calories = _numberController(widget.meal.macros.calories);
    _protein = _numberController(widget.meal.macros.protein);
    _carbs = _numberController(widget.meal.macros.carbs);
    _fat = _numberController(widget.meal.macros.fat);
  }

  @override
  void dispose() {
    _name.dispose();
    _time.dispose();
    _items.dispose();
    _calories.dispose();
    _protein.dispose();
    _carbs.dispose();
    _fat.dispose();
    super.dispose();
  }

  TextEditingController _numberController(int value) =>
      TextEditingController(text: value == 0 ? '' : '$value');

  int _read(TextEditingController controller) {
    final value = int.tryParse(controller.text.trim()) ?? 0;
    return value < 0 ? 0 : value;
  }

  void _done() {
    Navigator.pop(
      context,
      widget.meal.copyWith(
        name: _name.text.trim().isEmpty ? '未命名餐次' : _name.text.trim(),
        time: _time.text.trim(),
        items: _items.text.trim(),
        macros: DietMacros(
          calories: _read(_calories),
          protein: _read(_protein),
          carbs: _read(_carbs),
          fat: _read(_fat),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.78,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        '编辑餐次',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                      ),
                    ),
                    TextButton(onPressed: _done, child: const Text('完成')),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: TextField(
                            controller: _name,
                            decoration: const InputDecoration(labelText: '名称', hintText: '早餐'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: _time,
                            decoration: const InputDecoration(labelText: '时间', hintText: '07:30'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _items,
                      minLines: 3,
                      maxLines: 6,
                      decoration: const InputDecoration(
                        labelText: '食材与份量',
                        hintText: '燕麦 50g\n鸡蛋 2 个\n牛奶 250ml',
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      '营养（可留空）',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(child: _NumberField(label: '热量', unit: 'kcal', controller: _calories)),
                        const SizedBox(width: 10),
                        Expanded(child: _NumberField(label: '蛋白', unit: 'g', controller: _protein)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(child: _NumberField(label: '碳水', unit: 'g', controller: _carbs)),
                        const SizedBox(width: 10),
                        Expanded(child: _NumberField(label: '脂肪', unit: 'g', controller: _fat)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NumberField extends StatelessWidget {
  final String label;
  final String unit;
  final TextEditingController controller;

  const _NumberField({required this.label, required this.unit, required this.controller});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(
        labelText: label,
        suffixText: unit,
        isDense: true,
      ),
    );
  }
}
