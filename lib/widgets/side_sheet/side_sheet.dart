import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../controllers/main_controller.dart';
import '../../utilities/app_colors.dart';

void showSideSheet(BuildContext context, Widget child) {
  // Re-provide MainController inside the dialog's own widget tree so that
  // Consumer / context.watch inside the sheet receives notifyListeners()
  // notifications. showGeneralDialog routes in Flutter 3.33+ don't reliably
  // inherit change-notification callbacks from the outer tree.
  final ctrl = context.read<MainController>();
  showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: Colors.black26,
    transitionDuration: Duration.zero,
    pageBuilder: (_, __, ___) => ChangeNotifierProvider<MainController>.value(
      value: ctrl,
      child: child,
    ),
  );
}

OutlineInputBorder sheetInputBorder(Color color, {double width = 1}) =>
    OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: color, width: width),
    );

InputDecoration sheetInputDecoration(
  String hint, {
  String? errorText,
  Widget? prefixIcon,
  bool enabled = true,
}) =>
    InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppColors.sheetHint),
      errorText: errorText,
      prefixIcon: prefixIcon,
      enabled: enabled,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: sheetInputBorder(AppColors.sheetBorder),
      enabledBorder: sheetInputBorder(AppColors.sheetBorder),
      focusedBorder: sheetInputBorder(AppColors.purple, width: 1.5),
    );


class SideSheetScaffold extends StatelessWidget {
  const SideSheetScaffold({
    super.key,
    required this.width,
    required this.header,
    required this.child,
  });

  final double width;
  final Widget header;
  final Widget child;

  /// Below this width the sheet docks to the bottom instead of the side, so it
  /// behaves like a bottom sheet on phones. Matches the timeline breakpoint.
  static const double _compactBreakpoint = 600;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (media.size.width < _compactBreakpoint) {
      // Bottom sheet: full width, anchored to the bottom, lifted above the
      // keyboard, and capped so it never fully covers the screen.
      final available = media.size.height - media.viewInsets.bottom;
      return Padding(
        padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Material(
            color: Colors.white,
            clipBehavior: Clip.antiAlias,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: available * 0.92),
              child: SafeArea(
                top: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    header,
                    const Divider(height: 1),
                    Flexible(child: child),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Align(
      alignment: Alignment.centerRight,
      child: Material(
        color: Colors.white,
        child: SizedBox(
          width: width,
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                header,
                const Divider(height: 1),
                Expanded(child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}


class SheetHeader extends StatelessWidget {
  const SheetHeader({
    super.key,
    required this.title,
    required this.onClose,
    this.icon,
    this.onBack,
  });

  final String title;
  final VoidCallback onClose;
  final IconData? icon;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          if (onBack != null)
            GestureDetector(
              onTap: onBack,
              child: const Icon(Icons.arrow_back,
                  size: 20, color: AppColors.sheetLabel),
            )
          else if (icon != null)
            Icon(icon, size: 20, color: AppColors.purple),
          const SizedBox(width: 10),
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.sheetTitle,
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: onClose,
            child: const Icon(Icons.close, size: 20, color: AppColors.sheetMuted),
          ),
        ],
      ),
    );
  }
}


class SheetFieldLabel extends StatelessWidget {
  const SheetFieldLabel(this.text, {super.key, this.child});

  final String text;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final label = Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: AppColors.sheetLabel,
      ),
    );
    if (child == null) return label;
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [label, const SizedBox(height: 8), child!],
      ),
    );
  }
}


class SheetSubmitButton extends StatelessWidget {
  const SheetSubmitButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final style = ElevatedButton.styleFrom(
      backgroundColor: AppColors.purple,
      foregroundColor: Colors.white,
      disabledBackgroundColor: AppColors.sheetHint,
      padding: const EdgeInsets.symmetric(vertical: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      elevation: 0,
    );
    final Widget child = busy
        ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
          )
        : Text(label, style: const TextStyle(fontWeight: FontWeight.w600));

    return SizedBox(
      width: double.infinity,
      child: icon == null
          ? ElevatedButton(
              onPressed: busy ? null : onPressed,
              style: style,
              child: child,
            )
          : ElevatedButton.icon(
              onPressed: busy ? null : onPressed,
              style: style,
              icon: Icon(icon, size: 18),
              label: child,
            ),
    );
  }
}

class SheetChip extends StatelessWidget {
  const SheetChip({
    super.key,
    required this.label,
    required this.onDeleted,
    this.isNew = false,
  });

  final String label;
  final VoidCallback onDeleted;
  final bool isNew;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: isNew
          ? const Icon(Icons.add, size: 14, color: AppColors.purple)
          : null,
      label: Text(label),
      labelStyle: const TextStyle(fontSize: 13, color: AppColors.sheetText),
      backgroundColor: isNew ? AppColors.sheetNewChipBg : AppColors.sheetChipBg,
      side: BorderSide.none,
      onDeleted: onDeleted,
      deleteIconColor: AppColors.sheetMuted,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
    );
  }
}

class SearchableDropdown<T extends Object> extends StatefulWidget {
  const SearchableDropdown({
    super.key,
    required this.refreshKey,
    required this.hintText,
    required this.maxWidth,
    required this.optionsBuilder,
    required this.displayStringForOption,
    required this.onSelected,
    required this.optionBuilder,
    this.enabled = true,
  });

  final Object refreshKey;
  final String hintText;
  final double maxWidth;
  final Iterable<T> Function(String query) optionsBuilder;
  final String Function(T) displayStringForOption;
  final void Function(T) onSelected;
  final Widget Function(BuildContext, T) optionBuilder;
  final bool enabled;

  @override
  State<SearchableDropdown<T>> createState() => _SearchableDropdownState<T>();
}

class _SearchableDropdownState<T extends Object>
    extends State<SearchableDropdown<T>> {
  TextEditingController? _fieldController;

  @override
  Widget build(BuildContext context) {
    return Autocomplete<T>(
      key: ValueKey(widget.refreshKey),
      optionsBuilder: (value) => widget.optionsBuilder(value.text.trim()),
      displayStringForOption: widget.displayStringForOption,
      onSelected: (option) {
        widget.onSelected(option);
        _fieldController?.clear();
        FocusManager.instance.primaryFocus?.unfocus();
      },
      fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
        _fieldController = controller;
        return TextField(
          controller: controller,
          focusNode: focusNode,
          decoration: sheetInputDecoration(
            widget.hintText,
            prefixIcon:
                const Icon(Icons.search, size: 18, color: AppColors.sheetMuted),
            enabled: widget.enabled,
          ),
          onSubmitted: (_) => onFieldSubmitted(),
        );
      },
      optionsViewBuilder: (context, onSelected, options) {
        return Align(
          alignment: Alignment.topLeft,
          child: Material(
            color: Colors.white,
            elevation: 0,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              side: const BorderSide(color: AppColors.sheetBorder),
              borderRadius: BorderRadius.circular(8),
            ),
            child: ConstrainedBox(
              constraints:
                  BoxConstraints(maxHeight: 200, maxWidth: widget.maxWidth),
              child: ListView.builder(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                itemCount: options.length,
                itemBuilder: (context, i) {
                  final option = options.elementAt(i);
                  return InkWell(
                    onTap: () => onSelected(option),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      child: widget.optionBuilder(context, option),
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}
