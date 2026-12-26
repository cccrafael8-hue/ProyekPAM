class Validators {
  Validators._();

  static String? required(String? value, {String label = 'Field ini'}) {
    if (value == null || value.trim().isEmpty) {
      return '$label wajib diisi';
    }
    return null;
  }

  static String? nonNegativeNumber(String? value, {String label = 'Nilai'}) {
    if (value == null || value.trim().isEmpty) {
      return '$label wajib diisi';
    }
    final parsed = num.tryParse(value.trim());
    if (parsed == null) {
      return '$label harus berupa angka';
    }
    if (parsed < 0) {
      return '$label tidak boleh negatif';
    }
    return null;
  }

  static String? nonNegativeInt(String? value, {String label = 'Nilai'}) {
    if (value == null || value.trim().isEmpty) {
      return '$label wajib diisi';
    }
    final parsed = int.tryParse(value.trim());
    if (parsed == null) {
      return '$label harus berupa bilangan bulat';
    }
    if (parsed < 0) {
      return '$label tidak boleh negatif';
    }
    return null;
  }
}

