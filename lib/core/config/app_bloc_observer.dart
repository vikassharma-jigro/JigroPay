import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jigrotech/core/utils/loggr.dart';

/// Centralized observer for all Bloc/Cubit instances.
/// Logs state transitions and errors for debugging and analytics.
class AppBlocObserver extends BlocObserver {
  @override
  void onCreate(BlocBase<dynamic> bloc) {
    super.onCreate(bloc);
    AppLogger.info('[Bloc] Created: ${bloc.runtimeType}');
  }

  @override
  void onChange(BlocBase<dynamic> bloc, Change<dynamic> change) {
    super.onChange(bloc, change);
    AppLogger.info(
      '[Bloc] ${bloc.runtimeType} | '
      '${change.currentState.runtimeType} → ${change.nextState.runtimeType}',
    );
  }

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    super.onError(bloc, error, stackTrace);
    AppLogger.error(
      '[Bloc] ${bloc.runtimeType} ERROR: $error',
      error: error,
      stackTrace: stackTrace,
    );
  }

  @override
  void onClose(BlocBase<dynamic> bloc) {
    super.onClose(bloc);
    AppLogger.info('[Bloc] Closed: ${bloc.runtimeType}');
  }
}
