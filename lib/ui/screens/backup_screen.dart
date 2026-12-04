import 'dart:convert';

import 'package:excise/app/app_scope.dart';
import 'package:excise/app/theme.dart';
import 'package:excise/data/services/backup_service.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 数据备份：导出为 JSON 文件，或从备份文件恢复。
class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  bool _busy = false;
  bool _loaded = false;
  DateTime? _lastExport;
  DateTime? _lastImport;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    final backup = AppScope.of(context).backup;
    _lastExport = backup.lastExportedAt;
    _lastImport = backup.lastImportedAt;
  }

  Future<void> _export() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final backup = AppScope.of(context).backup;
      final now = DateTime.now();
      final json = backup.buildJson(now: now);
      final path = await FilePicker.platform.saveFile(
        dialogTitle: '保存 Excise 备份',
        fileName: 'excise-backup-${_stamp(now)}.json',
        type: FileType.custom,
        allowedExtensions: const ['json'],
        bytes: Uint8List.fromList(utf8.encode(json)),
      );
      if (path == null) return; // 用户取消
      await backup.markExported(now);
      if (!mounted) return;
      setState(() => _lastExport = now);
      _show('备份已保存');
    } on PlatformException catch (e) {
      _show('导出失败：${e.message ?? '请重试'}');
    } catch (_) {
      _show('导出失败，请重试');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _import() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        dialogTitle: '选择 Excise 备份',
        type: FileType.custom,
        allowedExtensions: const ['json'],
        withData: true,
      );
      if (result == null) return; // 用户取消
      final bytes = result.files.single.bytes;
      if (bytes == null) {
        _show('无法读取文件，请重试');
        return;
      }

      String json;
      try {
        json = utf8.decode(bytes);
      } on FormatException {
        _show('文件不是 UTF-8 文本');
        return;
      }
      if (!mounted) return;
      final services = AppScope.of(context);
      BackupSummary summary;
      try {
        summary = services.backup.inspect(json);
      } on BackupException catch (e) {
        _show(e.message);
        return;
      }

      final confirmed = await _confirm(summary);
      if (confirmed != true) return;

      final restored = await services.backup.restore(json);
      await services.backup.markImported(DateTime.now());
      await services.reloadAfterRestore();
      if (!mounted) return;
      setState(() => _lastImport = DateTime.now());
      _show('已恢复 ${_describe(restored)}');
    } on PlatformException catch (e) {
      _show('导入失败：${e.message ?? '请重试'}');
    } on BackupException catch (e) {
      _show(e.message);
    } catch (_) {
      _show('导入失败，请重试');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool?> _confirm(BackupSummary summary) {
    final items = summary.nonEmptyItems;
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('恢复备份'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '将用备份覆盖本机现有数据，包括训练、计划、饮食、身体数据和账号。此操作无法撤销。',
                style: TextStyle(fontSize: 13, height: 1.6),
              ),
              if (items.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                  '备份内容',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                for (final item in items)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      '${item.$1} ${item.$2} 项',
                      style: const TextStyle(fontSize: 12, color: AppTheme.textTertiary),
                    ),
                  ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('覆盖恢复', style: TextStyle(color: AppTheme.accentRed)),
          ),
        ],
      ),
    );
  }

  String _describe(BackupSummary summary) {
    final items = summary.nonEmptyItems;
    if (items.isEmpty) return '空的备份';
    return items.map((item) => '${item.$1} ${item.$2} 项').join('、');
  }

  void _show(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _stamp(DateTime time) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${time.year}${two(time.month)}${two(time.day)}-${two(time.hour)}${two(time.minute)}';
  }

  String _formatTime(DateTime time) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${time.year}年${time.month}月${time.day}日 ${two(time.hour)}:${two(time.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgMain,
      appBar: AppBar(
        title: const Text('数据备份'),
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.textPrimary,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          _introCard(),
          const SizedBox(height: 16),
          _actionCard(
            icon: Icons.upload_file_rounded,
            color: AppTheme.primary,
            title: '导出备份',
            subtitle: '把本机全部数据保存为一个 JSON 文件',
            buttonText: '保存到文件',
            lastTime: _lastExport,
            onPressed: _busy ? null : _export,
          ),
          const SizedBox(height: 16),
          _actionCard(
            icon: Icons.download_rounded,
            color: AppTheme.accentWarm,
            title: '从文件恢复',
            subtitle: '选择之前导出的备份，覆盖本机数据',
            buttonText: '选择备份文件',
            lastTime: _lastImport,
            lastLabel: '上次恢复',
            onPressed: _busy ? null : _import,
            warning: true,
          ),
          const SizedBox(height: 20),
          const Text(
            '备份文件包含账号的密码哈希（不是明文密码），但仍建议存放在自己可控的位置，不要随意发给别人。',
            style: TextStyle(fontSize: 11, color: AppTheme.textTertiary, height: 1.6),
          ),
        ],
      ),
    );
  }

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
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(Icons.shield_outlined, size: 21, color: AppTheme.primary),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              '数据只保存在本机。导出一份备份，换手机、重装或误清数据时可以恢复。\n'
              '包含：训练记录、训练计划、饮食计划、菜谱、身体数据、设置和账号。',
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary, height: 1.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionCard({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required String buttonText,
    required DateTime? lastTime,
    required VoidCallback? onPressed,
    String lastLabel = '上次导出',
    bool warning = false,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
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
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, size: 21, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(fontSize: 11, color: AppTheme.textTertiary, height: 1.4),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 42,
            child: warning
                ? OutlinedButton(
                    onPressed: onPressed,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: color,
                      side: BorderSide(color: color.withValues(alpha: 0.45)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: Text(buttonText, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  )
                : FilledButton(
                    onPressed: onPressed,
                    style: FilledButton.styleFrom(
                      backgroundColor: color,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: Text(buttonText, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  ),
          ),
          if (lastTime != null) ...[
            const SizedBox(height: 8),
            Text(
              '$lastLabel：${_formatTime(lastTime)}',
              style: const TextStyle(fontSize: 10, color: AppTheme.textTertiary),
            ),
          ],
        ],
      ),
    );
  }
}
