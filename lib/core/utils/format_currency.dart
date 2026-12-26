/// Format angka ke format Rupiah Indonesia, contoh: `92000` -> `Rp 92.000`.
String formatRupiah(num value) {
  final isNegative = value < 0;
  final digits = value.abs().round().toString();
  final buffer = StringBuffer();

  for (var i = 0; i < digits.length; i++) {
    final reversedIndex = digits.length - i;
    buffer.write(digits[i]);
    if (reversedIndex > 1 && reversedIndex % 3 == 1) {
      buffer.write('.');
    }
  }

  return isNegative ? '-Rp ${buffer.toString()}' : 'Rp ${buffer.toString()}';
}

