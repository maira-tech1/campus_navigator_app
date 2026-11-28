import 'package:campusnav/core/config/app_strings.dart';
import 'package:campusnav/features/mode/app_prefs.dart';
import 'package:campusnav/features/mode/mode_select_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Mode select shows both mode cards', (tester) async {
    SharedPreferences.setMockInitialValues({PrefKeys.introSeen: true});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const MaterialApp(home: ModeSelectScreen()),
    ));
    expect(find.text(AppStrings.iAmVisitor), findsOneWidget);
    expect(find.text(AppStrings.iAmAdmin), findsOneWidget);
  });
}
