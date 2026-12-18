import 'dart:typed_data';

Future<String> saveAndShareExcelFile({
  required Uint8List bytes,
  required String fileName,
}) async {
  throw UnsupportedError('Platform tidak mendukung penyimpanan file.');
}
