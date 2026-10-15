import 'dart:html' as html;
import 'dart:typed_data';

void downloadPdf(
  List<int> bytes,
  String fileName,
) {
  final blob = html.Blob(
    [
      Uint8List.fromList(bytes),
    ],
    'application/pdf',
  );

  final url = html.Url.createObjectUrlFromBlob(
    blob,
  );

  final anchor = html.AnchorElement(
    href: url,
  )
    ..setAttribute(
      'download',
      fileName,
    )
    ..click();

  html.Url.revokeObjectUrl(url);
}