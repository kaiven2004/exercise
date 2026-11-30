import 'package:excise/app/theme.dart';
import 'package:excise/data/services/bmr_calculator.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 基础代谢计算器：算 BMR、TDEE 和减脂/维持/增肌的参考热量。
class BmrCalculatorScreen extends StatefulWidget {
  const BmrCalculatorScreen({super.key});

  @override
  State<BmrCalculatorScreen> createState() => _BmrCalculatorScreenState();
}

class _BmrCalculatorScreenState extends State<BmrCalculatorScreen> {
  bool _male = true;
  ActivityLevel _activity = ActivityLevel.moderate;

  final _age = TextEditingController();
  final _height = TextEditingController();
  final _weight = TextEditingController();

  BmrResult? _result;

  @override
  void initState() {
    super.initState();
    for (final controller in [_age, _height, _weight]) {
      controller.addListener(_recompute);
    }
  }

  @override
  void dispose() {
    for (final controller in [_age, _height, _weight]) {
      controller.removeListener(_recompute);
      controller.dispose();
    }
    super.dispose();
  }

  void _recompute() {
    final age = int.tryParse(_age.text.trim());
    final height = int.tryParse(_height.text.trim());
    final weight = int.tryParse(_weight.text.trim());
    final result = (age == null || height == null || weight == null)
        ? null
        : calculateBmr(
            gender: _male ? Gender.male : Gender.female,
            age: age,
            heightCm: height,
            weightKg: weight,
            activity: _activity,
          );
    if (!mounted) return;
    setState(() => _result = result);
  }

  void _setGender(bool male) {
    setState(() => _male = male);
    _recompute();
  }

  void _setActivity(ActivityLevel level) {
    setState(() => _activity = level);
    _recompute();
  }

