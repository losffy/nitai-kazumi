import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:kazumi/bean/widget/embedded_native_control_area.dart';
import 'package:kazumi/pages/router.dart';
import 'package:kazumi/utils/liquid_glass_theme.dart';
import 'package:kazumi/utils/storage.dart';
import 'package:kazumi/utils/utils.dart';
import 'package:provider/provider.dart';
import 'package:window_manager/window_manager.dart';

typedef RailContextItemBuilder = String Function(String item);
typedef RailContextSelectHandler = Future<void> Function(String item);

class ScaffoldMenu extends StatefulWidget {
  const ScaffoldMenu({super.key});

  @override
  State<ScaffoldMenu> createState() => _ScaffoldMenu();
}

class NavigationBarState extends ChangeNotifier {
  late int _selectedIndex = getDefaultSelectedIndex();
  bool _isHide = false;
  bool _isBottom = false;
  String? _contextActionLabel;
  IconData? _contextActionIcon;
  List<String> _contextItems = const [];
  RailContextItemBuilder? _contextItemBuilder;
  RailContextSelectHandler? _contextItemSelected;
  bool _contextExpanded = false;

  int get selectedIndex => _selectedIndex;

  bool get isHide => _isHide;

  bool get isBottom => _isBottom;

  String? get contextActionLabel => _contextActionLabel;

  IconData? get contextActionIcon => _contextActionIcon;

  List<String> get contextItems => _contextItems;

  RailContextItemBuilder? get contextItemBuilder => _contextItemBuilder;

  RailContextSelectHandler? get contextItemSelected => _contextItemSelected;

  bool get contextExpanded => _contextExpanded;

  int getDefaultSelectedIndex() {
    final defaultPage = GStorage.setting.get(
      SettingBoxKey.defaultStartupPage,
      defaultValue: "/tab/popular/",
    );

    switch (defaultPage) {
      case "/tab/popular/":
        return 0;
      case "/tab/timeline/":
        return 1;
      case "/tab/history/":
        return 2;
      case "/tab/collect/":
        return 3;
      case "/tab/my/":
        return 4;
      default:
        return 0;
    }
  }

  void updateSelectedIndex(int pageIndex) {
    _selectedIndex = pageIndex;
    notifyListeners();
  }

  void hideNavigate() {
    _isHide = true;
    notifyListeners();
  }

  void showNavigate() {
    _isHide = false;
    notifyListeners();
  }

  void setContextAction({
    required String label,
    required IconData icon,
    required List<String> items,
    required RailContextItemBuilder itemBuilder,
    required RailContextSelectHandler onItemSelected,
  }) {
    if (_contextActionLabel == label &&
        _contextActionIcon == icon &&
        _contextItemBuilder == itemBuilder &&
        _contextItemSelected == onItemSelected &&
        _listEquals(_contextItems, items)) {
      return;
    }
    _contextActionLabel = label;
    _contextActionIcon = icon;
    _contextItems = List<String>.from(items);
    _contextItemBuilder = itemBuilder;
    _contextItemSelected = onItemSelected;
    notifyListeners();
  }

  Future<void> toggleContextExpanded() async {
    _contextExpanded = !_contextExpanded;
    notifyListeners();
  }

  Future<void> selectContextItem(String item) async {
    final handler = _contextItemSelected;
    if (handler == null) return;
    await handler(item);
    _contextExpanded = false;
    notifyListeners();
  }

  void clearContextAction() {
    if (_contextActionLabel == null &&
        _contextActionIcon == null &&
        _contextItems.isEmpty &&
        _contextItemBuilder == null &&
        _contextItemSelected == null &&
        !_contextExpanded) {
      return;
    }
    _contextActionLabel = null;
    _contextActionIcon = null;
    _contextItems = const [];
    _contextItemBuilder = null;
    _contextItemSelected = null;
    _contextExpanded = false;
    notifyListeners();
  }

