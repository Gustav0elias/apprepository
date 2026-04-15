import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/file_project_repository.dart';
import '../../data/repositories/wifi_repository_impl.dart';
import '../../domain/entities/project.dart';
import '../../domain/repositories/project_repository.dart';
import '../../domain/repositories/wifi_repository.dart';
import '../../domain/usecases/create_project.dart';
import '../../domain/usecases/calibrate_floor_plan.dart';
import '../../domain/usecases/generate_heatmap.dart';
import '../../domain/usecases/export_project.dart';
import '../../platform/positioning/position_provider.dart';

// Repositories
final projectRepositoryProvider = Provider<ProjectRepository>(
  (_) => FileProjectRepository(),
);

final wifiRepositoryProvider = Provider<WifiRepository>(
  (_) => WifiRepositoryImpl(),
);

// Use cases
final createProjectUseCaseProvider = Provider(
  (ref) => CreateProject(ref.read(projectRepositoryProvider)),
);

final calibrateFloorPlanUseCaseProvider = Provider(
  (_) => CalibrateFloorPlan(),
);

final generateHeatmapUseCaseProvider = Provider(
  (_) => GenerateHeatmap(),
);

final exportProjectUseCaseProvider = Provider(
  (_) => ExportProject(),
);

// Position
final positionProviderProvider = StateProvider<PositionProvider>(
  (_) => ManualPositionProvider(),
);

// Project list
final projectListProvider = FutureProvider<List<Project>>((ref) async {
  return ref.read(projectRepositoryProvider).getAllProjects();
});

// Current project
final currentProjectProvider = StateProvider<Project?>((ref) => null);

// Survey state
final isSurveyingProvider = StateProvider<bool>((ref) => false);
