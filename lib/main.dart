import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:foggo/screens/workspace_screen.dart';
import 'package:foggo/theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FoggoApp());
}

class FoggoApp extends StatelessWidget {
  const FoggoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FOGGO',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.dark,
      scrollBehavior: const _FoggoWebScrollBehavior(),
      builder: (context, child) {
        final mediaQuery = MediaQuery.of(context);
        return MediaQuery(
          data: mediaQuery.copyWith(
            textScaler: mediaQuery.textScaler.clamp(
              minScaleFactor: 0.85,
              maxScaleFactor: 1.35,
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const WorkspaceScreen(),
    );
  }
}

class _FoggoWebScrollBehavior extends MaterialScrollBehavior {
  const _FoggoWebScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
        PointerDeviceKind.unknown,
      };
}