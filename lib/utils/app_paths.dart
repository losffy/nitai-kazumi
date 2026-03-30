import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart' as path_provider;

class AppPaths {
  AppPaths._();

  static const String portableMarkerFileName = 'portable_mode.flag';
  static const String portableDataDirectoryName = 'portable_data';

  static bool? _portableMode;
  static Directory? _portableRootDirectory;
  static Directory? _appSupportDirectory;
  static Directory? _tempDirectory;
  static Directory? _imageCacheDirectory;

  static bool get _isDesktopPlatform =>
      Platform.isWindows || Platform.isLinux || Platform.isMacOS;

  static Future<void> initialize() async {
    await getAppSupportDirectory();
    await getTempDirectory();
  }

  static Future<bool> isPortableMode() async {
    if (_portableMode != null) {
      return _portableMode!;
    }

    if (!_isDesktopPlatform) {
      _portableMode = false;
      return false;
    }

    final envFlag = Platform.environment['KAZUMI_PORTABLE']?.toLowerCase();
    if (envFlag == '1' || envFlag == 'true' || envFlag == 'yes') {
      _portableMode = true;
      return true;
    }

    final executableDirectory = await getExecutableDirectory();
    final markerFile =
        File(p.join(executableDirectory.path, portableMarkerFileName));
    final portableDirectory =
        Directory(p.join(executableDirectory.path, portableDataDirectoryName));

    _portableMode = await markerFile.exists() || await portableDirectory.exists();
    return _portableMode!;
  }

  static Future<Directory> getExecutableDirectory() async {
    return File(Platform.resolvedExecutable).parent;
  }

  static Future<Directory> getPortableDataRoot() async {
    if (_portableRootDirectory != null) {
      return _portableRootDirectory!;
    }

    final executableDirectory = await getExecutableDirectory();
    _portableRootDirectory = Directory(
      p.join(executableDirectory.path, portableDataDirectoryName),
    );
    await _portableRootDirectory!.create(recursive: true);
    return _portableRootDirectory!;
  }

  static Future<Directory> getAppSupportDirectory() async {
    if (_appSupportDirectory != null) {
      return _appSupportDirectory!;
    }

    if (await isPortableMode()) {
      final portableRoot = await getPortableDataRoot();
      _appSupportDirectory = Directory(
        p.join(portableRoot.path, 'app_support'),
      );
    } else {
      _appSupportDirectory = await path_provider.getApplicationSupportDirectory();
    }

    await _appSupportDirectory!.create(recursive: true);
    return _appSupportDirectory!;
  }

  static Future<Directory> getTempDirectory() async {
    if (_tempDirectory != null) {
      return _tempDirectory!;
    }

    if (await isPortableMode()) {
      final portableRoot = await getPortableDataRoot();
      _tempDirectory = Directory(
        p.join(portableRoot.path, 'temp'),
      );
    } else {
      _tempDirectory = await path_provider.getTemporaryDirectory();
    }

    await _tempDirectory!.create(recursive: true);
    return _tempDirectory!;
  }

  static Future<Directory> getImageCacheDirectory() async {
    if (_imageCacheDirectory != null) {
      return _imageCacheDirectory!;
    }

    final tempDirectory = await getTempDirectory();
    _imageCacheDirectory = Directory(
      p.join(tempDirectory.path, 'image_cache'),
    );
    await _imageCacheDirectory!.create(recursive: true);
    return _imageCacheDirectory!;
  }
}
