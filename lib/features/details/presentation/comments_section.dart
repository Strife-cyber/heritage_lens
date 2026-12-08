import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:heritage_lens/core/analytics/analytics.dart';
import 'package:heritage_lens/core/l10n/l10n.dart';
import 'package:heritage_lens/core/theme/app_text_styles.dart';
import 'package:heritage_lens/core/widgets/app_button.dart';
import 'package:heritage_lens/features/artifacts/application/comment_providers.dart';
import 'package:heritage_lens/features/auth/presentation/require_signed_in.dart';
import 'package:heritage_lens/features/details/presentation/comment_tile.dart';
import 'package:material_ui/material_ui.dart';

class CommentsSection extends ConsumerStatefulWidget {
  const CommentsSection({super.key, required this.artifactId});

  final String artifactId;

  @override
  ConsumerState<CommentsSection> createState() => _CommentsSectionState();
}

class _CommentsSectionState extends ConsumerState<CommentsSection> {
  static const _maxLength = 1000;

  final _controller = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _addComment() async {
    final text = _controller.text.trim();
    // The guard stops a double tap from posting twice.
    if (text.isEmpty || _sending) return;

    final user = requireSignedIn(context, ref, context.l10n.signInToComment);
    if (user == null) return;

    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    _sending = true;
    try {
      await ref
          .read(commentRepositoryProvider)
          .add(
            widget.artifactId,
            authorId: user.uid,
            authorName: user.displayName ?? l10n.anonymous,
            text: text,
          );
      if (!mounted) return;
      ref.read(analyticsProvider).event('comment_add', {'artifact_id': widget.artifactId});
      _controller.clear();
      messenger.showSnackBar(SnackBar(content: Text(l10n.commentAdded)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.commentSendError)));
    } finally {
      _sending = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final comments = ref.watch(commentsProvider(widget.artifactId));
    final hint = AppText.bodySNB().copyWith(color: Colors.grey[500], fontSize: 14);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.l10n.commentsTitle, style: AppText.emphasis()),
        const SizedBox(height: 8),
        TextField(
          controller: _controller,
          style: hint,
          maxLines: 3,
          minLines: 1,
          inputFormatters: [LengthLimitingTextInputFormatter(_maxLength)],
          decoration: InputDecoration(
            hintText: context.l10n.commentHint,
            enabledBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: Colors.grey, width: 1),
            ),
            focusedBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: Colors.black, width: 2),
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 1, vertical: 1),
          ),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerRight,
          child: AppButton(onPressed: _addComment, child: Text(context.l10n.actionSend)),
        ),
        const SizedBox(height: 12),
        comments.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 16.0),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          ),
          error: (error, stackTrace) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 16.0),
            child: Text(context.l10n.commentsLoadError),
          ),
          data: (items) => items.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16.0),
                  child: Text(context.l10n.commentsEmpty),
                )
              : Column(children: [for (final item in items) CommentTile(comment: item)]),
        ),
      ],
    );
  }
}
