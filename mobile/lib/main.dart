import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/accessibility/accessibility_controller.dart';
import 'core/database/local_database.dart';
import 'core/localization/localization_service.dart';
import 'core/network/api_client.dart';
import 'core/notifications/notification_service.dart';
import 'core/sync/sync_engine.dart';
import 'core/theme/app_theme.dart';
import 'core/voice/voice_service.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/signup_screen.dart';
import 'features/auth/splash_screen.dart';
import 'features/auth/welcome_screen.dart';
import 'features/caregiver/caregiver_mobile_home_screen.dart';
import 'features/chatbot/chatbot_screen.dart';
import 'features/family/family_screen.dart';
import 'features/games/auditory_recall/auditory_recall_screen.dart';
import 'features/games/family_guess/family_guess_screen.dart';
import 'features/games/games_hub_screen.dart';
import 'features/games/memory_match/memory_match_screen.dart';
import 'features/games/word_puzzle/word_puzzle_screen.dart';
import 'features/home/patient_home_screen.dart';
import 'features/medicines/medicines_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/tasks/tasks_screen.dart';
import 'models/user_model.dart';
import 'repositories/auth_repository.dart';
import 'repositories/family_repository.dart';
import 'repositories/game_repository.dart';
import 'repositories/medicine_repository.dart';
import 'repositories/task_repository.dart';
import 'services/chatbot_service.dart';
import 'services/dda_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SmritiNerApp());
}

class SmritiNerApp extends StatefulWidget {
  const SmritiNerApp({super.key});

  @override
  State<SmritiNerApp> createState() => _SmritiNerAppState();
}

class _SmritiNerAppState extends State<SmritiNerApp> {
  final _accessibility = AccessibilityController();
  final _localization = LocalizationService();
  final _localDb = LocalDatabase();
  final _apiClient = ApiClient();
  final _voiceService = VoiceService();
  final _notificationService = NotificationService();
  final _ddaService = DdaService();
  final _chatbotService = ChatbotService();

  late final SyncEngine _syncEngine = SyncEngine(localDb: _localDb, apiClient: _apiClient);
  late final AuthRepository _authRepo = AuthRepository(localDb: _localDb, apiClient: _apiClient);
  late final FamilyRepository _familyRepo = FamilyRepository(localDb: _localDb, syncEngine: _syncEngine);
  late final MedicineRepository _medRepo = MedicineRepository(
    localDb: _localDb,
    syncEngine: _syncEngine,
    notifications: _notificationService,
  );
  late final TaskRepository _taskRepo = TaskRepository(
    localDb: _localDb,
    syncEngine: _syncEngine,
    notifications: _notificationService,
  );
  late final GameRepository _gameRepo = GameRepository(
    localDb: _localDb,
    syncEngine: _syncEngine,
    ddaService: _ddaService,
  );

  final _navKey = GlobalKey<NavigatorState>();
  UserModel? _currentUser;

