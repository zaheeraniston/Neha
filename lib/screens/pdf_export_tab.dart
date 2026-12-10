import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import '../models/activity_models.dart';
import '../services/pdf_report_service.dart';
import '../services/pdf_saver_stub.dart'
    if (dart.library.io) '../services/pdf_saver_io.dart';

class PdfExportTab extends StatefulWidget {
  final DailyActivityReport report;
  final DateTime selectedDate;
  final VoidCallback onPickDate;

  const PdfExportTab({
    super.key,
    required this.report,
    required this.selectedDate,
    required this.onPickDate,
  });

  @override
  State<PdfExportTab> createState() => _PdfExportTabState();
}

class _PdfExportTabState extends State<PdfExportTab> {
  String _selectedAppFilter = 'All Apps';
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appOptions = ['All Apps', ...widget.report.availableAppNames];
    if (!appOptions.contains(_selectedAppFilter)) {
      _selectedAppFilter = 'All Apps';
    }

    final fileName =
        'Neha_${DateFormat('yyyy-MM-dd').format(widget.selectedDate)}_${_selectedAppFilter.replaceAll(' ', '_')}.pdf';

    return Column(
      children: [
        Container(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: widget.onPickDate,
                      icon: const Icon(Icons.calendar_today_rounded, size: 18),
                      label: Text(
                        DateFormat('dd MMM yyyy').format(widget.selectedDate),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedAppFilter,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'App Filter',
                        isDense: true,
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                      ),
                      items: appOptions
                          .map(
                            (app) => DropdownMenuItem(
                              value: app,
                              child: Text(
                                app,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _selectedAppFilter = val);
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _saving
                          ? null
                          : () => _saveToDevice(fileName),
                      icon: _saving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.download_rounded),
                      label: Text(_saving ? 'Saving...' : 'Save PDF'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final bytes = await PdfReportService.generateDailyPdf(
                          report: widget.report,
                          selectedDate: widget.selectedDate,
                          appFilter: _selectedAppFilter,
                        );
                        await Printing.sharePdf(
                          bytes: bytes,
                          filename: fileName,
                        );
                      },
                      icon: const Icon(Icons.share_rounded),
                      label: const Text('Share PDF'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: PdfPreview(
            key: ValueKey('${widget.report.dateStr}_$_selectedAppFilter'),
            useActions: false,
            canChangeOrientation: false,
            canChangePageFormat: false,
            build: (_) => PdfReportService.generateDailyPdf(
              report: widget.report,
              selectedDate: widget.selectedDate,
              appFilter: _selectedAppFilter,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _saveToDevice(String fileName) async {
    setState(() => _saving = true);
    try {
      final bytes = await PdfReportService.generateDailyPdf(
        report: widget.report,
        selectedDate: widget.selectedDate,
        appFilter: _selectedAppFilter,
      );

      final savedPath = await savePdfBytes(bytes, fileName);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('PDF saved: $savedPath'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save PDF: $e'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
