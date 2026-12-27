/// Data pengguna NusaMart dari REST API (F01).
///
/// Role menentukan beranda setelah login: `admin` ke panel admin,
/// `customer` ke beranda pelanggan.
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.photoUrl,
  });

  final int id;
  final String name;
  final String email;

  /// Nilai dari API: `admin` atau `customer`.
  final String role;
  final String? photoUrl;

  bool get isAdmin => role.toLowerCase() == 'admin';

  /// Label role untuk ditampilkan di UI.
  String get roleLabel => isAdmin ? 'Admin' : 'Pelanggan';

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: _toInt(json['id']),
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      role: json['role']?.toString() ?? 'customer',
      photoUrl: json['photo_url']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'role': role,
      'photo_url': photoUrl,
    };
  }
}

int _toInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}