  Future<void> _bootstrap() async {
    await _localization.loadPack('en');
    await _notificationService.init();
    final restored = await _authRepo.restoreSession();
    if (restored != null) {
      _accessibility.setLanguage(restored.preferredLanguage);
      await _localization.loadPack(restored.preferredLanguage);
      _currentUser = restored;
      _syncEngine.syncPending(patientId: restored.patientId);
      _navKey.currentState?.pushReplacement(_routeForUser(restored));
    } else {
      _navKey.currentState?.pushReplacement(
        MaterialPageRoute(
          builder: (_) => WelcomeScreen(
            localization: _localization,
            onLogin: () => _navKey.currentState?.push(
              MaterialPageRoute(
                builder: (_) => LoginScreen(authRepository: _authRepo, onSuccess: _onAuthenticated),
              ),
            ),
            onSignup: () => _navKey.currentState?.push(
              MaterialPageRoute(
                builder: (_) => RoleSelectScreen(
                  onRoleChosen: (role) => _navKey.currentState?.push(
                    MaterialPageRoute(
                      builder: (_) => SignupScreen(
                        role: role,
                        authRepository: _authRepo,
                        onSuccess: _onAuthenticated,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
  }

  void _onAuthenticated(UserModel user) {
    setState(() => _currentUser = user);
    _accessibility.setLanguage(user.preferredLanguage);
    _localization.loadPack(user.preferredLanguage);
    _navKey.currentState?.pushAndRemoveUntil(_routeForUser(user), (_) => false);
  }

  Future<void> _logout() async {
    await _authRepo.logout();
    setState(() => _currentUser = null);
    _navKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => WelcomeScreen(
          localization: _localization,
          onLogin: () => _navKey.currentState?.push(
            MaterialPageRoute(
              builder: (_) => LoginScreen(authRepository: _authRepo, onSuccess: _onAuthenticated),
            ),
          ),
          onSignup: () => _navKey.currentState?.push(
            MaterialPageRoute(
              builder: (_) => RoleSelectScreen(
                onRoleChosen: (role) => _navKey.currentState?.push(
                  MaterialPageRoute(
                    builder: (_) => SignupScreen(
                      role: role,
                      authRepository: _authRepo,
                      onSuccess: _onAuthenticated,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      (_) => false,
    );
  }

  MaterialPageRoute<void> _routeForUser(UserModel user) {
    if (user.role == 'caretaker') {
      return MaterialPageRoute(
        builder: (_) => CaregiverMobileHomeScreen(
          user: user,
          apiClient: _apiClient,
          onLogout: _logout,
        ),
      );
    }
    final pid = user.patientId ?? user.id;
    return MaterialPageRoute(
      builder: (_) => PatientHomeScreen(
        user: user,
        localization: _localization,
        accessibility: _accessibility,
        voiceService: _voiceService,
        medicineRepo: _medRepo,
        taskRepo: _taskRepo,
        syncEngine: _syncEngine,
        onOpenGames: () => _navKey.currentState?.push(
          MaterialPageRoute(
            builder: (_) => GamesHubScreen(
              localization: _localization,
              onWordPuzzle: () => _navKey.currentState?.push(
                MaterialPageRoute(
                  builder: (_) => WordPuzzleScreen(
                    patientId: pid,
                    gameRepo: _gameRepo,
                    accessibility: _accessibility,
                    voiceService: _voiceService,
                  ),
                ),
              ),
              onFamilyGuess: () => _navKey.currentState?.push(
                MaterialPageRoute(
                  builder: (_) => FamilyGuessScreen(
                    patientId: pid,
                    familyRepo: _familyRepo,
                    gameRepo: _gameRepo,
                    accessibility: _accessibility,
                    voiceService: _voiceService,
                  ),
                ),
              ),
              onMemoryMatch: () => _navKey.currentState?.push(
                MaterialPageRoute(
                  builder: (_) => MemoryMatchScreen(
                    patientId: pid,
                    gameRepo: _gameRepo,
                    accessibility: _accessibility,
                  ),
                ),
              ),
              onAuditoryRecall: () => _navKey.currentState?.push(
                MaterialPageRoute(
                  builder: (_) => AuditoryRecallScreen(
                    patientId: pid,
                    gameRepo: _gameRepo,
                    accessibility: _accessibility,
                    voiceService: _voiceService,
                  ),
                ),
              ),
            ),
          ),
        ),
        onOpenMedicines: () => _navKey.currentState?.push(
          MaterialPageRoute(
            builder: (_) => MedicinesScreen(
              patientId: pid,
              medicineRepo: _medRepo,
              localization: _localization,
              accessibility: _accessibility,
              voiceService: _voiceService,
            ),
          ),
        ),
        onOpenTasks: () => _navKey.currentState?.push(
          MaterialPageRoute(
            builder: (_) => TasksScreen(
              patientId: pid,
              taskRepo: _taskRepo,
              localization: _localization,
            ),
          ),
        ),
        onOpenFamily: () => _navKey.currentState?.push(
          MaterialPageRoute(
            builder: (_) => FamilyScreen(
              patientId: pid,
              familyRepo: _familyRepo,
              localization: _localization,
              accessibility: _accessibility,
              voiceService: _voiceService,
            ),
          ),
        ),
        onOpenChatbot: () => _navKey.currentState?.push(
          MaterialPageRoute(builder: (_) => ChatbotScreen(chatbotService: _chatbotService)),
        ),
        onOpenSettings: () => _navKey.currentState?.push(
          MaterialPageRoute(
            builder: (_) => SettingsScreen(
              user: _currentUser ?? user,
              accessibility: _accessibility,
              localization: _localization,
              onLogout: _logout,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_accessibility, _localization]),
      builder: (context, _) {
        return MaterialApp(
          navigatorKey: _navKey,
          title: 'SmritiNER',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.build(_accessibility),
          supportedLocales: const [Locale('en'), Locale('as'), Locale('bn')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) {
            final media = MediaQuery.of(context);
            return MediaQuery(
              data: media.copyWith(textScaler: TextScaler.linear(_accessibility.textScaleFactor)),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: SplashScreen(onInit: _bootstrap),
        );
      },
    );
  }
}
