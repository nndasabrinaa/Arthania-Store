import 'dart:math';

String formatRupiah(int amount) {
  final isNegative = amount < 0;
  final raw = amount.abs().toString();
  final buffer = StringBuffer();
  for (int i = 0; i < raw.length; i++) {
    final posFromRight = raw.length - i;
    buffer.write(raw[i]);
    if (posFromRight > 1 && posFromRight % 3 == 1) {
      buffer.write('.');
    }
  }
  return '${isNegative ? '-' : ''}Rp $buffer';
}

String formatDateTime(DateTime dt) {
  final local = dt.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];
  return '${two(local.day)} ${months[local.month - 1]} ${local.year}, '
      '${two(local.hour)}:${two(local.minute)}';
}

String generateOrderCode() {
  final now = DateTime.now();
  String two(int n) => n.toString().padLeft(2, '0');
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final rng = Random();
  final suffix = List.generate(
    4,
    (_) => chars[rng.nextInt(chars.length)],
  ).join();
  return 'ART-${now.year}${two(now.month)}${two(now.day)}-$suffix';
}
