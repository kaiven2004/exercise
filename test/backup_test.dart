import 'dart:convert';

import 'package:excise/app/app_scope.dart';
import 'package:excise/data/services/backup_service.dart';
import 'package:excise/ui/screens/profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('备份文件', () {
    test('导出包含所有数据并统计条目', () async {
      SharedPreferences.setMockInitialValues({
        'workout_sessions_v2': ['{"id":"s1"}', '{"id":"s2"}'],
        'custom_plans': ['{"id":"p1"}'],
        'diet_plans': [],
        'recipes': ['{"id":"r1"}'],
        'body_measurements': ['{"id":"m1"}'],
        'favorites': ['10001', '10002'],
        'auth_accounts': ['{"id":"u1"}'],
        'settings_rest_enabled': false,
      });
      final prefs = await SharedPreferences.getInstance();
      final backup = BackupService(prefs);

      final json = backup.buildJson(now: DateTime.utc(2026, 12, 4, 10));
      final decoded = jsonDecode(json) as Map<String, dynamic>;
      expect(decoded['app'], 'excise');
      expect(decoded['format'], 1);
      expect(decoded['exportedAt'], '2026-12-04T10:00:00.000Z');

      final summary = backup.inspect(json);
      expect(summary.workoutSessions, 2);
      expect(summary.customPlans, 1);
      expect(summary.recipes, 1);
      expect(summary.measurements, 1);
      expect(summary.favorites, 2);
      expect(summary.accounts, 1);
      expect(summary.nonEmptyItems.length, 6);
    });

    test('恢复后覆盖本机数据并保留类型', () async {
      SharedPreferences.setMockInitialValues({
        'workout_sessions_v2': ['{"id":"s1"}'],
        'favorites': ['10001'],
        'settings_rest_enabled': false,
        'some_int': 42,
        'some_double': 1.5,
        'some_string': '你好',
      });
      final source = BackupService(await SharedPreferences.getInstance());
      final json = source.buildJson();

      SharedPreferences.setMockInitialValues({
        'stale_key': '旧数据',
        'favorites': ['old'],
      });
      final targetPrefs = await SharedPreferences.getInstance();
      final target = BackupService(targetPrefs);
      final summary = await target.restore(json);

      expect(summary.workoutSessions, 1);
      expect(targetPrefs.getString('stale_key'), isNull);
      expect(targetPrefs.getStringList('favorites'), ['10001']);
      expect(targetPrefs.getBool('settings_rest_enabled'), isFalse);
      expect(targetPrefs.getInt('some_int'), 42);
      expect(targetPrefs.getDouble('some_double'), 1.5);
      expect(targetPrefs.getString('some_string'), '你好');
    });

    test('拒绝非 JSON、非本应用和不支持的版本', () async {
      SharedPreferences.setMockInitialValues({});
      final backup = BackupService(await SharedPreferences.getInstance());

      expect(() => backup.inspect('not json'), throwsA(isA<BackupException>()));
      expect(
        () => backup.inspect('{"app":"other","format":1,"preferences":{}}'),
        throwsA(isA<BackupException>()),
      );
      expect(
        () => backup.inspect('{"app":"excise","format":99,"preferences":{}}'),
        throwsA(isA<BackupException>()),
      );
      expect(
        () => backup.inspect('{"app":"excise","format":1,"preferences":{"x":{"type":"int","value":"bad"}}}'),
        throwsA(isA<BackupException>()),
      );
    });
  });

  group('备份页面', () {
    testWidgets('从我的页进入数据备份', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final services = await AppServices.create();

      await tester.pumpWidget(
        AppScope(
          services: services,
          child: const MaterialApp(home: ProfileScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('数据备份'), findsOneWidget);
      await tester.tap(find.text('数据备份'));
      await tester.pumpAndSettle();

      expect(find.text('导出备份'), findsOneWidget);
      expect(find.text('从文件恢复'), findsOneWidget);
      expect(find.text('保存到文件'), findsOneWidget);
      expect(find.text('选择备份文件'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}
