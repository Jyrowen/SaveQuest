String formatPhp(int centavos) {
  final wholePesos = centavos.abs() ~/ 100;
  final cents = (centavos.abs() % 100).toString().padLeft(2, '0');
  final grouped = wholePesos.toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (match) => ',',
  );
  return '₱$grouped.$cents';
}

String formatDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${months[date.month - 1]} ${date.day.toString().padLeft(2, '0')}, ${date.year}';
}

int goalProgressPercent(int savedCentavos, int targetCentavos) {
  if (targetCentavos <= 0) return 0;
  final percent =
      BigInt.from(savedCentavos) *
      BigInt.from(100) ~/
      BigInt.from(targetCentavos);
  return percent.toInt().clamp(0, 100);
}
