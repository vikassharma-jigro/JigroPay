import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:screen_protector/screen_protector.dart';

import 'app.dart';
import 'core/cache/hive_cache_service.dart';
import 'core/services/notification_service.dart';
import 'core/services/storage_service.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  //. Firebase Crashlytics
  await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(
    !kDebugMode,
  );

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    FirebaseCrashlytics.instance.recordFlutterError(details);
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    return true; // Prevents app crash in some cases; keep if you want custom handling
  };

  //. Initialize Hive
  try {
    await Hive.initFlutter();
    await HiveCacheService.instance.initialize();
  } catch (e, stackTrace) {
    debugPrint('Hive initialization failed: $e');
    FirebaseCrashlytics.instance.recordError(e, stackTrace);
  }

  // Initialize secure storage service
  await StorageService.init();

  //. Initialize env
  await dotenv.load(fileName: ".env");

  await NotificationService.initialize();

  //. Screen Screenshot Protection
  await ScreenProtector.preventScreenshotOn();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
    ),
  );

  runApp(const JigroPayApp());
}
