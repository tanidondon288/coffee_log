import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../data/backup.dart';
import '../data/backup_file.dart';
import '../data/record_store.dart';
import '../theme.dart';
import '../update/app_updater.dart';
import '../widgets/panel.dart';

/// 元に戻せない操作の色。
const _danger = Color(0xFFA63A2B);

/// 設定。今は、記録のバックアップと復元、全部の削除。
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.store,
    this.saveFile = saveBackupFile,
    this.openFile = openBackupFile,
  });

  final RecordStore store;

  /// ファイルの保存と選択。テストで差し替える。
  final Future<void> Function(Uint8List bytes, String name) saveFile;
  final Future<Uint8List?> Function() openFile;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _busy = false;

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await AppUpdater.hold(action);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _backUp() async {
    final Uint8List bytes;
    try {
      bytes = await createBackup(widget.store);
    } catch (error) {
      _showMessage('バックアップを作れませんでした');
      return;
    }
    if (!mounted) return;
    final now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    final name =
        'coffee-backup-${now.year}${two(now.month)}${two(now.day)}'
        '-${two(now.hour)}${two(now.minute)}.json';

    // iPhone では、ボタンを押した直後でないと共有の画面を開けない。
    // 先にファイルを用意しておき、もう一度押してもらう。
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('バックアップができました'),
        content: Text(
          '${widget.store.records.length}杯の記録が入っています。'
          'iPhone では、次の画面で「ファイルに保存」を選んでください。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('やめる'),
          ),
          FilledButton(
            onPressed: () {
              final saving = AppUpdater.hold(
                () => widget.saveFile(bytes, name),
              );
              Navigator.of(dialogContext).pop();
              saving.catchError((Object _) => _showMessage('ファイルを保存できませんでした'));
            },
            child: const Text('保存先を選ぶ'),
          ),
        ],
      ),
    );
  }

  Future<void> _restore() async {
    try {
      final file = await widget.openFile();
      if (file == null) return;
      final result = await restoreBackup(widget.store, file);
      _showMessage(
        result.skipped == 0
            ? '${result.added}杯の記録を戻しました'
            : '${result.added}杯の記録を戻しました（${result.skipped}杯はすでにありました）',
      );
    } on FormatException {
      _showMessage('このアプリのバックアップではないようです');
    } catch (error) {
      _showMessage('記録を戻せませんでした。今の記録はそのままです');
    }
  }

  Future<void> _deleteAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${widget.store.records.length}杯の記録をすべて消しますか？'),
        content: const Text('画像も一緒に消えます。書き出したファイルがないと、元に戻せません。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('やめる'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _danger),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('すべて消す'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await widget.store.deleteAll();
    _showMessage('すべての記録を消しました');
  }

  @override
  Widget build(BuildContext context) {
    const muted = TextStyle(color: AppColors.mutedText);
    final heading = Theme.of(
      context,
    ).textTheme.titleMedium!.copyWith(fontWeight: FontWeight.bold);

    return Scaffold(
      appBar: AppBar(title: const Text('設定')),
      body: ListenableBuilder(
        listenable: widget.store,
        builder: (context, _) {
          final count = widget.store.records.length;
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: [
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('バックアップ', style: heading),
                        const SizedBox(height: 8),
                        const Text(
                          '記録と画像は、この端末の中にだけあります。'
                          'ときどきファイルに書き出しておくと、消えたときに戻せます。',
                          style: muted,
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: _busy || count == 0
                              ? null
                              : () => _run(_backUp),
                          icon: const Icon(Icons.save_alt, size: 20),
                          label: Text(
                            count == 0 ? '書き出す記録がまだありません' : '$count杯の記録を書き出す',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('バックアップから戻す', style: heading),
                        const SizedBox(height: 8),
                        const Text(
                          '書き出したファイルの記録を足します。今ある記録は消えません。',
                          style: muted,
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: _busy ? null : () => _run(_restore),
                          icon: const Icon(Icons.restore, size: 20),
                          label: const Text('ファイルを選ぶ'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('記録を消す', style: heading),
                        const SizedBox(height: 8),
                        const Text('すべての記録と画像を、この端末から消します。', style: muted),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _danger,
                          ),
                          onPressed: _busy || count == 0
                              ? null
                              : () => _run(_deleteAll),
                          icon: const Icon(Icons.delete_outline, size: 20),
                          label: const Text('すべての記録を消す'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