  void _clear() {
    _age.clear();
    _height.clear();
    _weight.clear();
    setState(() {
      _male = true;
      _activity = ActivityLevel.moderate;
      _result = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    return Scaffold(
      backgroundColor: AppTheme.bgMain,
      appBar: AppBar(
        title: const Text('基础代谢计算器'),
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.textPrimary,
        actions: [
          TextButton(
            onPressed: _clear,
            child: const Text(
              '清空',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.primary),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          _introCard(),
          const SizedBox(height: 18),
          _label('性别'),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _GenderButton(
                  label: '男',
                  icon: Icons.male_rounded,
                  selected: _male,
                  onTap: () => _setGender(true),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _GenderButton(
                  label: '女',
                  icon: Icons.female_rounded,
                  selected: !_male,
                  onTap: () => _setGender(false),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _label('身体数据'),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _numberField(
                  fieldKey: const Key('bmr_age'),
                  label: '年龄',
                  suffix: '岁',
                  controller: _age,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _numberField(
                  fieldKey: const Key('bmr_height'),
                  label: '身高',
                  suffix: 'cm',
                  controller: _height,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _numberField(
                  fieldKey: const Key('bmr_weight'),
                  label: '体重',
                  suffix: 'kg',
                  controller: _weight,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            '年龄 10–100，身高 100–250 cm，体重 30–300 kg',
            style: TextStyle(fontSize: 11, color: AppTheme.textTertiary),
          ),
          const SizedBox(height: 18),
          _activityCard(),
          const SizedBox(height: 18),
          if (result == null) _hintCard() else _resultCard(result),
        ],
      ),
    );
  }

  Widget _label(String text) => Text(
        text,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
      );

  Widget _introCard() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.divider.withValues(alpha: 0.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.calculate_rounded, size: 20, color: AppTheme.primary),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              '先算每天大概消耗多少，再决定吃多少。结果用 Mifflin-St Jeor 公式估算。',
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary, height: 1.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _numberField({
    required Key fieldKey,
    required String label,
    required String suffix,
    required TextEditingController controller,
  }) {
    return TextField(
      key: fieldKey,
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(labelText: label, suffixText: suffix, isDense: true),
    );
  }

  Widget _activityCard() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.divider.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '活动水平',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
          ),
          const SizedBox(height: 8),
          for (final level in ActivityLevel.values)
            _ActivityRow(
              level: level,
              selected: _activity == level,
              onTap: () => _setActivity(level),
            ),
        ],
      ),
    );
  }

  Widget _hintCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.divider.withValues(alpha: 0.45)),
      ),
      child: const Column(
        children: [
          Icon(Icons.insights_rounded, size: 34, color: AppTheme.textTertiary),
          SizedBox(height: 8),
          Text(
            '填好年龄、身高、体重后自动计算',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
          ),
          SizedBox(height: 4),
          Text(
            '活动水平按你的训练频率选',
            style: TextStyle(fontSize: 11, color: AppTheme.textTertiary),
          ),
        ],
      ),
    );
  }

  Widget _resultCard(BmrResult result) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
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
                child: _metric(
                  label: '基础代谢 BMR',
                  value: '${result.bmrKcal}',
                  color: AppTheme.primary,
                ),
              ),
              Container(width: 1, height: 42, color: AppTheme.divider.withValues(alpha: 0.6)),
              const SizedBox(width: 14),
              Expanded(
                child: _metric(
                  label: '每日总消耗 TDEE',
                  value: '${result.tdeeKcal}',
                  color: AppTheme.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(height: 1, color: AppTheme.divider.withValues(alpha: 0.6)),
          const SizedBox(height: 12),
          const Text(
            '参考热量目标',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
          ),
          const SizedBox(height: 6),
          _targetRow(
            label: '减脂',
            note: '缺口 10%–20%',
            value: '${result.fatLossLow}–${result.fatLossHigh} kcal',
            color: AppTheme.accent,
          ),
          _targetRow(
            label: '维持',
            note: '保持当前体重',
            value: '${result.maintainKcal} kcal',
            color: AppTheme.primary,
          ),
          _targetRow(
            label: '增肌',
            note: '盈余 5%–15%',
            value: '${result.gainLow}–${result.gainHigh} kcal',
            color: AppTheme.accentWarm,
          ),
          Divider(height: 1, color: AppTheme.divider.withValues(alpha: 0.6)),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.egg_alt_outlined, size: 16, color: AppTheme.accentPurple),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '蛋白参考 ${result.proteinLow}–${result.proteinHigh} g/天（1.6–2.2 g/kg）',
                  style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            '只是估算值，实际按体重变化和训练量再调整。',
            style: TextStyle(fontSize: 11, color: AppTheme.textTertiary, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _metric({required String label, required String value, required Color color}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.textTertiary)),
        const SizedBox(height: 4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              value,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: color),
            ),
            const SizedBox(width: 3),
            const Text('kcal', style: TextStyle(fontSize: 11, color: AppTheme.textTertiary)),
          ],
        ),
      ],
    );
  }

  Widget _targetRow({
    required String label,
    required String note,
    required String value,
    required Color color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              note,
              style: const TextStyle(fontSize: 11, color: AppTheme.textTertiary),
            ),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
          ),
        ],
      ),
    );
  }
}

class _GenderButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _GenderButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          color: selected ? AppTheme.primary.withValues(alpha: 0.1) : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppTheme.primary : AppTheme.divider,
            width: selected ? 1.2 : 0.8,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: selected ? AppTheme.primary : AppTheme.textTertiary),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                color: selected ? AppTheme.primary : AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  final ActivityLevel level;
  final bool selected;
  final VoidCallback onTap;

  const _ActivityRow({required this.level, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primary.withValues(alpha: 0.08) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.check_circle_rounded : Icons.circle_outlined,
              size: 18,
              color: selected ? AppTheme.primary : AppTheme.textTertiary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${level.label} · ×${level.factor}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: selected ? AppTheme.primary : AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    level.description,
                    style: const TextStyle(fontSize: 11, color: AppTheme.textTertiary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
