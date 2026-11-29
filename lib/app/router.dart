import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../features/auth/presentation/providers/auth_provider.dart';
import '../features/auth/presentation/screens/welcome_screen.dart';
import '../features/auth/presentation/screens/login_screen.dart';
import '../features/auth/presentation/screens/register_screen.dart';
import '../features/home/presentation/screens/home_screen.dart';
import '../features/my_plant/presentation/screens/my_plant_screen.dart';
import '../features/my_plant/presentation/screens/add_plant_screen.dart';
import '../features/my_plant/presentation/screens/plant_detail_screen.dart';
import '../features/my_plant/presentation/screens/add_schedule_screen.dart'; 
import '../features/my_plant/presentation/screens/add_growth_screen.dart';   
import '../features/my_plant/presentation/screens/edit_plant_screen.dart'; 
import '../features/my_plant/presentation/screens/explore_plants_screen.dart'; // ⭐ TAMBAHKAN
import '../features/my_plant/presentation/screens/species_detail_screen.dart'; // ⭐ TAMBAHKAN
import '../features/my_plant/presentation/providers/plant_provider.dart';
import '../features/scan/presentation/screens/scan_screen.dart';
import '../features/chatbot/presentation/screens/chatbot_screen.dart';
import '../features/profile/presentation/screens/profile_screen.dart';
import '../features/scan/domain/scan_result.dart';
import '../features/scan/presentation/providers/scan_provider.dart';
import '../features/scan/presentation/screens/scan_screen.dart';
import '../features/scan/presentation/screens/scan_result_screen.dart';
import '../features/scan/presentation/screens/scan_history_screen.dart';
import 'layouts/main_layout.dart';

class AppRouter {
  static GoRouter router(AuthProvider auth) {
    return GoRouter(
      initialLocation: '/welcome',
      debugLogDiagnostics: true,
      refreshListenable: auth,
      redirect: (context, state) {
        final isLoggedIn = auth.isAuthenticated;
        final loc = state.matchedLocation;
        final isAuthPage =
            loc == '/welcome' || loc == '/login' || loc == '/register';
        if (auth.status == AuthStatus.unknown) return null;
        if (!isLoggedIn && !isAuthPage) return '/welcome';
        if (isLoggedIn && isAuthPage) return '/home';
        return null;
      },
      routes: [
        GoRoute(path: '/welcome', builder: (c, s) => const WelcomeScreen()),
        GoRoute(path: '/login', builder: (c, s) => const LoginScreen()),
        GoRoute(path: '/register', builder: (c, s) => const RegisterScreen()),

        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) =>
              MainLayout(navigationShell: navigationShell),
          branches: [
            // Home
            StatefulShellBranch(routes: [
              GoRoute(path: '/home', builder: (c, s) => const HomeScreen()),
            ]),
            // My Plant
            StatefulShellBranch(routes: [
              GoRoute(
                path: '/plants',
                builder: (c, s) => const MyPlantScreen(),
                routes: [
                  // ⭐ RUTE EXPLORE DAN DETAIL SPESIES
                  GoRoute(
                    path: 'explore',
                    builder: (c, s) => const ExplorePlantsScreen(),
                    routes: [
                      GoRoute(
                        path: ':speciesId',
                        builder: (c, s) => SpeciesDetailScreen(
                          speciesId: int.parse(s.pathParameters['speciesId']!),
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'add',
                    builder: (c, s) => ChangeNotifierProvider(
                      create: (_) => PlantProvider()..startListening(),
                      child: const AddPlantScreen(),
                    ),
                  ),
                  GoRoute(
                    path: ':id',
                    builder: (c, s) => ChangeNotifierProvider(
                      create: (_) => PlantProvider()..startListening(),
                      child: PlantDetailScreen(
                        plantId: s.pathParameters['id']!,
                      ),
                    ),
                    routes: [
                      GoRoute(
                        path: 'edit',
                        builder: (c, s) => ChangeNotifierProvider(
                          create: (_) => PlantProvider()..startListening(),
                          child: EditPlantScreen(
                            plantId: s.pathParameters['id']!,
                          ),
                        ),
                      ),
                      GoRoute(
                        path: 'add-schedule',
                        builder: (c, s) => AddScheduleScreen(
                          plantId: s.pathParameters['id']!,
                          plantName: s.extra as String? ?? 'Tanaman',
                        ),
                      ),
                      GoRoute(
                        path: 'add-growth',
                        builder: (c, s) => AddGrowthScreen(
                          plantId: s.pathParameters['id']!,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ]),
            // Scan
            StatefulShellBranch(routes: [
              GoRoute(
                path: '/scan',
                builder: (c, s) => ChangeNotifierProvider(
                  create: (_) => ScanProvider(),
                  child: const ScanScreen(),
                ),
                routes: [
                  GoRoute(
                    path: 'result',
                    builder: (c, s) => ChangeNotifierProvider(
                      create: (_) => ScanProvider(),
                      child: ScanResultScreen(result: s.extra as ScanResult),
                    ),
                  ),
                  GoRoute(
                    path: 'history',
                    builder: (c, s) => ChangeNotifierProvider(
                      create: (_) => ScanProvider()..startListening(),
                      child: const ScanHistoryScreen(),
                    ),
                  ),
                ],
              ),
            ]),
            // Chatbot
            StatefulShellBranch(routes: [
              GoRoute(
                  path: '/chatbot', builder: (c, s) => const ChatbotScreen()),
            ]),
            // Profile
            StatefulShellBranch(routes: [
              GoRoute(
                  path: '/profile', builder: (c, s) => const ProfileScreen()),
            ]),
          ],
        ),
      ],
    );
  }
}