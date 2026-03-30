import 'dart:io';

import 'package:card_settings_ui/card_settings_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:hive_ce/hive.dart';
import 'package:kazumi/bean/appbar/sys_app_bar.dart';
import 'package:kazumi/bean/dialog/dialog_helper.dart';
import 'package:kazumi/request/api.dart';
import 'package:kazumi/utils/app_paths.dart';
import 'package:kazumi/utils/mortis.dart';
import 'package:kazumi/utils/portable_cache_manager.dart';
import 'package:kazumi/utils/storage.dart';
import 'package:url_launcher/url_launcher.dart';

class AboutPage extends StatefulWidget {
  const AboutPage({super.key});

  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<AboutPage> {
  late dynamic defaultDanmakuArea;
  late dynamic defaultThemeMode;
  late dynamic defaultThemeColor;
  Box setting = GStorage.setting;
  double _cacheSizeMB = -1;

  @override
  void initState() {
    super.initState();
    _getCacheSize();
  }

  void onBackPressed(BuildContext context) {
    if (KazumiDialog.observer.hasKazumiDialog) {
      KazumiDialog.dismiss();
      return;
    }
  }

  Future<Directory> _getCacheDir() async {
    final rootCacheDir = await AppPaths.getImageCacheDirectory();
    return Directory('${rootCacheDir.path}/${KazumiImageCacheManager.key}');
  }

  Future<void> _getCacheSize() async {
    Directory cacheDir = await _getCacheDir();

    if (await cacheDir.exists()) {
      int totalSizeBytes = await _getTotalSizeOfFilesInDir(cacheDir);
      double totalSizeMB = (totalSizeBytes / (1024 * 1024));

      if (mounted) {
        setState(() {
          _cacheSizeMB = totalSizeMB;
        });
      }
    } else {
      if (mounted) {
        setState(() {
          _cacheSizeMB = 0.0;
        });
      }
    }
  }

  Future<int> _getTotalSizeOfFilesInDir(final Directory directory) async {
    final List<FileSystemEntity> children = directory.listSync();
    int total = 0;

    try {
      for (final FileSystemEntity child in children) {
        if (child is File) {
          final int length = await child.length();
          total += length;
        } else if (child is Directory) {
          total += await _getTotalSizeOfFilesInDir(child);
        }
      }
    } catch (_) {}
    return total;
  }

  Future<void> _clearCache() async {
    final Directory libCacheDir = await _getCacheDir();
    await libCacheDir.delete(recursive: true);
    _getCacheSize();
  }

  void _showCacheDialog() {
    KazumiDialog.show(
      builder: (context) {
        return AlertDialog(
          title: const Text('缓存管理'),
          content: const Text('缓存为番剧封面, 清除后加载时需要重新下载,确认要清除缓存吗?'),
          actions: [
            TextButton(
              onPressed: () {
                KazumiDialog.dismiss();
              },
              child: Text(
                '取消',
                style: TextStyle(color: Theme.of(context).colorScheme.outline),
              ),
            ),
            TextButton(
              onPressed: () async {
                try {
                  _clearCache();
                } catch (_) {}
                KazumiDialog.dismiss();
              },
              child: const Text('确认'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final fontFamily = Theme.of(context).textTheme.bodyMedium?.fontFamily;
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (bool didPop, Object? result) async {
        onBackPressed(context);
      },
      child: Scaffold(
        appBar: const SysAppBar(title: Text('关于')),
        // backgroundColor: Colors.transparent,
        body: SettingsList(
          maxWidth: 1000,
          sections: [
            SettingsSection(
              tiles: [
                SettingsTile(
                  title: Text('项目名称', style: TextStyle(fontFamily: fontFamily)),
                  description: Text(
                    '当前发布名称为 ${Api.projectName}',
                    style: TextStyle(fontFamily: fontFamily),
                  ),
                ),
                SettingsTile(
                  title: Text(
                    '原项目说明',
                    style: TextStyle(fontFamily: fontFamily),
                  ),
                  description: Text(
                    '本软件修改自 Predidit/Kazumi v${Api.originalVersion}，并保留原项目署名',
                    style: TextStyle(fontFamily: fontFamily),
                  ),
                ),
                SettingsTile(
                  title: Text(
                    '原项目基线版本',
                    style: TextStyle(fontFamily: fontFamily),
                  ),
                  description: Text(
                    '当前定制基于 Kazumi v${Api.originalVersion}',
                    style: TextStyle(fontFamily: fontFamily),
                  ),
                ),
                SettingsTile(
                  title: Text('主要修改', style: TextStyle(fontFamily: fontFamily)),
                  description: Text(
                    '桌面端交互、真便携模式、Glassmorphism + Soft UI 界面、导航与设置结构调整',
                    style: TextStyle(fontFamily: fontFamily),
                  ),
                ),
                SettingsTile.navigation(
                  onPressed: (_) {
                    Modular.to.pushNamed('/settings/about/license');
                  },
                  title: Text(
                    '开源许可证',
                    style: TextStyle(fontFamily: fontFamily),
                  ),
                  description: Text(
                    '本项目与原项目均采用 GNU GPL v3',
                    style: TextStyle(fontFamily: fontFamily),
                  ),
                  value: Text(
                    'GNU GPL v3',
                    style: TextStyle(fontFamily: fontFamily),
                  ),
                ),
              ],
            ),
            SettingsSection(
              title: Text('项目链接', style: TextStyle(fontFamily: fontFamily)),
              tiles: [
                SettingsTile.navigation(
                  onPressed: (_) {
                    launchUrl(
                      Uri.parse(Api.originalSourceUrl),
                      mode: LaunchMode.externalApplication,
                    );
                  },
                  title: Text(
                    '原项目地址',
                    style: TextStyle(fontFamily: fontFamily),
                  ),
                  description: Text(
                    'Predidit/Kazumi',
                    style: TextStyle(fontFamily: fontFamily),
                  ),
                ),
                SettingsTile.navigation(
                  onPressed: (_) {
                    launchUrl(
                      Uri.parse(Api.projectUrl),
                      mode: LaunchMode.externalApplication,
                    );
                  },
                  title: Text(
                    '本项目地址',
                    style: TextStyle(fontFamily: fontFamily),
                  ),
                  description: Text(
                    'losffy/nitai-kazumi',
                    style: TextStyle(fontFamily: fontFamily),
                  ),
                  value: Text(
                    'Github',
                    style: TextStyle(fontFamily: fontFamily),
                  ),
                ),
                SettingsTile.navigation(
                  onPressed: (_) {
                    launchUrl(
                      Uri.parse(Api.projectReleaseUrl),
                      mode: LaunchMode.externalApplication,
                    );
                  },
                  title: Text(
                    '下载与更新页',
                    style: TextStyle(fontFamily: fontFamily),
                  ),
                  description: Text(
                    '本项目发布与下载入口',
                    style: TextStyle(fontFamily: fontFamily),
                  ),
                  value: Text(
                    'Releases',
                    style: TextStyle(fontFamily: fontFamily),
                  ),
                ),
                SettingsTile.navigation(
                  onPressed: (_) {
                    launchUrl(
                      Uri.parse(Api.iconUrl),
                      mode: LaunchMode.externalApplication,
                    );
                  },
                  title: Text('图标创作', style: TextStyle(fontFamily: fontFamily)),
                  value: Text(
                    'Pixiv',
                    style: TextStyle(fontFamily: fontFamily),
                  ),
                ),
                SettingsTile.navigation(
                  onPressed: (_) {
                    launchUrl(
                      Uri.parse(Api.bangumiIndex),
                      mode: LaunchMode.externalApplication,
                    );
                  },
                  title: Text('番剧索引', style: TextStyle(fontFamily: fontFamily)),
                  value: Text(
                    'Bangumi',
                    style: TextStyle(fontFamily: fontFamily),
                  ),
                ),
                SettingsTile.navigation(
                  onPressed: (_) {
                    launchUrl(
                      Uri.parse(Api.dandanIndex),
                      mode: LaunchMode.externalApplication,
                    );
                  },
                  title: Text('弹幕来源', style: TextStyle(fontFamily: fontFamily)),
                  description: Text(
                    'ID: ${mortis['id']}',
                    style: TextStyle(fontFamily: fontFamily),
                  ),
                  value: Text(
                    'DanDanPlay',
                    style: TextStyle(fontFamily: fontFamily),
                  ),
                ),
              ],
            ),
            SettingsSection(
              tiles: [
                SettingsTile.navigation(
                  onPressed: (_) {
                    Modular.to.pushNamed('/settings/about/logs');
                  },
                  title: Text('错误日志', style: TextStyle(fontFamily: fontFamily)),
                ),
              ],
            ),
            SettingsSection(
              tiles: [
                SettingsTile.navigation(
                  onPressed: (_) {
                    _showCacheDialog();
                  },
                  title: Text('清除缓存', style: TextStyle(fontFamily: fontFamily)),
                  value: _cacheSizeMB == -1
                      ? Text('统计中...', style: TextStyle(fontFamily: fontFamily))
                      : Text(
                          '${_cacheSizeMB.toStringAsFixed(2)}MB',
                          style: TextStyle(fontFamily: fontFamily),
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
