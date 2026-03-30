import 'package:card_settings_ui/card_settings_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:kazumi/bean/appbar/sys_app_bar.dart';
import 'package:kazumi/bean/card/network_img_layer.dart';
import 'package:kazumi/bean/dialog/dialog_helper.dart';
import 'package:kazumi/pages/history/history_controller.dart';
import 'package:kazumi/pages/video/video_controller.dart';
import 'package:kazumi/plugins/plugins.dart';
import 'package:kazumi/plugins/plugins_controller.dart';
import 'package:kazumi/utils/constants.dart';
import 'package:kazumi/utils/logger.dart';
import 'package:kazumi/utils/subscription_reminder_service.dart';

class SubscriptionReminderPage extends StatefulWidget {
  const SubscriptionReminderPage({super.key});

  @override
  State<SubscriptionReminderPage> createState() =>
      _SubscriptionReminderPageState();
}

class _SubscriptionReminderPageState extends State<SubscriptionReminderPage> {
  final SubscriptionReminderService reminderService =
      Modular.get<SubscriptionReminderService>();
  final HistoryController historyController = Modular.get<HistoryController>();
  final VideoPageController videoPageController =
      Modular.get<VideoPageController>();
  final PluginsController pluginsController = Modular.get<PluginsController>();

  bool reminderEnabled = true;
  bool startupCheckEnabled = true;
  bool desktopNotificationEnabled = true;
  bool loading = true;
  List<SubscriptionReminderItem> items = const [];

  @override
  void initState() {
    super.initState();
    _reloadSettings();
    _loadItems();
  }

  void _reloadSettings() {
    reminderEnabled = reminderService.reminderEnabled;
    startupCheckEnabled = reminderService.startupCheckEnabled;
    desktopNotificationEnabled = reminderService.desktopNotificationEnabled;
  }

  Future<void> _loadItems() async {
    setState(() {
      loading = true;
    });
    historyController.init();
    final result = await reminderService.loadReminderItems();
    if (!mounted) {
      return;
    }
    setState(() {
      items = result;
      loading = false;
    });
  }

  Future<void> _runManualCheck() async {
    final result = await reminderService.checkForUpdates(showDialog: true);
    if (!mounted) {
      return;
    }
    setState(() {
      items = result.allItems;
    });
  }

  Future<void> _openReminderItem(SubscriptionReminderItem item) async {
    final history = item.latestHistory;
    if (history == null || history.lastSrc.isEmpty) {
      Modular.to.pushNamed('/info/', arguments: item.bangumiItem);
      return;
    }

    Plugin? targetPlugin;
    for (final plugin in pluginsController.pluginList) {
      if (plugin.name == history.adapterName) {
        targetPlugin = plugin;
        break;
      }
    }

    if (targetPlugin == null) {
      Modular.to.pushNamed('/info/', arguments: item.bangumiItem);
      return;
    }

    KazumiDialog.showLoading(
      msg: '获取中',
      barrierDismissible: true,
      onDismiss: () {
        videoPageController.cancelQueryRoads();
      },
    );

    videoPageController.bangumiItem = item.bangumiItem;
    videoPageController.currentPlugin = targetPlugin;
    videoPageController.title = item.bangumiItem.nameCn.isEmpty
        ? item.bangumiItem.name
        : item.bangumiItem.nameCn;
    videoPageController.src = history.lastSrc;

    try {
      await videoPageController.queryRoads(history.lastSrc, targetPlugin.name);
      KazumiDialog.dismiss();
      await Modular.to.pushNamed('/video/');
    } catch (e) {
      KazumiLogger().w(
        'SubscriptionReminderPage: failed to open last watched source',
        error: e,
      );
      KazumiDialog.dismiss();
      Modular.to.pushNamed('/info/', arguments: item.bangumiItem);
    }
  }

