import 'package:flutter/material.dart';
import 'package:kazumi/modules/bangumi/bangumi_item.dart';
import 'package:kazumi/pages/collect/collect_controller.dart';
import 'package:flutter_modular/flutter_modular.dart';

class CollectButton extends StatefulWidget {
  CollectButton({
    super.key,
    required this.bangumiItem,
    this.color = Colors.white,
    this.onOpen,
    this.onClose,
  }) {
    isExtended = false;
  }

  CollectButton.extend({
    super.key,
    required this.bangumiItem,
    this.color = Colors.white,
    this.onOpen,
    this.onClose,
  }) {
    isExtended = true;
  }

  final BangumiItem bangumiItem;
  final Color color;
  late final bool isExtended;
  final void Function()? onOpen;
  final void Function()? onClose;

  @override
  State<CollectButton> createState() => _CollectButtonState();
}

class _CollectButtonState extends State<CollectButton> {
  late int collectType;
  final CollectController collectController = Modular.get<CollectController>();

  @override
  void initState() {
    super.initState();
  }

  bool get isCollected => collectType != 0;

  Future<void> toggleCollect() async {
    widget.onOpen?.call();
    if (isCollected) {
      await collectController.deleteCollect(widget.bangumiItem);
    } else {
      await collectController.addCollect(widget.bangumiItem, type: 1);
    }
    if (!mounted) {
      return;
    }
    setState(() {});
    widget.onClose?.call();
  }

  String get buttonText => isCollected ? '已收藏' : '收藏';

  IconData get buttonIcon =>
      isCollected ? Icons.favorite : Icons.favorite_border;

  Color get iconColor => isCollected ? Colors.redAccent : widget.color;

  @override
  void didUpdateWidget(covariant CollectButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bangumiItem.id != widget.bangumiItem.id) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    collectType = collectController.getCollectType(widget.bangumiItem);
    if (widget.isExtended) {
      return FilledButton.icon(
        onPressed: toggleCollect,
        icon: Icon(buttonIcon),
        label: Text(buttonText),
      );
    }
    return IconButton(
      onPressed: toggleCollect,
      tooltip: buttonText,
      icon: Icon(
        buttonIcon,
        color: iconColor,
      ),
    );
  }
}
