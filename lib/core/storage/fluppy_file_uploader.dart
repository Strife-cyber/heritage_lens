import 'dart:async';

import 'package:dio/dio.dart';
import 'package:fluppy/fluppy.dart';

import 'package:heritage_lens/core/storage/file_uploader.dart';
import 'package:heritage_lens/core/storage/upload_signer.dart';

/// [FileUploader] built on fluppy. Large files are sent in parts.
class FluppyFileUploader implements FileUploader {
  FluppyFileUploader(this._signer, {Dio Function()? dio}) : _dio = dio ?? Dio.new;

  final UploadSigner _signer;

  // A factory because fluppy closes the client when it is disposed.
  final Dio Function() _dio;

  static const _keyField = 'objectKey';
  static const _typeField = 'contentType';

  @override
  Future<StoredFile> upload({
    required String path,
    required String filePath,
    required String contentType,
    void Function(double progress)? onProgress,
  }) async {
    final fluppy = Fluppy(
      uploader: S3Uploader(options: _options(), dio: _dio()),
    );
    StreamSubscription<FluppyEvent>? events;
    try {
      final file = fluppy.addFile(
        FluppyFile.fromPath(
          filePath,
          type: contentType,
          metadata: {_keyField: path, _typeField: contentType},
        ),
      );
      events = fluppy.events.listen((event) {
        if (event is UploadProgress) onProgress?.call(event.progress.percent / 100);
      });

      await fluppy.upload(file.id);

      if (file.status != FileStatus.complete) throw UploadException(path, file.error);
      return StoredFile(path: path, sizeBytes: file.size);
    } on UploadException {
      rethrow;
    } catch (error) {
      throw UploadException(path, error);
    } finally {
      await events?.cancel();
      await fluppy.dispose();
    }
  }

  S3UploaderOptions _options() {
    String key(FluppyFile file) => file.metadata[_keyField] as String;
    String type(FluppyFile file) => file.metadata[_typeField] as String;

    return S3UploaderOptions(
      getObjectKey: key,
      getUploadParameters: (file, _) => _signer.signUpload(key(file), type(file)),
      createMultipartUpload: (file) => _signer.createMultipart(key(file), type(file)),
      signPart: (_, o) => _signer.signPart(o.key, o.uploadId, o.partNumber),
      listParts: (_, o) => _signer.listParts(o.key, o.uploadId),
      completeMultipartUpload: (_, o) => _signer.completeMultipart(o.key, o.uploadId, o.parts),
      abortMultipartUpload: (_, o) => _signer.abortMultipart(o.key, o.uploadId),
    );
  }
}
