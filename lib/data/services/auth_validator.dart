final _usernamePattern = RegExp(r'^[\u4e00-\u9fa5A-Za-z0-9_]{2,20}$');

/// 返回错误文案，null 表示通过。
String? validateUsername(String value) {
  final name = value.trim();
  if (name.isEmpty) return '请输入用户名';
  if (name.length < 2 || name.length > 20) return '用户名需要 2–20 个字符';
  if (!_usernamePattern.hasMatch(name)) return '用户名只能包含中英文、数字和下划线';
  return null;
}

String? validatePassword(String value) {
  if (value.isEmpty) return '请输入密码';
  if (value.length < 6) return '密码至少 6 位';
  if (value.length > 64) return '密码最多 64 位';
  return null;
}

String? validatePasswordConfirm(String password, String confirm) {
  if (confirm.isEmpty) return '请再次输入密码';
  if (password != confirm) return '两次输入的密码不一致';
  return null;
}
