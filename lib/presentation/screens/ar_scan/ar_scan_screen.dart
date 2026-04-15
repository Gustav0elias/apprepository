import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class ArScanScreen extends ConsumerWidget {
  final String projectId;
  const ArScanScreen({super.key, required this.projectId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Escaneamento AR')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.view_in_ar,
                size: 80,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 24),
              Text(
                'Escaneamento AR',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              Text(
                'O modo AR utiliza ARCore (Android) ou ARKit (iOS) para '
                'detectar paredes e gerar automaticamente uma planta baixa.\n\n'
                'Funcionalidade requer integração nativa via platform channels.\n\n'
                'Requisitos:\n'
                '• Dispositivo com suporte a ARCore/ARKit\n'
                '• Permissão de câmera\n'
                '• Ambiente bem iluminado',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              Text(
                'A integração nativa AR requer implementação específica por plataforma.\n'
                'Consulte:\n'
                '• lib/platform/ar/ar_services.dart (abstrações)\n'
                '• O README para instruções de configuração',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.outline,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              FilledButton(
                onPressed: () => context.go('/projects/$projectId/editor'),
                child: const Text('Ir para Editor de Planta'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
