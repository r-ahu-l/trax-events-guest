import 'dart:async';

import 'package:get/get.dart';
import 'package:trax_guest_portal/controller/global_controllers/guest_controllers/guest_session_controller.dart';
import 'package:trax_guest_portal/utils/navigation/app_routes.dart';
import 'package:trax_guest_portal/utils/navigation/navigation_keys.dart';
import 'package:trax_guest_portal/utils/navigation/routes.dart';
import 'package:trax_guest_portal/widgets/dialogs/dialogs.dart';

class InactivityController extends GetxController {
  InactivityController({
    Duration timeout = const Duration(minutes: 30),
    Duration warningOffset = const Duration(minutes: 5),
    bool showWarningPopup = true,
  })  : _timeout = timeout,
        _warningOffset = warningOffset,
        _showWarningPopup = showWarningPopup;

  final GuestSessionController _guestSession =
      Get.find<GuestSessionController>();
  final Duration _timeout;
  final Duration _warningOffset;
  final bool _showWarningPopup;
  final Duration _activityDebounce = const Duration(seconds: 1);

  Timer? _logoutTimer;
  Timer? _warningTimer;
  Worker? _sessionStateWorker;
  DateTime? _lastActivityAt;
  bool _warningDialogOpen = false;
  bool _logoutInProgress = false;

  bool get _hasActiveSession =>
      _guestSession.isAuthenticated && !_guestSession.isInitializing.value;

  bool get _warningsEnabled =>
      _showWarningPopup &&
      _warningOffset > Duration.zero &&
      _warningOffset < _timeout;

  bool get _shouldTrackSession => _hasActiveSession && !_logoutInProgress;

  @override
  void onInit() {
    super.onInit();

    _sessionStateWorker = everAll(
      [
        _guestSession.guest,
        _guestSession.event,
        _guestSession.isInitializing,
      ],
      (_) => _syncTrackingState(),
    );

    _syncTrackingState(forceReset: true);
  }

  @override
  void onClose() {
    _sessionStateWorker?.dispose();
    _clearTimers();
    super.onClose();
  }

  void registerActivity({bool force = false}) {
    if (!_shouldTrackSession || _warningDialogOpen) {
      return;
    }

    final now = DateTime.now();
    if (!force &&
        _lastActivityAt != null &&
        now.difference(_lastActivityAt!) < _activityDebounce) {
      return;
    }

    _lastActivityAt = now;
    _scheduleTimers();
  }

  void staySignedInFromWarning() {
    _warningDialogOpen = false;
    registerActivity(force: true);
  }

  Future<void> logoutDueToInactivity() async {
    if (_logoutInProgress) {
      return;
    }

    _logoutInProgress = true;
    _dismissWarningDialogIfNeeded();
    _clearTimers();

    try {
      await _guestSession.clearSession();
    } finally {
      _logoutInProgress = false;
    }

    final context = rootNavigatorKey.currentContext;
    if (context != null && context.mounted) {
      pushAndRemoveAllRoute(AppRoute.guestLogin, context);
    }
  }

  void _syncTrackingState({bool forceReset = false}) {
    if (!_shouldTrackSession) {
      _dismissWarningDialogIfNeeded();
      _clearTimers();
      _lastActivityAt = null;
      return;
    }

    if (forceReset || _logoutTimer == null) {
      registerActivity(force: true);
    }
  }

  void _scheduleTimers() {
    _clearTimers();

    if (_warningsEnabled) {
      final warningDelay = _timeout - _warningOffset;
      _warningTimer = Timer(warningDelay, _showWarningDialog);
    }

    _logoutTimer = Timer(_timeout, () {
      unawaited(logoutDueToInactivity());
    });
  }

  void _showWarningDialog() {
    if (!_shouldTrackSession || _warningDialogOpen) {
      return;
    }

    final context = rootNavigatorKey.currentContext;
    if (context == null || !context.mounted) {
      return;
    }

    _warningDialogOpen = true;

    Dialogs.showInactivityWarningDialog(
      context,
      remaining: _warningOffset,
      onStaySignedIn: staySignedInFromWarning,
      onLogoutNow: () {
        unawaited(logoutDueToInactivity());
      },
    ).whenComplete(() {
      _warningDialogOpen = false;
    });
  }

  void _dismissWarningDialogIfNeeded() {
    if (!_warningDialogOpen) {
      return;
    }

    _warningDialogOpen = false;
    final navigator = rootNavigatorKey.currentState;
    if (navigator != null && navigator.canPop()) {
      navigator.pop();
    }
  }

  void _clearTimers() {
    _warningTimer?.cancel();
    _warningTimer = null;
    _logoutTimer?.cancel();
    _logoutTimer = null;
  }
}
