import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:play_update/play_update.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeBackend implements UpdateBackend {
  UpdateState state = const UpdateState();
  Object? checkError;
  void Function()? onCheck;
  bool acceptFlexible = true;
  int checks = 0, immediates = 0, flexibles = 0, completes = 0;

  @override
  Future<UpdateState> check() async {
    checks++;
    onCheck?.call();
    if (checkError != null) throw checkError!;
    return state;
  }

  @override
  Future<void> immediate() async => immediates++;

  @override
  Future<bool> flexible() async {
    flexibles++;
    return acceptFlexible;
  }

  @override
  Future<void> complete() async => completes++;
}

void main() {
  group('decide', () {
    const flex = UpdateState(
      available: true,
      flexibleAllowed: true,
      immediateAllowed: true,
    );

    test('nothing to do without an update', () {
      expect(
        decide(const UpdateState(), askedRecently: false),
        UpdateAction.none,
      );
    });

    test('a normal release is a flexible update', () {
      expect(decide(flex, askedRecently: false), UpdateAction.flexible);
    });

    test('a declined prompt stays quiet for a while', () {
      expect(decide(flex, askedRecently: true), UpdateAction.none);
    });

    test('priority 4 is immediate, but respects a recent no', () {
      const s = UpdateState(
        available: true,
        priority: 4,
        flexibleAllowed: true,
        immediateAllowed: true,
      );
      expect(decide(s, askedRecently: false), UpdateAction.immediate);
      expect(decide(s, askedRecently: true), UpdateAction.none);
    });

    test('priority 5 is asked every time, also when interrupted', () {
      const s = UpdateState(
        available: true,
        priority: 5,
        immediateAllowed: true,
      );
      expect(decide(s, askedRecently: true), UpdateAction.immediate);
      const left = UpdateState(
        inProgress: true,
        priority: 5,
        immediateAllowed: true,
      );
      expect(decide(left, askedRecently: true), UpdateAction.immediate);
    });

    test('a running flexible download is left alone', () {
      const s = UpdateState(
        inProgress: true,
        flexibleAllowed: true,
        immediateAllowed: true,
      );
      expect(decide(s, askedRecently: false), UpdateAction.none);
    });

    test('a finished download is offered for install', () {
      const s = UpdateState(inProgress: true, downloaded: true);
      expect(decide(s, askedRecently: true), UpdateAction.offerInstall);
    });

    test('high priority without immediate falls back to flexible', () {
      const s = UpdateState(
        available: true,
        priority: 5,
        flexibleAllowed: true,
      );
      expect(decide(s, askedRecently: false), UpdateAction.flexible);
    });
  });

  group('PlayUpdater', () {
    late FakeBackend play;
    late DateTime now;
    late int ready;
    var prompt = true;

    PlayUpdater make({bool enabled = true}) => PlayUpdater(
      onReady: () => ready++,
      canPrompt: () => prompt,
      backend: play,
      enabled: enabled,
      now: () => now,
    );

    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});
      play = FakeBackend();
      now = DateTime(2026, 12, 20, 9);
      ready = 0;
      prompt = true;
    });

    test('off outside Play release builds: never calls Play', () async {
      play.state = const UpdateState(available: true, flexibleAllowed: true);
      expect(await make(enabled: false).check(), UpdateAction.none);
      expect(play.checks, 0);
    });

    test('debug test runs are not enabled by default', () {
      expect(PlayUpdater(onReady: () {}).enabled, isFalse);
    });

    test('flexible: asks once, then offers the restart', () async {
      play.state = const UpdateState(available: true, flexibleAllowed: true);
      final u = make();
      expect(await u.check(), UpdateAction.flexible);
      await pumpEventQueue();
      expect(play.flexibles, 1);
      expect(ready, 1);

      // Same day, user said no or it is downloading: no second prompt.
      now = now.add(const Duration(hours: 2));
      expect(await u.check(), UpdateAction.none);
      expect(play.flexibles, 1);

      // Next day it is asked again.
      now = now.add(const Duration(days: 1));
      expect(await u.check(), UpdateAction.flexible);

      await u.install();
      expect(play.completes, 1);
    });

    test('a declined download does not offer a restart', () async {
      play.state = const UpdateState(available: true, flexibleAllowed: true);
      play.acceptFlexible = false;
      await make().check();
      await pumpEventQueue();
      expect(ready, 0);
    });

    test('the no is remembered across app starts', () async {
      play.state = const UpdateState(available: true, flexibleAllowed: true);
      await make().check();
      now = now.add(const Duration(hours: 3));
      expect(await make().check(), UpdateAction.none);
    });

    test('downloaded update is offered at every check', () async {
      play.state = const UpdateState(downloaded: true);
      final u = make();
      await u.check();
      now = now.add(const Duration(minutes: 5));
      await u.check();
      expect(ready, 2);
    });

    test('checks right after a resume are skipped', () async {
      final u = make();
      await u.check();
      now = now.add(const Duration(seconds: 20));
      await u.check();
      expect(play.checks, 1);
      await u.check(force: true);
      expect(play.checks, 2);
    });

    test('nothing happens while the user must not be interrupted', () async {
      play.state = const UpdateState(
        available: true,
        priority: 5,
        immediateAllowed: true,
      );
      prompt = false;
      final u = make();
      expect(await u.check(), UpdateAction.none);
      expect(play.checks, 0);
      prompt = true;
      expect(await u.check(), UpdateAction.immediate);
      expect(play.immediates, 1);
    });

    test('no prompt if the user moved on while Play answered', () async {
      play.state = const UpdateState(available: true, flexibleAllowed: true);
      play.onCheck = () => prompt = false;
      expect(await make().check(), UpdateAction.none);
      expect(play.flexibles, 0);
    });

    test('errors from Play (not installed from Play) are swallowed', () async {
      play.checkError = PlatformException(
        code: 'TASK_FAILURE',
        message: 'Install Error(-10)',
      );
      expect(await make().check(), UpdateAction.none);
    });
  });
}
