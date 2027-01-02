import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import '../ui/nyan_app_keys.dart';
import '../../modules/bookshelf/home_screen.dart';
import '../../modules/reader/reader_page.dart';
import '../../modules/home/splash_page.dart';
import '../../modules/admin/admin_panel.dart';

// 全局唯一的 Router 配置
final appRouter = GoRouter(
  navigatorKey: nyanRootNavigatorKey,
  initialLocation: '/splash',
  // MainActivity is exported, so any app could name the first page through the
  // launch intent's "route" extra and skip the private shelf's PIN.
  overridePlatformDefaultLocation: true,
  routes: [
    GoRoute(
      path: '/splash',
      builder: (context, state) => const SplashPage(),
    ),
    GoRoute(
      path: '/',
      // On the bottom page the router leaves the app without asking a PopScope.
      onExit: HomeScreen.mayLeave,
      builder: (context, state) => const HomeScreen(),
    ),
    GoRoute(
      path: '/reader/:bookId',
      builder: (context, state) {
        final bookId = state.pathParameters['bookId']!;
        return ReaderPage(bookId: bookId);
      },
    ),
    // The panel can unlock the private shelf without its PIN.
    if (kDebugMode)
      GoRoute(
        path: '/admin',
        builder: (context, state) => const AdminPanel(),
      ),
  ],
);
