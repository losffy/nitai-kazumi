import 'package:card_settings_ui/list/settings_list.dart';
import 'package:card_settings_ui/section/settings_section.dart';
import 'package:card_settings_ui/tile/settings_tile.dart';
import 'package:flutter/material.dart';
import 'package:hive_ce/hive.dart';
import 'package:kazumi/bean/appbar/sys_app_bar.dart';
import 'package:kazumi/utils/storage.dart';

class InterfaceSettingsPage extends StatefulWidget {
  const InterfaceSettingsPage({super.key});

  @override
  State<InterfaceSettingsPage> createState() => _InterfaceSettingsPageState();
}

class _InterfaceSettingsPageState extends State<InterfaceSettingsPage> {
  Box setting = GStorage.setting;
  late bool showRating;
  late String defaultPage;
  late int exitBehavior;

  static const Map<String, String> defaultPageMap = {
    '/tab/popular/': '推荐',
    '/tab/timeline/': '时间表',
    '/tab/history/': '历史记录',
    '/tab/collect/': '收藏',
    '/tab/my/': '我的',
  };
  static const Map<int, String> exitBehaviorMap = {
    1: '任务栏',
    0: '关闭',
  };

  @override
  void initState() {
    super.initState();
    showRating = setting.get(SettingBoxKey.showRating, defaultValue: true);
    defaultPage = setting.get(SettingBoxKey.defaultStartupPage,
        defaultValue: '/tab/popular/');
    exitBehavior = setting.get(SettingBoxKey.exitBehavior, defaultValue: 1);
  }

  void updateDefaultPage(String page) {
    setting.put(SettingBoxKey.defaultStartupPage, page);
    setState(() {
      defaultPage = page;
    });
  }

  void updateExitBehavior(int value) {
    setting.put(SettingBoxKey.exitBehavior, value);
    setState(() {
      exitBehavior = value;
    });
  }

  void cycleDefaultPage() {
    final pages = defaultPageMap.keys.toList(growable: false);
    final currentIndex = pages.indexOf(defaultPage);
    final nextIndex = currentIndex == -1 ? 0 : (currentIndex + 1) % pages.length;
    updateDefaultPage(pages[nextIndex]);
  }

  void toggleExitBehavior() {
    updateExitBehavior(exitBehavior == 1 ? 0 : 1);
  }

  @override
  Widget build(BuildContext context) {
    final fontFamily = Theme.of(context).textTheme.bodyMedium?.fontFamily;

    return Scaffold(
      appBar: SysAppBar(
        title: Text('应用'),
      ),
      body: SettingsList(
        sections: [
          SettingsSection(tiles: [
            SettingsTile.navigation(
              onPressed: (_) {
                cycleDefaultPage();
              },
              title: Text('启动界面设置', style: TextStyle(fontFamily: fontFamily)),
              description: Text('点击可按顺序切换默认页面',
                  style: TextStyle(fontFamily: fontFamily)),
              value: _SettingsActionButton(
                defaultPageMap[defaultPage] ?? '推荐',
                compact: false,
              ),
            ),
          ]),
          if (Theme.of(context).platform == TargetPlatform.windows ||
              Theme.of(context).platform == TargetPlatform.linux ||
              Theme.of(context).platform == TargetPlatform.macOS)
            SettingsSection(tiles: [
              SettingsTile.navigation(
                onPressed: (_) {
                  toggleExitBehavior();
                },
                title: Text('关闭按钮行为', style: TextStyle(fontFamily: fontFamily)),
                description: Text('点击可在任务栏最小化和直接关闭之间切换',
                    style: TextStyle(fontFamily: fontFamily)),
                value: _SettingsActionButton(
                  exitBehaviorMap[exitBehavior] ?? '任务栏',
                  compact: true,
                ),
              ),
            ]),
          SettingsSection(tiles: [
            SettingsTile.switchTile(
              onToggle: (value) async {
                showRating = value ?? !showRating;
                await setting.put(SettingBoxKey.showRating, showRating);
                setState(() {});
              },
              title: Text('显示评分', style: TextStyle(fontFamily: fontFamily)),
              description: Text('关闭后将在概览中隐藏评分信息',
                  style: TextStyle(fontFamily: fontFamily)),
              initialValue: showRating,
            ),
          ]),
        ],
      ),
    );
  }
}

class _SettingsActionButton extends StatelessWidget {
  final String label;
  final bool compact;

  const _SettingsActionButton(this.label, {this.compact = false});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final background = theme.brightness == Brightness.light
        ? const Color(0xFF5667A9)
        : const Color(0xFF6B7ED0);

    return IgnorePointer(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 42,
        constraints: BoxConstraints(
          minWidth: compact ? 92 : 108,
          maxWidth: compact ? 110 : 138,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(999),
          boxShadow: [
            BoxShadow(
              color: background.withValues(alpha: 0.22),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            Container(
              width: 30,
              height: 30,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.check_rounded,
                size: 20,
                color: background,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
