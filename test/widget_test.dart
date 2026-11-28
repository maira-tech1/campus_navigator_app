import 'package:campusnav/core/config/app_strings.dart';
import 'package:campusnav/features/mode/mode_select_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Mode select shows both mode cards', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ModeSelectScreen()));
    expect(find.text(AppStrings.iAmVisitor), findsOneWidget);
    expect(find.text(AppStrings.iAmAdmin), findsOneWidget);
  });
}
