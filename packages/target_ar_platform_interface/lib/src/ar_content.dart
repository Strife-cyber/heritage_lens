import 'ar_source.dart';
import 'ar_transform.dart';

/// An image to recognise and track. Every target has a [name] that identifies
/// it in events and in the `content` map of an `ArView`.
sealed class ImageTarget {
  const ImageTarget({required this.name});

  /// A target stored in a Vuforia database: [database] is the `.xml` file, and
  /// the `.dat` file with the same name sits next to it.
  const factory ImageTarget.fromDatabase({required ArSource database, required String name}) =
      DatabaseImageTarget;

  /// A target made at runtime from [image], printed or shown [widthMeters]
  /// wide.
  const factory ImageTarget.instant({
    required String name,
    required ArSource image,
    required double widthMeters,
  }) = InstantImageTarget;

  final String name;
}

final class DatabaseImageTarget extends ImageTarget {
  const DatabaseImageTarget({required this.database, required super.name});

  final ArSource database;

  @override
  bool operator ==(Object other) =>
      other is DatabaseImageTarget && other.name == name && other.database == database;

  @override
  int get hashCode => Object.hash(DatabaseImageTarget, name, database);

  @override
  String toString() => 'ImageTarget.fromDatabase(name: $name, database: $database)';
}

final class InstantImageTarget extends ImageTarget {
  const InstantImageTarget({required super.name, required this.image, required this.widthMeters});

  final ArSource image;
  final double widthMeters;

  @override
  bool operator ==(Object other) =>
      other is InstantImageTarget &&
      other.name == name &&
      other.image == image &&
      other.widthMeters == widthMeters;

  @override
  int get hashCode => Object.hash(InstantImageTarget, name, image, widthMeters);

  @override
  String toString() => 'ImageTarget.instant(name: $name, image: $image, widthMeters: $widthMeters)';
}

/// A glTF animation to play on a model.
final class ArAnimation {
  /// Plays the animation at [index] over and over.
  const ArAnimation.loop({required this.index}) : loop = true;

  /// Plays the animation at [index] once.
  const ArAnimation.once({required this.index}) : loop = false;

  final int index;
  final bool loop;

  @override
  bool operator ==(Object other) =>
      other is ArAnimation && other.index == index && other.loop == loop;

  @override
  int get hashCode => Object.hash(index, loop);

  @override
  String toString() => 'ArAnimation(index: $index, loop: $loop)';
}

/// A 3D model shown on a target.
final class ArModel {
  /// [transform] is the model's offset from the target; it defaults to none.
  ArModel({required this.source, ArTransform? transform, this.animation})
    : transform = transform ?? ArTransform.identity();

  /// A glTF 2.0 binary (`.glb`) file.
  final ArSource source;
  final ArTransform transform;
  final ArAnimation? animation;

  @override
  bool operator ==(Object other) =>
      other is ArModel &&
      other.source == source &&
      other.transform == transform &&
      other.animation == animation;

  @override
  int get hashCode => Object.hash(source, transform, animation);

  @override
  String toString() => 'ArModel(source: $source, transform: $transform, animation: $animation)';
}
