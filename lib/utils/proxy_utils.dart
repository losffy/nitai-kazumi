import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:hive_ce/hive.dart';
import 'package:kazumi/utils/logger.dart';
import 'package:kazumi/utils/storage.dart';

class ProxyConfig {
  final String host;
  final int port;

  const ProxyConfig({
    required this.host,
    required this.port,
  });

  String get formattedUrl => 'http://$host:$port';
  String get displayLabel => '$host:$port';
}

/// 代理相关的工具函数
class ProxyUtils {
  ProxyUtils._();

  static ProxyConfig? parseProxyConfig(String url) {
    final normalizedUrl = _normalizeProxyUrl(url);
    if (normalizedUrl == null) return null;

    final uri = Uri.tryParse(normalizedUrl);
    if (uri == null || uri.host.isEmpty || !uri.hasPort) {
      return null;
    }

    return ProxyConfig(host: uri.host, port: uri.port);
  }

  /// 解析代理 URL，返回 (主机, 端口)
  static (String, int)? parseProxyUrl(String url) {
    final config = parseProxyConfig(url);
    if (config == null) return null;
    return (config.host, config.port);
  }

  static ProxyConfig? readProxyConfig(Box setting) {
    final host =
        (setting.get(SettingBoxKey.proxyHost, defaultValue: '') as String)
            .trim();
    final dynamic storedPort = setting.get(SettingBoxKey.proxyPort);
    final port = _parsePort(storedPort);
    if (host.isNotEmpty && port != null) {
      return ProxyConfig(host: host, port: port);
    }

    final proxyUrl =
        (setting.get(SettingBoxKey.proxyUrl, defaultValue: '') as String)
            .trim();
    return parseProxyConfig(proxyUrl);
  }

  static String buildProxyUrl(String host, int port) {
    return ProxyConfig(host: host.trim(), port: port).formattedUrl;
  }

  static String? getFormattedProxyUrl(String url) {
    return parseProxyConfig(url)?.formattedUrl;
  }

  static String? getFormattedProxyUrlFromSettings(Box setting) {
    return readProxyConfig(setting)?.formattedUrl;
  }

  static String? getDisplayProxyLabelFromSettings(Box setting) {
    return readProxyConfig(setting)?.displayLabel;
  }

  static bool isValidProxyUrl(String url) {
    return parseProxyConfig(url) != null;
  }

  static bool applyProxyToDio(Dio dio, Box setting) {
    final proxyConfig = readProxyConfig(setting);
    if (proxyConfig == null) {
      disableProxyForDio(dio);
      KazumiLogger().w('Proxy: 代理地址格式错误或为空');
      return false;
    }

    dio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () {
        final HttpClient client = HttpClient();
        client.findProxy = (Uri uri) => 'PROXY ${proxyConfig.host}:${proxyConfig.port}';
        client.badCertificateCallback =
            (X509Certificate cert, String host, int port) => true;
        return client;
      },
    );
    return true;
  }

  static void disableProxyForDio(Dio dio) {
    dio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () => HttpClient(),
    );
  }

  static String? _normalizeProxyUrl(String url) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.contains('://')) return trimmed;
    return 'http://$trimmed';
  }

  static int? _parsePort(dynamic value) {
    if (value is int) return value > 0 ? value : null;
    if (value is String) {
      final parsed = int.tryParse(value.trim());
      return parsed != null && parsed > 0 ? parsed : null;
    }
    return null;
  }
}
