import 'package:flutter/material.dart';

import '../../domain/story_type.dart';

/// Pill-style category bar that mirrors HN's `top | new | best | ask | show
/// | jobs` row but renders as Material 3 chips for tappable accuracy.
class CategoryTabBar extends StatelessWidget {
  const CategoryTabBar({
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final StoryType selected;
  final ValueChanged<StoryType> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        itemCount: StoryType.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, i) {
          final type = StoryType.values[i];
          final isActive = type == selected;
          return ChoiceChip(
            label: Text(type.label),
            selected: isActive,
            onSelected: (_) => onSelected(type),
            selectedColor: theme.colorScheme.primary,
            labelStyle: theme.textTheme.labelMedium?.copyWith(
              color: isActive
                  ? theme.colorScheme.onPrimary
                  : theme.colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          );
        },
      ),
    );
  }
}
