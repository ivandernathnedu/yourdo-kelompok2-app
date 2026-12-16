import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'data/quest_repository.dart';
import 'screens/login_page.dart';
import 'screens/main_shell.dart';
import 'screens/splash_screen.dart';
import 'services/app_preferences_service.dart';
import 'services/auth_service.dart';
import 'services/connectivity_service.dart';
import 'services/post_interaction_service.dart';
import 'services/quest_history_service.dart';
import 'services/quest_randomizer.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AuthService.init();
  await QuestHistoryService.init();
  await PostInteractionService.init();
  await AppPreferencesService.init();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  PostInteractionService.syncAllFromFirestore();
  ConnectivityService.checkNow();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const YourDoApp(showSplash: true));
}

class YourDoApp extends StatefulWidget {
  const YourDoApp({
    super.key,
    this.repository = const QuestRepository(),
    this.randomizer,
    this.authService,
    this.startAuthenticated = false,
    this.showSplash = false,
  });

  final QuestRepository repository;
  final QuestRandomizer? randomizer;
  final AuthService? authService;
  final bool startAuthenticated;
  final bool showSplash;

  @override
  State<YourDoApp> createState() => _YourDoAppState();
}

class _YourDoAppState extends State<YourDoApp> {
  late bool _showSplash;

  @override
  void initState() {
    super.initState();
    _showSplash = widget.showSplash && !widget.startAuthenticated;
  }

  @override
  Widget build(BuildContext context) {
    final randomizer = widget.randomizer ?? QuestRandomizer();
    final authService = widget.authService ?? AuthService();

    Widget home;
    if (widget.startAuthenticated) {
      home = MainShell(
        repository: widget.repository,
        randomizer: randomizer,
        authService: authService,
      );
    } else if (_showSplash) {
      home = SplashScreen(
        onComplete: () {
          setState(() => _showSplash = false);
        },
      );
    } else {
      home = LoginPage(
        repository: widget.repository,
        randomizer: randomizer,
        authService: authService,
      );
    }

    return MaterialApp(
      title: 'YourDo',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      home: home,
      builder: (context, child) {
        return ColoredBox(
          color: AppColors.background,
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
