/// Object keys for every stored file.
abstract final class StoragePaths {
  static String model(String artifactId) => 'artifacts/$artifactId/model.glb';
  static String thumbnail(String artifactId) => 'artifacts/$artifactId/thumbnail.jpg';
  static String audio(String artifactId, String language) =>
      'artifacts/$artifactId/audio_$language.mp3';
  static String avatar(String uid) => 'users/$uid/avatar.jpg';
}
