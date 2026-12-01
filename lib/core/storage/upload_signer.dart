import 'package:fluppy/fluppy.dart';

/// The trusted side of an upload: whatever holds the storage credentials
/// (a backend or a Cloud Function) and hands out presigned URLs.
///
/// The app must never implement this with embedded access keys. No
/// implementation ships yet because this version has no upload screen.
abstract interface class UploadSigner {
  /// A presigned request for a single-part upload of [key].
  Future<UploadParameters> signUpload(String key, String contentType);

  Future<CreateMultipartUploadResult> createMultipart(String key, String contentType);

  Future<SignPartResult> signPart(String key, String uploadId, int partNumber);

  Future<List<S3Part>> listParts(String key, String uploadId);

  Future<CompleteMultipartResult> completeMultipart(
    String key,
    String uploadId,
    List<S3Part> parts,
  );

  Future<void> abortMultipart(String key, String uploadId);
}
