import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app/main_navigation.dart';
import 'features/can/state/live_can_controller.dart';
import 'features/can/state/live_signal_store.dart';
import 'features/gateway/services/gateway_websocket_service.dart';
import 'features/gateway/state/active_gateway_controller.dart';
import 'features/dashboard/state/favorites_controller.dart';
import 'features/dashboard/initialization/favorites_initializer.dart';
import 'features/dashboard/models/favorite_signal_key.dart';
import 'features/dashboard/services/favorites_storage_service.dart';
import 'features/alerts/services/alert_engine.dart';
import 'features/alerts/services/alert_event_repository.dart';
import 'features/alerts/services/in_memory_alert_event_repository.dart';
import 'features/alerts/services/local_alert_event_repository.dart';
import 'features/alerts/services/local_alert_rule_repository.dart';
import 'features/simulator/state/simulator_controller.dart';
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final favorites = await FavoritesInitializer.initialize();

  runApp(
    MobileCompanionApp(
      favoritesStorage: favorites.storage,
      initialFavorites: favorites.favorites,
      alertEventRepository: _createAlertEventRepository(),
    ),
  );
}

AlertEventRepository? _createAlertEventRepository() {
  try {
    return LocalAlertEventRepository(preferences: SharedPreferencesAsync());
  } catch (error) {
    debugPrint('Failed to initialize alert event storage: $error');
    return null;
  }
}

class MobileCompanionApp extends StatelessWidget {
  const MobileCompanionApp({
    super.key,
    this.favoritesStorage,
    this.initialFavorites = const {},
    this.alertEventRepository,
  });

  final FavoritesStorageService? favoritesStorage;
  final Set<FavoriteSignalKey> initialFavorites;
  final AlertEventRepository? alertEventRepository;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ActiveGatewayController()),

        ChangeNotifierProvider(
          create: (_) => FavoritesController(
            storageService: favoritesStorage,
            initialFavorites: initialFavorites,
          ),
        ),
        Provider(
          create: (_) => GatewayWebSocketService(),
          dispose: (_, service) => service.disconnect(),
        ),

        ChangeNotifierProvider(create: (_) => LiveSignalStore()),

        ChangeNotifierProxyProvider2<
          GatewayWebSocketService,
          LiveSignalStore,
          LiveCanController
        >(
          create: (context) => LiveCanController(
            webSocketService: context.read<GatewayWebSocketService>(),
            signalStore: context.read<LiveSignalStore>(),
          ),
          update: (_, webSocketService, signalStore, controller) =>
              controller ??
              LiveCanController(
                webSocketService: webSocketService,
                signalStore: signalStore,
              ),
        ),
        ChangeNotifierProvider(
          lazy: false,
          create: (context) => AlertEngine(
            signalStore: context.read<LiveSignalStore>(),
            gatewayController: context.read<ActiveGatewayController>(),
            ruleRepository: const LocalAlertRuleRepository(),
            ruleChanges: LocalAlertRuleRepository.changes,
            eventRepository:
            alertEventRepository ?? InMemoryAlertEventRepository(),
          )..start(),
        ),
        ChangeNotifierProvider(
          create: (context) => SimulatorController(
            gatewayController: context.read<ActiveGatewayController>(),
          ),
        ),
      ],
      child: MaterialApp(
        title: 'Mobile Companion App',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
          useMaterial3: true,
          fontFamily: GoogleFonts.poppins().fontFamily,
        ),
        home: const MainNavigation(),
      ),
    );
  }
}
