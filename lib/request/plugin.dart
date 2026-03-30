import 'dart:convert';
import 'package:kazumi/utils/logger.dart';
import 'package:kazumi/request/api.dart';
import 'package:kazumi/request/request.dart';
import 'package:kazumi/plugins/plugins.dart';
import 'package:kazumi/modules/plugin/plugin_http_module.dart';

class PluginHTTP {
  static Future<List<PluginHTTPItem>> getPluginList() async {
    final List<PluginHTTPItem> pluginHTTPItemList = [];
    try {
      final res = await Request().get(
        '${Api.pluginShop}index.json',
        shouldRethrow: true,
      );
      final dynamic rawData = res.data;
      final dynamic jsonData;
      if (rawData is String) {
        jsonData = json.decode(rawData);
      } else {
        jsonData = rawData;
      }
      if (jsonData is! List) {
        throw const FormatException('Plugin index is not a JSON list');
      }
      for (dynamic pluginJsonItem in jsonData) {
        try {
          final PluginHTTPItem pluginHTTPItem =
              PluginHTTPItem.fromJson(pluginJsonItem);
          pluginHTTPItemList.add(pluginHTTPItem);
        } catch (_) {}
      }
    } catch (e) {
      KazumiLogger().e('Plugin: getPluginList error: ${e.toString()}');
    }
    return pluginHTTPItemList;
  }

  static Future<Plugin?> getPlugin(String name) async {
    Plugin? plugin;
    try {
      final res = await Request().get(
        '${Api.pluginShop}$name.json',
        shouldRethrow: true,
      );
      final dynamic rawData = res.data;
      final dynamic jsonData;
      if (rawData is String) {
        jsonData = json.decode(rawData);
      } else {
        jsonData = rawData;
      }
      plugin = Plugin.fromJson(jsonData);
    } catch (e) {
      KazumiLogger().e('Plugin: getPlugin error: ${e.toString()}');
    }
    return plugin;
  }
}
