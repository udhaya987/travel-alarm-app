import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'screens/splash/splash_screen.dart';
import 'state/app_state.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: AppColors.background,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: AppColors.background,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const TravelAlarmApp());
}

class TravelAlarmApp extends StatelessWidget {
  const TravelAlarmApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppState(),
      child: Consumer<AppState>(
        builder: (context, state, _) {
          return MaterialApp(
            title: 'DestAlert',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.buildLightTheme(state.settings.themeColorKey),
            builder: (context, child) {
              final mq = MediaQuery.of(context);
              final systemScale = mq.textScaler.scale(1.0);
              final effectiveScale =
                  (systemScale * state.settings.fontScale).clamp(0.8, 2.2);
              return MediaQuery(
                data: mq.copyWith(
                  textScaler: TextScaler.linear(effectiveScale),
                ),
                child: child ?? const SizedBox.shrink(),
              );
            },
            home: const SplashScreen(),
          );
        },
      ),
    );
  }
}
