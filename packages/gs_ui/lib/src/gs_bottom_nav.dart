import 'package:flutter/material.dart';
import 'package:gs_brand/gs_brand.dart';

@immutable
class GsNavItem {
  const GsNavItem({required this.icon, required this.label});
  final IconData icon;
  final String label;
}

/// Universal Godsway Sackey bottom navigation: only 2-4 destinations, always labeled,
/// large touch targets, red active state and independent underline indicator.
class GsBottomNav extends StatelessWidget {
  GsBottomNav({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  }) {
    if (items.length < 2 || items.length > 4) {
      throw ArgumentError.value(items.length, 'items.length', 'Requires 2–4 bottom tabs');
    }
    if (selectedIndex < 0 || selectedIndex >= items.length) {
      throw RangeError.index(selectedIndex, items, 'selectedIndex');
    }
  }

  final List<GsNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context)
        .scale(GsSizes.navLabel) / GsSizes.navLabel;
    final barHeight = (78.0 + (textScale - 1).clamp(0.0, 2.0) * 16).clamp(72.0, 96.0);
    return Material(
      color: GsColors.surface,
      elevation: 4,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: barHeight,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(child: _destination(context, i)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _destination(BuildContext context, int index) {
    final item = items[index];
    final selected = index == selectedIndex;
    final foreground = selected ? GsColors.navActiveRed : GsColors.ink;
    return Semantics(
      label: item.label,
      button: true,
      selected: selected,
      child: InkWell(
        onTap: () => onSelected(index),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(item.icon, size: GsSizes.navIcon, color: foreground),
              const SizedBox(height: 2),
              Flexible(
                child: Text(
                  item.label,
                  textAlign: TextAlign.center,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 13.0,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: foreground,
                    height: 1.1,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              Container(
                width: 24,
                height: 3,
                decoration: BoxDecoration(
                  color: selected ? GsColors.navActiveRed : Colors.transparent,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Backward compatibility aliases
typedef SoosNavItem = GsNavItem;
typedef SoosBottomNav = GsBottomNav;
typedef gsNavItem = GsNavItem;
typedef gsBottomNav = GsBottomNav;
