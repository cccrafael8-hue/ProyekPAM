// F02 - Daftar & Form Alamat Pengiriman (Wesly)
import 'package:flutter/material.dart';

import '../../common.dart';
import '../catalog/catalog_page.dart' show unwrapData;

class AddressModel {
  const AddressModel({
    required this.id,
    required this.label,
    required this.recipientName,
    required this.phone,
    required this.address,
    required this.city,
    required this.district,
    required this.postalCode,
    this.latitude,
    this.longitude,
    this.isDefault = false,
  });
  final int id;
  final String label, recipientName, phone, address, city, district, postalCode;
  final double? latitude, longitude;
  final bool isDefault;

  factory AddressModel.fromJson(Map<String, dynamic> j) => AddressModel(
    id: (j['id'] as num?)?.toInt() ?? 0,
    label: j['label']?.toString() ?? '',
    recipientName: j['recipient_name']?.toString() ?? '',
    phone: j['phone']?.toString() ?? '',
    address: j['address']?.toString() ?? '',
    city: j['city']?.toString() ?? '',
    district: j['district']?.toString() ?? '',
    postalCode: j['postal_code']?.toString() ?? '',
    latitude: (j['latitude'] as num?)?.toDouble(),
    longitude: (j['longitude'] as num?)?.toDouble(),
    isDefault: j['is_default'] == true || j['is_default'] == 1,
  );
}

class AddressListPage extends StatefulWidget {
  const AddressListPage({super.key});
  @override
  State<AddressListPage> createState() => _AddressListPageState();
}

