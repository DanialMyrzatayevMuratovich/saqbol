import 'package:flutter/material.dart';

import 'app_theme.dart';

class SaqTab {
  const SaqTab({required this.icon, required this.label});

  final IconData icon;
  final String label;
}

/// Bottom navigation of the design: five tabs with a 24 pt icon and a label.
/// The active tab has a 60×32 brand/tint pill behind its icon and a bold brand
/// label; the bar is a card with a 1 px line on top.
class SaqTabBar extends StatelessWidget {
  const SaqTabBar({super.key, required this.tabs, required this.selected, required this.onSelected});

  final List<SaqTab> tabs;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final c = context.saq;
    final text = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surfaceCard,
        border: Border(top: BorderSide(color: c.borderCard)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < tabs.length; i++)
              Expanded(
                child: Semantics(
                  selected: i == selected,
                  button: true,
                  label: tabs[i].label,
                  excludeSemantics: true,
                  child: InkResponse(
                    onTap: () => onSelected(i),
                    containedInkWell: true,
                    highlightShape: BoxShape.rectangle,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(2, 6, 2, 8),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: 60,
                            height: 32,
                            decoration: BoxDecoration(
                              color: i == selected ? c.brandTint : Colors.transparent,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(tabs[i].icon, size: 24, color: i == selected ? c.brand : c.textSecondary),
                          ),
                          const SizedBox(height: 3),
                          // Shrinks rather than cuts a long label at large text sizes.
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              tabs[i].label,
                              maxLines: 1,
                              style: i == selected ? text.tabActive : text.tab,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
