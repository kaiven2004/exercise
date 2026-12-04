import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/auth_models.dart';
import '../services/auth_validator.dart';
import '../services/password_hasher.dart';

/// 账号仓库接口。
///
/// 现在只有本地实现；以后接云端时新增一个实现即可，页面不用改。
abstract class AuthRepository extends ChangeNotifier {
  AuthUser? get currentUser;

  bool get isLoggedIn => currentUser != null;

  Future<void> init();

  Future<AuthUser> register({
    required String username,
    required String password,
  });

  Future<AuthUser> login({
    required String username,
    required String password,
  });

  Future<void> logout();
}

/// 本地账号：密码只存随机盐哈希，不存明文，也不上传。
class LocalAuthRepository extends AuthRepository {
  static const _accountsKey = 'auth_accounts';
  static const _currentKey = 'auth_current_id';

  SharedPreferences? _prefs;
  List<_StoredAccount> _accounts = const [];
  String? _currentId;

  @override
  AuthUser? get currentUser {
    for (final account in _accounts) {
      if (account.user.id == _currentId) return account.user;
    }
    return null;
  }

  @override
  Future<void> init() async {
    if (_prefs != null) return;
    await reload(notify: false);
  }

  /// 导入备份后重新读取账号数据。
  Future<void> reload({bool notify = true}) async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    _prefs = prefs;
    final jsons = prefs.getStringList(_accountsKey) ?? const [];
    final accounts = <_StoredAccount>[];
    for (final json in jsons) {
      try {
        accounts.add(_StoredAccount.fromJson(jsonDecode(json) as Map<String, dynamic>));
      } catch (_) {
        // 单条坏数据不影响其他账号。
      }
    }
    _accounts = accounts;
    final current = prefs.getString(_currentKey);
    _currentId = accounts.any((a) => a.user.id == current) ? current : null;
    if (notify) notifyListeners();
  }

  @override
  Future<AuthUser> register({
    required String username,
    required String password,
  }) async {
    await init();
    final error = validateUsername(username) ?? validatePassword(password);
    if (error != null) throw AuthException(error);

    final name = username.trim();
    final lower = name.toLowerCase();
    if (_accounts.any((account) => account.usernameLower == lower)) {
      throw const AuthException('用户名已存在，换一个试试');
    }

    final now = DateTime.now();
    final digest = PasswordHasher.create(password);
    final user = AuthUser(
      id: 'user_${now.microsecondsSinceEpoch}',
      username: name,
      createdAt: now,
    );
    _accounts = [
      ..._accounts,
      _StoredAccount(
        user: user,
        usernameLower: lower,
        salt: digest.salt,
        passwordHash: digest.hash,
        iterations: digest.iterations,
      ),
    ];
    _currentId = user.id;
    await _persist();
    notifyListeners();
    return user;
  }

  @override
  Future<AuthUser> login({
    required String username,
    required String password,
  }) async {
    await init();
    final name = username.trim();
    if (name.isEmpty) throw const AuthException('请输入用户名');
    if (password.isEmpty) throw const AuthException('请输入密码');

    final lower = name.toLowerCase();
    _StoredAccount? account;
    for (final item in _accounts) {
      if (item.usernameLower == lower) {
        account = item;
        break;
      }
    }
    if (account == null) throw const AuthException('用户名或密码错误');
    final valid = PasswordHasher.verify(
      password,
      salt: account.salt,
      expectedHash: account.passwordHash,
      iterations: account.iterations,
    );
    if (!valid) throw const AuthException('用户名或密码错误');

    _currentId = account.user.id;
    await _persist();
    notifyListeners();
    return account.user;
  }

  @override
  Future<void> logout() async {
    if (_currentId == null) return;
    _currentId = null;
    await _persist();
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = _prefs;
    if (prefs == null) return;
    await prefs.setStringList(
      _accountsKey,
      _accounts.map((account) => jsonEncode(account.toJson())).toList(),
    );
    final current = _currentId;
    if (current == null) {
      await prefs.remove(_currentKey);
    } else {
      await prefs.setString(_currentKey, current);
    }
  }
}

class _StoredAccount {
  final AuthUser user;
  final String usernameLower;
  final String salt;
  final String passwordHash;
  final int iterations;

  const _StoredAccount({
    required this.user,
    required this.usernameLower,
    required this.salt,
    required this.passwordHash,
    required this.iterations,
  });

  Map<String, dynamic> toJson() => {
        'id': user.id,
        'username': user.username,
        'usernameLower': usernameLower,
        'createdAt': user.createdAt.toIso8601String(),
        'salt': salt,
        'passwordHash': passwordHash,
        'iterations': iterations,
      };

  factory _StoredAccount.fromJson(Map<String, dynamic> json) => _StoredAccount(
        user: AuthUser(
          id: json['id'] as String? ?? '',
          username: json['username'] as String? ?? '',
          createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
        ),
        usernameLower: json['usernameLower'] as String? ?? '',
        salt: json['salt'] as String? ?? '',
        passwordHash: json['passwordHash'] as String? ?? '',
        iterations: (json['iterations'] as num?)?.toInt() ?? PasswordHasher.defaultIterations,
      );
}