  String _statusLabel(SubscriptionReminderItem item) {
    switch (item.status) {
      case SubscriptionReminderStatus.upcoming:
        if (item.daysUntilAir == null) {
          return '待开播';
        }
        if (item.daysUntilAir! <= 0) {
          return '待更新';
        }
        return '${item.daysUntilAir} 天后开播';
      case SubscriptionReminderStatus.premiere:
        return '已开播';
      case SubscriptionReminderStatus.newEpisode:
        return '更新 ${item.unwatchedEpisodeCount} 集';
      case SubscriptionReminderStatus.upToDate:
        return '已追平';
      case SubscriptionReminderStatus.paused:
        return '搁置中';
    }
  }

  String _progressLabel(SubscriptionReminderItem item) {
    final watched = item.watchedEpisode;
    final released = item.releasedEpisodeEstimate;
    if (released <= 0) {
      return watched > 0 ? '已看到第 $watched 集' : '还没有观看记录';
    }
    return '已看 $watched 集 / 预计已播 $released 集';
  }

  String _formatAirDate(DateTime? airDate) {
    if (airDate == null) {
      return '首播日期未提供';
    }
    return '首播日期 ${airDate.year}-${airDate.month.toString().padLeft(2, '0')}-${airDate.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final fontFamily = Theme.of(context).textTheme.bodyMedium?.fontFamily;
    final int premiereCount = items
        .where((item) => item.status == SubscriptionReminderStatus.premiere)
        .length;
    final int updateCount = items
        .where((item) => item.status == SubscriptionReminderStatus.newEpisode)
        .length;
    final int caughtUpCount = items
        .where((item) => item.status == SubscriptionReminderStatus.upToDate)
        .length;

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (_, __) {},
      child: Scaffold(
        appBar: const SysAppBar(title: Text('订阅提醒')),
        body: RefreshIndicator(
          onRefresh: _loadItems,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1080),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SettingsList(
                        maxWidth: 1080,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        sections: [
                          SettingsSection(
                            title: Text(
                              '提醒设置',
                              style: TextStyle(fontFamily: fontFamily),
                            ),
                            tiles: [
                              SettingsTile.switchTile(
                                title: Text('启用订阅提醒',
                                    style: TextStyle(fontFamily: fontFamily)),
                                description: Text('跟踪收藏中的开播、新集数和未看状态',
                                    style: TextStyle(fontFamily: fontFamily)),
                                initialValue: reminderEnabled,
                                onToggle: (value) async {
                                  final nextValue = value ?? !reminderEnabled;
                                  await reminderService
                                      .updateReminderEnabled(nextValue);
                                  setState(() {
                                    reminderEnabled = nextValue;
                                  });
                                },
                              ),
                              SettingsTile.switchTile(
                                title: Text('启动时自动检查',
                                    style: TextStyle(fontFamily: fontFamily)),
                                description: Text('应用启动后自动检查开播和新集数',
                                    style: TextStyle(fontFamily: fontFamily)),
                                initialValue: startupCheckEnabled,
                                onToggle: (value) async {
                                  final nextValue =
                                      value ?? !startupCheckEnabled;
                                  await reminderService
                                      .updateStartupCheckEnabled(nextValue);
                                  setState(() {
                                    startupCheckEnabled = nextValue;
                                  });
                                },
                              ),
                              SettingsTile.switchTile(
                                title: Text('Windows 桌面通知',
                                    style: TextStyle(fontFamily: fontFamily)),
                                description: Text('检测到开播或新集数时发送系统通知',
                                    style: TextStyle(fontFamily: fontFamily)),
                                initialValue: desktopNotificationEnabled,
                                onToggle: (value) async {
                                  final nextValue =
                                      value ?? !desktopNotificationEnabled;
                                  await reminderService
                                      .updateDesktopNotificationEnabled(
                                    nextValue,
                                  );
                                  setState(() {
                                    desktopNotificationEnabled = nextValue;
                                  });
                                },
                              ),
                              SettingsTile.navigation(
                                title: Text('立即检查更新',
                                    style: TextStyle(fontFamily: fontFamily)),
                                description: Text('手动触发一次订阅提醒检查',
                                    style: TextStyle(fontFamily: fontFamily)),
                                onPressed: (_) => _runManualCheck(),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '本次概览',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 12),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final double width = constraints.maxWidth;
                          final bool isWide =
                              width > LayoutBreakpoint.compact['width']!;
                          final double cardWidth =
                              isWide ? (width - 24) / 3 : width;
                          return Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              _SummaryCard(
                                label: '开播提醒',
                                value: premiereCount,
                                icon: Icons.celebration_rounded,
                                width: cardWidth,
                              ),
                              _SummaryCard(
                                label: '新集数',
                                value: updateCount,
                                icon: Icons.new_releases_rounded,
                                width: cardWidth,
                              ),
                              _SummaryCard(
                                label: '已追平',
                                value: caughtUpCount,
                                icon: Icons.done_all_rounded,
                                width: cardWidth,
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 20),
                      Text(
                        '追番动态',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 12),
                      if (loading)
                        const Padding(
                          padding: EdgeInsets.only(top: 48),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (items.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(top: 48),
                          child: Center(child: Text('还没有可跟踪的追番条目')),
                        )
                      else
                        Column(
                          children: items
                              .map(
                                (item) => Padding(
                                  padding: const EdgeInsets.only(bottom: 14),
                                  child: _ReminderItemCard(
                                    item: item,
                                    statusLabel: _statusLabel(item),
                                    progressLabel: _progressLabel(item),
                                    airDateLabel: _formatAirDate(item.airDate),
                                    onTap: () => _openReminderItem(item),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;
  final double width;

  const _SummaryCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.width,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      constraints: const BoxConstraints(minHeight: 128),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Theme.of(context).colorScheme.outlineVariant,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  icon,
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            '$value',
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
        ],
      ),
    );
  }
}

class _ReminderItemCard extends StatelessWidget {
  final SubscriptionReminderItem item;
  final String statusLabel;
  final String progressLabel;
  final String airDateLabel;
  final VoidCallback onTap;

  const _ReminderItemCard({
    required this.item,
    required this.statusLabel,
    required this.progressLabel,
    required this.airDateLabel,
    required this.onTap,
  });

  Color _statusColor(BuildContext context) {
    switch (item.status) {
      case SubscriptionReminderStatus.premiere:
        return Colors.orange;
      case SubscriptionReminderStatus.newEpisode:
        return Colors.redAccent;
      case SubscriptionReminderStatus.upToDate:
        return Colors.green;
      case SubscriptionReminderStatus.paused:
        return Theme.of(context).colorScheme.outline;
      case SubscriptionReminderStatus.upcoming:
        return Theme.of(context).colorScheme.primary;
    }
  }

  String _latestWatchText() {
    if (item.latestHistory?.lastWatchEpisodeName.isNotEmpty == true) {
      return '上次看到 ${item.latestHistory!.lastWatchEpisodeName}';
    }
    if (item.watchedEpisode > 0) {
      return '上次看到第 ${item.watchedEpisode} 集';
    }
    return '还没有观看记录';
  }

  @override
  Widget build(BuildContext context) {
    final Color statusColor = _statusColor(context);
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: NetworkImgLayer(
                  src: item.bangumiItem.images['large'] ?? '',
                  width: 92,
                  height: 128,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.bangumiItem.nameCn.isNotEmpty
                          ? item.bangumiItem.nameCn
                          : item.bangumiItem.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _ReminderTag(
                          label: statusLabel,
                          color: statusColor,
                          foregroundColor: Colors.white,
                        ),
                        _ReminderTag(
                          label: item.collectType.label,
                          color: Theme.of(context).colorScheme.primaryContainer,
                          foregroundColor:
                              Theme.of(context).colorScheme.onPrimaryContainer,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      progressLabel,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      airDateLabel,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _latestWatchText(),
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Center(
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(
                    Icons.play_arrow_rounded,
                    color: Theme.of(context).colorScheme.onPrimaryContainer,
                    size: 28,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReminderTag extends StatelessWidget {
  final String label;
  final Color color;
  final Color foregroundColor;

  const _ReminderTag({
    required this.label,
    required this.color,
    required this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: foregroundColor,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
