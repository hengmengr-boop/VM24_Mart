import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Data class for a single item in [LiquidGlassNavBar].
class LiquidGlassNavItem {
  const LiquidGlassNavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    this.badgeCount = 0,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final int badgeCount;
}

/// A custom floating navigation bar with a Liquid Glass / Frosted Glass aesthetic,
/// smooth sliding active pill indicator, and bottom alignment.
class LiquidGlassNavBar extends StatefulWidget {
  const LiquidGlassNavBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.items,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<LiquidGlassNavItem> items;

  @override
  State<LiquidGlassNavBar> createState() => _LiquidGlassNavBarState();
}

class _LiquidGlassNavBarState extends State<LiquidGlassNavBar> {
  int? _pressedIndex;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;

    // Liquid Glass surface & specular border colors
    final glassSurface = isDark
        ? Colors.black.withValues(alpha: 0.55)
        : Colors.white.withValues(alpha: 0.72);

    final glassBorderColor = isDark
        ? Colors.white.withValues(alpha: 0.18)
        : Colors.white.withValues(alpha: 0.65);

    final glassShadow = BoxShadow(
      color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.12),
      blurRadius: 18,
      spreadRadius: -2,
      offset: const Offset(0, 6),
    );

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: Center(
          heightFactor: 1.0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Container(
              height: 64,
              decoration: BoxDecoration(
                boxShadow: [glassShadow],
                borderRadius: BorderRadius.circular(32),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(32),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  child: Container(
                    decoration: BoxDecoration(
                      color: glassSurface,
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(color: glassBorderColor, width: 1.2),
                    ),
                    padding: const EdgeInsets.all(5),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final totalWidth = constraints.maxWidth;
                        final count = widget.items.length;
                        final tabWidth = totalWidth / count;
                        final validIndex = widget.selectedIndex.clamp(0, count - 1);

                        return Stack(
                          children: [
                            // Smooth Sliding Morphing Active Glass Indicator
                            AnimatedPositioned(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.fastOutSlowIn,
                              left: validIndex * tabWidth,
                              top: 0,
                              bottom: 0,
                              width: tabWidth,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? primary.withValues(alpha: 0.28)
                                      : primary.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(27),
                                  border: Border.all(
                                    color: primary.withValues(alpha: 0.4),
                                    width: 1,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: primary.withValues(alpha: 0.2),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            // Tab Items Row
                            Row(
                              children: List.generate(count, (index) {
                                final item = widget.items[index];
                                final isSelected = index == validIndex;
                                final isPressed = _pressedIndex == index;

                                return Expanded(
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTapDown: (_) => setState(() => _pressedIndex = index),
                                    onTapUp: (_) => setState(() => _pressedIndex = null),
                                    onTapCancel: () => setState(() => _pressedIndex = null),
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      widget.onDestinationSelected(index);
                                    },
                                    child: AnimatedScale(
                                      scale: isPressed ? 0.92 : 1.0,
                                      duration: const Duration(milliseconds: 100),
                                      child: Center(
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            // Icon + Badge
                                            Stack(
                                              clipBehavior: Clip.none,
                                              children: [
                                                AnimatedSwitcher(
                                                  duration: const Duration(milliseconds: 200),
                                                  child: Icon(
                                                    isSelected
                                                        ? item.selectedIcon
                                                        : item.icon,
                                                    key: ValueKey('${item.label}_$isSelected'),
                                                    size: 22,
                                                    color: isSelected
                                                        ? primary
                                                        : theme.colorScheme.onSurfaceVariant
                                                            .withValues(alpha: 0.75),
                                                  ),
                                                ),
                                                if (item.badgeCount > 0)
                                                  Positioned(
                                                    top: -4,
                                                    right: -8,
                                                    child: _BadgeCircle(count: item.badgeCount),
                                                  ),
                                              ],
                                            ),
                                            const SizedBox(height: 2),
                                            // Label
                                            AnimatedDefaultTextStyle(
                                              duration: const Duration(milliseconds: 200),
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: isSelected
                                                    ? FontWeight.bold
                                                    : FontWeight.w500,
                                                color: isSelected
                                                    ? primary
                                                    : theme.colorScheme.onSurfaceVariant
                                                        .withValues(alpha: 0.75),
                                              ),
                                              child: Text(
                                                item.label,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact Notification Badge for Wishlist / Cart counts.
class _BadgeCircle extends StatelessWidget {
  const _BadgeCircle({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = count > 99 ? '99+' : '$count';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
      decoration: BoxDecoration(
        color: scheme.error,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: scheme.surface, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: scheme.error.withValues(alpha: 0.4),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Center(
        child: Text(
          text,
          style: TextStyle(
            color: scheme.onError,
            fontSize: 9,
            fontWeight: FontWeight.bold,
            height: 1.1,
          ),
        ),
      ),
    );
  }
}
