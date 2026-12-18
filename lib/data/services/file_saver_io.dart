import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

Future<String> saveAndShareExcelFile({
  required Uint8List bytes,
  required String fileName,
}) async {
  final dir = await getApplicationDocumentsDirectory();
  final filePath = p.join(dir.path, fileName);
  final file = File(filePath);
  await file.writeAsBytes(bytes, flush: true);

  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(filePath)],
      subject: 'Laporan Keuangan NekoZeni ($fileName)',
      text: 'Laporan keuangan NekoZeni diekspor dalam format Excel (.xlsx).',
    ),
  );

  return filePath;
}
