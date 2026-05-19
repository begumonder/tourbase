import 'dart:typed_data';
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;

void downloadWeb(Uint8List bytes, String filename, String ext) {
  final mime = ext == 'pdf'
      ? 'application/pdf'
      : ext == 'xlsx'
          ? 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
          : (ext == 'jpg' || ext == 'jpeg')
              ? 'image/jpeg'
              : 'application/octet-stream';

  final blob = html.Blob([bytes], mime);
  final url = html.Url.createObjectUrlFromBlob(blob);
  html.AnchorElement(href: url)
    ..setAttribute('download', '$filename.$ext')
    ..click();
  html.Url.revokeObjectUrl(url);
}
