/// Newer versions from Google Play, offered inside the app (Play In-App
/// Updates), so that a phone does not wait for the store's own
/// auto-update, which runs only when the phone is idle, charging and on
/// Wi-Fi.
///
/// Works only in an Android release build that Play installed (the
/// internal testing track included). Anywhere else Play answers with an
/// error, which is ignored. Play talks to the app through the Play Store
/// app on the phone, so the app needs no INTERNET permission.
///
/// Copied from mgubko/Calculus (packages/play_update); keep the two in step.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:in_app_update/in_app_update.dart' as iau;
import 'package:shared_preferences/shared_preferences.dart';

/// What Play says about the installed app.
@immutable
class UpdateState {
  const UpdateState({
    this.available = false,
    this.inProgress = false,
    this.downloaded = false,
    this.priority = 0,
    this.immediateAllowed = false,
    this.flexibleAllowed = false,
  });

  /// A newer version is on the app's track.
  final bool available;

  /// An update this app started is still running (a download, or an
  /// immediate update the user left).
  final bool inProgress;

  /// A flexible update is downloaded and waits to be installed.
  final bool downloaded;

  /// 0..5, set per release when it is uploaded (deploy-play.yml input
  /// update_priority). 0 = no rush.
  final int priority;

  final bool immediateAllowed;
  final bool flexibleAllowed;
}

enum UpdateAction {
  none,

  /// Play's full-screen update; the app restarts when it is done.
  immediate,

  /// Play asks the user, then downloads while the app keeps working.
  flexible,

  /// The download is done: offer to restart into the new version.
  offerInstall,
}

/// From this priority on a release is offered as an immediate update. If
/// the user cancels, it is asked again after [PlayUpdater.askEvery].
const urgentPriority = 4;

/// From this priority on the immediate update is asked at every start and
/// return to the app until it is installed.
const blockingPriority = 5;

/// What to do with [s]. [askedRecently]: the user saw an update prompt
/// less than [PlayUpdater.askEvery] ago.
UpdateAction decide(UpdateState s, {required bool askedRecently}) {
  if (s.downloaded) return UpdateAction.offerInstall;
  final blocking = s.immediateAllowed && s.priority >= blockingPriority;
  if (s.inProgress) {
    // A flexible download carries on by itself; an immediate update the
    // user walked away from is picked up again only if it must be.
    return blocking ? UpdateAction.immediate : UpdateAction.none;
  }
  if (!s.available) return UpdateAction.none;
  if (blocking) return UpdateAction.immediate;
  if (askedRecently) return UpdateAction.none;
  if (s.immediateAllowed && s.priority >= urgentPriority) {
    return UpdateAction.immediate;
  }
  if (s.flexibleAllowed) return UpdateAction.flexible;
  if (s.immediateAllowed) return UpdateAction.immediate;
  return UpdateAction.none;
}

/// The calls to Play. Replaced by a fake in tests.
abstract class UpdateBackend {
  Future<UpdateState> check();

  /// Completes when the user leaves Play's screen (normally the app has
  /// been restarted by then).
  Future<void> immediate();

  /// True once the download is done; false if the user said no.
  Future<bool> flexible();

  /// Installs the downloaded update and restarts the app.
  Future<void> complete();
}

class PlayBackend implements UpdateBackend {
  const PlayBackend();

  @override
  Future<UpdateState> check() async {
    final i = await iau.InAppUpdate.checkForUpdate();
    return UpdateState(
      available: i.updateAvailability == iau.UpdateAvailability.updateAvailable,
      inProgress:
          i.updateAvailability ==
          iau.UpdateAvailability.developerTriggeredUpdateInProgress,
      downloaded: i.installStatus == iau.InstallStatus.downloaded,
      priority: i.updatePriority,
      immediateAllowed: i.immediateUpdateAllowed,
      flexibleAllowed: i.flexibleUpdateAllowed,
    );
  }

  @override
  Future<void> immediate() => iau.InAppUpdate.performImmediateUpdate();

