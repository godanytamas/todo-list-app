import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/auth/presentation/sign_in_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/navigation/presentation/app_shell.dart';
import '../../features/projects/presentation/project_detail_screen.dart';
import '../../features/projects/presentation/projects_screen.dart';
import '../../features/search/presentation/search_screen.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/search/presentation/recently_done_screen.dart';
import '../../features/search/presentation/tags_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/tasks/presentation/task_link_screen.dart';
import '../providers/firebase_providers.dart';
import '../widgets/breakpoints.dart';
import '../widgets/splash_screen.dart';

abstract final class AppRoutes {
  static const splash = '/splash';
  static const signIn = '/sign-in';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
  static const home = '/home';
  static const projects = '/projects';
  static const settings = '/settings';
  static const searchPath = '/search';
  static const tags = '/tags';
  static const recentlyDone = '/recently-done';
  static const notifications = '/notifications';

  /// Keresés, opcionálisan előre kitöltött szöveggel vagy címkével.
  static String search({String? query, String? tag, String? segment}) => Uri(
    path: searchPath,
    queryParameters: {
      if (query != null && query.isNotEmpty) 'q': query,
      'tag': ?tag,
      'segment': ?segment,
    },
  ).toString().replaceFirst(RegExp(r'\?$'), '');

  static String project(String id) => '/project/$id';
  static String list(String projectId, String listId) =>
      '/project/$projectId/folder/$listId';

  /// A feladat adatlapja (a helyén, megnyitott szerkesztővel).
  static String task(String id) => '/task/$id';

  static const _public = {signIn, register, forgotPassword};
}

/// Értesíti a routert, ha a bejelentkezési állapot változik.
class _AuthRefresh extends ChangeNotifier {
  void ping() => notifyListeners();
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = _AuthRefresh();
  ref.listen(authStateProvider, (_, _) => refresh.ping());
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: AppRoutes.home,
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authStateProvider);
      final loc = state.matchedLocation;
      if (auth.isLoading && !auth.hasValue) {
        return loc == AppRoutes.splash ? null : AppRoutes.splash;
      }
      final signedIn = auth.value != null;
      final isPublic = AppRoutes._public.contains(loc);
      if (!signedIn) return isPublic ? null : AppRoutes.signIn;
      if (isPublic || loc == AppRoutes.splash) return AppRoutes.home;
      return null;
    },
    routes: [
      GoRoute(path: AppRoutes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(path: AppRoutes.signIn, builder: (_, _) => const SignInScreen()),
      GoRoute(
        path: AppRoutes.register,
        builder: (_, _) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (_, _) => const ForgotPasswordScreen(),
      ),
      // A bejelentkezett felület: oldalmenü + tartalom. Navigáláskor a
      // tartalom képernyője újraépül, így pl. a kipipált feladatok csak a
      // képernyő elhagyásakor kerülnek át a lezártak közé.
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: AppRoutes.home,
            pageBuilder: (_, state) =>
                NoTransitionPage(key: state.pageKey, child: const HomeScreen()),
          ),
          GoRoute(
            path: AppRoutes.searchPath,
            pageBuilder: (_, state) => NoTransitionPage(
              key: state.pageKey,
              child: SearchScreen(
                initialQuery: state.uri.queryParameters['q'] ?? '',
                initialTag: state.uri.queryParameters['tag'],
                initialSegment: state.uri.queryParameters['segment'],
              ),
            ),
          ),
          GoRoute(
            path: AppRoutes.notifications,
            pageBuilder: (_, state) => NoTransitionPage(
              key: state.pageKey,
              child: const NotificationsScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.recentlyDone,
            pageBuilder: (_, state) => NoTransitionPage(
              key: state.pageKey,
              child: const RecentlyDoneScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.tags,
            pageBuilder: (_, state) =>
                NoTransitionPage(key: state.pageKey, child: const TagsScreen()),
          ),
          GoRoute(
            path: AppRoutes.projects,
            pageBuilder: (_, state) => NoTransitionPage(
              key: state.pageKey,
              child: const ProjectsScreen(),
            ),
          ),
          // A projekt és a mappái egy oldalon: a mappa kiválasztása csak a
          // lista részt cseréli (azonos oldal kulcs, nincs új oldal).
          GoRoute(
            path: '/project/:projectId',
            pageBuilder: (_, state) => _projectPage(state),
          ),
          GoRoute(
            path: '/project/:projectId/folder/:listId',
            pageBuilder: (_, state) => _projectPage(state),
          ),
          // Régi címek (könyvjelzők) átirányítása.
          GoRoute(
            path: '/projects/:projectId',
            redirect: (_, state) =>
                AppRoutes.project(state.pathParameters['projectId']!),
          ),
          GoRoute(
            path: '/projects/:projectId/lists/:listId',
            redirect: (_, state) => AppRoutes.list(
              state.pathParameters['projectId']!,
              state.pathParameters['listId']!,
            ),
          ),
          GoRoute(
            path: '/task/:taskId',
            pageBuilder: (_, state) => NoTransitionPage(
              key: state.pageKey,
              child: TaskLinkScreen(taskId: state.pathParameters['taskId']!),
            ),
          ),
          GoRoute(
            path: AppRoutes.settings,
            pageBuilder: (_, state) => NoTransitionPage(
              key: state.pageKey,
              child: const SettingsScreen(),
            ),
            routes: [
              // Széles képernyőn a beállítások oldala helyben cserélődik,
              // keskenyen új oldalként nyílik (vissza gombbal).
              GoRoute(
                path: ':section',
                redirect: (_, state) =>
                    SettingsSection.tryParse(state.pathParameters['section']) ==
                        null
                    ? AppRoutes.settings
                    : null,
                pageBuilder: (context, state) {
                  final child = SettingsScreen(
                    section: SettingsSection.tryParse(
                      state.pathParameters['section'],
                    ),
                  );
                  return Breakpoints.isWide(context)
                      ? NoTransitionPage(key: state.pageKey, child: child)
                      : MaterialPage(key: state.pageKey, child: child);
                },
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

Page<void> _projectPage(GoRouterState state) {
  final projectId = state.pathParameters['projectId']!;
  return NoTransitionPage(
    key: ValueKey('project-$projectId'),
    child: ProjectDetailScreen(
      projectId: projectId,
      listId: state.pathParameters['listId'],
    ),
  );
}
