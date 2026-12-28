import 'package:flutter_test/flutter_test.dart';
import 'package:neha/main.dart';
import 'package:neha/services/activity_service.dart';
import 'package:neha/services/pdf_report_service.dart';

void main() {
  testWidgets('Neha splash screen shows branding and navigates to HomeScreen',
      (WidgetTester tester) async {
    await tester.pumpWidget(const NehaApp());
    await tester.pump();

    expect(find.text('Neha'), findsOneWidget);
    expect(find.text('Developed by Zaheer'), findsOneWidget);
    expect(find.text('Founder of Neurox Technology'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Timeline'), findsOneWidget);
    expect(find.text('Msgs'), findsOneWidget);
    expect(find.text('Calls'), findsOneWidget);
    expect(find.text('Deleted'), findsOneWidget);
    expect(find.text('PDF'), findsOneWidget);
  });

  test('Demo report includes Phone/WhatsApp calls, deleted items, and generates PDF',
      () async {
    final service = ActivityService();
    final date = DateTime(2026, 12, 10);
    final report = service.generateDemoReport(date);

    expect(report.appSummaries.isNotEmpty, true);
    expect(report.phoneCalls.isNotEmpty, true);
    expect(report.voipCalls.isNotEmpty, true);
    expect(report.messageLogs.isNotEmpty, true);
    expect(report.deletedItems.isNotEmpty, true);

    final timeline = report.buildTimeline();
    expect(timeline.isNotEmpty, true);

    final conversations = report.buildConversations();
    expect(conversations.isNotEmpty, true);
    final rahulChat = conversations.firstWhere(
      (c) => c.chatTitle == 'Rahul Sharma',
    );
    expect(rahulChat.items.any((i) => i.isSelf), true);
    expect(rahulChat.items.any((i) => i.isDeleted), true);

    final pdfBytes = await PdfReportService.generateDailyPdf(
      report: report,
      selectedDate: date,
      appFilter: 'All Apps',
    );
    expect(pdfBytes.lengthInBytes, greaterThan(1000));
  });
}
