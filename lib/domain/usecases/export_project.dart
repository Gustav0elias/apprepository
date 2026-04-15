import 'dart:io';
import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';
import '../entities/project.dart';
import '../entities/survey_session.dart';


class ExportProject {
  Future<String> exportAsImage(
    Uint8List imageBytes,
    String projectName, {
    String format = 'png',
  }) async {
    final dir = await getApplicationDocumentsDirectory();
    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final sanitizedName = projectName.replaceAll(RegExp(r'[^\w\s-]'), '');
    final filePath = '${dir.path}/exports/${sanitizedName}_$timestamp.$format';
    final file = File(filePath);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(imageBytes);
    return filePath;
  }

  Future<String> exportAsPdf(Project project, {Uint8List? heatmapImage}) async {
    final dir = await getApplicationDocumentsDirectory();
    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final sanitizedName = project.name.replaceAll(RegExp(r'[^\w\s-]'), '');
    final filePath = '${dir.path}/exports/${sanitizedName}_$timestamp.pdf';

    final pdf = pw.Document();
    final dateFormatter = DateFormat('dd/MM/yyyy HH:mm');

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (context) {
          final widgets = <pw.Widget>[
            pw.Header(
              level: 0,
              child: pw.Text(
                'Relatório de Survey Wi-Fi',
                style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
              ),
            ),
            pw.SizedBox(height: 10),
            _buildInfoSection(project, dateFormatter),
            pw.SizedBox(height: 20),
          ];

          if (heatmapImage != null) {
            widgets.addAll([
              pw.Header(level: 1, text: 'Heatmap de Cobertura'),
              pw.Center(
                child: pw.Image(
                  pw.MemoryImage(heatmapImage),
                  width: 400,
                  height: 300,
                  fit: pw.BoxFit.contain,
                ),
              ),
              pw.SizedBox(height: 20),
            ]);
          }

          if (project.sessions.isNotEmpty) {
            widgets.add(_buildSessionStats(project.sessions, dateFormatter));
          }

          widgets.add(_buildLegend());

          return widgets;
        },
      ),
    );

    final file = File(filePath);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(await pdf.save());
    return filePath;
  }

  pw.Widget _buildInfoSection(Project project, DateFormat formatter) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          _infoRow('Projeto', project.name),
          if (project.description != null)
            _infoRow('Descrição', project.description!),
          _infoRow('Data de criação', formatter.format(project.createdAt)),
          _infoRow('Total de medições', '${project.totalMeasurements}'),
          _infoRow('Sessões de survey', '${project.sessions.length}'),
        ],
      ),
    );
  }

  pw.Widget _buildSessionStats(
      List<SurveySession> sessions, DateFormat formatter) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Header(level: 1, text: 'Estatísticas das Sessões'),
        ...sessions.map((session) {
          return pw.Container(
            margin: const pw.EdgeInsets.only(bottom: 8),
            padding: const pw.EdgeInsets.all(8),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey200),
              borderRadius: pw.BorderRadius.circular(4),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                if (session.targetSsid != null)
                  _infoRow('SSID', session.targetSsid!),
                _infoRow('Início', formatter.format(session.startTime)),
                _infoRow('Medições', '${session.measurementCount}'),
                _infoRow('RSSI médio', '${session.averageRssi.toStringAsFixed(1)} dBm'),
                _infoRow('RSSI mín/máx',
                    '${session.minRssi} / ${session.maxRssi} dBm'),
              ],
            ),
          );
        }),
      ],
    );
  }

  pw.Widget _buildLegend() {
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 20),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Header(level: 1, text: 'Legenda de Sinal'),
          pw.Row(children: [
            _legendItem(PdfColors.green, 'Excelente (≥ -50 dBm)'),
            _legendItem(PdfColors.lightGreen, 'Boa (-60 a -50 dBm)'),
          ]),
          pw.Row(children: [
            _legendItem(PdfColors.amber, 'Regular (-70 a -60 dBm)'),
            _legendItem(PdfColors.orange, 'Fraca (-80 a -70 dBm)'),
          ]),
          pw.Row(children: [
            _legendItem(PdfColors.red, 'Muito Fraca (< -80 dBm)'),
          ]),
        ],
      ),
    );
  }

  pw.Widget _infoRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(children: [
        pw.SizedBox(
          width: 120,
          child: pw.Text(label, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        ),
        pw.Expanded(child: pw.Text(value)),
      ]),
    );
  }

  pw.Widget _legendItem(PdfColor color, String label) {
    return pw.Expanded(
      child: pw.Row(children: [
        pw.Container(width: 12, height: 12, color: color),
        pw.SizedBox(width: 4),
        pw.Text(label, style: const pw.TextStyle(fontSize: 9)),
      ]),
    );
  }
}
