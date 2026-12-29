import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'data_failure.dart';
import 'supabase_request.dart';

const _maxBytes = 5 * 1024 * 1024;

/// Throws the same failure as the database for an image that Storage would
/// refuse: not a JPEG, or larger than 5 MB.
void requireValidJpeg(Uint8List bytes) {
  final isJpeg =
      bytes.length > 3 &&
      bytes[0] == 0xFF &&
      bytes[1] == 0xD8 &&
      bytes[2] == 0xFF;
  if (!isJpeg || bytes.length > _maxBytes) {
    throw const DataFailure('INVALID_INPUT');
  }
}

/// Uploads [bytes] to the user's folder in [bucket] and returns the path.
Future<String> uploadJpeg(
  SupabaseClient client, {
  required String bucket,
  required Uint8List bytes,
}) async {
  requireValidJpeg(bytes);
  final path = '${requireUserId(client)}/${const Uuid().v4()}.jpg';
  await client.storage
      .from(bucket)
      .uploadBinary(
        path,
        bytes,
        fileOptions: const FileOptions(
          contentType: 'image/jpeg',
          upsert: false,
        ),
      );
  return path;
}
