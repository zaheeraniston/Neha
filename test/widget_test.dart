import 'package:flutter_test/flutter_test.dart';
import 'package:neha/main.dart';
import 'package:neha/services/activity_service.dart';
import 'package:neha/services/pdf_report_service.dart';

void main() {
  testWidgets('Neha app renders main navigation tabs', (WidgetTester tester) async {
    await tester.pumpWidget(const NehaApp());
    await tester.pump();

    expect(find.text('Neha'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Timeline'), findsOneWidget);
    expect(find.text('Messages'), findsOneWidget);
    expect(find.text('Calls'), findsOneWidget);
    expect(find.text('PDF'), findsOneWidget);
  });

  test('Demo report builds timeline and generates non-empty PDF bytes', () async {
    final service = ActivityService();
    final date = DateTime(2026, 12, 10);
    final report = service.generateDemoReport(date);

    expect(report.appSummaries.isNotEmpty, true);
    expect(report.callLogs.isNotEmpty, true);
    expect(report.messageLogs.isNotEmpty, true);

    final timeline = report.buildTimeline();
    expect(timeline.isNotEmpty, true);

    final pdfBytes = await PdfReportService.generateDailyPdf(
      report: report,
      selectedDate: date,
      appFilter: 'All Apps',
    );
    expect(pdfBytes.lengthInBytes, greaterThan(1000));
  });
}
