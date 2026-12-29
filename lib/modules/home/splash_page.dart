import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/theme_presets.dart';
import '../bookshelf/bookshelf_view_model_provider.dart';

class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({super.key});

  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage> {
  /// Services are ready before this page shows, so nothing is waited for: just
  /// long enough for the picture to read as a greeting and not as a flicker.
  static const _shown = Duration(milliseconds: 500);

  @override
  void initState() {
    super.initState();
    // Creating the view model starts reading the shelf behind the splash.
    ref.read(bookshelfViewModelRpProvider);
    Future.delayed(_shown, () {
      if (mounted) context.go('/');
    });
  }

  @override
  Widget build(BuildContext context) {
    final nyan = resolveNyanTheme(Theme.of(context));
    final splashAsset = nyan.brightness == Brightness.dark
        ? 'assets/images/splash_screen_dark.png'
        : 'assets/images/splash_screen.png';

    return Scaffold(
      backgroundColor: nyan.background,
      body: Center(
        child: Image.asset(
          splashAsset,
          width: double.infinity,
          height: double.infinity,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}
