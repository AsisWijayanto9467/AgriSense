import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/presentation/providers/auth_provider.dart';
import '../features/auth/presentation/screens/welcome_screen.dart';
import '../features/auth/presentation/screens/login_screen.dart';
import '../features/auth/presentation/screens/register_screen.dart';
import '../features/home/presentation/screens/home_screen.dart';
import '../features/my_plant/presentation/screens/my_plant_screen.dart';
import '../features/scan/presentation/screens/scan_screen.dart';
import '../features/chatbot/presentation/screens/chatbot_screen.dart';
import '../features/profile/presentation/screens/profile_screen.dart';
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
        GoRoute(
          path: '/welcome',
          builder: (context, state) => const WelcomeScreen(),
        ),
        GoRoute(
          path: '/login',
          builder: (context, state) => const LoginScreen(),
        ),
        GoRoute(
          path: '/register',
          builder: (context, state) => const RegisterScreen(),
        ),

        // ===== MAIN APP (dengan bottom nav) =====
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) {
            return MainLayout(navigationShell: navigationShell);
          },
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/home',
                  builder: (context, state) => const HomeScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/plants',
                  builder: (context, state) => const MyPlantScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/scan',
                  builder: (context, state) => const ScanScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/chatbot',
                  builder: (context, state) => const ChatbotScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/profile',
                  builder: (context, state) => const ProfileScreen(),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}