import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../../domain/entities/project.dart';
import '../../domain/repositories/project_repository.dart';

/// File-based persistence for projects using JSON serialization.
/// Chosen over Isar for simplicity and direct JSON mapping with complex nested structures.
/// Each project is stored as a separate JSON file for easy management.
class FileProjectRepository implements ProjectRepository {
  static const _projectsDir = 'projects';
  static const _imagesDir = 'images';

  Future<Directory> get _baseDir async {
    final appDir = await getApplicationDocumentsDirectory();
    return Directory('${appDir.path}/wifi_survey');
  }

  Future<Directory> _ensureDir(String subPath) async {
    final dir = Directory('${(await _baseDir).path}/$subPath');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  @override
  Future<List<Project>> getAllProjects() async {
    final dir = await _ensureDir(_projectsDir);
    final files = await dir
        .list()
        .where((e) => e is File && e.path.endsWith('.json'))
        .cast<File>()
        .toList();

    final projects = <Project>[];
    for (final file in files) {
      final content = await file.readAsString();
      final json = jsonDecode(content) as Map<String, dynamic>;
      projects.add(Project.fromJson(json));
    }

    projects.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return projects;
  }

  @override
  Future<Project?> getProjectById(String id) async {
    final file = File('${(await _ensureDir(_projectsDir)).path}/$id.json');
    if (!await file.exists()) return null;
    final content = await file.readAsString();
    return Project.fromJson(jsonDecode(content) as Map<String, dynamic>);
  }

  @override
  Future<void> saveProject(Project project) async {
    final dir = await _ensureDir(_projectsDir);
    final file = File('${dir.path}/${project.id}.json');
    final json = jsonEncode(project.toJson());
    await file.writeAsString(json);
  }

  @override
  Future<void> deleteProject(String id) async {
    final dir = await _ensureDir(_projectsDir);
    final file = File('${dir.path}/$id.json');
    if (await file.exists()) {
      await file.delete();
    }
    await deleteProjectImages(id);
  }

  @override
  Future<String> saveImage(String projectId, String sourcePath) async {
    final dir = await _ensureDir('$_imagesDir/$projectId');
    final sourceFile = File(sourcePath);
    final ext = sourcePath.split('.').last;
    final destPath = '${dir.path}/base_image.$ext';
    await sourceFile.copy(destPath);
    return destPath;
  }

  @override
  Future<void> deleteProjectImages(String projectId) async {
    final dir = Directory(
        '${(await _baseDir).path}/$_imagesDir/$projectId');
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
  }
}
