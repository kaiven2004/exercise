import 'package:excise/app/app_scope.dart';
import 'package:excise/data/models/auth_models.dart';
import 'package:excise/data/repositories/auth_repository.dart';
import 'package:excise/data/services/auth_validator.dart';
import 'package:excise/data/services/password_hasher.dart';
import 'package:excise/ui/screens/profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('密码哈希', () {
    test('正确密码通过，错误密码失败', () {
      final digest = PasswordHasher.create('secret123');
      expect(
        PasswordHasher.verify(
          'secret123',
          salt: digest.salt,
          expectedHash: digest.hash,
          iterations: digest.iterations,
        ),
        isTrue,
      );
      expect(
        PasswordHasher.verify(
          'secret124',
          salt: digest.salt,
          expectedHash: digest.hash,
          iterations: digest.iterations,
        ),
        isFalse,
      );
    });

    test('相同密码每次盐和哈希都不同', () {
      final a = PasswordHasher.create('same-password');
      final b = PasswordHasher.create('same-password');
      expect(a.salt, isNot(b.salt));
      expect(a.hash, isNot(b.hash));
    });
  });

  group('账号校验', () {
    test('用户名长度与字符限制', () {
      expect(validateUsername('小明'), isNull);
      expect(validateUsername('user_01'), isNull);
      expect(validateUsername(''), '请输入用户名');
      expect(validateUsername('a'), '用户名需要 2–20 个字符');
      expect(validateUsername('a' * 21), '用户名需要 2–20 个字符');
      expect(validateUsername('bad name'), '用户名只能包含中英文、数字和下划线');
    });

    test('密码长度与二次确认', () {
      expect(validatePassword('123456'), isNull);
      expect(validatePassword('12345'), '密码至少 6 位');
      expect(validatePassword('a' * 65), '密码最多 64 位');
      expect(validatePasswordConfirm('123456', '123456'), isNull);
      expect(validatePasswordConfirm('123456', '654321'), '两次输入的密码不一致');
    });
  });

  group('本地账号仓库', () {
    test('注册后自动登录', () async {
      SharedPreferences.setMockInitialValues({});
      final repo = LocalAuthRepository();
      await repo.init();

      final user = await repo.register(username: '小明', password: 'secret123');
      expect(user.username, '小明');
      expect(repo.isLoggedIn, isTrue);
      expect(repo.currentUser?.id, user.id);
    });

    test('用户名大小写不敏感唯一', () async {
      SharedPreferences.setMockInitialValues({});
      final repo = LocalAuthRepository();
      await repo.init();
      await repo.register(username: 'Alice', password: 'secret123');

      expect(
        () => repo.register(username: 'alice', password: 'another123'),
        throwsA(isA<AuthException>()),
      );
    });

    test('错误密码无法登录，退出后可以再登录', () async {
      SharedPreferences.setMockInitialValues({});
      final repo = LocalAuthRepository();
      await repo.init();
      await repo.register(username: '小明', password: 'secret123');

      await repo.logout();
      expect(repo.isLoggedIn, isFalse);

      expect(
        () => repo.login(username: '小明', password: 'wrong-pass'),
        throwsA(isA<AuthException>()),
      );
      expect(repo.isLoggedIn, isFalse);

      final user = await repo.login(username: '小明', password: 'secret123');
      expect(user.username, '小明');
      expect(repo.isLoggedIn, isTrue);
    });

    test('重新创建仓库后仍保持登录状态', () async {
      SharedPreferences.setMockInitialValues({});
      final first = LocalAuthRepository();
      await first.init();
      await first.register(username: '小明', password: 'secret123');

      final second = LocalAuthRepository();
      await second.init();
      expect(second.isLoggedIn, isTrue);
      expect(second.currentUser?.username, '小明');
    });

    test('本地存储不包含明文密码', () async {
      SharedPreferences.setMockInitialValues({});
      final repo = LocalAuthRepository();
      await repo.init();
      await repo.register(username: '小明', password: 'plain-text-secret');

      final prefs = await SharedPreferences.getInstance();
      final stored = (prefs.getStringList('auth_accounts') ?? []).join('\n');
      expect(stored, isNot(contains('plain-text-secret')));
      expect(stored, contains('passwordHash'));
      expect(stored, contains('salt'));
    });
  });

  group('账号页面', () {
    testWidgets('注册后我的页显示用户名，退出后可以再登录', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final services = await AppServices.create();

      await tester.pumpWidget(
        AppScope(
          services: services,
          child: const MaterialApp(home: ProfileScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('登录 / 注册'), findsOneWidget);
      await tester.tap(find.byKey(const Key('profile_account_card')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('auth_mode_register')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('auth_username')), '小明');
      await tester.enterText(find.byKey(const Key('auth_password')), 'secret123');
      await tester.enterText(find.byKey(const Key('auth_confirm')), 'secret123');
      await tester.tap(find.byKey(const Key('auth_submit')));
      await tester.pumpAndSettle();

      expect(find.text('小明'), findsOneWidget);
      expect(find.text('登录 / 注册'), findsNothing);

      // 再次进入账号页并退出登录。
      await tester.tap(find.byKey(const Key('profile_account_card')));
      await tester.pumpAndSettle();
      expect(find.text('小明'), findsOneWidget);
      await tester.tap(find.byKey(const Key('auth_logout')));
      await tester.pumpAndSettle();
      expect(find.text('登录 / 注册'), findsOneWidget);

      // 用同一账号重新登录。
      await tester.tap(find.byKey(const Key('profile_account_card')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('auth_username')), '小明');
      await tester.enterText(find.byKey(const Key('auth_password')), 'secret123');
      await tester.tap(find.byKey(const Key('auth_submit')));
      await tester.pumpAndSettle();

      expect(find.text('小明'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}
