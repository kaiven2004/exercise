/// 登录后的用户信息。密码哈希只保存在本地仓库内部。
class AuthUser {
  final String id;
  final String username;
  final DateTime createdAt;

  const AuthUser({
    required this.id,
    required this.username,
    required this.createdAt,
  });

  /// 头像占位字。
  String get initial => username.isEmpty ? '?' : username.substring(0, 1);
}

/// 注册 / 登录失败时抛出，message 可以直接展示给用户。
class AuthException implements Exception {
  final String message;

  const AuthException(this.message);

  @override
  String toString() => message;
}
