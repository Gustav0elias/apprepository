import 'package:uuid/uuid.dart';
import '../entities/project.dart';
import '../entities/floor_plan.dart';
import '../repositories/project_repository.dart';

class CreateProject {
  final ProjectRepository _repository;
  static const _uuid = Uuid();

  CreateProject(this._repository);

  Future<Project> execute({
    required String name,
    String? description,
    String? baseImagePath,
  }) async {
    final now = DateTime.now();
    final projectId = _uuid.v4();

    String? savedImagePath;
    if (baseImagePath != null) {
      savedImagePath = await _repository.saveImage(projectId, baseImagePath);
    }

    final project = Project(
      id: projectId,
      name: name,
      description: description,
      floorPlan: FloorPlan(
        id: _uuid.v4(),
        name: '$name - Planta',
        baseImagePath: savedImagePath,
        calibration: const CalibrationData(),
        createdAt: now,
        updatedAt: now,
      ),
      createdAt: now,
      updatedAt: now,
    );

    await _repository.saveProject(project);
    return project;
  }
}
