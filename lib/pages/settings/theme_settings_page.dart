import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:file_picker/file_picker.dart';
import 'package:kazumi/bean/card/palette_card.dart';
import 'package:kazumi/utils/app_paths.dart';
import 'package:kazumi/utils/storage.dart';
import 'package:hive_ce/hive.dart';
import 'package:kazumi/bean/dialog/dialog_helper.dart';
import 'package:kazumi/bean/settings/theme_provider.dart';
import 'package:kazumi/pages/popular/popular_controller.dart';
import 'package:kazumi/bean/appbar/sys_app_bar.dart';
import 'package:kazumi/bean/settings/color_type.dart';
import 'package:kazumi/utils/liquid_glass_theme.dart';
import 'package:kazumi/utils/utils.dart';
import 'package:card_settings_ui/card_settings_ui.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';

class ThemeSettingsPage extends StatefulWidget {
  const ThemeSettingsPage({super.key});

  @override
  State<ThemeSettingsPage> createState() => _ThemeSettingsPageState();
}

class _ThemeSettingsPageState extends State<ThemeSettingsPage> {
  Box setting = GStorage.setting;
  late dynamic defaultDanmakuArea;
  late dynamic defaultThemeMode;
  late dynamic defaultThemeColor;
  late bool oledEnhance;
  late bool useDynamicColor;
  late bool showWindowButton;
  late bool useSystemFont;
  late String customBackgroundImagePath;
  final PopularController popularController = Modular.get<PopularController>();
  late final ThemeProvider themeProvider;
  final MenuController menuController = MenuController();

  @override
  void initState() {
    super.initState();
    defaultThemeMode = setting.get(
      SettingBoxKey.themeMode,
      defaultValue: 'system',
    );
    defaultThemeColor = setting.get(
      SettingBoxKey.themeColor,
      defaultValue: 'default',
    );
    oledEnhance = setting.get(SettingBoxKey.oledEnhance, defaultValue: false);
    useDynamicColor = setting.get(
      SettingBoxKey.useDynamicColor,
      defaultValue: false,
    );
    showWindowButton = setting.get(
      SettingBoxKey.showWindowButton,
      defaultValue: false,
    );
    useSystemFont = setting.get(
      SettingBoxKey.useSystemFont,
      defaultValue: false,
    );
    customBackgroundImagePath = setting.get(
      SettingBoxKey.customBackgroundImagePath,
      defaultValue: '',
    );
    themeProvider = Provider.of<ThemeProvider>(context, listen: false);
  }

  void onBackPressed(BuildContext context) {
    if (KazumiDialog.observer.hasKazumiDialog) {
      KazumiDialog.dismiss();
      return;
    }
  }

  void setTheme(Color? color) {
    themeProvider.setTheme(
      buildKazumiLiquidTheme(
        brightness: Brightness.light,
        fontFamily: themeProvider.currentFontFamily,
        seedColor: color,
      ),
      buildKazumiLiquidTheme(
        brightness: Brightness.dark,
        fontFamily: themeProvider.currentFontFamily,
        seedColor: color,
        oledEnhance: oledEnhance,
      ),
    );
    defaultThemeColor = color?.value.toRadixString(16) ?? 'default';
    setting.put(SettingBoxKey.themeColor, defaultThemeColor);
  }

  void resetTheme() {
    themeProvider.setTheme(
      buildKazumiLiquidTheme(
        brightness: Brightness.light,
        fontFamily: themeProvider.currentFontFamily,
        seedColor: kazumiDreamSeedColor,
      ),
      buildKazumiLiquidTheme(
        brightness: Brightness.dark,
        fontFamily: themeProvider.currentFontFamily,
        seedColor: kazumiDreamSeedColor,
        oledEnhance: oledEnhance,
      ),
    );
    defaultThemeColor = 'default';
    setting.put(SettingBoxKey.themeColor, 'default');
  }

  void updateTheme(String theme) async {
    if (theme == 'dark') {
      themeProvider.setThemeMode(ThemeMode.dark);
    }
    if (theme == 'light') {
      themeProvider.setThemeMode(ThemeMode.light);
    }
    if (theme == 'system') {
      themeProvider.setThemeMode(ThemeMode.system);
    }
    await setting.put(SettingBoxKey.themeMode, theme);
    setState(() {
      defaultThemeMode = theme;
    });
  }

  void updateOledEnhance() {
    dynamic color;
    oledEnhance = setting.get(SettingBoxKey.oledEnhance, defaultValue: false);
    if (defaultThemeColor == 'default') {
      color = Colors.green;
    } else {
      color = Color(int.parse(defaultThemeColor, radix: 16));
    }
    setTheme(color);
  }

