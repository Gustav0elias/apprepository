import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/signal_utils.dart';
import '../../../domain/entities/access_point_snapshot.dart';
import '../../providers/providers.dart';

class NetworkDetailsScreen extends ConsumerStatefulWidget {
  final String projectId;
  const NetworkDetailsScreen({super.key, required this.projectId});

  @override
  ConsumerState<NetworkDetailsScreen> createState() =>
      _NetworkDetailsScreenState();
}

class _NetworkDetailsScreenState extends ConsumerState<NetworkDetailsScreen> {
  List<AccessPointSnapshot> _networks = [];
  bool _isScanning = false;
  String _filter = '';

  @override
  void initState() {
    super.initState();
    _scan();
  }

  Future<void> _scan() async {
    setState(() => _isScanning = true);
    final wifi = ref.read(wifiRepositoryProvider);
    await wifi.requestPermissions();
    final results = await wifi.scanNetworks();
    if (mounted) {
      setState(() {
        _networks = results..sort((a, b) => b.rssi.compareTo(a.rssi));
        _isScanning = false;
      });
    }
  }

  List<AccessPointSnapshot> get _filteredNetworks {
    if (_filter.isEmpty) return _networks;
    final lower = _filter.toLowerCase();
    return _networks.where((n) =>
        n.ssid.toLowerCase().contains(lower) ||
        n.bssid.toLowerCase().contains(lower)).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Redes Wi-Fi'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _isScanning ? null : _scan,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Filtrar por SSID ou BSSID',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
              onChanged: (v) => setState(() => _filter = v),
            ),
          ),
          if (_isScanning) const LinearProgressIndicator(),
          Expanded(
            child: _filteredNetworks.isEmpty
                ? const Center(child: Text('Nenhuma rede encontrada'))
                : ListView.builder(
                    itemCount: _filteredNetworks.length,
                    itemBuilder: (context, index) {
                      final ap = _filteredNetworks[index];
                      return _NetworkTile(ap: ap);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _NetworkTile extends StatelessWidget {
  final AccessPointSnapshot ap;
  const _NetworkTile({required this.ap});

  @override
  Widget build(BuildContext context) {
    final quality = classifySignal(ap.rssi);
    final color = signalQualityColor(quality);

    return ListTile(
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          shape: BoxShape.circle,
        ),
        child: Center(
          child: Text(
            '${ap.rssi}',
            style: TextStyle(
                color: color, fontWeight: FontWeight.bold, fontSize: 12),
          ),
        ),
      ),
      title: Text(
        ap.ssid.isEmpty ? '(Oculto)' : ap.ssid,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          fontStyle: ap.ssid.isEmpty ? FontStyle.italic : null,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('BSSID: ${ap.bssid}'),
          Row(
            children: [
              _DetailChip('${ap.frequency} MHz'),
              const SizedBox(width: 4),
              _DetailChip('CH ${ap.derivedChannel}'),
              const SizedBox(width: 4),
              _DetailChip(ap.band.name.replaceAll('band', '').replaceAll('_', '.')),
              const SizedBox(width: 4),
              _DetailChip(ap.security.name.toUpperCase()),
            ],
          ),
        ],
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.wifi, color: color),
          Text(
            signalQualityLabel(quality),
            style: TextStyle(fontSize: 10, color: color),
          ),
        ],
      ),
    );
  }
}

class _DetailChip extends StatelessWidget {
  final String label;
  const _DetailChip(this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(label, style: const TextStyle(fontSize: 10)),
    );
  }
}
