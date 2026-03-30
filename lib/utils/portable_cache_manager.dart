import 'dart:io' as io;

import 'package:file/file.dart' as fs hide FileSystem;
import 'package:file/local.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:kazumi/utils/app_paths.dart';
import 'package:path/path.dart' as p;

class PortableFileSystem implements FileSystem {
  final Future<io.Directory> Function() _baseDirectoryLoader;
  final String _cacheKey;
  final Future<fs.Directory> _fileDirectory;

  PortableFileSystem(this._cacheKey, this._baseDirectoryLoader)
      : _fileDirectory = _createDirectory(_cacheKey, _baseDirectoryLoader);

  static Future<fs.Directory> _createDirectory(
    String key,
    Future<io.Directory> Function() baseDirectoryLoader,
  ) async {
    final baseDirectory = await baseDirectoryLoader();
    final path = p.join(baseDirectory.path, key);
    const fs = LocalFileSystem();
    final directory = fs.directory(path);
    await directory.create(recursive: true);
    return directory;
  }

  @override
  Future<fs.File> createFile(String name) async {
    final directory = await _fileDirectory;
    if (!await directory.exists()) {
      await _createDirectory(_cacheKey, _baseDirectoryLoader);
    }
    return directory.childFile(name);
  }
}

class KazumiImageCacheManager {
  KazumiImageCacheManager._();

  static const String key = 'kazumi_image_cache';

  static final CacheManager instance = CacheManager(
    Config(
      key,
      stalePeriod: const Duration(days: 30),
      maxNrOfCacheObjects: 400,
      repo: JsonCacheInfoRepository(databaseName: key),
      fileSystem: PortableFileSystem(key, AppPaths.getImageCacheDirectory),
      fileService: HttpFileService(),
    ),
  );
}
