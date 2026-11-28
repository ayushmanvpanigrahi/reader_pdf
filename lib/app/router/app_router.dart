import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../features/bookmarks/presentation/bookmarks_screen.dart';
import '../../features/highlights/presentation/highlights_screen.dart';
import '../../features/library/presentation/library_screen.dart';
import '../../features/pdf_reader/presentation/screens/pdf_reader_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import 'scaffold_with_nav_bar.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'root',
);

/// Primary application router using go_router.
class AppRouter {
  static GoRouter createRouter({String initialLocation = '/'}) {
    return GoRouter(
      navigatorKey: _rootNavigatorKey,
      initialLocation: initialLocation,
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) {
            return ScaffoldWithNavBar(navigationShell: navigationShell);
          },
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/',
                  builder: (context, state) => const LibraryScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/bookmarks',
                  builder: (context, state) => const BookmarksScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/highlights',
                  builder: (context, state) => const HighlightsScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/settings',
                  builder: (context, state) => const SettingsScreen(),
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          parentNavigatorKey: _rootNavigatorKey,
          path: '/reader/:bookId',
          builder: (context, state) {
            final bookId = state.pathParameters['bookId']!;
            return PdfReaderScreen(bookId: bookId);
          },
        ),
      ],
    );
  }
}