  bool _listEquals(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

class _ScaffoldMenu extends State<ScaffoldMenu> {
  static const double _desktopRailHeight = 556;

  bool showWindowButton() {
    return GStorage.setting.get(
      SettingBoxKey.showWindowButton,
      defaultValue: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => NavigationBarState(),
      child: Consumer<NavigationBarState>(
        builder: (context, state, _) {
          return OrientationBuilder(
            builder: (context, orientation) {
              state._isBottom = orientation == Orientation.portrait;
              return orientation != Orientation.portrait
                  ? sideMenuWidget(context, state)
                  : bottomMenuWidget(context, state);
            },
          );
        },
      ),
    );
  }

  Widget bottomMenuWidget(BuildContext context, NavigationBarState state) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBody: true,
      body: Stack(
        children: [
          const RouterOutlet(),
          if (Utils.isDesktop() && !showWindowButton())
            const Positioned(
              top: 6,
              right: 8,
              child: _FloatingWindowControls(),
            ),
        ],
      ),
      bottomNavigationBar: state.isHide
          ? const SizedBox(height: 0)
          : Padding(
              padding: const EdgeInsets.fromLTRB(
                LiquidGlassTokens.shellPadding,
                0,
                LiquidGlassTokens.shellPadding,
                LiquidGlassTokens.shellPadding,
              ),
              child: LiquidGlassPanel(
                depth: LiquidGlassDepth.overlay,
                borderRadius: LiquidGlassTokens.radius(
                  LiquidGlassTokens.shellRadius,
                ),
                tintColor: Theme.of(
                  context,
                ).colorScheme.surfaceContainerHigh.withValues(alpha: 0.76),
                child: NavigationBar(
                  destinations: const <Widget>[
                    NavigationDestination(
                      selectedIcon: Icon(Icons.home),
                      icon: Icon(Icons.home_outlined),
                      label: '推荐',
                    ),
                    NavigationDestination(
                      selectedIcon: Icon(Icons.timeline),
                      icon: Icon(Icons.timeline_outlined),
                      label: '时间表',
                    ),
                    NavigationDestination(
                      selectedIcon: Icon(Icons.history),
                      icon: Icon(Icons.history_outlined),
                      label: '历史记录',
                    ),
                    NavigationDestination(
                      selectedIcon: Icon(Icons.favorite),
                      icon: Icon(Icons.favorite_outlined),
                      label: '收藏',
                    ),
                    NavigationDestination(
                      selectedIcon: Icon(Icons.settings),
                      icon: Icon(Icons.settings),
                      label: '我的',
                    ),
                  ],
                  selectedIndex: state.selectedIndex,
                  onDestinationSelected: (int index) {
                    state.updateSelectedIndex(index);
                    Modular.to.navigate("/tab${menu.getPath(index)}/");
                  },
                ),
              ),
            ),
    );
  }

