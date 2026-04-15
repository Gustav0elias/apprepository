
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import '../../providers/providers.dart';

class ExportScreen extends ConsumerStatefulWidget {
  final String projectId;
  const ExportScreen({super.key, required this.projectId});

  @override
  ConsumerState<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends ConsumerState<ExportScreen> {
  bool _isExporting = false;
  String? _lastExportPath;

  Future<void> _exportPdf() async {
    final project = ref.read(currentProjectProvider);
    if (project == null) return;

    setState(() => _isExporting = true);
    try {
      final exportUc = ref.read(exportProjectUseCaseProvider);
      final path = await exportUc.exportAsPdf(project);
      setState(() => _lastExportPath = path);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('PDF exportado: $path')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _shareLastExport() async {
    if (_lastExportPath == null) return;
    await Share.shareXFiles([XFile(_lastExportPath!)]);
  }

  @override
  Widget build(BuildContext context) {
    final project = ref.watch(currentProjectProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Exportar Projeto')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              project?.name ?? 'Projeto',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            if (project != null) ...[
              Text('Medições: ${project.totalMeasurements}'),
              Text('Sessões: ${project.sessions.length}'),
              Text('Paredes: ${project.floorPlan.walls.length}'),
            ],
            const SizedBox(height: 32),
            _ExportOption(
              icon: Icons.picture_as_pdf,
              title: 'Exportar PDF',
              description: 'Relatório completo com planta, heatmap e estatísticas',
              isLoading: _isExporting,
              onTap: _exportPdf,
            ),
            const SizedBox(height: 16),
            _ExportOption(
              icon: Icons.image,
              title: 'Exportar Imagem',
              description: 'Captura do heatmap em PNG de alta resolução',
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Use o botão de exportar na tela do Heatmap'),
                  ),
                );
              },
            ),
            if (_lastExportPath != null) ...[
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.check_circle, color: Colors.green),
                title: const Text('Último export'),
                subtitle: Text(
                  _lastExportPath!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.share),
                  onPressed: _shareLastExport,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ExportOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final bool isLoading;
  final VoidCallback onTap;

  const _ExportOption({
    required this.icon,
    required this.title,
    required this.description,
    this.isLoading = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: isLoading ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              isLoading
                  ? const SizedBox(
                      width: 40,
                      height: 40,
                      child: CircularProgressIndicator(),
                    )
                  : Icon(icon, size: 40, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            )),
                    const SizedBox(height: 4),
                    Text(description,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            )),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
