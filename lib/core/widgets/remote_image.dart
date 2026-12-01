import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

class RemoteImage extends StatelessWidget {
  const RemoteImage({super.key, required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final source = url;
    if (source == null || source.isEmpty) {
      return Container(color: Colors.grey[200]);
    }

    return CachedNetworkImage(
      imageUrl: source,
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.cover,
      fadeInDuration: const Duration(milliseconds: 500),
      placeholder: (context, url) => Container(
        color: Colors.grey[200],
        child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
      ),
      errorWidget: (context, url, error) => Container(
        color: Colors.grey[200],
        child: const Icon(Icons.broken_image, color: Colors.grey),
      ),
    );
  }
}
