// ── Shared mobile widget helpers ────────────────────────────────────────────

import 'package:flutter/material.dart';

/// Square icon button used in the mobile top toolbar.
class MobileToolbarButton extends StatelessWidget {
  const MobileToolbarButton({
    required this.icon,
    required this.color,
    required this.iconColor,
    required this.onTap,
    required this.tooltip,
    this.shape,
  });

  final IconData icon;
  final Color color;
  final Color iconColor;
  final VoidCallback onTap;
  final String tooltip;
  final ShapeBorder? shape;

  @override
  Widget build(BuildContext context) {
    final effectiveShape =
        shape ?? RoundedRectangleBorder(borderRadius: BorderRadius.circular(6));
    return Tooltip(
      message: tooltip,
      child: Material(
        color: color,
        shape: effectiveShape,
        child: InkWell(
          customBorder: effectiveShape,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Icon(icon, color: iconColor, size: 22),
          ),
        ),
      ),
    );
  }
}

/// Circular black X button used to dismiss mobile bottom sheets.
class MobileCloseButton extends StatelessWidget {
  const MobileCloseButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: const Padding(
          padding: EdgeInsets.all(6),
          child: Icon(Icons.close, color: Colors.white, size: 20),
        ),
      ),
    );
  }
}