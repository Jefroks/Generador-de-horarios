import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

void downloadPng(Uint8List bytes, String filename) {
  final body = web.document.body;
  if (body == null) {
    throw StateError('La página aún no está lista para descargar.');
  }

  final blob =
      web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: 'image/png'));
  final url = web.URL.createObjectURL(blob);
  final link = web.HTMLAnchorElement()
    ..href = url
    ..download = filename;
  link.style.display = 'none';

  try {
    body.appendChild(link);
    link.click();
  } finally {
    link.remove();
    // Da tiempo al navegador para tomar el archivo antes de invalidar la URL.
    Timer(const Duration(seconds: 30), () => web.URL.revokeObjectURL(url));
  }
}
