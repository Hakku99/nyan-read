import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';

import 'biometric_service.dart';
import 'database_service.dart';
import 'pin_service.dart';
import 'privacy_screen_service.dart';
import 'feature_manager.dart';
import 'reader_preferences_service.dart';
import 'bookshelf_preferences_service.dart';
import '../theme/theme_manager.dart';
import '../utils/book_cover_store.dart';
import '../utils/own_book_covers.dart';
import '../../modules/bookshelf/epub_cover_extractor.dart';
import 'language_manager.dart';
import 'backup_recovery_service.dart';
import 'reading_reminder_service.dart';
import 'signature_backfill_service.dart';

final getIt = GetIt.instance;

Future<void> setupServiceLocator() async {
  if (getIt.isRegistered<DatabaseService>()) {
    return;
  }

  await BookCoverStore.initialize();
  OwnBookCovers.extractor = extractEpubCoverAsJpegFromFile;

  // 1. Core Data & Infrastructure Layer
  debugPrint('--- [DI] 1. 开始注册 DatabaseService ---');
  getIt.registerSingletonAsync<DatabaseService>(() async {
    debugPrint('--- [DI] 1.1 正在初始化 DatabaseService 实例 ---');
    final service = DatabaseService();
    await service.database; // warm up db
    debugPrint('--- [DI] 1.2 DatabaseService 初始化完成 ---');
    return service;
  });

  // 2. Persistent Preferences/Cache Layer
  debugPrint('--- [DI] 2. 开始注册 ReaderPreferencesService ---');
  getIt.registerSingletonAsync<ReaderPreferencesService>(() async {
    debugPrint('--- [DI] 2.1 正在初始化 ReaderPreferencesService 实例 ---');
    final service = ReaderPreferencesService();
    await service.initialize();
    debugPrint('--- [DI] 2.2 ReaderPreferencesService 初始化完成 ---');
    return service;
  });

  debugPrint('--- [DI] 3. 开始注册 BookshelfPreferencesService ---');
  getIt.registerSingletonAsync<BookshelfPreferencesService>(() async {
    debugPrint('--- [DI] 3.1 正在初始化 BookshelfPreferencesService 实例 ---');
    final service = BookshelfPreferencesService();
    await service.initialize();
    debugPrint('--- [DI] 3.2 BookshelfPreferencesService 初始化完成 ---');
    return service;
  });

  // 3. Application State & Controllers Layer
  debugPrint('--- [DI] 101. 正在装载 FeatureManager ---');
  getIt.registerSingletonAsync<FeatureManager>(() async {
    final service = FeatureManager();
    await service.init();
    return service;
  });

  debugPrint('--- [DI] 102. 正在装载 ThemeManager ---');
  getIt.registerSingletonAsync<ThemeManager>(() async {
    final service = ThemeManager();
    await service.init();
    return service;
  });

  debugPrint('--- [DI] 103. 正在装载 LanguageManager ---');
  getIt.registerSingletonAsync<LanguageManager>(() async {
    final service = LanguageManager();
    await service.init();
    return service;
  });

  debugPrint('--- [DI] 103.1 正在装载 ReadingReminderService ---');
  getIt.registerSingletonAsync<ReadingReminderService>(() async {
    final service = ReadingReminderService();
    await service.init();
    return service;
  });

  debugPrint('--- [DI] 104. 正在装载 BackupRecoveryService (末日地堡系统) ---');
  getIt.registerSingletonAsync<BackupRecoveryService>(() async {
    final service = BackupRecoveryService(
      await getIt.getAsync<DatabaseService>(),
      await getIt.getAsync<ReaderPreferencesService>(),
    )..init();
    return service;
  },
      // DatabaseService must be ready before the backup system can arm.
      dependsOn: [DatabaseService, ReaderPreferencesService]);

  // Wait for async services to be ready.
  debugPrint('--- [DI] 99. 开始等待 getIt.allReady() ---');
  await getIt.allReady();
  debugPrint('--- [DI] 100. 所有异步依赖装载完毕！ ---');

  final backupService = getIt<BackupRecoveryService>();

  // Register SignatureBackfillService with constructor injection via get_it.
  getIt.registerSingleton<SignatureBackfillService>(
    SignatureBackfillService(getIt<DatabaseService>()),
  );

  // 🛡️ 错峰出行：启动全局沙盒清道夫 (Fire-and-Forget)
  // 延迟 5 秒，避开核心的 SQLite 初始化与首屏渲染 I/O 抢夺
  Future.delayed(const Duration(seconds: 5), () {
    backupService.runCacheScavenger();
  });

  // Background signature backfill: fires 15s after startup to avoid cold-start I/O racing.
  getIt<SignatureBackfillService>().scheduleBackfill();

  getIt.registerSingleton<BiometricService>(BiometricService());
  getIt.registerSingleton<PinService>(PinService());
  getIt.registerSingleton<PrivacyScreenService>(PrivacyScreenService());
  // PrivacyLockService is deliberately NOT registered here: it pushes
  // Presentation overlays, so core must not import it (§3.2 layer matrix,
  // review #12). Its provider lives in modules/privacy with the class.

  debugPrint('--- [DI] 105. 同步服务装载完毕！ ---');
}
