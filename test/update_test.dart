import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:goabacus/arith/exercise.dart';
import 'package:goabacus/main.dart';
import 'package:goabacus/ui/abacus_view.dart';
import 'package:goabacus/ui/language.dart';
import 'package:goabacus/ui/update_card.dart';
import 'package:play_update/play_update.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Google Play with an update that is already downloaded.
class _Play implements UpdateBackend {
  int completes = 0;

  @override
  Future<UpdateState> check() async => const UpdateState(downloaded: true);

  @override
  Future<void> immediate() async {}

  @override
  Future<bool> flexible() async => true;

  @override
  Future<void> complete() async => completes++;
}

const _ready = 'A new version is ready. Restart to update?';

void main() {
  late _Play play;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    appLocale.value = const Locale('en');
    play = _Play();
  });

  // The abacus ticks all the time: pumpAndSettle would never settle.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<AbacusController> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2280);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(GoAbacusApp(updateBackend: play));
    await settle(tester);
    return tester.widget<AbacusView>(find.byType(AbacusView)).controller;
  }

  testWidgets('a downloaded update is offered and installed', (tester) async {
    await open(tester);
    expect(find.text(_ready), findsOneWidget);
    await tester.tap(find.text('Update'));
    expect(play.completes, 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the offer can be closed and never covers the beads', (
    tester,
  ) async {
    await open(tester);
    expect(
      tester.getBottomLeft(find.byType(UpdateCard)).dy,
      lessThanOrEqualTo(tester.getTopLeft(find.byType(AbacusView)).dy),
    );
    await tester.tap(find.byIcon(Icons.close));
    await settle(tester);
    expect(find.text(_ready), findsNothing);
    expect(play.completes, 0);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('starting exercises takes the offer away', (tester) async {
    final c = await open(tester);
    c.startExercises(const ExerciseSettings());
    await settle(tester);
    expect(find.text(_ready), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('opening a dialog takes the offer away', (tester) async {
    await open(tester);
    await tester.tap(find.byIcon(Icons.language));
    await settle(tester);
    expect(find.text(_ready), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
