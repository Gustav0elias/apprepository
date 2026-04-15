import '../entities/project.dart';

abstract class ProjectRepository {
  Future<List<Project>> getAllProjects();
  Future<Project?> getProjectById(String id);
  Future<void> saveProject(Project project);
  Future<void> deleteProject(String id);
  Future<String> saveImage(String projectId, String sourcePath);
  Future<void> deleteProjectImages(String projectId);
}
