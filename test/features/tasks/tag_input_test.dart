import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:alpha_todo/core/l10n/l10n.dart';
import 'package:alpha_todo/features/tasks/presentation/widgets/tag_input.dart';

void main() {
  testWidgets('elmentett címke kiválasztható, duplikátum nem kerül be', (
    tester,
  ) async {
    var selected = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [AppLocalizations.delegate],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => TagInput(
              selected: selected,
              saved: const ['Munka', 'Otthon'],
              onChanged: (v) => setState(() => selected = v),
            ),
          ),
        ),
      ),
    );

    // Üres mezőnél nincs ajánlás, gépeléskor felajánlja az egyezőket.
    expect(find.byType(ActionChip), findsNothing);
    await tester.enterText(find.byType(TextField), 'mu');
    await tester.pump();
    expect(find.widgetWithText(ActionChip, 'Otthon'), findsNothing);
    await tester.tap(find.widgetWithText(ActionChip, 'Munka'));
    await tester.pump();
    expect(find.byType(ActionChip), findsNothing);
    expect(selected, ['Munka']);
    expect(find.widgetWithText(ActionChip, 'Munka'), findsNothing);

    await tester.enterText(find.byType(TextField), 'munka');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(selected, ['Munka']);

    await tester.enterText(find.byType(TextField), 'Sürgős');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(selected, ['Munka', 'Sürgős']);
  });
}
