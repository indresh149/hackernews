import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../domain/story_type.dart';

/// Pill-style category bar that mirrors HN's `top | new | best | ask | show
/// | jobs` row but renders as Material 3 chips for tappable accuracy.
///
/// All dimensions go through `flutter_screenutil` so the strip scales
/// cleanly between small phones (320dp wide) and large phones / foldables
/// (>480dp). Heights, paddings and font size all flex; the visual ratio
/// stays the same.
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
      height: 64.h,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 12.w),
        itemCount: StoryType.values.length,
        separatorBuilder: (_, _) => SizedBox(width: 8.w),
        itemBuilder: (context, i) {
          final type = StoryType.values[i];
          final isActive = type == selected;
          return Center(
            child: Container(
              constraints: BoxConstraints(minHeight: 38.h),
              decoration: BoxDecoration(
                color: isActive
                    ? theme.colorScheme.primary
                    : theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(100.r),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(100.r),
                  onTap: () => onSelected(type),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 18.w,
                      vertical: 10.h,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        if (isActive) ...<Widget>[
                          Icon(
                            Icons.check_rounded,
                            size: 16.sp,
                            color: theme.colorScheme.onPrimary,
                          ),
                          SizedBox(width: 6.w),
                        ],
                        Text(
                          type.label,
                          maxLines: 1,
                          overflow: TextOverflow.visible,
                          softWrap: false,
                          style: TextStyle(
                            color: isActive
                                ? theme.colorScheme.onPrimary
                                : theme.colorScheme.onSurface,
                            fontWeight: FontWeight.w600,
                            fontSize: 14.sp,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
