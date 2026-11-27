import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:todo_list/features/tasks/presentation/widgets/tag_input.dart';

void main() {
  testWidgets('elmentett címke kiválasztható, duplikátum nem kerül be',
      (tester) async {
    var selected = <String>[];
    await tester.pumpWidget(
      MaterialApp(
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

    await tester.tap(find.widgetWithText(ActionChip, 'Munka'));
    await tester.pump();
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
