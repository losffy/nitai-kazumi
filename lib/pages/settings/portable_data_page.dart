import 'dart:io';

import 'package:flutter/material.dart';
import 'package:kazumi/bean/appbar/sys_app_bar.dart';
import 'package:kazumi/bean/dialog/dialog_helper.dart';
import 'package:kazumi/utils/file_system_helper.dart';
import 'package:kazumi/utils/logger.dart';
import 'package:kazumi/utils/portable_config_service.dart';

class PortableDataPage extends StatefulWidget {
  const PortableDataPage({super.key});

  @override
  State<PortableDataPage> createState() => _PortableDataPageState();
}

class _PortableDataPageState extends State<PortableDataPage> {
  final PortableConfigService portableConfigService = PortableConfigService();
  PortableStatusInfo? statusInfo;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
    });
    final nextStatus = await portableConfigService.getStatusInfo();
    if (!mounted) {
      return;
    }
    setState(() {
      statusInfo = nextStatus;
      loading = false;
    });
  }

  Future<void> _exportConfig() async {
    final exportPath = await portableConfigService.exportSnapshot();
    if (!mounted || exportPath == null) {
      return;
    }
    KazumiDialog.showToast(message: '配置已导出');
    await FileSystemHelper.openInFileManager(exportPath);
  }

  Future<void> _importConfig() async {
    final confirmed = await KazumiDialog.show<bool>(
      clickMaskDismiss: false,
      builder: (context) => AlertDialog(
        title: const Text('导入配置'),
        content: const Text(
          '导入会覆盖当前数据目录中的配置和历史记录。完成后应用会自动退出，请重新打开。',
        ),
        actions: [
          TextButton(
            onPressed: () => KazumiDialog.dismiss(popWith: false),
            child: Text(
              '取消',
              style: TextStyle(color: Theme.of(context).colorScheme.outline),
            ),
          ),
          TextButton(
            onPressed: () => KazumiDialog.dismiss(popWith: true),
            child: const Text('继续'),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }

    final resultPath = await portableConfigService.importSnapshot();
    if (!mounted || resultPath == null) {
      return;
    }
    if (resultPath.isEmpty) {
      KazumiDialog.showToast(message: '选择的目录不是有效的配置快照');
      return;
    }
    KazumiDialog.showTimedSuccessDialog(
      title: '导入完成',
      message: '配置已写入当前数据目录，应用将退出，请重新打开。',
      onComplete: () {
        exit(0);
      },
    );
  }

  Future<void> _migrateToPortable() async {
    final confirmed = await KazumiDialog.show<bool>(
      clickMaskDismiss: false,
      builder: (context) => AlertDialog(
        title: const Text('迁移到便携模式'),
        content: const Text(
          '会把当前数据复制到程序目录下的 portable_data，并创建 portable_mode.flag。完成后应用会自动退出，请重新打开。',
        ),
        actions: [
          TextButton(
            onPressed: () => KazumiDialog.dismiss(popWith: false),
            child: Text(
              '取消',
              style: TextStyle(color: Theme.of(context).colorScheme.outline),
            ),
          ),
          TextButton(
            onPressed: () => KazumiDialog.dismiss(popWith: true),
            child: const Text('开始迁移'),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }

    try {
      final portablePath =
          await portableConfigService.migrateCurrentDataToPortableMode();
      if (!mounted) {
        return;
      }
      if (portablePath == null) {
        KazumiDialog.showToast(message: '当前已经是便携模式');
        return;
      }
      KazumiDialog.showTimedSuccessDialog(
        title: '迁移完成',
        message: '数据已迁移到 $portablePath，应用将退出，请重新打开。',
        onComplete: () {
          exit(0);
        },
      );
    } catch (e, stackTrace) {
      KazumiLogger().e(
        'PortableDataPage: migrate to portable mode failed',
        error: e,
        stackTrace: stackTrace,
      );
      if (!mounted) {
        return;
      }
      KazumiDialog.showToast(message: '迁移失败: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = statusInfo;
    return Scaffold(
      appBar: const SysAppBar(title: Text('便携与数据管理')),
      body: loading || info == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                info.isPortable
                                    ? Icons.usb_rounded
                                    : Icons.storage_rounded,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                info.isPortable ? '当前为便携模式' : '当前为普通模式',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            info.isPortable
                                ? '数据会跟随程序目录走，不写入用户配置目录。'
                                : '数据当前仍写入系统应用目录，可以一键迁移到程序目录。',
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _PathCard(
                    title: '程序目录',
                    path: info.executableDirectory,
                    onOpen: () => FileSystemHelper.openInFileManager(
                      info.executableDirectory,
                    ),
                  ),
                  _PathCard(
                    title: '数据目录',
                    path: info.appSupportDirectory,
                    onOpen: () => FileSystemHelper.openInFileManager(
                      info.appSupportDirectory,
                    ),
                  ),
                  _PathCard(
                    title: '临时目录',
                    path: info.tempDirectory,
                    onOpen: () => FileSystemHelper.openInFileManager(
                      info.tempDirectory,
                    ),
                  ),
                  _PathCard(
                    title: '图片缓存目录',
                    path: info.imageCacheDirectory,
                    onOpen: () => FileSystemHelper.openInFileManager(
                      info.imageCacheDirectory,
                    ),
                  ),
                  _PathCard(
                    title: '便携数据根目录',
                    path: info.portableRootDirectory,
                    onOpen: () => FileSystemHelper.openInFileManager(
                      info.portableRootDirectory,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      FilledButton.icon(
                        onPressed: _exportConfig,
                        icon: const Icon(Icons.upload_file_rounded),
                        label: const Text('导出配置'),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: _importConfig,
                        icon: const Icon(Icons.download_for_offline_rounded),
                        label: const Text('导入配置'),
                      ),
                      if (!info.isPortable)
                        FilledButton.tonalIcon(
                          onPressed: _migrateToPortable,
                          icon: const Icon(Icons.drive_file_move_rounded),
                          label: const Text('迁移到便携模式'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }
}

class _PathCard extends StatelessWidget {
  final String title;
  final String path;
  final VoidCallback onOpen;

  const _PathCard({
    required this.title,
    required this.path,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        title: Text(title),
        subtitle: Text(path),
        trailing: const Icon(Icons.folder_open_rounded),
        onTap: onOpen,
      ),
    );
  }
}
