import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'providers/theme_provider.dart';
import 'providers/trip_provider.dart';
import 'screens/splash_screen.dart';
import 'screens/trip_list_screen.dart';
import 'services/database_helper.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final themeProvider = ThemeProvider();
  await themeProvider.loadTheme();
  runApp(
    TravelPlannerApp(
      themeProvider: themeProvider,
      showSplash: true,
    ),
  );
}

class TravelPlannerApp extends StatelessWidget {
  final DatabaseHelper? databaseHelper;
  final ThemeProvider? themeProvider;
  final bool showSplash;
  final Duration splashDuration;

  const TravelPlannerApp({
    super.key,
    this.databaseHelper,
    this.themeProvider,
    this.showSplash = false,
    this.splashDuration = const Duration(milliseconds: 900),
  });

  @override
  Widget build(BuildContext context) {
    final db = databaseHelper ?? DatabaseHelper.instance;
    return MultiProvider(
      providers: [
        if (themeProvider != null)
          ChangeNotifierProvider<ThemeProvider>.value(value: themeProvider!)
        else
          ChangeNotifierProvider<ThemeProvider>(
            create: (_) => ThemeProvider(db: db),
          ),
        ChangeNotifierProvider<TripProvider>(
          create: (_) => TripProvider(db: db),
        ),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, theme, _) {
          return MaterialApp(
            title: 'Rencana Wisata',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: theme.themeMode,
            home: showSplash
                ? SplashScreen(minDisplayDuration: splashDuration)
                : const TripListScreen(),
          );
        },
      ),
    );
  }
}
