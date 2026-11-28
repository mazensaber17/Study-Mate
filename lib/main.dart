import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:graduation_project/ui/app_routes.dart';
import 'package:graduation_project/utils/app_config.dart';
import 'package:graduation_project/utils/local_storage.dart';
import 'package:graduation_project/utils/app_theme.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'utils/my_bloc_observer.dart';
import 'utils/theme_controller.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();
  await AppLocalStorage.initialize();
  await ThemeController.instance.initialize();

  try {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabaseAnonKey,
    );
  } catch (_) {
    // Already initialized or mocked in test environment
  }

  Bloc.observer = MyBlocObserver();

  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('ar')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      child: const StudyMateApp(),
    ),
  );
}

class StudyMateApp extends StatelessWidget {
  const StudyMateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeController.instance,
      builder: (context, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'StudyMate',
          localizationsDelegates: context.localizationDelegates,
          supportedLocales: context.supportedLocales,
          locale: context.locale,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: ThemeController.instance.themeMode,
          themeAnimationDuration: const Duration(milliseconds: 320),
          themeAnimationCurve: Curves.easeInOutCubic,
          initialRoute: AppRoutes.splash,
          onGenerateRoute: AppRoutes.onGenerateRoute,
          builder: (context, child) => _LocaleFadeTransition(
            locale: context.locale,
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
    );
  }
}

/// Fades locale changes without replacing the navigator or its route stack.
class _LocaleFadeTransition extends StatefulWidget {
  const _LocaleFadeTransition({required this.locale, required this.child});

  final Locale locale;
  final Widget child;

  @override
  State<_LocaleFadeTransition> createState() => _LocaleFadeTransitionState();
}

class _LocaleFadeTransitionState extends State<_LocaleFadeTransition>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Locale _previousLocale;

  @override
  void initState() {
    super.initState();
    _previousLocale = widget.locale;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      value: 1,
    );
  }

  @override
  void didUpdateWidget(covariant _LocaleFadeTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.locale != _previousLocale) {
      _previousLocale = widget.locale;
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
      ),
      child: widget.child,
    );
  }
}
