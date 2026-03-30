import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:kazumi/bean/dialog/dialog_helper.dart';
import 'package:kazumi/modules/collect/collect_module.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:kazumi/utils/constants.dart';
import 'package:kazumi/pages/menu/menu.dart';
import 'package:kazumi/bean/card/bangumi_card.dart';
import 'package:kazumi/pages/collect/collect_controller.dart';
import 'package:kazumi/bean/appbar/sys_app_bar.dart';
import 'package:kazumi/pages/history/history_controller.dart';
import 'package:kazumi/pages/video/video_controller.dart';
import 'package:kazumi/plugins/plugins.dart';
import 'package:kazumi/plugins/plugins_controller.dart';
import 'package:provider/provider.dart';
import 'package:kazumi/bean/widget/collect_button.dart';
import 'package:hive_ce/hive.dart';
import 'package:kazumi/utils/logger.dart';
import 'package:kazumi/utils/storage.dart';

class CollectPage extends StatefulWidget {
  const CollectPage({super.key});

  @override
  State<CollectPage> createState() => _CollectPageState();
}

class _CollectPageState extends State<CollectPage> {
  final CollectController collectController = Modular.get<CollectController>();
  final HistoryController historyController = Modular.get<HistoryController>();
  final VideoPageController videoPageController =
      Modular.get<VideoPageController>();
  final PluginsController pluginsController = Modular.get<PluginsController>();
  late NavigationBarState navigationBarState;
  bool showDelete = false;
  bool syncCollectiblesing = false;
  Box setting = GStorage.setting;

  void onBackPressed(BuildContext context) {
    if (KazumiDialog.observer.hasKazumiDialog) {
      KazumiDialog.dismiss();
      return;
    }
    navigationBarState.updateSelectedIndex(0);
    Modular.to.navigate('/tab/popular/');
  }

  @override
  void initState() {
    super.initState();
    collectController.loadCollectibles();
    historyController.init();
    navigationBarState =
        Provider.of<NavigationBarState>(context, listen: false);
  }

  Future<void> openCollectedBangumi(CollectedBangumi collectedBangumi) async {
    if (showDelete) {
      KazumiDialog.showToast(message: '编辑模式');
      return;
    }

    final bangumiItem = collectedBangumi.bangumiItem;
    final history = historyController.getLatestHistoryForBangumi(bangumiItem);
    if (history == null) {
      Modular.to.pushNamed('/info/', arguments: bangumiItem);
      return;
    }

    Plugin? targetPlugin;
    for (final plugin in pluginsController.pluginList) {
      if (plugin.name == history.adapterName) {
        targetPlugin = plugin;
        break;
      }
    }

    if (targetPlugin == null || history.lastSrc.isEmpty) {
      Modular.to.pushNamed('/info/', arguments: bangumiItem);
      return;
    }

    KazumiDialog.showLoading(
      msg: '获取中',
      barrierDismissible: true,
      onDismiss: () {
        videoPageController.cancelQueryRoads();
      },
    );

    videoPageController.bangumiItem = bangumiItem;
    videoPageController.currentPlugin = targetPlugin;
    videoPageController.title =
        bangumiItem.nameCn.isEmpty ? bangumiItem.name : bangumiItem.nameCn;
    videoPageController.src = history.lastSrc;

    try {
      await videoPageController.queryRoads(history.lastSrc, targetPlugin.name);
      KazumiDialog.dismiss();
      await Modular.to.pushNamed('/video/');
    } catch (e) {
      KazumiLogger().w(
        'CollectPage: failed to open last watched source, fallback to info page',
        error: e,
      );
      KazumiDialog.dismiss();
      Modular.to.pushNamed('/info/', arguments: bangumiItem);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (didPop) {
          return;
        }
        onBackPressed(context);
      },
      child: Scaffold(
        appBar: SysAppBar(
          needTopOffset: false,
          title: const Text('收藏'),
          actions: [
            IconButton(
              onPressed: () {
                Modular.to.pushNamed('/search/');
              },
              tooltip: '搜索',
              icon: const Icon(Icons.search),
            ),
            IconButton(
              onPressed: () {
                setState(() {
                  showDelete = !showDelete;
                });
              },
              tooltip: showDelete ? '退出编辑' : '编辑收藏',
              icon: showDelete
                  ? const Icon(Icons.edit_outlined)
                  : const Icon(Icons.edit),
            ),
          ],
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
        floatingActionButton: FloatingActionButton(
          heroTag: 'sync_fab',
          onPressed: () async {
            bool webDavenable = await setting.get(
              SettingBoxKey.webDavEnable,
              defaultValue: false,
            );
            if (!webDavenable) {
              KazumiDialog.showToast(message: 'webDav未启用, 同步功能不可用');
              return;
            }
            if (showDelete) {
              KazumiDialog.showToast(message: '编辑模式无法执行同步');
              return;
            }
            if (syncCollectiblesing) {
              return;
            }
            setState(() {
              syncCollectiblesing = true;
            });
            await collectController.syncCollectibles();
            if (!mounted) {
              return;
            }
            setState(() {
              syncCollectiblesing = false;
            });
          },
          child: syncCollectiblesing
              ? const SizedBox(
                  width: 32,
                  height: 32,
                  child: CircularProgressIndicator(),
                )
              : const Icon(Icons.cloud_sync),
        ),
        body: Observer(builder: (context) {
          return renderBody;
        }),
      ),
    );
  }

  Widget get renderBody {
    final collectedBangumiList = collectController.collectibles
        .where((element) => element.type > 0)
        .toList()
      ..sort(
        (a, b) => b.time.millisecondsSinceEpoch
            .compareTo(a.time.millisecondsSinceEpoch),
      );
    if (collectedBangumiList.isNotEmpty) {
      return contentGrid(collectedBangumiList);
    } else {
      return const Center(
        child: Text('啊嘞, 还没有收藏的说 (´;ω;`)'),
      );
    }
  }

  Widget contentGrid(List<CollectedBangumi> collectedBangumiList) {
    int crossCount = 3;
    if (MediaQuery.sizeOf(context).width > LayoutBreakpoint.compact['width']!) {
      crossCount = 5;
    }
    if (MediaQuery.sizeOf(context).width > LayoutBreakpoint.medium['width']!) {
      crossCount = 6;
    }
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(StyleString.cardSpace,
              StyleString.cardSpace, StyleString.cardSpace, 88),
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              mainAxisSpacing: StyleString.cardSpace - 2,
              crossAxisSpacing: StyleString.cardSpace,
              crossAxisCount: crossCount,
              mainAxisExtent:
                  MediaQuery.of(context).size.width / crossCount / 0.65 +
                      MediaQuery.textScalerOf(context).scale(32.0),
            ),
            delegate: SliverChildBuilderDelegate(
              (BuildContext context, int index) {
                return Stack(
                  children: [
                    BangumiCardV(
                      bangumiItem: collectedBangumiList[index].bangumiItem,
                      canTap: !showDelete,
                      onTap: () => openCollectedBangumi(
                        collectedBangumiList[index],
                      ),
                    ),
                    Positioned(
                      right: 5,
                      bottom: 5,
                      child: showDelete
                          ? Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .secondaryContainer,
                                shape: BoxShape.circle,
                              ),
                              child: CollectButton(
                                bangumiItem:
                                    collectedBangumiList[index].bangumiItem,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSecondaryContainer,
                              ),
                            )
                          : Container(),
                    ),
                  ],
                );
              },
              childCount: collectedBangumiList.length,
            ),
          ),
        ),
      ],
    );
  }
}
