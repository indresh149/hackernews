import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hackernews/features/stories/domain/story_type.dart';
import 'package:hackernews/features/stories/presentation/widgets/category_tab_bar.dart';

void main() {
  testWidgets(
    'CategoryTabBar renders all six story types and reports taps',
    (WidgetTester tester) async {
      StoryType? tapped;
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: CategoryTabBar(
                selected: StoryType.top,
                onSelected: (t) => tapped = t,
              ),
            ),
          ),
        ),
      );

      for (final type in StoryType.values) {
        expect(find.text(type.label), findsOneWidget);
      }

      await tester.tap(find.text('Best'));
      await tester.pumpAndSettle();
      expect(tapped, StoryType.best);
    },
  );
}