  Future<void> pickCustomBackgroundImage() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowMultiple: false,
      allowedExtensions: const ['png', 'jpg', 'jpeg', 'webp', 'bmp'],
    );
    if (result == null || result.files.isEmpty || result.files.single.path == null) {
      return;
    }

    final sourceFile = File(result.files.single.path!);
    final String extension = p.extension(sourceFile.path).toLowerCase();
    final Directory backgroundDir = Directory(
      p.join((await AppPaths.getAppSupportDirectory()).path, 'background'),
    );
    await backgroundDir.create(recursive: true);

    for (final entity in backgroundDir.listSync()) {
      if (entity is File && p.basenameWithoutExtension(entity.path) == 'custom_background') {
        try {
          entity.deleteSync();
        } catch (_) {}
      }
    }

    final File targetFile = File(
      p.join(backgroundDir.path, 'custom_background$extension'),
    );
    await sourceFile.copy(targetFile.path);
    await setting.put(SettingBoxKey.customBackgroundImagePath, targetFile.path);
    setState(() {
      customBackgroundImagePath = targetFile.path;
    });
    themeProvider.refresh();
    KazumiDialog.showToast(message: '背景图已更新');
  }

  Future<void> clearCustomBackgroundImage() async {
    if (customBackgroundImagePath.isNotEmpty) {
      final file = File(customBackgroundImagePath);
      if (await file.exists()) {
        try {
          await file.delete();
        } catch (_) {}
      }
    }
    await setting.put(SettingBoxKey.customBackgroundImagePath, '');
    setState(() {
      customBackgroundImagePath = '';
    });
    themeProvider.refresh();
    KazumiDialog.showToast(message: '已恢复默认背景');
  }

  Future<void> showBackgroundImageDialog(BuildContext context) async {
    final fontFamily = Theme.of(context).textTheme.bodyMedium?.fontFamily;
    final bool hasBackground = customBackgroundImagePath.isNotEmpty &&
        File(customBackgroundImagePath).existsSync();
    await showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.08),
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: LiquidGlassPanel(
              depth: LiquidGlassDepth.overlay,
              borderRadius: LiquidGlassTokens.radius(LiquidGlassTokens.panelRadius),
              tintColor: theme.colorScheme.surfaceContainerHighest.withValues(
                alpha: theme.brightness == Brightness.light ? 0.9 : 0.88,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '自选背景图',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontFamily: fontFamily,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      hasBackground ? '当前已启用一张自定义背景图' : '当前使用系统默认渐变背景',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontFamily: fontFamily,
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 18),
                    _BackgroundActionCard(
                      icon: Icons.image_rounded,
                      title: hasBackground ? '更换背景图' : '选择背景图',
                      description: '从本地选择一张图片，复制到应用数据目录并立即应用',
                      accentColor: const Color(0xFF8EA7FF),
                      onTap: () async {
                        Navigator.of(dialogContext).pop();
                        await pickCustomBackgroundImage();
                      },
                    ),
                    const SizedBox(height: 12),
                    _BackgroundActionCard(
                      icon: Icons.layers_clear_rounded,
                      title: '恢复默认背景',
                      description: '移除当前自定义背景图，回到默认玻璃渐变背景',
                      accentColor: const Color(0xFFFFA8BC),
                      enabled: hasBackground,
                      onTap: () async {
                        Navigator.of(dialogContext).pop();
                        await clearCustomBackgroundImage();
                      },
                    ),
                    if (hasBackground) ...[
                      const SizedBox(height: 14),
                      Text(
                        p.basename(customBackgroundImagePath),
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontFamily: fontFamily,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => Navigator.of(dialogContext).pop(),
                        child: Text(
                          '关闭',
                          style: TextStyle(fontFamily: fontFamily),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final fontFamily = Theme.of(context).textTheme.bodyMedium?.fontFamily;
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        onBackPressed(context);
      },
      child: Scaffold(
        appBar: const SysAppBar(title: Text('外观设置')),
        body: SettingsList(
          maxWidth: 1000,
          sections: [
            SettingsSection(
              title: Text('外观', style: TextStyle(fontFamily: fontFamily)),
              tiles: [
                SettingsTile.navigation(
                  onPressed: (_) {
                    if (menuController.isOpen) {
                      menuController.close();
                    } else {
                      menuController.open();
                    }
                  },
                  title: Text('深色模式', style: TextStyle(fontFamily: fontFamily)),
                  value: MenuAnchor(
                    consumeOutsideTap: true,
                    controller: menuController,
                    builder: (_, __, ___) {
                      return Text(
                        defaultThemeMode == 'light'
                            ? '浅色'
                            : (defaultThemeMode == 'dark' ? '深色' : '跟随系统'),
                        style: TextStyle(fontFamily: fontFamily),
                      );
                    },
                    menuChildren: [
                      MenuItemButton(
                        requestFocusOnHover: false,
                        onPressed: () => updateTheme('system'),
                        child: Container(
                          height: 48,
                          constraints: BoxConstraints(minWidth: 112),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Row(
                              children: [
                                Icon(
                                  Icons.brightness_auto_rounded,
                                  color: defaultThemeMode == 'system'
                                      ? Theme.of(context).colorScheme.primary
                                      : null,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  '跟随系统',
                                  style: TextStyle(
                                    color: defaultThemeMode == 'system'
                                        ? Theme.of(context).colorScheme.primary
                                        : null,
                                    fontFamily: fontFamily,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      MenuItemButton(
                        requestFocusOnHover: false,
                        onPressed: () => updateTheme('light'),
                        child: Container(
                          height: 48,
                          constraints: BoxConstraints(minWidth: 112),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Row(
                              children: [
                                Icon(
                                  Icons.light_mode_rounded,
                                  color: defaultThemeMode == 'light'
                                      ? Theme.of(context).colorScheme.primary
                                      : null,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  '浅色',
                                  style: TextStyle(
                                    color: defaultThemeMode == 'light'
                                        ? Theme.of(context).colorScheme.primary
                                        : null,
                                    fontFamily: fontFamily,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      MenuItemButton(
                        requestFocusOnHover: false,
                        onPressed: () => updateTheme('dark'),
                        child: Container(
                          height: 48,
                          constraints: BoxConstraints(minWidth: 112),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Row(
                              children: [
                                Icon(
                                  Icons.dark_mode_rounded,
                                  color: defaultThemeMode == 'dark'
                                      ? Theme.of(context).colorScheme.primary
                                      : null,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  '深色',
                                  style: TextStyle(
                                    color: defaultThemeMode == 'dark'
                                        ? Theme.of(context).colorScheme.primary
                                        : null,
                                    fontFamily: fontFamily,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SettingsTile.navigation(
                  enabled: !useDynamicColor,
                  onPressed: (_) async {
                    KazumiDialog.show(
                      builder: (context) {
                        return AlertDialog(
                          title: Text(
                            '配色方案',
                            style: TextStyle(fontFamily: fontFamily),
                          ),
                          content: StatefulBuilder(
                            builder:
                                (BuildContext context, StateSetter setState) {
                              final List<Map<String, dynamic>> colorThemes =
                                  colorThemeTypes;
                              return Wrap(
                                alignment: WrapAlignment.center,
                                spacing: 8,
                                runSpacing: Utils.isDesktop() ? 8 : 0,
                                children: [
                                  ...colorThemes.map((e) {
                                    final index = colorThemes.indexOf(e);
                                    return GestureDetector(
                                      onTap: () {
                                        index == 0
                                            ? resetTheme()
                                            : setTheme(e['color']);
                                        KazumiDialog.dismiss();
                                      },
                                      child: Column(
                                        children: [
                                          PaletteCard(
                                            color: e['color'],
                                            selected:
                                                (e['color'].value.toRadixString(
                                                              16,
                                                            ) ==
                                                        defaultThemeColor ||
                                                    (defaultThemeColor ==
                                                            'default' &&
                                                        index == 0)),
                                          ),
                                          Text(e['label']),
                                        ],
                                      ),
                                    );
                                  }),
                                ],
                              );
                            },
                          ),
                        );
                      },
                    );
                  },
                  title: Text('配色方案', style: TextStyle(fontFamily: fontFamily)),
                ),
                SettingsTile.switchTile(
                  enabled: !Platform.isIOS,
                  onToggle: (value) async {
                    useDynamicColor = value ?? !useDynamicColor;
                    await setting.put(
                      SettingBoxKey.useDynamicColor,
                      useDynamicColor,
                    );
                    themeProvider.setDynamic(useDynamicColor);
                    setState(() {});
                  },
                  title: Text('动态配色', style: TextStyle(fontFamily: fontFamily)),
                  initialValue: useDynamicColor,
                ),
                SettingsTile.switchTile(
                  onToggle: (value) async {
                    useSystemFont = value ?? !useSystemFont;
                    await setting.put(
                      SettingBoxKey.useSystemFont,
                      useSystemFont,
                    );
                    themeProvider.setFontFamily(useSystemFont);
                    dynamic color;
                    if (defaultThemeColor == 'default') {
                      color = kazumiDreamSeedColor;
                    } else {
                      color = Color(int.parse(defaultThemeColor, radix: 16));
                    }
                    setTheme(color);
                    setState(() {});
                  },
                  title: Text(
                    '使用系统字体',
                    style: TextStyle(fontFamily: fontFamily),
                  ),
                  description: Text(
                    '关闭后使用 MI Sans 字体',
                    style: TextStyle(fontFamily: fontFamily),
                  ),
                  initialValue: useSystemFont,
                ),
                SettingsTile.navigation(
                  onPressed: (_) async {
                    await showBackgroundImageDialog(context);
                  },
                  title: Text('自选背景图', style: TextStyle(fontFamily: fontFamily)),
                  description: Text(
                    customBackgroundImagePath.isEmpty
                        ? '从本地选择一张图片作为全局背景'
                        : '当前已启用自定义背景图',
                    style: TextStyle(fontFamily: fontFamily),
                  ),
                  value: _BackgroundValuePill(
                    enabled: customBackgroundImagePath.isNotEmpty &&
                        File(customBackgroundImagePath).existsSync(),
                  ),
                ),
              ],
              bottomInfo: Text(
                '动态配色仅支持安卓12及以上和桌面平台',
                style: TextStyle(fontFamily: fontFamily),
              ),
            ),
            SettingsSection(
              tiles: [
                SettingsTile.switchTile(
                  onToggle: (value) async {
                    oledEnhance = value ?? !oledEnhance;
                    await setting.put(SettingBoxKey.oledEnhance, oledEnhance);
                    updateOledEnhance();
                    setState(() {});
                  },
                  title: Text(
                    'OLED优化',
                    style: TextStyle(fontFamily: fontFamily),
                  ),
                  description: Text(
                    '深色模式下使用纯黑背景',
                    style: TextStyle(fontFamily: fontFamily),
                  ),
                  initialValue: oledEnhance,
                ),
              ],
            ),
            if (Utils.isDesktop())
              SettingsSection(
                tiles: [
                  SettingsTile.switchTile(
                    onToggle: (value) async {
                      showWindowButton = value ?? !showWindowButton;
                      await setting.put(
                        SettingBoxKey.showWindowButton,
                        showWindowButton,
                      );
                      setState(() {});
                    },
                    title: Text(
                      '使用系统标题栏',
                      style: TextStyle(fontFamily: fontFamily),
                    ),
                    description: Text(
                      '重启应用生效',
                      style: TextStyle(fontFamily: fontFamily),
                    ),
                    initialValue: showWindowButton,
                  ),
                ],
              ),
            if (Platform.isAndroid)
              SettingsSection(
                tiles: [
                  SettingsTile.navigation(
                    onPressed: (_) async {
                      Modular.to.pushNamed('/settings/theme/display');
                    },
                    title: Text(
                      '屏幕帧率',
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

class _BackgroundValuePill extends StatelessWidget {
  final bool enabled;

  const _BackgroundValuePill({required this.enabled});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LiquidGlassPanel(
      depth: LiquidGlassDepth.control,
      borderRadius: LiquidGlassTokens.radius(LiquidGlassTokens.controlRadius),
      tintColor: theme.colorScheme.surfaceContainerHighest.withValues(
        alpha: theme.brightness == Brightness.light ? 0.94 : 0.9,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              enabled ? Icons.image_rounded : Icons.gradient_rounded,
              size: 16,
              color: enabled
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Text(
              enabled ? '已启用' : '默认',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BackgroundActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final Color accentColor;
  final VoidCallback onTap;
  final bool enabled;

  const _BackgroundActionCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.accentColor,
    required this.onTap,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Opacity(
      opacity: enabled ? 1 : 0.48,
      child: LiquidGlassPanel(
        depth: LiquidGlassDepth.control,
        borderRadius: LiquidGlassTokens.radius(
          LiquidGlassTokens.controlRadius + 6,
        ),
        tintColor: theme.colorScheme.surfaceContainerHighest.withValues(
          alpha: theme.brightness == Brightness.light ? 0.94 : 0.9,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: LiquidGlassTokens.radius(
              LiquidGlassTokens.controlRadius + 6,
            ),
            onTap: enabled ? onTap : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, color: accentColor, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          description,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
