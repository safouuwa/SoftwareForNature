import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/controllers.dart';
import '../models/models.dart';
import '../utilities/app_colors.dart';
import 'event_side_sheet.dart';
import 'side_sheet/side_sheet.dart';

String _fmtDateTime(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}-${two(d.month)}-${two(d.day)}  ${two(d.hour)}:${two(d.minute)}';
}

class EventDetailsPanel extends StatefulWidget {
  const EventDetailsPanel({super.key, required this.event});

  final Event event;

  static const double width = 340;

  @override
  State<EventDetailsPanel> createState() => _EventDetailsPanelState();
}

class _EventDetailsPanelState extends State<EventDetailsPanel> {
  static const Color _bannerColor = Color(0xFF2C7B98);

  bool _showComments = false;

  @override
  void didUpdateWidget(EventDetailsPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A different event was selected — fall back to its details.
    if (oldWidget.event.id != widget.event.id) _showComments = false;
  }

  @override
  Widget build(BuildContext context) {
    final event = widget.event;
    final ctrl = context.watch<MainController>();

    return Material(
      color: Colors.transparent,
      child: Container(
        width: EventDetailsPanel.width,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.panelBorder),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: _showComments
              ? [
                  _Header(
                    title: 'Comments',
                    onClose: ctrl.closeEventDetails,
                    onBack: () => setState(() => _showComments = false),
                  ),
                  const Divider(height: 1),
                  Flexible(child: _CommentsView(event: event)),
                ]
              : _buildDetails(context, ctrl, event),
        ),
      ),
    );
  }

  List<Widget> _buildDetails(
    BuildContext context,
    MainController ctrl,
    Event event,
  ) {
    final category = ctrl.getCategoryForEvent(event);
    final group = ctrl.getGroupForEvent(event);
    final creator = ctrl.getCreatorForEvent(event);

    return [
      _Header(title: event.title, onClose: ctrl.closeEventDetails),
      Flexible(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Banner(
                mediaPath: event.mediapath,
                bannerColor: _bannerColor,
                category: category,
                onCommentTap: () => setState(() => _showComments = true),
              ),
              const SizedBox(height: 12),
              _DetailRow(label: 'Description', value: event.description),
              _DetailRow(label: 'Category', value: category?.name ?? 'Unknown'),
              _DetailRow(
                label: 'Group',
                value: group?.name ?? 'Unknown',
                swatch: group?.color,
              ),
              _DetailRow(label: 'Start', value: _fmtDateTime(event.startdate)),
              _DetailRow(label: 'End', value: _fmtDateTime(event.enddate)),
              _DetailRow(label: 'Location', value: '${event.lat}, ${event.lng}'),
              _DetailRow(label: 'Created by', value: creator?.name ?? 'Unknown'),
            ],
          ),
        ),
      ),
      const Divider(height: 1),
      Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            if (!event.isDeleted) ...[
              Expanded(
                child: _EditButton(
                  onPressed: () => showEventSideSheet(context, event: event),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: _DeleteButton(
                armed: event.isDeleted,
                onPressed: ctrl.toggleEventDeleted,
              ),
            ),
          ],
        ),
      ),
    ];
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.title, required this.onClose, this.onBack});

  final String title;
  final VoidCallback onClose;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 10),
      child: Row(
        children: [
          if (onBack != null) ...[
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: onBack,
                child: const Icon(Icons.arrow_back,
                    size: 20, color: AppColors.sheetTitle),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.sheetTitle,
              ),
            ),
          ),
          const SizedBox(width: 8),
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: onClose,
              child: Container(
                width: 28,
                height: 28,
                decoration: const BoxDecoration(
                  color: Color(0xFF1E293B),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, size: 16, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.mediaPath,
    required this.bannerColor,
    required this.category,
    required this.onCommentTap,
  });

  final String mediaPath;
  final Color bannerColor;
  final Category? category;
  final VoidCallback onCommentTap;

  @override
  Widget build(BuildContext context) {
    final file = mediaPath.isNotEmpty ? File(mediaPath) : null;
    final hasImage = file != null && file.existsSync();

    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            height: 150,
            width: double.infinity,
            child: hasImage
                ? Image.file(file, fit: BoxFit.cover)
                : Container(
                    color: bannerColor,
                    alignment: Alignment.center,
                    child: _categoryBadge(),
                  ),
          ),
        ),
        Positioned(
          right: 8,
          bottom: -14,
          child: _CommentButton(onTap: onCommentTap),
        ),
      ],
    );
  }

  /// The event's category icon, or a generic terrain icon when the category or
  /// its asset is unavailable.
  Widget _categoryBadge() {
    final category = this.category;
    const fallback = Icon(Icons.terrain, size: 64, color: Colors.white);
    if (category == null) return fallback;
    return Image.asset(
      category.iconPath,
      width: 96,
      height: 96,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) => fallback,
    );
  }
}

