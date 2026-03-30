import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:kazumi/bean/dialog/dialog_helper.dart';
import 'package:kazumi/modules/bangumi/bangumi_item.dart';
import 'package:kazumi/modules/collect/collect_module.dart';
import 'package:kazumi/modules/collect/collect_type.dart';
import 'package:kazumi/modules/history/history_module.dart';
import 'package:kazumi/repositories/collect_crud_repository.dart';
import 'package:kazumi/repositories/history_repository.dart';
import 'package:kazumi/utils/logger.dart';
import 'package:kazumi/utils/storage.dart';
import 'package:local_notifier/local_notifier.dart';

enum SubscriptionReminderStatus {
  upcoming,
  premiere,
  newEpisode,
  upToDate,
  paused,
}

class SubscriptionReminderItem {
  final CollectedBangumi collectedBangumi;
  final BangumiItem bangumiItem;
  final CollectType collectType;
  final History? latestHistory;
  final DateTime? airDate;
  final int watchedEpisode;
  final int releasedEpisodeEstimate;
  final int unwatchedEpisodeCount;
  final SubscriptionReminderStatus status;
  final int? daysUntilAir;

  const SubscriptionReminderItem({
    required this.collectedBangumi,
    required this.bangumiItem,
    required this.collectType,
    required this.latestHistory,
    required this.airDate,
    required this.watchedEpisode,
    required this.releasedEpisodeEstimate,
    required this.unwatchedEpisodeCount,
    required this.status,
    required this.daysUntilAir,
  });

  bool get hasNewContent =>
      status == SubscriptionReminderStatus.premiere ||
      status == SubscriptionReminderStatus.newEpisode;
}

class SubscriptionReminderCheckResult {
  final List<SubscriptionReminderItem> allItems;
  final List<SubscriptionReminderItem> notifiedItems;

  const SubscriptionReminderCheckResult({
    required this.allItems,
    required this.notifiedItems,
  });
}

class SubscriptionReminderService {
  final ICollectCrudRepository _collectCrudRepository =
      Modular.get<ICollectCrudRepository>();
  final IHistoryRepository _historyRepository =
      Modular.get<IHistoryRepository>();

  static bool _desktopNotifierInitialized = false;

