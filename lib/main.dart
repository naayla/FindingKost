import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'providers/app_state.dart';
import 'providers/chatbot_provider.dart';
import 'screens/welcome_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await dotenv.load(fileName: '.env');

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const FindingKostApp());
}

class FindingKostApp extends StatelessWidget {
  const FindingKostApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppState()),
        ChangeNotifierProvider(create: (_) => ChatbotProvider()),
      ],
      child: const _FindingKostAppView(),
    );
  }
}

class _FindingKostAppView extends StatelessWidget {
  const _FindingKostAppView();

  @override
  Widget build(BuildContext context) {
    final isDarkMode = context.select<AppState, bool>((s) => s.isDarkMode);

    final lightColors = ColorScheme.fromSeed(
      seedColor: const Color(0xFF286355),
      brightness: Brightness.light,
      surface: const Color(0xFFF8F7F3),
    ).copyWith(
      primary: const Color(0xFF286355),
      secondary: const Color(0xFFB76E4A),
      tertiary: const Color(0xFFC79B56),
    );

    final darkColors = ColorScheme.fromSeed(
      seedColor: const Color(0xFF8BC4AD),
      brightness: Brightness.dark,
      surface: const Color(0xFF141B18),
    ).copyWith(
      primary: const Color(0xFF8BC4AD),
      secondary: const Color(0xFFE0A17E),
      tertiary: const Color(0xFFE1BD75),
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Finding Kost',
      theme: buildTheme(lightColors),
      darkTheme: buildTheme(darkColors),
      themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: const WelcomeScreen(),
    );
  }
}

ThemeData buildTheme(ColorScheme colors) {
  return ThemeData(
    useMaterial3: true,
    colorScheme: colors,
    scaffoldBackgroundColor: colors.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.surfaceContainerHighest.withValues(alpha: 0.45),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: colors.primary, width: 1.4),
      ),
    ),
    cardTheme: CardThemeData(
      color: colors.surfaceContainerLow,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );
}