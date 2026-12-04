import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/nutrition_models.dart';

/// 饮食计划本地仓库。与训练计划一样只存本机。
class LocalDietPlanRepository extends ChangeNotifier {
  static const _key = 'diet_plans';
  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  /// 导入备份后让页面重新读取饮食计划。
  void reload() => notifyListeners();

  List<DietPlan> getPlans() {
    final jsons = _prefs?.getStringList(_key) ?? [];
    final plans = <DietPlan>[];
    for (final s in jsons) {
      try {
        plans.add(DietPlan.fromJson(jsonDecode(s) as Map<String, dynamic>));
      } catch (_) {
        // 单条数据坏掉不应该让整个饮食页打不开。
      }
    }
    plans.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return plans;
  }

  DietPlan? getPlan(String id) {
    for (final plan in getPlans()) {
      if (plan.id == id) return plan;
    }
    return null;
  }

  Future<void> savePlan(DietPlan plan) async {
    if (_prefs == null) return;
    final plans = getPlans();
    final idx = plans.indexWhere((p) => p.id == plan.id);
    if (idx >= 0) {
      plans[idx] = plan;
    } else {
      plans.add(plan);
    }
    await _prefs!.setStringList(_key, plans.map((p) => jsonEncode(p.toJson())).toList());
    notifyListeners();
  }

  Future<void> deletePlan(String id) async {
    if (_prefs == null) return;
    final plans = getPlans()..removeWhere((p) => p.id == id);
    await _prefs!.setStringList(_key, plans.map((p) => jsonEncode(p.toJson())).toList());
    notifyListeners();
  }

  Future<DietPlan?> duplicatePlan(DietPlan plan) async {
    final now = DateTime.now();
    final copy = plan.duplicated(newId: 'diet_${now.millisecondsSinceEpoch}', now: now);
    await savePlan(copy);
    return copy;
  }
}
