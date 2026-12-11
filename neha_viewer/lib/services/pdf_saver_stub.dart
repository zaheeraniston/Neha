import 'dart:typed_data';
import 'package:printing/printing.dart';

Future<String> savePdfBytes(Uint8List bytes, String fileName) async {
  await Printing.sharePdf(bytes: bytes, filename: fileName);
  return 'Browser download started ($fileName)';
}
