import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:dio/dio.dart';

class MediaCacheManager {
  static Future<String> getOrDownload(String url) async {
    final directory = await getApplicationDocumentsDirectory();
    final fileName = url.split('/').last; // Simple hash/name approach
    final file = File('${directory.path}/$fileName');

    if (await file.exists()) {
      return file.path;
    }

    // If not cached, download it
    await Dio().download(url, file.path);
    return file.path;
  }
}
