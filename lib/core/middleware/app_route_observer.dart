import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/widgets.dart';
import 'package:jigrotech/core/utils/loggr.dart';

class AppRouteObserver extends NavigatorObserver {
  AppRouteObserver({FirebaseAnalytics? analytics})
    : _analytics = analytics ?? FirebaseAnalytics.instance;

  final FirebaseAnalytics _analytics;

  String _nameOf(Route<dynamic>? route) {
    final name = route?.settings.name;
    if (name != null && name.isNotEmpty) return name;
    return route?.settings.toString() ?? 'unknown';
  }

  /// Firebase recommends cleaning route names so the dashboard stays readable.
  String _screenName(String routeName) {
    // "/product/123" -> "product_123"; strips slashes and leading 'RouteSettings'
    return routeName.replaceAll('/', '_').replaceAll(RegExp(r'^_'), '').trim();
  }

  Future<void> _logScreenView(Route<dynamic>? route) async {
    final name = _nameOf(route);
    if (name == 'unknown') return;

    // 1. Standard screen_view event (shows in Realtime + Screen reports)
    await _analytics.logScreenView(
      screenName: _screenName(name),
      screenClass: route?.runtimeType.toString() ?? 'unknown',
    );

    // 2. Optional: custom event if you want to filter by navigation type
    // await _analytics.logEvent(
    //   name: 'screen_navigation',
    //   parameters: {'route': name},
    // );
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    AppLogger.info(
      'Route pushed',
      category: LogCategory.app,
      context: {'route': _nameOf(route), 'previous': _nameOf(previousRoute)},
    );
    // Fire-and-forget — don't block navigation
    _logScreenView(route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    AppLogger.info(
      'Route popped',
      category: LogCategory.app,
      context: {'route': _nameOf(route), 'previous': _nameOf(previousRoute)},
    );
    // Re-log the screen that's now visible (optional but accurate)
    _logScreenView(previousRoute);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    AppLogger.info(
      'Route replaced',
      category: LogCategory.app,
      context: {'route': _nameOf(newRoute), 'previous': _nameOf(oldRoute)},
    );
    _logScreenView(newRoute);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    AppLogger.info(
      'Route removed',
      category: LogCategory.app,
      context: {'route': _nameOf(route), 'previous': _nameOf(previousRoute)},
    );
  }
}