  @override
  Future<bool> flexible() async =>
      await iau.InAppUpdate.startFlexibleUpdate() ==
      iau.AppUpdateResult.success;

  @override
  Future<void> complete() => iau.InAppUpdate.completeFlexibleUpdate();
}

/// Checks Play when the app starts and whenever it comes back to the
/// foreground, and runs what [decide] says.
class PlayUpdater with WidgetsBindingObserver {
  PlayUpdater({
    required this.onReady,
    this.canPrompt,
    UpdateBackend? backend,
    bool? enabled,
    DateTime Function()? now,
    this.askEvery = const Duration(days: 1),
    this.checkEvery = const Duration(minutes: 1),
  }) : backend = backend ?? const PlayBackend(),
       enabled =
           enabled ??
           (!kIsWeb &&
               kReleaseMode &&
               defaultTargetPlatform == TargetPlatform.android),
       _now = now ?? DateTime.now;

  /// Called when a downloaded update waits for [install]: show the user a
  /// "restart" button. Called again at later checks while it still waits.
  final VoidCallback onReady;

  /// False while the user must not be interrupted (the child is in a
  /// lesson). Nothing is checked then; call [check] when it is over.
  final bool Function()? canPrompt;

  final UpdateBackend backend;
  final bool enabled;
  final DateTime Function() _now;

  /// How long a declined prompt stays quiet.
  final Duration askEvery;

  /// Checks closer together than this are skipped (resuming after the
  /// camera or the photo picker).
  final Duration checkEvery;

  static const askedKey = 'play_update.asked_at';

  bool _busy = false;
  bool _downloading = false;
  DateTime? _lastCheck;

  /// Starts watching the app's lifecycle and checks once after the first
  /// frame.
  void start() {
    if (!enabled) return;
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => check());
  }

  void dispose() => WidgetsBinding.instance.removeObserver(this);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) check();
  }

  /// Asks Play and acts on the answer. Never throws.
  Future<UpdateAction> check({bool force = false}) async {
    if (!enabled || _busy) return UpdateAction.none;
    if (canPrompt != null && !canPrompt!()) return UpdateAction.none;
    final t = _now();
    if (!force &&
        _lastCheck != null &&
        t.difference(_lastCheck!) < checkEvery) {
      return UpdateAction.none;
    }
    _busy = true;
    _lastCheck = t;
    try {
      final s = await backend.check();
      final prefs = await SharedPreferences.getInstance();
      final askedAt = prefs.getInt(askedKey);
      final asked =
          askedAt != null &&
          t.difference(DateTime.fromMillisecondsSinceEpoch(askedAt)) < askEvery;
      var action = decide(s, askedRecently: asked);
      if (action == UpdateAction.flexible && _downloading) {
        action = UpdateAction.none;
      }
      // The user may have moved on while Play answered.
      if (canPrompt != null && !canPrompt!()) action = UpdateAction.none;
      switch (action) {
        case UpdateAction.offerInstall:
          onReady();
        case UpdateAction.immediate:
          await prefs.setInt(askedKey, t.millisecondsSinceEpoch);
          await backend.immediate();
        case UpdateAction.flexible:
          await prefs.setInt(askedKey, t.millisecondsSinceEpoch);
          unawaited(_download());
        case UpdateAction.none:
          break;
      }
      return action;
    } catch (_) {
      // Not installed from Play, no Play Store, offline, user said no.
      return UpdateAction.none;
    } finally {
      _busy = false;
    }
  }

  Future<void> _download() async {
    _downloading = true;
    try {
      if (await backend.flexible()) {
        if (canPrompt == null || canPrompt!()) onReady();
      }
    } catch (_) {
      // The user said no, or the download failed: ask again another day.
    } finally {
      _downloading = false;
    }
  }

  /// Installs the downloaded update; the app restarts into it.
  Future<void> install() async {
    try {
      await backend.complete();
    } catch (_) {}
  }
}
