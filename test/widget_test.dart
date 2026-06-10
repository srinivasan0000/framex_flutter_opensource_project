// Basic smoke test for the FrameX app shell.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:framex/main.dart';

void main() {
  testWidgets('App renders the FrameX home title', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: FrameXApp()));
    await tester.pump();

    expect(find.text('FrameX'), findsOneWidget);
  });
}

