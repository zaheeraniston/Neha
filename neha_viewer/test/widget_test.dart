import 'package:flutter_test/flutter_test.dart';
import 'package:neha_viewer/main.dart';

void main() {
  testWidgets('Neha Viewer splash screen navigates to ConnectScreen',
      (WidgetTester tester) async {
    await tester.pumpWidget(const NehaViewerApp());
    await tester.pump();

    expect(find.text('Neha Viewer'), findsOneWidget);
    expect(find.text('Developed by Zaheer'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.text('Connect to Neha App'), findsOneWidget);
    expect(find.text('Connect with Code'), findsOneWidget);
    expect(find.text('Scan QR Code from Neha'), findsOneWidget);
  });
}
