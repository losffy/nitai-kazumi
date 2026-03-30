import 'dart:io';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:hive_ce/hive.dart';
import 'package:kazumi/request/api.dart';
import 'package:kazumi/utils/app_paths.dart';
import 'package:kazumi/utils/file_system_helper.dart';

class PortableStatusInfo {
  final bool isPortable;
  final String executableDirectory;
  final String portableRootDirectory;
  final String appSupportDirectory;
  final String tempDirectory;
  final String imageCacheDirectory;

  const PortableStatusInfo({
    required this.isPortable,
    required this.executableDirectory,
    required this.portableRootDirectory,
    required this.appSupportDirectory,
    required this.tempDirectory,
    required this.imageCacheDirectory,
  });
}

class PortableConfigService {
  static const String manifestFileName = 'kazumi_config_manifest.json';

  Future<PortableStatusInfo> getStatusInfo() async {
    final isPortable = await AppPaths.isPortableMode();
    final executableDirectory = await AppPaths.getExecutableDirectory();
    final portableRootDirectory = await AppPaths.getPortableDataRoot();
    final appSupportDirectory = await AppPaths.getAppSupportDirectory();
    final tempDirectory = await AppPaths.getTempDirectory();
    final imageCacheDirectory = await AppPaths.getImageCacheDirectory();

    return PortableStatusInfo(
      isPortable: isPortable,
      executableDirectory: executableDirectory.path,
      portableRootDirectory: portableRootDirectory.path,
      appSupportDirectory: appSupportDirectory.path,
      tempDirectory: tempDirectory.path,
      imageCacheDirectory: imageCacheDirectory.path,
    );
  }

  Future<String?> exportSnapshot() async {
    final targetRoot = await FilePicker.platform.getDirectoryPath(
      dialogTitle: '选择配置导出目录',
    );
    if (targetRoot == null || targetRoot.isEmpty) {
      return null;
    }

    final statusInfo = await getStatusInfo();
    final stamp = _timestamp();
    final exportDirectory =
        '$targetRoot${Platform.pathSeparator}Kazumi_Config_$stamp';
    final exportSupportDirectory =
        '$exportDirectory${Platform.pathSeparator}app_support';

    await FileSystemHelper.copyDirectory(
      Directory(statusInfo.appSupportDirectory),
      Directory(exportSupportDirectory),
    );

    final manifestFile = File(
      '$exportDirectory${Platform.pathSeparator}$manifestFileName',
    );
    await manifestFile.parent.create(recursive: true);
    await manifestFile.writeAsString(
      jsonEncode({
        'appVersion': Api.version,
        'exportedAt': DateTime.now().toIso8601String(),
        'portableMode': statusInfo.isPortable,
        'executableDirectory': statusInfo.executableDirectory,
        'appSupportDirectory': statusInfo.appSupportDirectory,
      }),
    );

    return exportDirectory;
  }

  Future<String?> importSnapshot() async {
    final selectedDirectory = await FilePicker.platform.getDirectoryPath(
      dialogTitle: '选择要导入的配置目录',
    );
    if (selectedDirectory == null || selectedDirectory.isEmpty) {
      return null;
    }

    final sourceDirectory = await _resolveImportDirectory(selectedDirectory);
    if (sourceDirectory == null) {
      return '';
    }

    final appSupportDirectory = await AppPaths.getAppSupportDirectory();
    if (_normalizedPath(sourceDirectory.path) ==
        _normalizedPath(appSupportDirectory.path)) {
      return '';
    }

    await Hive.close();
    await FileSystemHelper.replaceDirectoryContents(
      sourceDirectory,
      appSupportDirectory,
    );
    return appSupportDirectory.path;
  }

  Future<String?> migrateCurrentDataToPortableMode() async {
    final alreadyPortable = await AppPaths.isPortableMode();
    if (alreadyPortable) {
      return null;
    }

    final appSupportDirectory = await AppPaths.getAppSupportDirectory();
    final tempDirectory = await AppPaths.getTempDirectory();
    final portableRoot = await AppPaths.getPortableDataRoot();
    final portableSupport =
        Directory('${portableRoot.path}${Platform.pathSeparator}app_support');
    final portableTemp =
        Directory('${portableRoot.path}${Platform.pathSeparator}temp');
    final markerFile = File(
      '${(await AppPaths.getExecutableDirectory()).path}${Platform.pathSeparator}${AppPaths.portableMarkerFileName}',
    );

    await Hive.close();
    await FileSystemHelper.replaceDirectoryContents(
      appSupportDirectory,
      portableSupport,
    );

    final sourceImageCache = Directory(
      '${tempDirectory.path}${Platform.pathSeparator}image_cache',
    );
    if (await sourceImageCache.exists()) {
      await FileSystemHelper.replaceDirectoryContents(
        sourceImageCache,
        Directory(
          '${portableTemp.path}${Platform.pathSeparator}image_cache',
        ),
      );
    }

    await markerFile.writeAsString('portable=true\n');
    return portableRoot.path;
  }

  Future<Directory?> _resolveImportDirectory(String selectedDirectory) async {
    final selected = Directory(selectedDirectory);
    if (!await selected.exists()) {
      return null;
    }

    final directAppSupport =
        Directory('${selected.path}${Platform.pathSeparator}app_support');
    if (await directAppSupport.exists()) {
      return directAppSupport;
    }

    if (_nameOf(selected.path) == 'app_support') {
      return selected;
    }

    final manifestFile =
        File('${selected.path}${Platform.pathSeparator}$manifestFileName');
    if (await manifestFile.exists()) {
      return directAppSupport.existsSync() ? directAppSupport : null;
    }
    return null;
  }

  String _timestamp() {
    final now = DateTime.now();
    return '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}';
  }

  String _normalizedPath(String path) {
    return path.replaceAll('/', r'\').toLowerCase();
  }

  String _nameOf(String path) {
    return path.split(RegExp(r'[\\/]')).last;
  }
}
