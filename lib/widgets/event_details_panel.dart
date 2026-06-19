import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/controllers.dart';
import '../models/models.dart';
import '../utilities/app_colors.dart';

class EventDetailsPanel extends StatelessWidget {
  const EventDetailsPanel({super.key, required this.event});

  final Event event;

  static const double width = 340;
  static const Color _bannerColor = Color(0xFF2C7B98);

  String _fmtDateTime(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)}  ${two(d.hour)}:${two(d.minute)}';
  }

  IconData _categoryIcon(String? name) {
    switch (name?.toLowerCase()) {
      case 'nature':
        return Icons.park_outlined;
      case 'wildlife':
        return Icons.pets;
      case 'climate':
        return Icons.thermostat;
      default:
        return Icons.terrain;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<MainController>();
    final category = ctrl.getCategoryForEvent(event);
    final group = ctrl.getGroupForEvent(event);
    final creator = ctrl.getCreatorForEvent(event);

    return Material(
      color: Colors.transparent,
      child: Container(
        width: width,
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
          children: [
            _Header(
              title: event.title,
              onClose: ctrl.closeEventDetails,
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Banner(
                      mediaPath: event.mediapath,
                      bannerColor: _bannerColor,
                      icon: _categoryIcon(category?.name),
                    ),
                    const SizedBox(height: 12),
                    _DetailRow(label: 'Description', value: event.description),
                    _DetailRow(
                      label: 'Category',
                      value: category?.name ?? 'Unknown',
                    ),
                    _DetailRow(
                      label: 'Group',
                      value: group?.name ?? 'Unknown',
                      swatch: group?.color,
                    ),
                    _DetailRow(label: 'Start', value: _fmtDateTime(event.startdate)),
                    _DetailRow(label: 'End', value: _fmtDateTime(event.enddate)),
                    _DetailRow(
                      label: 'Location',
                      value: '${event.lat}, ${event.lng}',
                    ),
                    _DetailRow(
                      label: 'Created by',
                      value: creator?.name ?? 'Unknown',
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(12),
              child: _DeleteButton(
                armed: ctrl.deleteArmed,
                onPressed: ctrl.toggleDeleteArmed,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.title, required this.onClose});

  final String title;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 10),
      child: Row(
        children: [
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
          GestureDetector(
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
        ],
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.mediaPath,
    required this.bannerColor,
    required this.icon,
  });

  final String mediaPath;
  final Color bannerColor;
  final IconData icon;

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
                    child: Icon(icon, size: 64, color: Colors.white),
                  ),
          ),
        ),
        // Comment shortcut — visual only for now.
        Positioned(
          right: 8,
          bottom: -14,
          child: _CommentButton(onTap: () {}),
        ),
      ],
    );
  }
}

class _CommentButton extends StatelessWidget {
  const _CommentButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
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
