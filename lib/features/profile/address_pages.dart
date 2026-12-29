// F02 - Daftar & Form Alamat Pengiriman (Wesly)
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../../common.dart';
import '../catalog/catalog_page.dart' show unwrapData;

class AddressModel {
  const AddressModel({
    required this.id,
    required this.label,
    required this.recipientName,
    required this.phone,
    required this.address,
    required this.province,
    required this.district,
    required this.postalCode,
    this.latitude,
    this.longitude,
    this.isDefault = false,
  });
  final int id;
  final String label,
      recipientName,
      phone,
      address,
      province,
      district,
      postalCode;
  final double? latitude, longitude;
  final bool isDefault;

  factory AddressModel.fromJson(Map<String, dynamic> j) => AddressModel(
    id: (j['id'] as num?)?.toInt() ?? 0,
    label: j['label']?.toString() ?? '',
    recipientName: j['recipient_name']?.toString() ?? '',
    phone: j['phone']?.toString() ?? '',
    address: j['address']?.toString() ?? '',
    province: j['province']?.toString() ?? j['city']?.toString() ?? '',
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
                          '${a.address}, ${a.district}, ${a.province} ${a.postalCode}',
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
  final _province = TextEditingController();
  final _district = TextEditingController();
  final _postal = TextEditingController();
  final _lat = TextEditingController();
  final _lng = TextEditingController();
  final _mapController = MapController();
  bool _isDefault = false, _saving = false, _resolvingAddress = false;
  int _geocodeSeq = 0;
  LatLng _selectedPoint = const LatLng(_baseLat, _baseLng);
  double _zoom = 15;

  @override
  void initState() {
    super.initState();
    final a = widget.address;
    if (a != null) {
      _label.text = a.label;
      _recipient.text = a.recipientName;
      _phone.text = a.phone;
      _detail.text = a.address;
      _province.text = a.province;
      _district.text = a.district;
      _postal.text = a.postalCode;
      _isDefault = a.isDefault;
      _setCoords(a.latitude ?? _baseLat, a.longitude ?? _baseLng);
    } else {
      _setCoords(_baseLat, _baseLng);
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    for (final c in [
      _label,
      _recipient,
      _phone,
      _detail,
      _province,
      _district,
      _postal,
      _lat,
      _lng,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _setCoords(double lat, double lng, {bool moveMap = false}) {
    _selectedPoint = LatLng(lat, lng);
    _lat.text = lat.toStringAsFixed(6);
    _lng.text = lng.toStringAsFixed(6);
    if (moveMap) {
      _mapController.move(_selectedPoint, _zoom);
    }
  }

  void _onCoordFieldChanged(String _) {
    final lat = double.tryParse(_lat.text);
    final lng = double.tryParse(_lng.text);
    if (lat == null ||
        lng == null ||
        lat < -90 ||
        lat > 90 ||
        lng < -180 ||
        lng > 180) {
      return;
    }
    setState(() {
      _selectedPoint = LatLng(lat, lng);
    });
    _mapController.move(_selectedPoint, _zoom);
  }

  void _zoomBy(double delta) {
    _zoom = (_zoom + delta).clamp(3.0, 19.0);
    _mapController.move(_mapController.camera.center, _zoom);
  }

  Future<void> _reverseGeocode(double lat, double lng) async {
    final seq = ++_geocodeSeq;
    setState(() => _resolvingAddress = true);
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'format': 'jsonv2',
        'lat': lat.toString(),
        'lon': lng.toString(),
        'accept-language': 'id',
        'addressdetails': '1',
      });
      final res = await http
          .get(
            uri,
            headers: const {
              'User-Agent': 'projectpam-app/1.0 (com.example.projectpam)',
            },
          )
          .timeout(const Duration(seconds: 8));
      if (!mounted || seq != _geocodeSeq) return;
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final addr = (data['address'] as Map?)?.cast<String, dynamic>() ?? {};
        final road = addr['road']?.toString() ?? '';
        final house = addr['house_number']?.toString() ?? '';
        final streetParts = <String>[
          if (road.isNotEmpty) road,
          if (house.isNotEmpty) 'No. $house',
        ];
        final street = streetParts.isNotEmpty
            ? streetParts.join(' ')
            : (addr['neighbourhood'] ??
                      addr['hamlet'] ??
                      addr['village'] ??
                      addr['suburb'] ??
                      '')
                  .toString();
        final province =
            (addr['state'] ?? addr['province'] ?? addr['region'] ?? '')
                .toString();
        final district =
            (addr['city_district'] ??
                    addr['district'] ??
                    addr['suburb'] ??
                    addr['county'] ??
                    addr['city'] ??
                    addr['town'] ??
                    addr['village'] ??
                    '')
                .toString();
        final postcode = (addr['postcode'] ?? '').toString();

        setState(() {
          if (street.isNotEmpty) {
            _detail.text = street;
          } else if ((data['display_name']?.toString() ?? '').isNotEmpty) {
            _detail.text = data['display_name'].toString().split(',').first;
          }
          if (province.isNotEmpty) _province.text = province;
          if (district.isNotEmpty) _district.text = district;
          if (postcode.isNotEmpty) _postal.text = postcode;
        });
      }
    } catch (_) {
      // Gagal mengambil alamat otomatis — pengguna tetap bisa mengisi manual.
    } finally {
      if (mounted && seq == _geocodeSeq) {
        setState(() => _resolvingAddress = false);
      }
    }
  }

  Future<void> _save() async {
    final fields = {
      'Label': _label,
      'Nama penerima': _recipient,
      'Telepon': _phone,
      'Detail alamat': _detail,
      'Provinsi': _province,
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
      'province': _province.text.trim(),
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

  Widget _field(
    TextEditingController c,
    String label, {
    TextInputType? type,
    ValueChanged<String>? onChanged,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      controller: c,
      keyboardType: type,
      onChanged: onChanged,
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
        'Ketuk peta untuk menentukan titik lokasi',
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: 240,
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: _selectedPoint,
                      initialZoom: _zoom,
                      onTap: (_, point) {
                        setState(() {
                          _setCoords(point.latitude, point.longitude);
                        });
                        _reverseGeocode(point.latitude, point.longitude);
                      },
                      onPositionChanged: (camera, _) {
                        _zoom = camera.zoom;
                      },
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.example.projectpam',
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: _selectedPoint,
                            width: 40,
                            height: 40,
                            alignment: Alignment.topCenter,
                            child: const Icon(
                              Icons.location_pin,
                              size: 40,
                              color: red,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Positioned(
                    right: 10,
                    top: 10,
                    child: Column(
                      children: [
                        Material(
                          color: Colors.white,
                          shape: const CircleBorder(),
                          elevation: 2,
                          child: IconButton(
                            icon: const Icon(Icons.add, size: 20),
                            constraints: const BoxConstraints.tightFor(
                              width: 34,
                              height: 34,
                            ),
                            padding: EdgeInsets.zero,
                            onPressed: () => _zoomBy(1),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Material(
                          color: Colors.white,
                          shape: const CircleBorder(),
                          elevation: 2,
                          child: IconButton(
                            icon: const Icon(Icons.remove, size: 20),
                            constraints: const BoxConstraints.tightFor(
                              width: 34,
                              height: 34,
                            ),
                            padding: EdgeInsets.zero,
                            onPressed: () => _zoomBy(-1),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Positioned(
                    left: 10,
                    bottom: 8,
                    child: Chip(
                      label: Text(
                        'Ketuk peta untuk memindahkan pin',
                        style: TextStyle(fontSize: 11),
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Koordinat: ${_lat.text}, ${_lng.text}',
            style: const TextStyle(color: Colors.black54),
          ),
          if (_resolvingAddress)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Row(
                children: [
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: teal,
                    ),
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Mengambil detail alamat dari titik peta...',
                    style: TextStyle(fontSize: 12, color: teal),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 16),
          Box(
            child: Column(
              children: [
                _field(_label, 'Label Alamat (cth: Rumah)'),
                _field(_recipient, 'Nama Penerima'),
                _field(_phone, 'Nomor Telepon', type: TextInputType.phone),
                _field(_detail, 'Detail Alamat'),
                _field(_province, 'Provinsi'),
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
                        onChanged: _onCoordFieldChanged,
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
                        onChanged: _onCoordFieldChanged,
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
