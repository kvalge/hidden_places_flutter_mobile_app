import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'package:hidden_places_travel_app/app/app_strings.dart';
import 'package:hidden_places_travel_app/app/config.dart';

/// A photo upload failure with a message that can be shown to the user.
class ImageUploadFailure implements Exception {
  /// Creates a failure whose [message] is plain English.
  ImageUploadFailure(this.message);

  /// Text for a [SnackBar]. It names the photo that failed.
  final String message;

  @override
  String toString() => message;
}

/// Bytes of one photo the user picked, before it is sent to Cloudinary.
class PendingPlaceImage {
  /// Creates a photo from [bytes] and the [fileName] sent with the upload.
  const PendingPlaceImage({required this.bytes, required this.fileName});

  /// Encoded image bytes, such as a JPEG from the camera.
  final Uint8List bytes;

  /// File name included in the upload. The error text uses the photo number,
  /// not this name.
  final String fileName;
}

/// Uploads place photos to Cloudinary with the unsigned preset.
///
/// Screens do not call Cloudinary. A provider calls this service, then saves
/// the returned links on the place. The API secret is never used.
class ImageUploadService {
  /// Creates a service. [client] is optional so tests or a provider can pass one.
  ImageUploadService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  /// How long one photo may take. Longer than a Firestore write because a
  /// photo is much larger than a place document.
  static const Duration uploadTimeout = Duration(seconds: 60);

  /// Uploads [images] one after another and returns each `secure_url`.
  ///
  /// An empty list uploads nothing and returns an empty list, because a place
  /// may have no photos. If one photo fails, this throws [ImageUploadFailure]
  /// and does not upload the rest. The returned list is then never partial,
  /// so the caller must not save the place. Photos already sent in this batch
  /// stay on Cloudinary, because an unsigned preset cannot delete them.
  Future<List<String>> uploadImages(List<PendingPlaceImage> images) async {
    if (images.isEmpty) {
      return const <String>[];
    }

    final List<String> urls = <String>[];
    for (int index = 0; index < images.length; index++) {
      // Await keeps the uploads in order. The next photo is not sent when
      // this one throws, so the failure message can name a single photo.
      final String url = await _uploadOne(
        images[index],
        number: index + 1,
        total: images.length,
      );
      urls.add(url);
    }
    return urls;
  }

  /// Sends one photo and returns its `secure_url`.
  Future<String> _uploadOne(
    PendingPlaceImage image, {
    required int number,
    required int total,
  }) async {
    if (image.bytes.isEmpty) {
      throw _failure(number, total, AppStrings.imageUploadEmpty);
    }

    // MultipartRequest is an HTTP form that can carry a file. Cloudinary's
    // upload endpoint expects the photo in the field named "file".
    final http.MultipartRequest request = http.MultipartRequest(
      'POST',
      _uploadUri(),
    );
    request.fields['upload_preset'] = AppConfig.cloudinaryUploadPreset;
    // The folder field is not sent. Unsigned uploads use the folder saved
    // on the preset (AppConfig.cloudinaryFolder). Sending folder as well
    // can make Cloudinary reject the request.
    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        image.bytes,
        filename: _fileName(image),
      ),
    );

    try {
      final http.StreamedResponse streamed = await _client
          .send(request)
          .timeout(uploadTimeout);
      // The status code is available before the body is interpreted. An error
      // status is reported as a rejection and its body is not parsed as JSON.
      final int statusCode = streamed.statusCode;
      if (statusCode < 200 || statusCode >= 300) {
        await _discardBody(streamed);
        throw _failure(number, total, AppStrings.imageUploadRejected);
      }

      final String body = await streamed.stream.bytesToString().timeout(
        uploadTimeout,
      );
      return _readSecureUrl(body, number: number, total: total);
    } on ImageUploadFailure {
      rethrow;
    } on TimeoutException {
      throw _failure(number, total, AppStrings.imageUploadTimeout);
    } on http.ClientException {
      throw _failure(number, total, AppStrings.imageUploadOffline);
    } on SocketException {
      throw _failure(number, total, AppStrings.imageUploadOffline);
    } on FormatException {
      // The success body could not be read as text. That is not a photo link.
      throw _failure(number, total, AppStrings.imageUploadUnreadable);
    } catch (_) {
      throw _failure(number, total, AppStrings.imageUploadRejected);
    }
  }

  /// Cloudinary image upload URL for this cloud name.
  Uri _uploadUri() {
    return Uri.parse(
      'https://api.cloudinary.com/v1_1/${AppConfig.cloudinaryCloudName}/image/upload',
    );
  }

  /// Uses [PendingPlaceImage.fileName], or a plain name when it is blank.
  String _fileName(PendingPlaceImage image) {
    final String trimmed = image.fileName.trim();
    if (trimmed.isEmpty) {
      return 'photo.jpg';
    }
    return trimmed;
  }

  /// Closes an error response without reading it as a photo link.
  Future<void> _discardBody(http.StreamedResponse streamed) async {
    try {
      await streamed.stream.drain<void>();
    } catch (_) {
      // The status code is already a failure. A problem while closing the
      // body must not replace that message.
    }
  }

  /// Reads `secure_url` from a success body.
  ///
  /// [jsonDecode] turns JSON text into Dart values. It throws [FormatException]
  /// when the text is not JSON. A map with no `secure_url` is a different
  /// error, so the person can tell a broken response from a missing link.
  String _readSecureUrl(
    String body, {
    required int number,
    required int total,
  }) {
    final Object? decoded;
    try {
      decoded = jsonDecode(body);
    } on FormatException {
      throw _failure(number, total, AppStrings.imageUploadUnreadable);
    }
    if (decoded is! Map) {
      throw _failure(number, total, AppStrings.imageUploadUnreadable);
    }
    final Object? url = decoded['secure_url'];
    if (url is! String || url.isEmpty) {
      throw _failure(number, total, AppStrings.imageUploadNoUrl);
    }
    return url;
  }

  /// Builds the message that names this photo in the batch.
  ImageUploadFailure _failure(int number, int total, String reason) {
    return ImageUploadFailure(
      AppStrings.imageUploadFailed(
        number: number,
        total: total,
        reason: reason,
      ),
    );
  }
}
