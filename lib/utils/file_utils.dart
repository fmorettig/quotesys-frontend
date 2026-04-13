import 'dart:io';
import 'package:path_provider/path_provider.dart';

class FileUtils {
  static Future<String> getSafePath(String folderName, String fileName) async {
    Directory? baseDir;
    
    if (Platform.isAndroid) {
      // getExternalStorageDirectory nos da acceso a /Android/data/com.tuapp/files
      // Es ideal para que no pida permisos molestos al usuario
      baseDir = await getExternalStorageDirectory();
    } else {
      baseDir = await getApplicationDocumentsDirectory();
    }

    final String path = "${baseDir!.path}/$folderName";
    final Directory directory = Directory(path);

    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }

    return "$path/$fileName";
  }
}