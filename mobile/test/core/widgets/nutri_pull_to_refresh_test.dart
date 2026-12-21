import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nutri_ai/core/widgets/nutri_pull_to_refresh.dart';

void main() {
  testWidgets('refresh state clears immediately when the Future completes',
      (tester) async {
    final completer = Completer<void>();
    var calls = 0;
    PullRefreshState? latest;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NutriPullToRefresh(
            onRefresh: () {
              calls++;
              return completer.future;
            },
            builder: (context, state) {
              latest = state;
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                children: const [SizedBox(height: 1000)],
              );
            },
          ),
        ),
      ),
    );

    await tester.drag(find.byType(ListView), const Offset(0, 180));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(calls, 1);
    expect(latest!.refreshing, isTrue);

    completer.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 130));

    expect(latest!.refreshing, isFalse);
    expect(latest!.pullProgress, 0);
    expect(latest!.isActive, isFalse);
  });

  testWidgets('refresh state clears when the Future throws', (tester) async {
    final completer = Completer<void>();
    var calls = 0;
    PullRefreshState? latest;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NutriPullToRefresh(
            onRefresh: () {
              calls++;
              return completer.future;
            },
            builder: (context, state) {
              latest = state;
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                children: const [SizedBox(height: 1000)],
              );
            },
          ),
        ),
      ),
    );

    await tester.drag(find.byType(ListView), const Offset(0, 180));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(calls, 1);
    expect(latest!.refreshing, isTrue);

    completer.completeError(StateError('refresh failed'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 130));

    expect(latest!.refreshing, isFalse);
    expect(latest!.isActive, isFalse);
  });
}
