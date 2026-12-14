import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:savequest/utils/money_input.dart';
import 'package:savequest/widgets/app_controls.dart';

void main() {
  testWidgets('money fields group while typing and normalize on focus loss', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              MoneyTextFormField(
                controller: controller,
                decoration: const InputDecoration(labelText: 'Amount'),
              ),
              const TextField(key: Key('other-field')),
            ],
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextFormField), '10000.5');
    expect(controller.text, '10,000.5');

    await tester.tap(find.byKey(const Key('other-field')));
    await tester.pump();
    expect(controller.text, '10,000.50');
  });

  test('parses PHP amounts directly into exact centavos', () {
    expect(parseCentavos('1,250.09'), 125009);
    expect(parseCentavos('20'), 2000);
    expect(parseCentavos('0.5'), 50);
    expect(parseCentavos('₱1,250.50'), 125050);
    expect(parseCentavos('1.'), 100);
    expect(parseCentavos('.5'), 50);
  });

  test('rejects malformed, over-precision, and empty values', () {
    expect(parseCentavos(''), isNull);
    expect(parseCentavos('12.345'), isNull);
    expect(parseCentavos('-2.00'), isNull);
    expect(parseCentavos('1,2.00'), isNull);
    expect(parseCentavos('90071992547409.92'), isNull);
  });

  test('normalizes valid amounts to grouped two-decimal input', () {
    expect(normalizeMoneyInput('1000'), '1,000.00');
    expect(normalizeMoneyInput('1,250.5'), '1,250.50');
    expect(normalizeMoneyInput('1.'), '1.00');
    expect(normalizeMoneyInput('invalid'), isNull);
    expect(formatMoneyInput(100050), '1,000.50');
  });

  test('groups typed and pasted amounts without moving the logical cursor', () {
    const formatter = MoneyInputFormatter();

    final typed = formatter.formatEditUpdate(
      const TextEditingValue(),
      const TextEditingValue(
        text: '10000',
        selection: TextSelection.collapsed(offset: 5),
      ),
    );
    expect(typed.text, '10,000');
    expect(typed.selection.extentOffset, 6);

    final pasted = formatter.formatEditUpdate(
      const TextEditingValue(),
      const TextEditingValue(
        text: '₱ 1,250.50',
        selection: TextSelection.collapsed(offset: 10),
      ),
    );
    expect(pasted.text, '1,250.50');
    expect(pasted.selection.extentOffset, pasted.text.length);

    final overPrecision = formatter.formatEditUpdate(
      const TextEditingValue(),
      const TextEditingValue(
        text: '100.001',
        selection: TextSelection.collapsed(offset: 7),
      ),
    );
    expect(overPrecision.text, '100.001');

    final selection = formatter.formatEditUpdate(
      const TextEditingValue(),
      const TextEditingValue(
        text: '123456',
        selection: TextSelection(baseOffset: 2, extentOffset: 5),
      ),
    );
    expect(selection.text, '123,456');
    expect(
      selection.selection,
      const TextSelection(baseOffset: 2, extentOffset: 6),
    );
  });

  test('deleting a thousands separator also deletes the adjacent digit', () {
    const formatter = MoneyInputFormatter();
    final result = formatter.formatEditUpdate(
      const TextEditingValue(
        text: '1,000',
        selection: TextSelection.collapsed(offset: 2),
      ),
      const TextEditingValue(
        text: '1000',
        selection: TextSelection.collapsed(offset: 1),
      ),
    );

    expect(result.text, '000');
    expect(result.selection.extentOffset, 0);
  });
}
