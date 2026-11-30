import 'package:excise/app/app_scope.dart';
import 'package:excise/app/theme.dart';
import 'package:excise/data/models/auth_models.dart';
import 'package:excise/data/services/auth_validator.dart';
import 'package:flutter/material.dart';

/// 账号页：本地注册 / 登录 / 查看当前账号 / 退出。
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

enum _AuthMode { login, register }

class _AccountScreenState extends State<AccountScreen> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  _AuthMode _mode = _AuthMode.login;
  bool _obscure = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _switchMode(_AuthMode mode) {
    if (_mode == mode) return;
    setState(() {
      _mode = mode;
      _error = null;
      _confirm.clear();
    });
  }

  Future<void> _submit() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();

    final auth = AppScope.of(context).auth;
    final username = _username.text.trim();
    final password = _password.text;
    final mode = _mode;

    String? error;
    if (mode == _AuthMode.register) {
      error = validateUsername(username) ??
          validatePassword(password) ??
          validatePasswordConfirm(password, _confirm.text);
    } else {
      if (username.isEmpty) error = '请输入用户名';
      if (error == null && password.isEmpty) error = '请输入密码';
    }
    if (error != null) {
      setState(() => _error = error);
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (mode == _AuthMode.login) {
        await auth.login(username: username, password: password);
      } else {
        await auth.register(username: username, password: password);
      }
      if (!mounted) return;
      Navigator.pop(context);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _busy = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = '操作失败，请重试';
        _busy = false;
      });
    }
  }

  Future<void> _logout() async {
    if (_busy) return;
    setState(() => _busy = true);
    await AppScope.of(context).auth.logout();
    if (!mounted) return;
    setState(() => _busy = false);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final auth = AppScope.of(context).auth;
    return Scaffold(
      backgroundColor: AppTheme.bgMain,
      appBar: AppBar(
        title: const Text('账号'),
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.textPrimary,
      ),
      body: ListenableBuilder(
        listenable: auth,
        builder: (context, _) {
          final user = auth.currentUser;
          return user == null ? _authForm() : _accountView(user);
        },
      ),
    );
  }

  Widget _authForm() {
    final register = _mode == _AuthMode.register;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        Container(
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
                child: const Icon(Icons.person_outline_rounded, size: 20, color: AppTheme.primary),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  '本地账号：注册信息只保存在这台手机，密码不会上传。\n以后接朋友圈等社交功能时，再用云端账号迁移。',
                  style: TextStyle(fontSize: 12, color: AppTheme.textSecondary, height: 1.6),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: AppTheme.bgGrouped,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Row(
            children: [
              Expanded(
                child: _modeButton(
                  key: const Key('auth_mode_login'),
                  text: '登录',
                  selected: _mode == _AuthMode.login,
                  onTap: () => _switchMode(_AuthMode.login),
                ),
              ),
              Expanded(
                child: _modeButton(
                  key: const Key('auth_mode_register'),
                  text: '注册',
                  selected: _mode == _AuthMode.register,
                  onTap: () => _switchMode(_AuthMode.register),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        TextField(
          key: const Key('auth_username'),
          controller: _username,
          textInputAction: TextInputAction.next,
          autocorrect: false,
          enableSuggestions: false,
          decoration: const InputDecoration(
            labelText: '用户名',
            hintText: '2–20 个字符，中英文、数字或下划线',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('auth_password'),
          controller: _password,
          obscureText: _obscure,
          autocorrect: false,
          enableSuggestions: false,
          textInputAction: register ? TextInputAction.next : TextInputAction.done,
          onSubmitted: register ? null : (_) => _submit(),
          decoration: InputDecoration(
            labelText: '密码',
            hintText: register ? '至少 6 位' : null,
            suffixIcon: IconButton(
              onPressed: () => setState(() => _obscure = !_obscure),
              icon: Icon(
                _obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                size: 19,
                color: AppTheme.textTertiary,
              ),
              tooltip: _obscure ? '显示密码' : '隐藏密码',
            ),
          ),
        ),
        if (register) ...[
          const SizedBox(height: 12),
          TextField(
            key: const Key('auth_confirm'),
            controller: _confirm,
            obscureText: _obscure,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            decoration: const InputDecoration(
              labelText: '确认密码',
              hintText: '再输入一次',
            ),
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: AppTheme.accentRed.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Text(
              _error!,
              style: const TextStyle(fontSize: 12, color: AppTheme.accentRed, height: 1.4),
            ),
          ),
        ],
        const SizedBox(height: 18),
        SizedBox(
          height: 46,
          child: FilledButton(
            key: const Key('auth_submit'),
            onPressed: _busy ? null : _submit,
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
            ),
            child: _busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                  )
                : Text(
                    register ? '注册账号' : '登录',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          '密码以随机盐哈希保存在本机，不保存明文。卸载或清除应用数据会同时清空账号。',
          style: TextStyle(fontSize: 11, color: AppTheme.textTertiary, height: 1.5),
        ),
      ],
    );
  }

  Widget _modeButton({
    required Key key,
    required String text,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      key: key,
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 14,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: selected ? AppTheme.textPrimary : AppTheme.textTertiary,
          ),
        ),
      ),
    );
  }

  Widget _accountView(AuthUser user) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      children: [
        Center(
          child: Container(
            width: 76,
            height: 76,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Text(
              user.initial,
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700, color: AppTheme.primary),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: Text(
            user.username,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
          ),
        ),
        const SizedBox(height: 6),
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            decoration: BoxDecoration(
              color: AppTheme.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              '本地账号',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.accent),
            ),
          ),
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.divider.withValues(alpha: 0.45)),
          ),
          child: Column(
            children: [
              _infoLine('注册时间', _formatDate(user.createdAt)),
              const SizedBox(height: 10),
              _infoLine('账号位置', '这台手机'),
              const SizedBox(height: 10),
              _infoLine('云同步', '暂未开启'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          '账号目前只用于本机登录。朋友圈等社交功能需要服务端账号和内容存储，接入时再迁移，不会影响现在的训练与饮食数据。',
          style: TextStyle(fontSize: 11, color: AppTheme.textTertiary, height: 1.6),
        ),
        const SizedBox(height: 24),
        SizedBox(
          height: 44,
          child: OutlinedButton.icon(
            key: const Key('auth_logout'),
            onPressed: _busy ? null : _logout,
            icon: const Icon(Icons.logout_rounded, size: 18),
            label: const Text('退出登录'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.accentRed,
              side: BorderSide(color: AppTheme.accentRed.withValues(alpha: 0.4)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _infoLine(String label, String value) {
    return Row(
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: AppTheme.textTertiary)),
        const Spacer(),
        Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textSecondary)),
      ],
    );
  }

  String _formatDate(DateTime date) => '${date.year}年${date.month}月${date.day}日';
}
