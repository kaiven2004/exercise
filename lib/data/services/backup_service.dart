import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// 备份文件不是本应用的、版本不支持或内容损坏时抛出。
class BackupException implements Exception {
  final String message;

  const BackupException(this.message);

  @override
  String toString() => message;
}

/// 备份内容的条目数量，恢复前用来让用户确认。
class BackupSummary {
  final int favorites;
  final int workoutSessions;
  final int customPlans;
  final int dietPlans;
  final int recipes;
  final int measurements;
  final int accounts;

  const BackupSummary({
    required this.favorites,
    required this.workoutSessions,
    required this.customPlans,
    required this.dietPlans,
    required this.recipes,
    required this.measurements,
    required this.accounts,
  });

  bool get isEmpty =>
      favorites == 0 &&
      workoutSessions == 0 &&
      customPlans == 0 &&
      dietPlans == 0 &&
      recipes == 0 &&
      measurements == 0 &&
      accounts == 0;

  /// 供界面展示的「名称 + 数量」列表，只保留非零项。
  List<(String, int)> get nonEmptyItems => [
        if (workoutSessions > 0) ('训练记录', workoutSessions),
        if (customPlans > 0) ('训练计划', customPlans),
        if (dietPlans > 0) ('饮食计划', dietPlans),
        if (recipes > 0) ('菜谱', recipes),
        if (measurements > 0) ('身体数据', measurements),
        if (favorites > 0) ('收藏动作', favorites),
        if (accounts > 0) ('账号', accounts),
      ];
}

/// 读写本机数据的备份文件。
///
/// 备份覆盖 SharedPreferences 里当前应用的所有键，因此训练记录、计划、
/// 饮食、菜谱、身体数据、设置和账号都会一起保存。账号只包含密码哈希，
/// 不包含明文密码。
class BackupService {
  static const _appId = 'excise';
  static const _formatVersion = 1;
  static const lastExportKey = 'backup_last_export_at';
  static const lastImportKey = 'backup_last_import_at';

  final SharedPreferences _prefs;

  const BackupService(this._prefs);

  static Future<BackupService> create() async =>
      BackupService(await SharedPreferences.getInstance());

  /// 把当前本机数据序列化成带缩进的 JSON，方便用户直接查看。
  String buildJson({DateTime? now}) {
    final entries = <String, dynamic>{};
    final keys = _prefs.getKeys().toList()..sort();
    for (final key in keys) {
      final encoded = _encodeValue(_prefs.get(key));
      if (encoded != null) entries[key] = encoded;
    }
    return const JsonEncoder.withIndent('  ').convert({
      'app': _appId,
      'format': _formatVersion,
      'exportedAt': (now ?? DateTime.now()).toUtc().toIso8601String(),
      'preferences': entries,
    });
  }

  /// 只校验并统计，不写入任何数据。
  BackupSummary inspect(String json) => _summary(_readEntries(json));

  /// 用备份覆盖本机数据，返回被写入的条目数量。
  ///
  /// 覆盖前会先清空当前键，避免旧账号或旧计划残留。
  Future<BackupSummary> restore(String json) async {
    final entries = _readEntries(json);

    for (final key in _prefs.getKeys().toList()) {
      await _prefs.remove(key);
    }
    for (final entry in entries.entries) {
      final value = entry.value;
      if (value is bool) {
        await _prefs.setBool(entry.key, value);
      } else if (value is int) {
        await _prefs.setInt(entry.key, value);
      } else if (value is double) {
        await _prefs.setDouble(entry.key, value);
      } else if (value is String) {
        await _prefs.setString(entry.key, value);
      } else if (value is List<String>) {
        await _prefs.setStringList(entry.key, value);
      }
    }
    return _summary(entries);
  }

  DateTime? get lastExportedAt => _readTime(lastExportKey);

  DateTime? get lastImportedAt => _readTime(lastImportKey);

  Future<void> markExported(DateTime time) =>
      _prefs.setString(lastExportKey, time.toUtc().toIso8601String());

  Future<void> markImported(DateTime time) =>
      _prefs.setString(lastImportKey, time.toUtc().toIso8601String());

  DateTime? _readTime(String key) {
    final raw = _prefs.getString(key);
    return raw == null ? null : DateTime.tryParse(raw)?.toLocal();
  }

  Map<String, dynamic> _readEntries(String json) {
    dynamic decoded;
    try {
      decoded = jsonDecode(json);
    } catch (_) {
      throw const BackupException('文件不是有效的 JSON');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const BackupException('备份文件内容不完整');
    }
    if (decoded['app'] != _appId) {
      throw const BackupException('这不是 Excise 的备份文件');
    }
    if (decoded['format'] != _formatVersion) {
      throw const BackupException('备份版本不支持，请更新应用后再试');
    }
    final raw = decoded['preferences'];
    if (raw is! Map<String, dynamic>) {
      throw const BackupException('备份文件缺少数据内容');
    }
    final entries = <String, dynamic>{};
    for (final item in raw.entries) {
      final value = item.value;
      if (value is! Map<String, dynamic>) {
        throw BackupException('备份条目 ${item.key} 格式不正确');
      }
      entries[item.key] = _decodeValue(item.key, value);
    }
    return entries;
  }

  Map<String, dynamic>? _encodeValue(Object? value) {
    if (value is bool) return {'type': 'bool', 'value': value};
    if (value is int) return {'type': 'int', 'value': value};
    if (value is double) return {'type': 'double', 'value': value};
    if (value is String) return {'type': 'string', 'value': value};
    if (value is List) {
      final list = value.whereType<String>().toList();
      if (list.length != value.length) return null;
      return {'type': 'stringList', 'value': list};
    }
    return null;
  }

  Object _decodeValue(String key, Map<String, dynamic> item) {
    final type = item['type'];
    final value = item['value'];
    switch (type) {
      case 'bool':
        if (value is bool) return value;
        break;
      case 'int':
        if (value is int) return value;
        break;
      case 'double':
        if (value is num) return value.toDouble();
        break;
      case 'string':
        if (value is String) return value;
        break;
      case 'stringList':
        if (value is List && value.every((element) => element is String)) {
          return value.cast<String>();
        }
        break;
    }
    throw BackupException('备份条目 $key 格式不正确');
  }

  BackupSummary _summary(Map<String, dynamic> entries) {
    int countOf(String key) => (entries[key] as List?)?.length ?? 0;
    return BackupSummary(
      favorites: countOf('favorites'),
      workoutSessions: countOf('workout_sessions_v2'),
      customPlans: countOf('custom_plans'),
      dietPlans: countOf('diet_plans'),
      recipes: countOf('recipes'),
      measurements: countOf('body_measurements'),
      accounts: countOf('auth_accounts'),
    );
  }
}
