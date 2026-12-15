import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/auth/presentation/sign_in_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/navigation/presentation/app_shell.dart';
import '../../features/notes/presentation/archived_notes_screen.dart';
import '../../features/notes/presentation/note_screen.dart';
import '../../features/projects/presentation/project_detail_screen.dart';
import '../../features/projects/presentation/projects_screen.dart';
import '../../features/projects/presentation/widgets/project_view.dart';
import '../../features/releases/presentation/release_screen.dart';
import '../../features/releases/presentation/roadmap_screen.dart';
import '../../features/search/presentation/search_screen.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/search/presentation/recently_done_screen.dart';
import '../../features/search/presentation/tags_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/sharing/application/sharing_providers.dart';
import '../../features/sharing/presentation/invite_screen.dart';
import '../../features/sharing/presentation/project_settings_screen.dart';
import '../../features/tasks/presentation/task_link_screen.dart';
import '../../features/timetracking/presentation/time_report_screen.dart';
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
  static const settingsSubscription = '/settings/subscription';
  static const searchPath = '/search';
  static const tags = '/tags';
  static const recentlyDone = '/recently-done';
  static const notifications = '/notifications';
  static const timeReport = '/time-report';

  /// Összesített roadmap (minden projekt release-ei).
  static const roadmap = '/roadmap';

  /// Keresés, opcionálisan előre kitöltött szöveggel vagy címkével.
  static String search({
    String? query,
    String? tag,
    String? segment,
    String? type,
  }) => Uri(
    path: searchPath,
    queryParameters: {
      if (query != null && query.isNotEmpty) 'q': query,
      'tag': ?tag,
      'segment': ?segment,
      'type': ?type,
    },
  ).toString().replaceFirst(RegExp(r'\?$'), '');

  /// A projekt összefoglalója (a projekt kiválasztásakor ez nyílik meg).
  static String project(String id) => '/project/$id';

  /// A projekt egy oldala (jegyzetek, feladatok, board…). A feladatok és a
  /// board egy címkére szűrhető ([tag]).
  static String projectSection(
    String id,
    ProjectSection section, {
    String? tag,
  }) {
    final segment = section.segment;
    if (segment == null) return project(id);
    return Uri(
      path: '/project/$id/$segment',
      queryParameters: tag == null ? null : {'tag': tag},
    ).toString();
  }

  static String projectSettings(String id) => '/project/$id/settings';

  /// A projekt archivált jegyzetei.
  static String archivedNotes(String id) => '/project/$id/notes/archived';

  /// Meghívó linkje (bejelentkezés nélkül is megnyitható).
  static String invite(String id) => '/invite/$id';
  static String note(String projectId, String noteId) =>
      '/project/$projectId/note/$noteId';

  /// A feladat adatlapja (a helyén, megnyitott szerkesztővel).
  static String task(String id) => '/task/$id';

  /// Egy release adatlapja.
  static String release(String projectId, String releaseId) =>
      '/project/$projectId/release/$releaseId';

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
    // Nyitóoldal: a projektek listája (még nincs projekt kiválasztva).
    initialLocation: AppRoutes.projects,
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authStateProvider);
      final loc = state.matchedLocation;
      if (auth.isLoading && !auth.hasValue) {
        return loc == AppRoutes.splash ? null : AppRoutes.splash;
      }
      final signedIn = auth.value != null;
      // A meghívó oldala bejelentkezve és anélkül is elérhető.
      if (loc.startsWith('/invite/')) return null;
      final isPublic = AppRoutes._public.contains(loc);
      if (!signedIn) return isPublic ? null : AppRoutes.signIn;
      if (isPublic || loc == AppRoutes.splash) {
        // A meghívó linkjéről indult bejelentkezés után oda térünk vissza.
        final invite = ref.read(pendingInviteProvider);
        return invite == null ? AppRoutes.projects : AppRoutes.invite(invite);
      }
      return null;
    },
    routes: [
      GoRoute(path: AppRoutes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(
        path: AppRoutes.signIn,
        builder: (_, state) =>
            SignInScreen(initialEmail: state.uri.queryParameters['email']),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (_, state) =>
            RegisterScreen(initialEmail: state.uri.queryParameters['email']),
      ),
      // Weben és asztali gépen (pl. értesítésről) csúszás nélkül vált.
      GoRoute(
        path: '/invite/:inviteId',
        pageBuilder: (_, state) {
          final child = InviteScreen(
            inviteId: state.pathParameters['inviteId']!,
          );
          return _instantTransitions
              ? NoTransitionPage(key: state.pageKey, child: child)
              : MaterialPage(key: state.pageKey, child: child);
        },
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (_, _) => const ForgotPasswordScreen(),
      ),
      // A bejelentkezett felület: oldalmenü + tartalom. Navigáláskor a
      // tartalom képernyője újraépül, így pl. a kipipált feladatok csak a
      // képernyő elhagyásakor kerülnek át a lezártak közé.
      ShellRoute(
        builder: (context, state, child) => AppShell(
          location: state.uri.path,
          tag: state.uri.queryParameters['tag'],
          child: child,
        ),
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
                only: SearchSection.tryParse(state.uri.queryParameters['type']),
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
            path: AppRoutes.timeReport,
            pageBuilder: (_, state) => NoTransitionPage(
              key: state.pageKey,
              child: const TimeReportScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.roadmap,
            pageBuilder: (_, state) => NoTransitionPage(
              key: state.pageKey,
              child: const RoadmapScreen(),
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
          // A projekt összefoglalója és oldalai (jegyzetek, feladatok,
          // board, release-ek, roadmap).
          GoRoute(
            path: '/project/:projectId',
            pageBuilder: (_, state) =>
                _projectPage(state, ProjectSection.summary),
          ),
          for (final section in ProjectSection.values)
            if (section.segment != null)
              GoRoute(
                path: '/project/:projectId/${section.segment}',
                pageBuilder: (_, state) => _projectPage(state, section),
              ),
          // A jegyzet teljes képernyőn (a fejléc mutatja a projektet).
          GoRoute(
            path: '/project/:projectId/note/:noteId',
            pageBuilder: (_, state) => NoTransitionPage(
              key: state.pageKey,
              child: NoteScreen(
                projectId: state.pathParameters['projectId']!,
                noteId: state.pathParameters['noteId']!,
              ),
            ),
          ),
          // Egy release adatlapja (jegyzet, dokumentumok, feladatok).
          GoRoute(
            path: '/project/:projectId/release/:releaseId',
            pageBuilder: (_, state) => NoTransitionPage(
              key: state.pageKey,
              child: ReleaseScreen(
                projectId: state.pathParameters['projectId']!,
                releaseId: state.pathParameters['releaseId']!,
              ),
            ),
          ),
          // A projekt archivált jegyzetei.
          GoRoute(
            path: '/project/:projectId/notes/archived',
            pageBuilder: (_, state) => NoTransitionPage(
              key: state.pageKey,
              child: ArchivedNotesScreen(
                projectId: state.pathParameters['projectId']!,
              ),
            ),
          ),
          // A projekt beállításai (közreműködők, meghívók).
          GoRoute(
            path: '/project/:projectId/settings',
            pageBuilder: (_, state) => NoTransitionPage(
              key: state.pageKey,
              child: ProjectSettingsScreen(
                projectId: state.pathParameters['projectId']!,
              ),
            ),
          ),
          // Régi címek (könyvjelzők) átirányítása.
          GoRoute(
            path: '/projects/:projectId',
            redirect: (_, state) =>
                AppRoutes.project(state.pathParameters['projectId']!),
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

/// Web és asztali platform: az oldalak animáció nélkül váltanak.
bool get _instantTransitions =>
    kIsWeb ||
    switch (defaultTargetPlatform) {
      TargetPlatform.macOS ||
      TargetPlatform.windows ||
      TargetPlatform.linux => true,
      _ => false,
    };

Page<void> _projectPage(GoRouterState state, ProjectSection section) {
  final projectId = state.pathParameters['projectId']!;
  final tag = state.uri.queryParameters['tag'];
  return NoTransitionPage(
    key: ValueKey('project-$projectId-${section.name}-${tag ?? ''}'),
    child: ProjectDetailScreen(
      projectId: projectId,
      section: section,
      tag: tag,
    ),
  );
}
