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

    // A hozzáadás egy címke; rákattintva szerkeszthető, és a meglévő
    // címkék listája gépelés közben szűkül.
    await tester.tap(find.byKey(const Key('tagAddChip')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('tagSuggestion-Otthon')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('tagField')), 'mu');
    await tester.pump();
    expect(find.byKey(const ValueKey('tagSuggestion-Otthon')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('tagSuggestion-Munka')));
    await tester.pump();
    expect(selected, ['Munka']);
    expect(find.byKey(const ValueKey('tagSuggestion-Munka')), findsNothing);

    // Duplikátum nem kerül be, akkor sem, ha máshogy van írva.
    await tester.enterText(find.byKey(const Key('tagField')), 'munka');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(selected, ['Munka']);

    // Új címke Enterrel.
    await tester.enterText(find.byKey(const Key('tagField')), 'Sürgős');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(selected, ['Munka', 'Sürgős']);
    expect(find.byKey(const ValueKey('selectedTag-Sürgős')), findsOneWidget);
  });
}
