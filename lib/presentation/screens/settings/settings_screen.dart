import 'package:flutter/material.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  double _cellSize = 0.25;
  double _idwPower = 2.0;
  double _idwRadius = 15.0;
  double _autoCollectDistance = 1.0;
  bool _snapToAngle = true;
  bool _snapToVertex = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Configurações')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Survey', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          ListTile(
            title: const Text('Distância auto-coleta'),
            subtitle: Text('${_autoCollectDistance.toStringAsFixed(1)} metros'),
            trailing: SizedBox(
              width: 200,
              child: Slider(
                value: _autoCollectDistance,
                min: 0.5,
                max: 5.0,
                divisions: 9,
                onChanged: (v) => setState(() => _autoCollectDistance = v),
              ),
            ),
          ),
          const Divider(),
          const SizedBox(height: 8),
          Text('Heatmap', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          ListTile(
            title: const Text('Resolução da grade'),
            subtitle: Text('${_cellSize.toStringAsFixed(2)} metros/célula'),
            trailing: SizedBox(
              width: 200,
              child: Slider(
                value: _cellSize,
                min: 0.1,
                max: 1.0,
                divisions: 9,
                onChanged: (v) => setState(() => _cellSize = v),
              ),
            ),
          ),
          ListTile(
            title: const Text('Potência IDW'),
            subtitle: Text(_idwPower.toStringAsFixed(1)),
            trailing: SizedBox(
              width: 200,
              child: Slider(
                value: _idwPower,
                min: 1.0,
                max: 5.0,
                divisions: 8,
                onChanged: (v) => setState(() => _idwPower = v),
              ),
            ),
          ),
          ListTile(
            title: const Text('Raio de influência IDW'),
            subtitle: Text('${_idwRadius.toStringAsFixed(1)} metros'),
            trailing: SizedBox(
              width: 200,
              child: Slider(
                value: _idwRadius,
                min: 2.0,
                max: 50.0,
                divisions: 24,
                onChanged: (v) => setState(() => _idwRadius = v),
              ),
            ),
          ),
          const Divider(),
          const SizedBox(height: 8),
          Text('Editor de Planta', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          SwitchListTile(
            title: const Text('Snap em ângulos de 90°'),
            value: _snapToAngle,
            onChanged: (v) => setState(() => _snapToAngle = v),
          ),
          SwitchListTile(
            title: const Text('Snap em vértices'),
            value: _snapToVertex,
            onChanged: (v) => setState(() => _snapToVertex = v),
          ),
          const Divider(),
          const SizedBox(height: 8),
          Text('Qualidade de Sinal',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          _SignalThresholdTile(label: 'Excelente', value: '-50 dBm', color: Colors.green),
          _SignalThresholdTile(label: 'Boa', value: '-60 dBm', color: Colors.lightGreen),
          _SignalThresholdTile(label: 'Regular', value: '-70 dBm', color: Colors.amber),
          _SignalThresholdTile(label: 'Fraca', value: '-80 dBm', color: Colors.orange),
          _SignalThresholdTile(label: 'Muito fraca', value: '< -80 dBm', color: Colors.red),
          const SizedBox(height: 24),
          Text(
            'Wi-Fi Survey v1.0.0',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }
}

class _SignalThresholdTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SignalThresholdTile({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      leading: Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      title: Text(label),
      trailing: Text(value, style: Theme.of(context).textTheme.bodySmall),
    );
  }
}
