import 'package:flutter/material.dart';

import '../../../../core/widgets/skeleton.dart';

/// Loading placeholder that matches the StoryTile shape so the
/// skeleton-to-content swap doesn't shift layout.
class StorySkeletonList extends StatelessWidget {
  const StorySkeletonList({this.count = 8, super.key});
  final int count;

  @override
  Widget build(BuildContext context) {
    return ShimmerWrapper(
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: count,
        separatorBuilder: (_, _) => const Divider(height: 0),
        itemBuilder: (context, index) {
          return const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SkeletonBox(height: 14, width: 240),
                SizedBox(height: 8),
                SkeletonBox(height: 14, width: 320),
                SizedBox(height: 12),
                SkeletonBox(height: 10, width: 180),
              ],
            ),
          );
        },
      ),
    );
  }
}