  static Future<void> initializeDesktopNotifications() async {
    if (_desktopNotifierInitialized || !Platform.isWindows) {
      return;
    }
    try {
      await localNotifier.setup(
        appName: 'Kazumi',
        shortcutPolicy: ShortcutPolicy.requireCreate,
      );
      _desktopNotifierInitialized = true;
    } catch (e, stackTrace) {
      KazumiLogger().w(
        'SubscriptionReminder: desktop notifier initialization failed',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  bool get reminderEnabled => GStorage.setting.get(
        SettingBoxKey.subscriptionReminderEnabled,
        defaultValue: true,
      );

  bool get startupCheckEnabled => GStorage.setting.get(
        SettingBoxKey.subscriptionReminderStartupCheck,
        defaultValue: true,
      );

  bool get desktopNotificationEnabled => GStorage.setting.get(
        SettingBoxKey.subscriptionReminderDesktopNotification,
        defaultValue: true,
      );

  Future<void> updateReminderEnabled(bool value) async {
    await GStorage.setting
        .put(SettingBoxKey.subscriptionReminderEnabled, value);
  }

  Future<void> updateStartupCheckEnabled(bool value) async {
    await GStorage.setting
        .put(SettingBoxKey.subscriptionReminderStartupCheck, value);
  }

  Future<void> updateDesktopNotificationEnabled(bool value) async {
    await GStorage.setting
        .put(SettingBoxKey.subscriptionReminderDesktopNotification, value);
  }

  List<CollectedBangumi> getTrackedCollectibles() {
    return _collectCrudRepository
        .getAllCollectibles()
        .where((item) => _trackedTypes.contains(item.type))
        .toList()
      ..sort((a, b) => b.time.compareTo(a.time));
  }

  Future<List<SubscriptionReminderItem>> loadReminderItems() async {
    final histories = _historyRepository.getAllHistories();
    final tracked = getTrackedCollectibles();

    return tracked.map((item) {
      final latestHistory = _findLatestHistory(histories, item.bangumiItem.id);
      return _buildReminderItem(item, latestHistory);
    }).toList();
  }

  Future<SubscriptionReminderCheckResult> checkForUpdates({
    bool showDialog = false,
    bool markAsSeen = true,
  }) async {
    final items = await loadReminderItems();
    final seenEpisodes = _readSeenEpisodes();
    final List<SubscriptionReminderItem> newlyNotified = [];

    for (final item in items) {
      if (!item.hasNewContent) {
        continue;
      }
      final key = item.bangumiItem.id.toString();
      final previousSeen = seenEpisodes[key] ?? 0;
      if (item.status == SubscriptionReminderStatus.premiere &&
          previousSeen > 0) {
        continue;
      }
      if (item.releasedEpisodeEstimate > previousSeen) {
        newlyNotified.add(item);
        if (markAsSeen) {
          seenEpisodes[key] = item.releasedEpisodeEstimate;
        }
      }
    }

    if (markAsSeen) {
      await GStorage.setting.put(
        SettingBoxKey.subscriptionReminderSeenEpisodes,
        seenEpisodes,
      );
    }

    if (showDialog && newlyNotified.isNotEmpty) {
      _showUpdateDialog(newlyNotified);
    } else if (showDialog && newlyNotified.isEmpty) {
      KazumiDialog.showToast(message: '追番列表目前没有新的开播或更新提醒');
    }

    if (newlyNotified.isNotEmpty &&
        Platform.isWindows &&
        desktopNotificationEnabled) {
      await _showDesktopNotifications(newlyNotified);
    }

    return SubscriptionReminderCheckResult(
      allItems: items,
      notifiedItems: newlyNotified,
    );
  }

  Future<void> runStartupCheck() async {
    if (!reminderEnabled || !startupCheckEnabled) {
      return;
    }
    await checkForUpdates(showDialog: true, markAsSeen: true);
  }

  Future<void> markCurrentUpdatesAsSeen() async {
    final items = await loadReminderItems();
    final Map<String, int> seenEpisodes = _readSeenEpisodes();
    for (final item in items) {
      if (item.hasNewContent) {
        seenEpisodes[item.bangumiItem.id.toString()] =
            item.releasedEpisodeEstimate;
      }
    }
    await GStorage.setting.put(
      SettingBoxKey.subscriptionReminderSeenEpisodes,
      seenEpisodes,
    );
  }

  SubscriptionReminderItem _buildReminderItem(
    CollectedBangumi collectedBangumi,
    History? latestHistory,
  ) {
    final BangumiItem bangumiItem = collectedBangumi.bangumiItem;
    final CollectType collectType =
        CollectType.fromValue(collectedBangumi.type);
    final DateTime? airDate = _parseAirDate(bangumiItem.airDate);
    final int watchedEpisode = latestHistory?.lastWatchEpisode ?? 0;
    final int releasedEpisodeEstimate = _estimateReleasedEpisodeCount(airDate);
    final int unwatchedEpisodeCount =
        max(0, releasedEpisodeEstimate - watchedEpisode);
    final int? daysUntilAir = airDate == null
        ? null
        : DateUtils.dateOnly(airDate)
            .difference(DateUtils.dateOnly(DateTime.now()))
            .inDays;

    SubscriptionReminderStatus status = SubscriptionReminderStatus.upcoming;
    if (collectType == CollectType.onHold) {
      status = SubscriptionReminderStatus.paused;
    } else if (airDate == null || releasedEpisodeEstimate <= 0) {
      status = SubscriptionReminderStatus.upcoming;
    } else if (watchedEpisode <= 0) {
      status = SubscriptionReminderStatus.premiere;
    } else if (unwatchedEpisodeCount > 0) {
      status = SubscriptionReminderStatus.newEpisode;
    } else {
      status = SubscriptionReminderStatus.upToDate;
    }

    return SubscriptionReminderItem(
      collectedBangumi: collectedBangumi,
      bangumiItem: bangumiItem,
      collectType: collectType,
      latestHistory: latestHistory,
      airDate: airDate,
      watchedEpisode: watchedEpisode,
      releasedEpisodeEstimate: releasedEpisodeEstimate,
      unwatchedEpisodeCount: unwatchedEpisodeCount,
      status: status,
      daysUntilAir: daysUntilAir,
    );
  }

  History? _findLatestHistory(List<History> histories, int bangumiId) {
    final candidates = histories
        .where((history) => history.bangumiItem.id == bangumiId)
        .toList()
      ..sort((a, b) => b.lastWatchTime.compareTo(a.lastWatchTime));
    if (candidates.isEmpty) {
      return null;
    }
    return candidates.first;
  }

  DateTime? _parseAirDate(String airDate) {
    if (airDate.isEmpty) {
      return null;
    }
    try {
      return DateUtils.dateOnly(DateTime.parse(airDate));
    } catch (_) {
      return null;
    }
  }

  int _estimateReleasedEpisodeCount(DateTime? airDate) {
    if (airDate == null) {
      return 0;
    }
    final DateTime today = DateUtils.dateOnly(DateTime.now());
    if (airDate.isAfter(today)) {
      return 0;
    }
    final int days = today.difference(airDate).inDays;
    return (days ~/ 7) + 1;
  }

  Map<String, int> _readSeenEpisodes() {
    final raw = GStorage.setting.get(
      SettingBoxKey.subscriptionReminderSeenEpisodes,
      defaultValue: <String, dynamic>{},
    );
    if (raw is! Map) {
      return <String, int>{};
    }
    final Map<String, int> result = <String, int>{};
    raw.forEach((key, value) {
      final intValue = value is int ? value : int.tryParse(value.toString());
      if (intValue != null) {
        result[key.toString()] = intValue;
      }
    });
    return result;
  }

  Future<void> _showDesktopNotifications(
      List<SubscriptionReminderItem> items) async {
    await initializeDesktopNotifications();
    if (!_desktopNotifierInitialized) {
      return;
    }

    final int cappedLength = min(items.length, 3);
    for (int i = 0; i < cappedLength; i++) {
      final item = items[i];
      final notification = LocalNotification(
        title: _notificationTitle(item),
        body: _notificationBody(item),
      );
      unawaited(notification.show());
    }

    if (items.length > cappedLength) {
      final notification = LocalNotification(
        title: 'Kazumi 追番提醒',
        body: '还有 ${items.length - cappedLength} 部番剧出现新的开播或更新提醒',
      );
      await notification.show();
    }
  }

  void _showUpdateDialog(List<SubscriptionReminderItem> items) {
    KazumiDialog.show(
      builder: (context) {
        return AlertDialog(
          title: const Text('追番更新提醒'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: items
                    .map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text('• ${_notificationBody(item)}'),
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => KazumiDialog.dismiss(),
              child: Text(
                '知道了',
                style: TextStyle(color: Theme.of(context).colorScheme.outline),
              ),
            ),
            TextButton(
              onPressed: () {
                KazumiDialog.dismiss();
                Modular.to.pushNamed('/settings/subscription');
              },
              child: const Text('查看详情'),
            ),
          ],
        );
      },
    );
  }

  String _notificationTitle(SubscriptionReminderItem item) {
    switch (item.status) {
      case SubscriptionReminderStatus.premiere:
        return 'Kazumi 开播提醒';
      case SubscriptionReminderStatus.newEpisode:
        return 'Kazumi 新集数提醒';
      case SubscriptionReminderStatus.upcoming:
      case SubscriptionReminderStatus.upToDate:
      case SubscriptionReminderStatus.paused:
        return 'Kazumi 追番提醒';
    }
  }

  String _notificationBody(SubscriptionReminderItem item) {
    final name = item.bangumiItem.nameCn.isNotEmpty
        ? item.bangumiItem.nameCn
        : item.bangumiItem.name;
    switch (item.status) {
      case SubscriptionReminderStatus.premiere:
        return '$name 已开播，可以开始追了';
      case SubscriptionReminderStatus.newEpisode:
        return '$name 已更新，当前约有 ${item.unwatchedEpisodeCount} 集未看';
      case SubscriptionReminderStatus.upcoming:
        return '$name 即将开播';
      case SubscriptionReminderStatus.upToDate:
        return '$name 已追平';
      case SubscriptionReminderStatus.paused:
        return '$name 当前处于搁置状态';
    }
  }

  static const Set<int> _trackedTypes = <int>{
    1,
    2,
    3,
  };
}
