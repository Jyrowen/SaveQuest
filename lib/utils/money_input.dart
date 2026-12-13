import '../data/financial_models.dart';

int? parseCentavos(String input) {
  final value = input.trim();
  final match = RegExp(
    r'^((?:\d+|\d{1,3}(?:,\d{3})+))(?:\.(\d{1,2}))?$',
  ).firstMatch(value);
  if (match == null) return null;
  final whole = BigInt.tryParse(match.group(1)!.replaceAll(',', ''));
  if (whole == null) return null;
  final fraction = BigInt.parse((match.group(2) ?? '').padRight(2, '0'));
  final centavos = whole * BigInt.from(100) + fraction;
  if (centavos > BigInt.from(maxSafeCentavos)) return null;
  return centavos.toInt();
}
