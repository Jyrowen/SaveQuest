import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../data/financial_models.dart';
import 'financial_format.dart';

class MoneyInputFormatter extends TextInputFormatter {
  const MoneyInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (!newValue.composing.isCollapsed) return newValue;
    if (_hasTooManyDecimalPlaces(newValue.text)) return newValue;

    var rawText = _cleanMoneyInput(newValue.text);
    var baseOffset = _logicalOffset(
      newValue.text,
      newValue.selection.baseOffset,
    );
    var extentOffset = _logicalOffset(
      newValue.text,
      newValue.selection.extentOffset,
    );

    if (oldValue.selection.isCollapsed &&
        newValue.selection.isCollapsed &&
        rawText == _cleanMoneyInput(oldValue.text)) {
      final oldOffset = oldValue.selection.extentOffset;
      final newOffset = newValue.selection.extentOffset;
      if (newOffset < oldOffset &&
          oldOffset > 0 &&
          oldValue.text[oldOffset - 1] == ',') {
        final deleteAt = baseOffset - 1;
        if (deleteAt >= 0 && deleteAt < rawText.length) {
          rawText = rawText.replaceRange(deleteAt, deleteAt + 1, '');
          baseOffset = deleteAt;
          extentOffset = deleteAt;
        }
      } else if (newOffset == oldOffset &&
          oldOffset < oldValue.text.length &&
          oldValue.text[oldOffset] == ',') {
        final deleteAt = baseOffset;
        if (deleteAt >= 0 && deleteAt < rawText.length) {
          rawText = rawText.replaceRange(deleteAt, deleteAt + 1, '');
          baseOffset = deleteAt;
          extentOffset = deleteAt;
        }
      }
    }

    final formatted = _groupThousands(rawText);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection(
        baseOffset: _formattedOffset(formatted, baseOffset),
        extentOffset: _formattedOffset(formatted, extentOffset),
      ),
    );
  }
}

String? normalizeMoneyInput(String input) {
  final centavos = parseCentavos(input);
  return centavos == null ? null : formatMoneyInput(centavos);
}

String formatMoneyInput(int centavos) =>
    formatPhp(centavos).replaceFirst('₱', '');

void normalizeMoneyController(TextEditingController controller) {
  final normalized = normalizeMoneyInput(controller.text);
  if (normalized == null || normalized == controller.text) return;
  controller.value = TextEditingValue(
    text: normalized,
    selection: TextSelection.collapsed(offset: normalized.length),
  );
}

int? parseCentavos(String input) {
  final value = input.trim();
  final amount = value.replaceFirst(RegExp(r'^₱\s*'), '');
  final match = RegExp(r'^((?:\d+|\d{1,3}(?:,\d{3})+)?)(?:\.(\d{0,2}))?$')
      .firstMatch(amount);
  if (match == null) return null;
  final wholeText = match.group(1)!.replaceAll(',', '');
  final fractionText = match.group(2);
  if (wholeText.isEmpty && (fractionText == null || fractionText.isEmpty)) {
    return null;
  }
  final whole = BigInt.tryParse(wholeText.isEmpty ? '0' : wholeText);
  if (whole == null) return null;
  final fraction = BigInt.parse((fractionText ?? '').padRight(2, '0'));
  final centavos = whole * BigInt.from(100) + fraction;
  if (centavos > BigInt.from(maxSafeCentavos)) return null;
  return centavos.toInt();
}

String _cleanMoneyInput(String value) {
  final result = StringBuffer();
  var decimalSeen = false;
  var decimalPlaces = 0;
  for (final character in value.replaceAll(',', '').split('')) {
    if (character == '.' && !decimalSeen) {
      result.write(character);
      decimalSeen = true;
    } else if (RegExp(r'\d').hasMatch(character) &&
        (!decimalSeen || decimalPlaces < 2)) {
      result.write(character);
      if (decimalSeen) decimalPlaces++;
    }
  }
  return result.toString();
}

bool _hasTooManyDecimalPlaces(String value) {
  final decimalIndex = value.indexOf('.');
  if (decimalIndex < 0) return false;
  return value
          .substring(decimalIndex + 1)
          .replaceAll(',', '')
          .replaceAll(RegExp(r'\D'), '')
          .length >
      2;
}

int _logicalOffset(String value, int offset) =>
    _cleanMoneyInput(value.substring(0, offset.clamp(0, value.length))).length;

String _groupThousands(String value) {
  final decimalIndex = value.indexOf('.');
  final whole = decimalIndex < 0 ? value : value.substring(0, decimalIndex);
  final fraction = decimalIndex < 0 ? '' : value.substring(decimalIndex);
  final grouped = whole.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ',',
  );
  return '$grouped$fraction';
}

int _formattedOffset(String formatted, int logicalOffset) {
  if (logicalOffset <= 0) return 0;
  var logicalCharacters = 0;
  for (var index = 0; index < formatted.length; index++) {
    if (formatted[index] != ',') logicalCharacters++;
    if (logicalCharacters == logicalOffset) return index + 1;
  }
  return formatted.length;
}
