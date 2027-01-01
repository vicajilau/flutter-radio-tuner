import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

const _asset = 'assets/night_artwork.jpg';

/// Copies the picture of the night to a file, as the notification cannot take
/// it from the assets. Null if it cannot be written, which only leaves the
/// notification without a picture.
Future<Uri?> saveNightArtwork() async {
  try {
    final data = await rootBundle.load(_asset);
    final directory = await getApplicationCacheDirectory();
    final file = File('${directory.path}/night_artwork.jpg');
    await file.writeAsBytes(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      flush: true,
    );
    return file.uri;
  } catch (e) {
    debugPrint('Night artwork not saved: $e');
    return null;
  }
}
