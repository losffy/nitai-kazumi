import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter_displaymode/flutter_displaymode.dart';
import 'package:hive_ce/hive.dart';
import 'package:kazumi/utils/utils.dart';
import 'package:kazumi/utils/storage.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:kazumi/utils/logger.dart';
import 'package:window_manager/window_manager.dart';
import 'package:kazumi/bean/dialog/dialog_helper.dart';
import 'package:kazumi/bean/settings/theme_provider.dart';
import 'package:provider/provider.dart';
import 'package:kazumi/utils/liquid_glass_theme.dart';

class AppWidget extends StatefulWidget {
  const AppWidget({super.key});

  @override
  State<AppWidget> createState() => _AppWidgetState();
}

class _AppWidgetState extends State<AppWidget>
    with TrayListener, WidgetsBindingObserver, WindowListener {
  Box setting = GStorage.setting;

  final TrayManager trayManager = TrayManager.instance;

  @override
  void initState() {
    super.initState();
    trayManager.addListener(this);
    windowManager.addListener(this);
    setPreventClose();
    if (Utils.isDesktop()) {
      _handleTray();
    }
    Modular.setObservers([KazumiDialog.observer]);
    WidgetsBinding.instance.addObserver(this);
  }

  void setPreventClose() async {
    if (Utils.isDesktop()) {
      await windowManager.setPreventClose(true);
      if (!mounted) return;
      setState(() {});
    }
  }

  @override
  void dispose() {
    trayManager.removeListener(this);
    windowManager.removeListener(this);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void onTrayIconMouseDown() {
    windowManager.show();
  }

  @override
  void onTrayIconRightMouseDown() {
    trayManager.popUpContextMenu();
  }

  @override
  void onTrayMenuItemClick(MenuItem menuItem) {
    switch (menuItem.key) {
      case 'show_window':
        windowManager.show();
      case 'exit':
        exit(0);
    }
  }

  /// 处理窗口关闭事件，
  /// 需要使用 `windowManager.close()` 来触发，`exit(0)` 会直接退出程序
  @override
  void onWindowClose() {
    final setting = GStorage.setting;
    final exitBehavior = setting.get(
      SettingBoxKey.exitBehavior,
      defaultValue: 1,
    );

    switch (exitBehavior) {
      case 0:
        exit(0);
      default:
        windowManager.minimize();
        break;
    }
  }

  /// 处理前后台变更
  /// windows/linux 在程序后台或失去焦点时只会触发 inactive 不会触发 paused
  /// android/ios/macos 在程序后台时会先触发 inactive 再触发 paused, 回到前台时会先触发 inactive 再触发 resumed
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.paused) {
      KazumiLogger().i(
        "AppLifecycleState.paused: Application moved to background",
      );
    } else if (state == AppLifecycleState.resumed) {
      KazumiLogger().i(
        "AppLifecycleState.resumed: Application moved to foreground",
      );
    } else if (state == AppLifecycleState.inactive) {
      KazumiLogger().i("AppLifecycleState.inactive: Application is inactive");
    }
  }

  Future<void> _handleTray() async {
    if (Platform.isWindows) {
      await trayManager.setIcon('assets/images/logo/logo_lanczos.ico');
    } else if (Platform.environment.containsKey('FLATPAK_ID') ||
        Platform.environment.containsKey('SNAP')) {
      await trayManager.setIcon('io.github.Predidit.Kazumi');
    } else {
      await trayManager.setIcon('assets/images/logo/logo_rounded.png');
    }

    if (!Platform.isLinux) {
      await trayManager.setToolTip('Kazumi');
    }

    Menu trayMenu = Menu(
      items: [
        MenuItem(key: 'show_window', label: '显示窗口'),
        MenuItem.separator(),
        MenuItem(key: 'exit', label: '退出 Kazumi'),
      ],
    );
    await trayManager.setContextMenu(trayMenu);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeProvider themeProvider = Provider.of<ThemeProvider>(context);
    dynamic color;
    dynamic defaultThemeColor = setting.get(
      SettingBoxKey.themeColor,
      defaultValue: 'default',
    );
    if (defaultThemeColor == 'default') {
      color = kazumiDreamSeedColor;
    } else {
      color = Color(int.parse(defaultThemeColor, radix: 16));
    }
    bool oledEnhance = setting.get(
      SettingBoxKey.oledEnhance,
      defaultValue: false,
    );
    bool useSystemFont = setting.get(
      SettingBoxKey.useSystemFont,
      defaultValue: false,
    );
    final defaultThemeMode = setting.get(
      SettingBoxKey.themeMode,
      defaultValue: 'system',
    );
    if (defaultThemeMode == 'dark') {
      themeProvider.setThemeMode(ThemeMode.dark, notify: false);
    }
    if (defaultThemeMode == 'light') {
      themeProvider.setThemeMode(ThemeMode.light, notify: false);
    }
    if (defaultThemeMode == 'system') {
      themeProvider.setThemeMode(ThemeMode.system, notify: false);
    }
    themeProvider.setFontFamily(useSystemFont, notify: false);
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
      notify: false,
    );
    var app = DynamicColorBuilder(
      builder: (theme, darkTheme) {
        if (themeProvider.useDynamicColor) {
          themeProvider.setTheme(
            buildKazumiLiquidTheme(
              brightness: Brightness.light,
              fontFamily: themeProvider.currentFontFamily,
              baseScheme: theme,
            ),
            buildKazumiLiquidTheme(
              brightness: Brightness.dark,
              fontFamily: themeProvider.currentFontFamily,
              baseScheme: darkTheme,
              oledEnhance: oledEnhance,
            ),
            notify: false,
          );
        }
        return MaterialApp.router(
          title: "Kazumi",
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [
            Locale.fromSubtags(
              languageCode: 'zh',
              scriptCode: 'Hans',
              countryCode: "CN",
            ),
          ],
          locale: const Locale.fromSubtags(
            languageCode: 'zh',
            scriptCode: 'Hans',
            countryCode: "CN",
          ),
          theme: themeProvider.light,
          darkTheme: themeProvider.dark,
          themeMode: themeProvider.themeMode,
          routerConfig: Modular.routerConfig,
          builder: (context, child) {
            return LiquidGlassBackground(
              child: child ?? const SizedBox.shrink(),
            );
          },
        );
      },
    );
    // 强制设置高帧率
    if (Platform.isAndroid) {
      try {
        late List modes;
        FlutterDisplayMode.supported.then((value) {
          modes = value;
          var storageDisplay = setting.get(SettingBoxKey.displayMode);
          DisplayMode f = DisplayMode.auto;
          if (storageDisplay != null) {
            f = modes.firstWhere((e) => e.toString() == storageDisplay);
          }
          DisplayMode preferred = modes.toList().firstWhere((el) => el == f);
          FlutterDisplayMode.setPreferredMode(preferred);
        });
      } catch (e) {
        KazumiLogger().e('DisPlay: set preferred mode failed', error: e);
      }
    }

    return app;
  }
}