class _AddressListPageState extends State<AddressListPage> {
  List<AddressModel> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = unwrapData(await api('GET', 'addresses')) as List;
      if (!mounted) return;
      setState(() {
        _items = data
            .map((e) => AddressModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = '$e';
        });
      }
    }
  }

  Future<void> _openForm([AddressModel? address]) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AddressFormPage(address: address)),
    );
    if (changed == true) _load();
  }

  Future<void> _makeDefault(AddressModel a) async {
    try {
      await api('PUT', 'addresses/${a.id}/default');
      if (mounted) toast(context, 'Alamat utama berhasil diubah', green);
      _load();
    } catch (e) {
      if (mounted) toast(context, e);
    }
  }

  Future<void> _delete(AddressModel a) async {
    final yes = await popup(
      context,
      title: 'Hapus Alamat?',
      message: 'Alamat "${a.label}" akan dihapus permanen.',
      action: 'Ya, Hapus',
      cancel: 'Batal',
      color: red,
    );
    if (!yes) return;
    try {
      await api('DELETE', 'addresses/${a.id}');
      if (mounted) toast(context, 'Alamat berhasil dihapus', green);
      _load();
    } catch (e) {
      if (!mounted) return;
      if (a.isDefault) {
        await popup(
          context,
          title: 'Alamat Utama Tidak Bisa Dihapus',
          message: '$e',
          action: 'Mengerti',
          color: orange,
        );
      } else {
        toast(context, e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F8),
      appBar: const Header('Alamat Pengiriman', 'Kelola alamat tujuan belanja'),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: teal,
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Alamat'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_error!),
                  const SizedBox(height: 12),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: teal),
                    onPressed: _load,
                    child: const Text('Coba Lagi'),
                  ),
                ],
              ),
            )
          : _items.isEmpty
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.location_off_outlined,
                    size: 56,
                    color: Colors.black38,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Belum Ada Alamat',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 6),
                  Text('Tambahkan alamat pengiriman pertamamu.'),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _items.length,
                itemBuilder: (c, i) {
                  final a = _items[i];
                  return Box(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                a.label,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            if (a.isDefault)
                              const Chip(
                                label: Text(
                                  'Alamat Utama',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                  ),
                                ),
                                backgroundColor: teal,
                                visualDensity: VisualDensity.compact,
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text('${a.recipientName} • ${a.phone}'),
                        Text(
                          '${a.address}, ${a.district}, ${a.city} ${a.postalCode}',
                          style: const TextStyle(color: Colors.black54),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            TextButton(
                              onPressed: () => _openForm(a),
                              child: const Text('Ubah'),
                            ),
                            TextButton(
                              onPressed: () => _delete(a),
                              child: const Text(
                                'Hapus',
                                style: TextStyle(color: red),
                              ),
                            ),
                            const Spacer(),
                            if (!a.isDefault)
                              TextButton(
                                onPressed: () => _makeDefault(a),
                                child: const Text('Jadikan Utama'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
    );
  }
}

class AddressFormPage extends StatefulWidget {
  const AddressFormPage({super.key, this.address});
  final AddressModel? address;
  @override
  State<AddressFormPage> createState() => _AddressFormPageState();
}

class _AddressFormPageState extends State<AddressFormPage> {
  // Titik awal peta (Jakarta). Pin digeser/diketuk untuk mengubah koordinat.
  static const _baseLat = -6.200000, _baseLng = 106.816666;
  final _label = TextEditingController();
  final _recipient = TextEditingController();
  final _phone = TextEditingController();
  final _detail = TextEditingController();
  final _city = TextEditingController();
  final _district = TextEditingController();
  final _postal = TextEditingController();
  final _lat = TextEditingController();
  final _lng = TextEditingController();
  bool _isDefault = false, _saving = false;
  Offset _pin = const Offset(0.5, 0.5); // posisi relatif 0..1 di area peta

  @override
  void initState() {
    super.initState();
    final a = widget.address;
    if (a != null) {
      _label.text = a.label;
      _recipient.text = a.recipientName;
      _phone.text = a.phone;
      _detail.text = a.address;
      _city.text = a.city;
      _district.text = a.district;
      _postal.text = a.postalCode;
      _isDefault = a.isDefault;
      _setCoords(
        a.latitude ?? _baseLat,
        a.longitude ?? _baseLng,
        fromPin: false,
      );
    } else {
      _setCoords(_baseLat, _baseLng, fromPin: false);
    }
  }

  @override
  void dispose() {
    for (final c in [
      _label,
      _recipient,
      _phone,
      _detail,
      _city,
      _district,
      _postal,
      _lat,
      _lng,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  // Area peta mewakili ±0.02 derajat di sekitar titik awal.
  void _setCoords(double lat, double lng, {required bool fromPin}) {
    _lat.text = lat.toStringAsFixed(6);
    _lng.text = lng.toStringAsFixed(6);
    if (!fromPin) {
      _pin = Offset(
        (0.5 + (lng - _baseLng) / 0.04).clamp(0.05, 0.95),
        (0.5 - (lat - _baseLat) / 0.04).clamp(0.05, 0.95),
      );
    }
  }

  void _pinMoved(Offset pos, Size size) {
    final rel = Offset(
      (pos.dx / size.width).clamp(0.0, 1.0),
      (pos.dy / size.height).clamp(0.0, 1.0),
    );
    setState(() {
      _pin = rel;
      _setCoords(
        _baseLat + (0.5 - rel.dy) * 0.04,
        _baseLng + (rel.dx - 0.5) * 0.04,
        fromPin: true,
      );
    });
  }

  Future<void> _save() async {
    final fields = {
      'Label': _label,
      'Nama penerima': _recipient,
      'Telepon': _phone,
      'Detail alamat': _detail,
      'Kota': _city,
      'Kecamatan': _district,
      'Kode pos': _postal,
    };
    for (final e in fields.entries) {
      if (e.value.text.trim().isEmpty) {
        return toast(context, '${e.key} wajib diisi');
      }
    }
    final lat = double.tryParse(_lat.text), lng = double.tryParse(_lng.text);
    if (lat == null ||
        lng == null ||
        lat < -90 ||
        lat > 90 ||
        lng < -180 ||
        lng > 180) {
      return toast(context, 'Koordinat latitude/longitude tidak valid');
    }
    setState(() => _saving = true);
    final body = {
      'label': _label.text.trim(),
      'recipient_name': _recipient.text.trim(),
      'phone': _phone.text.trim(),
      'address': _detail.text.trim(),
      'city': _city.text.trim(),
      'district': _district.text.trim(),
      'postal_code': _postal.text.trim(),
      'latitude': lat,
      'longitude': lng,
      'is_default': _isDefault,
    };
    try {
      if (widget.address == null) {
        await api('POST', 'addresses', body);
      } else {
        await api('PUT', 'addresses/${widget.address!.id}', body);
      }
      if (!mounted) return;
      toast(context, 'Alamat berhasil disimpan', green);
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        toast(context, e);
      }
    }
  }

  Widget _field(TextEditingController c, String label, {TextInputType? type}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: c,
          keyboardType: type,
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F8),
      appBar: Header(
        widget.address == null ? 'Tambah Alamat' : 'Ubah Alamat',
        'Geser pin untuk menentukan titik lokasi',
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Peta visual sederhana tanpa Google Maps SDK/API key: pin bisa
          // digeser/diketuk, koordinat ikut berubah dan bisa diedit manual.
          LayoutBuilder(
            builder: (c, constraints) {
              final size = Size(constraints.maxWidth, 200);
              return GestureDetector(
                onTapDown: (d) => _pinMoved(d.localPosition, size),
                onPanUpdate: (d) => _pinMoved(d.localPosition, size),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    height: 200,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: CustomPaint(painter: _MapPainter()),
                        ),
                        Positioned(
                          left: _pin.dx * size.width - 18,
                          top: _pin.dy * size.height - 36,
                          child: const Icon(
                            Icons.location_pin,
                            size: 36,
                            color: red,
                          ),
                        ),
                        const Positioned(
                          left: 10,
                          bottom: 8,
                          child: Chip(
                            label: Text(
                              'Geser pin ke lokasi alamat',
                              style: TextStyle(fontSize: 11),
                            ),
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 8),
          Text(
            'Koordinat: ${_lat.text}, ${_lng.text}',
            style: const TextStyle(color: Colors.black54),
          ),
          const SizedBox(height: 16),
          Box(
            child: Column(
              children: [
                _field(_label, 'Label Alamat (cth: Rumah)'),
                _field(_recipient, 'Nama Penerima'),
                _field(_phone, 'Nomor Telepon', type: TextInputType.phone),
                _field(_detail, 'Detail Alamat'),
                _field(_city, 'Kota'),
                _field(_district, 'Kecamatan'),
                _field(_postal, 'Kode Pos', type: TextInputType.number),
                Row(
                  children: [
                    Expanded(
                      child: _field(
                        _lat,
                        'Latitude',
                        type: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _field(
                        _lng,
                        'Longitude',
                        type: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                      ),
                    ),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Jadikan Alamat Utama'),
                  value: _isDefault,
                  activeThumbColor: teal,
                  onChanged: (v) => setState(() => _isDefault = v),
                ),
              ],
            ),
          ),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(backgroundColor: teal),
              onPressed: _saving ? null : _save,
              child: Text(
                _saving ? 'Menyimpan...' : 'Validasi & Simpan Alamat',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFE8F1E9),
    );
    final road = Paint()
      ..color = Colors.white
      ..strokeWidth = 14;
    final line = Paint()
      ..color = const Color(0xFFCBD5E1)
      ..strokeWidth = 1;
    for (var i = 1; i < 5; i++) {
      final y = size.height * i / 5;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), road);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
      final x = size.width * i / 5;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), road);
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
    }
    canvas.drawLine(
      Offset(0, size.height * 0.8),
      Offset(size.width, size.height * 0.2),
      Paint()
        ..color = const Color(0xFFFDE68A)
        ..strokeWidth = 10,
    );
    final park = Paint()..color = const Color(0xFFBBF7D0);
    canvas.drawCircle(Offset(size.width * 0.18, size.height * 0.25), 34, park);
    canvas.drawCircle(Offset(size.width * 0.85, size.height * 0.75), 26, park);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
