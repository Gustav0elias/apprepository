
import 'package:go_router/go_router.dart';
import '../screens/splash/splash_screen.dart';
import '../screens/project_list/project_list_screen.dart';
import '../screens/create_project/create_project_screen.dart';
import '../screens/calibration/calibration_screen.dart';
import '../screens/floor_plan_editor/floor_plan_editor_screen.dart';
import '../screens/manual_editor/manual_floor_plan_editor_screen.dart';
import '../screens/ar_scan/ar_scan_screen.dart';
import '../screens/survey/survey_screen.dart';
import '../screens/heatmap/heatmap_screen.dart';
import '../screens/network_details/network_details_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/export/export_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: '/projects',
      builder: (context, state) => const ProjectListScreen(),
    ),
    GoRoute(
      path: '/projects/create',
      builder: (context, state) => const CreateProjectScreen(),
    ),
    GoRoute(
      path: '/projects/:id/calibrate',
      builder: (context, state) => CalibrationScreen(
        projectId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/projects/:id/editor',
      builder: (context, state) => FloorPlanEditorScreen(
        projectId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/projects/:id/manual-editor',
      builder: (context, state) => ManualFloorPlanEditorScreen(
        projectId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/projects/:id/ar-scan',
      builder: (context, state) => ArScanScreen(
        projectId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/projects/:id/survey',
      builder: (context, state) => SurveyScreen(
        projectId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/projects/:id/heatmap',
      builder: (context, state) => HeatmapScreen(
        projectId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/projects/:id/network-details',
      builder: (context, state) => NetworkDetailsScreen(
        projectId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/projects/:id/export',
      builder: (context, state) => ExportScreen(
        projectId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/settings',
      builder: (context, state) => const SettingsScreen(),
    ),
  ],
);