class _CommentButton extends StatelessWidget {
  const _CommentButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 36,
          height: 32,
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.add_comment, size: 18, color: Colors.white),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value, this.swatch});

  final String label;
  final String value;
  final Color? swatch;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.sheetLabel,
              ),
            ),
          ),
          if (swatch != null) ...[
            Container(
              width: 12,
              height: 12,
              margin: const EdgeInsets.only(top: 2, right: 8),
              decoration: BoxDecoration(color: swatch, shape: BoxShape.circle),
            ),
          ],
          Expanded(
            child: Text(
              value.isEmpty ? '—' : value,
              style: const TextStyle(fontSize: 13, color: AppColors.sheetText),
            ),
          ),
        ],
      ),
    );
  }
}

class _EditButton extends StatelessWidget {
  const _EditButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.purple),
      label: const Text(
        'Edit event',
        style: TextStyle(color: AppColors.purple, fontWeight: FontWeight.w600),
      ),
      style: OutlinedButton.styleFrom(
        side: const BorderSide(color: AppColors.purple),
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}

class _CommentsView extends StatefulWidget {
  const _CommentsView({required this.event});

  final Event event;

  @override
  State<_CommentsView> createState() => _CommentsViewState();
}

class _CommentsViewState extends State<_CommentsView> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();

  List<Comment>? _comments;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final comments =
        await context.read<MainController>().commentsForEvent(widget.event.id);
    if (!mounted) return;
    setState(() => _comments = comments);
  }

  Future<void> _send() async {
    final text = _inputController.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    final comment =
        await context.read<MainController>().addComment(widget.event.id, text);
    if (!mounted) return;
    setState(() {
      _comments = [...?_comments, comment];
      _inputController.clear();
      _sending = false;
    });
    // Drop to the newest comment once it has been laid out.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<MainController>();
    final comments = _comments;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: comments == null
              ? const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                )
              : comments.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'No comments yet. Be the first to comment.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 13, color: AppColors.sheetMuted),
                      ),
                    )
                  : ListView.separated(
                      controller: _scrollController,
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      itemCount: comments.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 14),
                      itemBuilder: (_, i) {
                        final c = comments[i];
                        return _CommentTile(
                          author: ctrl.userById(c.authorId)?.name ?? 'Unknown',
                          timestamp: c.timestamp,
                          text: c.text,
                        );
                      },
                    ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: _inputController,
                  minLines: 1,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: sheetInputDecoration('Write a comment…'),
                  onSubmitted: (_) => _send(),
                ),
              ),
              const SizedBox(width: 8),
              _SendButton(busy: _sending, onPressed: _send),
            ],
          ),
        ),
      ],
    );
  }
}

class _CommentTile extends StatelessWidget {
  const _CommentTile({
    required this.author,
    required this.timestamp,
    required this.text,
  });

  final String author;
  final DateTime timestamp;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                author,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.sheetTitle,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              _fmtDateTime(timestamp),
              style: const TextStyle(fontSize: 11, color: AppColors.sheetMuted),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          text,
          style: const TextStyle(fontSize: 13, color: AppColors.sheetText),
        ),
      ],
    );
  }
}

class _SendButton extends StatelessWidget {
  const _SendButton({required this.busy, required this.onPressed});

  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 44,
      child: ElevatedButton(
        onPressed: busy ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.purple,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.sheetHint,
          padding: EdgeInsets.zero,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: busy
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white),
              )
            : const Icon(Icons.send, size: 18),
      ),
    );
  }
}

class _DeleteButton extends StatelessWidget {
  const _DeleteButton({required this.armed, required this.onPressed});

  final bool armed;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final color = armed ? const Color(0xFF16A34A) : AppColors.sheetError;
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(
          armed ? Icons.restore_from_trash : Icons.delete_outline,
          size: 18,
          color: color,
        ),
        label: Text(
          armed ? 'Recover Event' : 'Delete event',
          style: TextStyle(color: color, fontWeight: FontWeight.w600),
        ),
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: color),
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
    );
  }
}
