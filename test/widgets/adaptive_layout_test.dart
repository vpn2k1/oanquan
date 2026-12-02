import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_flow_test.dart' show pumpApp;

Future<void> openGame(WidgetTester t) async {
  await t.tap(find.byKey(const Key('playNow')));
  await t.pump(const Duration(milliseconds: 500));
  await t.tap(find.byKey(const Key('players2')));
  await t.pump();
  await t.tap(find.text('Chơi với bạn'));
  await t.pump();
  await t.scrollUntilVisible(
    find.byKey(const Key('startGame')),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await t.pump();
  await t.tap(find.byKey(const Key('startGame')));
  await t.pump(const Duration(milliseconds: 500));
  await t.pump(const Duration(milliseconds: 100));
}

void main() {
  const sizes = {
    'phone-landscape': Size(844, 390),
    'tablet-landscape': Size(1280, 800),
    'foldable-unfolded': Size(1100, 920),
  };
  for (final e in sizes.entries) {
    testWidgets('${e.key} ${e.value}: home and game screen do not overflow', (
      t,
    ) async {
      await pumpApp(t, e.value);
      expect(t.takeException(), isNull, reason: 'home');
      await openGame(t);
      expect(t.takeException(), isNull, reason: 'game screen');
    });
  }

  testWidgets('content stays on one side of a vertical hinge', (t) async {
    t.view.displayFeatures = const [
      DisplayFeature(
        bounds: Rect.fromLTRB(540, 0, 560, 920),
        type: DisplayFeatureType.hinge,
        state: DisplayFeatureState.postureFlat,
      ),
    ];
    addTearDown(t.view.resetDisplayFeatures);
    await pumpApp(t, const Size(1100, 920));
    expect(t.takeException(), isNull);
    expect(t.getSize(find.byType(Scaffold).first).width, lessThan(560));
  });
}