  Widget sideMenuWidget(BuildContext context, NavigationBarState state) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Row(
        children: [
          EmbeddedNativeControlArea(
            child: Visibility(
              visible: !state.isHide,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  LiquidGlassTokens.shellPadding,
                  LiquidGlassTokens.shellPadding,
                  0,
                  LiquidGlassTokens.shellPadding,
                ),
                child: Align(
                  alignment: Alignment.topLeft,
                  child: SizedBox(
                    height: _desktopRailHeight,
                    child: LiquidGlassPanel(
                      depth: LiquidGlassDepth.shell,
                      borderRadius: LiquidGlassTokens.radius(
                        LiquidGlassTokens.shellRadius,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: NavigationRail(
                        backgroundColor: Colors.transparent,
                        groupAlignment: -0.88,
                        leading: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FloatingActionButton(
                              elevation: 0,
                              heroTag: null,
                              onPressed: () {
                                Modular.to.pushNamed('/search/');
                              },
                              child: const Icon(Icons.search),
                            ),
                            if (state.selectedIndex == 0 &&
                                state.contextActionLabel != null &&
                                state.contextActionIcon != null &&
                                state.contextItemBuilder != null &&
                                state.contextItemSelected != null) ...[
                              const SizedBox(height: 12),
                              _RailContextButton(
                                label: state.contextActionLabel!,
                                icon: state.contextActionIcon!,
                                expanded: state.contextExpanded,
                                items: state.contextItems,
                                itemBuilder: state.contextItemBuilder!,
                                onToggle: state.toggleContextExpanded,
                                onItemSelected: state.selectContextItem,
                              ),
                            ],
                          ],
                        ),
                        trailing: null,
                        labelType: NavigationRailLabelType.selected,
                        destinations: const <NavigationRailDestination>[
                          NavigationRailDestination(
                            selectedIcon: Icon(Icons.home),
                            icon: Icon(Icons.home_outlined),
                            label: Text('推荐'),
                          ),
                          NavigationRailDestination(
                            selectedIcon: Icon(Icons.timeline),
                            icon: Icon(Icons.timeline_outlined),
                            label: Text('时间表'),
                          ),
                          NavigationRailDestination(
                            selectedIcon: Icon(Icons.history),
                            icon: Icon(Icons.history_outlined),
                            label: Text('历史记录'),
                          ),
                          NavigationRailDestination(
                            selectedIcon: Icon(Icons.favorite),
                            icon: Icon(Icons.favorite_border),
                            label: Text('收藏'),
                          ),
                          NavigationRailDestination(
                            selectedIcon: Icon(Icons.settings),
                            icon: Icon(Icons.settings_outlined),
                            label: Text('我的'),
                          ),
                        ],
                        selectedIndex: state.selectedIndex,
                        onDestinationSelected: (int index) {
                          state.updateSelectedIndex(index);
                          Modular.to.navigate("/tab${menu.getPath(index)}/");
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Padding(
                  padding: const EdgeInsets.all(LiquidGlassTokens.shellPadding),
                  child: LiquidGlassPanel(
                    depth: LiquidGlassDepth.panel,
                    borderRadius: LiquidGlassTokens.radius(
                      LiquidGlassTokens.shellRadius,
                    ),
                    tintColor: Theme.of(
                      context,
                    ).colorScheme.surfaceContainerLow.withValues(alpha: 0.6),
                       child: ClipRRect(
                         borderRadius: LiquidGlassTokens.radius(
                           LiquidGlassTokens.shellRadius,
                         ),
                        child: const RouterOutlet(),
                      ),
                    ),
                  ),
                if (!showWindowButton())
                  const Positioned(
                    top: 6,
                    right: 8,
                    child: _FloatingWindowControls(),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FloatingWindowControls extends StatefulWidget {
  const _FloatingWindowControls();

  @override
  State<_FloatingWindowControls> createState() =>
      _FloatingWindowControlsState();
}

class _FloatingWindowControlsState extends State<_FloatingWindowControls>
    with WindowListener {
  bool _isFullScreen = false;
  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
    _syncWindowState();
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    super.dispose();
  }

  Future<void> _syncWindowState() async {
    final fullScreen = await windowManager.isFullScreen();
    if (!mounted) return;
    setState(() {
      _isFullScreen = fullScreen;
    });
  }

  Future<void> _toggleFullScreen() async {
    await windowManager.setFullScreen(!_isFullScreen);
    await _syncWindowState();
  }

  Future<void> _performAction(Future<void> Function() action) async {
    setState(() {
      _expanded = false;
    });
    await action();
  }

  @override
  void onWindowEnterFullScreen() => _syncWindowState();

  @override
  void onWindowLeaveFullScreen() => _syncWindowState();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 64,
      height: 262,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          _BloomPetalButton(
            expanded: _expanded,
            left: 10,
            top: 60,
            tint: const Color(0xFFDCE9FF),
            tooltip: '缩小到任务栏',
            glyph: WindowControlGlyph.taskbar,
            onPressed: () => _performAction(() => windowManager.minimize()),
          ),
          _BloomPetalButton(
            expanded: _expanded,
            left: 10,
            top: 108,
            tint: const Color(0xFFFFE0EB),
            tooltip: '缩小到托盘',
            glyph: WindowControlGlyph.tray,
            onPressed: () => _performAction(() => windowManager.hide()),
          ),
          _BloomPetalButton(
            expanded: _expanded,
            left: 10,
            top: 156,
            tint: const Color(0xFFE7E1FF),
            tooltip: _isFullScreen ? '退出全屏' : '全屏',
            glyph: _isFullScreen
                ? WindowControlGlyph.fullscreenExit
                : WindowControlGlyph.fullscreen,
            onPressed: () => _performAction(_toggleFullScreen),
          ),
          _BloomPetalButton(
            expanded: _expanded,
            left: 10,
            top: 204,
            tint: const Color(0xFFFFE6DE),
            tooltip: '关闭',
            glyph: WindowControlGlyph.close,
            onPressed: () => _performAction(() => windowManager.close()),
          ),
          Positioned(
            left: 6,
            top: 4,
            child: _FlowerBudButton(
              expanded: _expanded,
              onPressed: () {
                setState(() {
                  _expanded = !_expanded;
                });
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _BloomPetalButton extends StatelessWidget {
  final bool expanded;
  final double left;
  final double top;
  final Color tint;
  final String tooltip;
  final WindowControlGlyph glyph;
  final Future<void> Function() onPressed;

  const _BloomPetalButton({
    required this.expanded,
    required this.left,
    required this.top,
    required this.tint,
    required this.tooltip,
    required this.glyph,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedPositioned(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      left: expanded ? left : 10,
      top: expanded ? top : 12,
      child: IgnorePointer(
        ignoring: !expanded,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 180),
          opacity: expanded ? 1 : 0,
          child: AnimatedScale(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutBack,
            scale: expanded ? 1 : 0.4,
            child: Tooltip(
              message: tooltip,
              child: SizedBox(
                width: 44,
                height: 44,
                child: LiquidGlassPanel(
                  depth: LiquidGlassDepth.control,
                  borderRadius: LiquidGlassTokens.radius(22),
                  tintColor: tint.withValues(alpha: 0.5),
                  padding: EdgeInsets.zero,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () {
                        onPressed();
                      },
                      child: Center(
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CustomPaint(
                            painter: _WindowGlyphPainter(
                              glyph: glyph,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FlowerBudButton extends StatelessWidget {
  final bool expanded;
  final VoidCallback onPressed;

  const _FlowerBudButton({
    required this.expanded,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 52,
      height: 52,
      child: LiquidGlassPanel(
        depth: LiquidGlassDepth.overlay,
        borderRadius: LiquidGlassTokens.radius(26),
        padding: EdgeInsets.zero,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: AnimatedRotation(
              duration: const Duration(milliseconds: 300),
              turns: expanded ? 0.125 : 0,
              child: const Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CustomPaint(
                    painter: _FlowerBudPainter(),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum WindowControlGlyph { taskbar, tray, fullscreen, fullscreenExit, close }

class _WindowGlyphPainter extends CustomPainter {
  final WindowControlGlyph glyph;
  final Color color;

  const _WindowGlyphPainter({required this.glyph, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (glyph) {
      case WindowControlGlyph.taskbar:
        final path = Path()
          ..moveTo(size.width * 0.5, size.height * 0.16)
          ..lineTo(size.width * 0.5, size.height * 0.64)
          ..moveTo(size.width * 0.28, size.height * 0.46)
          ..lineTo(size.width * 0.5, size.height * 0.7)
          ..lineTo(size.width * 0.72, size.height * 0.46)
          ..moveTo(size.width * 0.2, size.height * 0.82)
          ..lineTo(size.width * 0.8, size.height * 0.82);
        canvas.drawPath(path, paint);
        break;
      case WindowControlGlyph.tray:
        final tray = Path()
          ..moveTo(size.width * 0.22, size.height * 0.68)
          ..lineTo(size.width * 0.34, size.height * 0.84)
          ..lineTo(size.width * 0.66, size.height * 0.84)
          ..lineTo(size.width * 0.78, size.height * 0.68);
        canvas.drawPath(tray, paint);
        final arrow = Path()
          ..moveTo(size.width * 0.5, size.height * 0.18)
          ..lineTo(size.width * 0.5, size.height * 0.56)
          ..moveTo(size.width * 0.3, size.height * 0.42)
          ..lineTo(size.width * 0.5, size.height * 0.62)
          ..lineTo(size.width * 0.7, size.height * 0.42);
        canvas.drawPath(arrow, paint);
        break;
      case WindowControlGlyph.fullscreen:
        final path = Path()
          ..moveTo(size.width * 0.16, size.height * 0.38)
          ..lineTo(size.width * 0.16, size.height * 0.16)
          ..lineTo(size.width * 0.38, size.height * 0.16)
          ..moveTo(size.width * 0.62, size.height * 0.16)
          ..lineTo(size.width * 0.84, size.height * 0.16)
          ..lineTo(size.width * 0.84, size.height * 0.38)
          ..moveTo(size.width * 0.84, size.height * 0.62)
          ..lineTo(size.width * 0.84, size.height * 0.84)
          ..lineTo(size.width * 0.62, size.height * 0.84)
          ..moveTo(size.width * 0.38, size.height * 0.84)
          ..lineTo(size.width * 0.16, size.height * 0.84)
          ..lineTo(size.width * 0.16, size.height * 0.62);
        canvas.drawPath(path, paint);
        break;
      case WindowControlGlyph.fullscreenExit:
        final path = Path()
          ..moveTo(size.width * 0.38, size.height * 0.26)
          ..lineTo(size.width * 0.16, size.height * 0.26)
          ..lineTo(size.width * 0.16, size.height * 0.48)
          ..moveTo(size.width * 0.62, size.height * 0.26)
          ..lineTo(size.width * 0.84, size.height * 0.26)
          ..lineTo(size.width * 0.84, size.height * 0.48)
          ..moveTo(size.width * 0.84, size.height * 0.52)
          ..lineTo(size.width * 0.84, size.height * 0.74)
          ..lineTo(size.width * 0.62, size.height * 0.74)
          ..moveTo(size.width * 0.38, size.height * 0.74)
          ..lineTo(size.width * 0.16, size.height * 0.74)
          ..lineTo(size.width * 0.16, size.height * 0.52);
        canvas.drawPath(path, paint);
        break;
      case WindowControlGlyph.close:
        canvas.drawLine(
          Offset(size.width * 0.24, size.height * 0.24),
          Offset(size.width * 0.76, size.height * 0.76),
          paint,
        );
        canvas.drawLine(
          Offset(size.width * 0.76, size.height * 0.24),
          Offset(size.width * 0.24, size.height * 0.76),
          paint,
        );
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _WindowGlyphPainter oldDelegate) {
    return oldDelegate.glyph != glyph || oldDelegate.color != color;
  }
}

class _FlowerBudPainter extends CustomPainter {
  const _FlowerBudPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final petalPaint = Paint()..style = PaintingStyle.fill;
    final petals = [
      (const Color(0xFFFFD5E5), const Offset(0, -5)),
      (const Color(0xFFDDE8FF), const Offset(5, 0)),
      (const Color(0xFFE8E0FF), const Offset(0, 5)),
      (const Color(0xFFE6FFF4), const Offset(-5, 0)),
    ];

    for (final (color, offset) in petals) {
      petalPaint.color = color;
      canvas.drawCircle(center + offset, 5.5, petalPaint);
    }

    canvas.drawCircle(
      center,
      3.8,
      Paint()..color = const Color(0xFFFFF7D6),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RailContextButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool expanded;
  final List<String> items;
  final RailContextItemBuilder itemBuilder;
  final Future<void> Function() onToggle;
  final RailContextSelectHandler onItemSelected;

  const _RailContextButton({
    required this.label,
    required this.icon,
    required this.expanded,
    required this.items,
    required this.itemBuilder,
    required this.onToggle,
    required this.onItemSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 86,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LiquidGlassPanel(
            depth: LiquidGlassDepth.control,
            borderRadius: LiquidGlassTokens.radius(
              LiquidGlassTokens.controlRadius + 4,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: InkWell(
              borderRadius: LiquidGlassTokens.radius(
                LiquidGlassTokens.controlRadius + 4,
              ),
              onTap: onToggle,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 18),
                  const SizedBox(height: 8),
                  Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Icon(
                    expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 16,
                  ),
                ],
              ),
            ),
          ),
          if (expanded) ...[
            const SizedBox(height: 6),
            LiquidGlassPanel(
              depth: LiquidGlassDepth.overlay,
              borderRadius: LiquidGlassTokens.radius(
                LiquidGlassTokens.controlRadius + 4,
              ),
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 260),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: items.map((item) {
                      final displayText = itemBuilder(item);
                      return InkWell(
                        onTap: () => onItemSelected(item),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 10,
                          ),
                          child: Text(
                            displayText,
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
