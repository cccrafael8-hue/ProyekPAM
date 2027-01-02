import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../models/checkout_model.dart';
import '../services/checkout_service.dart';

class CheckoutProvider extends ChangeNotifier {
  CheckoutProvider({CheckoutService? service})
      : _service = service ?? CheckoutService();

  final CheckoutService _service;

  List<CheckoutAddressModel> _addresses = [];
  List<ShippingCourierModel> _couriers = [];
  List<CheckoutCartItemInput> _items = [];

  CheckoutAddressModel? _selectedAddress;
  ShippingCourierModel? _selectedCourier;
  String? _voucherCode;
  CheckoutSummaryModel? _summary;

  bool _isLoading = false;
  bool _isSubmitting = false;
  bool _isPreviewMode = false;
  String? _errorMessage;

  List<CheckoutAddressModel> get addresses => _addresses;
  List<ShippingCourierModel> get couriers => _couriers;
  List<CheckoutCartItemInput> get items => _items;
  CheckoutAddressModel? get selectedAddress => _selectedAddress;
  ShippingCourierModel? get selectedCourier => _selectedCourier;
  String? get voucherCode => _voucherCode;
  CheckoutSummaryModel? get summary => _summary;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  bool get isPreviewMode => _isPreviewMode;
  String? get errorMessage => _errorMessage;

  /// Muat data checkout dari REST API Laravel.
  Future<void> initialize({
    required List<CheckoutCartItemInput> cartItems,
    String? initialVoucherCode,
  }) async {
    _isLoading = true;
    _isPreviewMode = false;
    _errorMessage = null;
    _items = List<CheckoutCartItemInput>.from(cartItems);
    _voucherCode = initialVoucherCode;
    notifyListeners();

    try {
      String? addressError;
      String? courierError;

      try {
        _addresses = await _service.fetchAddresses();
      } on ApiException catch (e) {
        addressError = e.message;
        _addresses = [];
      } catch (_) {
        addressError = 'Gagal memuat daftar alamat.';
        _addresses = [];
      }

      try {
        _couriers = await _service.fetchCouriers();
      } on ApiException catch (e) {
        courierError = e.message;
        _couriers = CheckoutService.defaultCouriers;
      } catch (_) {
        courierError = 'Gagal memuat jasa pengiriman.';
        _couriers = CheckoutService.defaultCouriers;
      }
      if (_couriers.isEmpty) {
        _couriers = CheckoutService.defaultCouriers;
      }

      if (_addresses.isNotEmpty) {
        _selectedAddress = _addresses.firstWhere(
          (a) => a.isPrimary,
          orElse: () => _addresses.first,
        );
      } else {
        _selectedAddress = null;
      }

      if (_couriers.isNotEmpty) {
        _selectedCourier = _couriers.first;
      } else {
        _selectedCourier = null;
      }

      _errorMessage = addressError ?? courierError;
      await refreshSummary();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Data preview identik dengan desain F08 NusaMart
  /// agar tampilan dapat langsung dicek tanpa menunggu server Laravel aktif.
  void loadPreviewData({
    List<CheckoutCartItemInput>? overrideItems,
    String initialVoucherCode = 'TENANG15',
  }) {
    _isPreviewMode = true;
    _isLoading = false;
    _errorMessage = null;

    _addresses = const [
      CheckoutAddressModel(
        id: 1,
        recipientName: 'Nadia Putri',
        phone: '0812-3456-7890',
        fullAddress: 'Jl. Kemang Raya No. 24, Jakarta Selatan',
        isPrimary: true,
      ),
      CheckoutAddressModel(
        id: 2,
        recipientName: 'Nadia Putri (Kantor)',
        phone: '0812-3456-7890',
        fullAddress: 'Menara Sudirman Lt. 8, Jakarta Pusat',
        isPrimary: false,
      ),
    ];
    _selectedAddress = _addresses.first;

    _couriers = const [
      ShippingCourierModel(
        id: 1,
        code: 'jne_reg',
        name: 'JNE Reguler',
        etd: '2–3 hari',
        ratePerKg: 18000,
        estimatedCost: 18000,
      ),
      ShippingCourierModel(
        id: 2,
        code: 'jnt_exp',
        name: 'J&T Express',
        etd: '2–4 hari',
        ratePerKg: 16000,
        estimatedCost: 16000,
      ),
      ShippingCourierModel(
        id: 3,
        code: 'sicepat_fast',
        name: 'SiCepat Best',
        etd: '1 hari',
        ratePerKg: 28000,
        estimatedCost: 28000,
      ),
    ];
    _selectedCourier = _couriers.first;

    // Jika ada item dari Keranjang, pakai langsung; jika kosong gunakan contoh desain F08.
    if (overrideItems != null && overrideItems.isNotEmpty) {
      _items = List<CheckoutCartItemInput>.from(overrideItems);
    } else {
      // 2x Matcha Uji (Rp 145.000, 50g) + 1x Kopi Gayo (Rp 92.000, 250g)
      // Total: 3 item, Subtotal Rp 382.000, Berat 350g, Ongkir Rp 18.000, Voucher -Rp 15.000 => Rp 385.000
      _items = const [
        CheckoutCartItemInput(
          productId: 3,
          productName: 'Matcha Uji Ceremonial',
          qty: 2,
          clientPrice: 145000,
          weightGrams: 50,
        ),
        CheckoutCartItemInput(
          productId: 1,
          productName: 'Kopi Gayo Arabica',
          qty: 1,
          clientPrice: 92000,
          weightGrams: 250,
        ),
      ];
    }

    _voucherCode = initialVoucherCode;
    _recalculatePreviewSummary();
    notifyListeners();
  }

  Future<void> selectAddress(CheckoutAddressModel address) async {
    _selectedAddress = address;
    notifyListeners();
    await refreshSummary();
  }

  Future<void> refreshAddresses({int? preferSelectedId}) async {
    if (_isPreviewMode) return;
    _addresses = await _service.fetchAddresses();
    if (_addresses.isEmpty) {
      _selectedAddress = null;
    } else if (preferSelectedId != null) {
      _selectedAddress = _addresses.firstWhere(
        (a) => a.id == preferSelectedId,
        orElse: () => _addresses.firstWhere(
          (a) => a.isPrimary,
          orElse: () => _addresses.first,
        ),
      );
    } else if (_selectedAddress != null) {
      _selectedAddress = _addresses.firstWhere(
        (a) => a.id == _selectedAddress!.id,
        orElse: () => _addresses.firstWhere(
          (a) => a.isPrimary,
          orElse: () => _addresses.first,
        ),
      );
    } else {
      _selectedAddress = _addresses.firstWhere(
        (a) => a.isPrimary,
        orElse: () => _addresses.first,
      );
    }
    _errorMessage = null;
    notifyListeners();
    await refreshSummary();
  }

  Future<CheckoutAddressModel> addAddress({
    required String recipientName,
    required String phone,
    required String fullAddress,
    bool isPrimary = false,
  }) async {
    if (_isPreviewMode) {
      final newId = _addresses.isEmpty
          ? 1
          : _addresses.map((a) => a.id).reduce((a, b) => a > b ? a : b) + 1;
      final makePrimary = isPrimary || _addresses.isEmpty;
      final created = CheckoutAddressModel(
        id: newId,
        recipientName: recipientName.trim(),
        phone: phone.trim(),
        fullAddress: fullAddress.trim(),
        isPrimary: makePrimary,
      );
      _addresses = [
        if (makePrimary)
          ..._addresses.map(
            (a) => CheckoutAddressModel(
              id: a.id,
              recipientName: a.recipientName,
              phone: a.phone,
              fullAddress: a.fullAddress,
              isPrimary: false,
            ),
          )
        else
          ..._addresses,
        created,
      ];
      _selectedAddress = created;
      notifyListeners();
      await refreshSummary();
      return created;
    }

    final created = await _service.createAddress(
      recipientName: recipientName,
      phone: phone,
      fullAddress: fullAddress,
      isPrimary: isPrimary,
    );
    await refreshAddresses(preferSelectedId: created.id);
    return created;
  }

  Future<CheckoutAddressModel> updateAddress({
    required int id,
    required String recipientName,
    required String phone,
    required String fullAddress,
    bool? isPrimary,
  }) async {
    if (_isPreviewMode) {
      final existing = _addresses.firstWhere((a) => a.id == id);
      final makePrimary = isPrimary ?? existing.isPrimary;
      final updated = CheckoutAddressModel(
        id: id,
        recipientName: recipientName.trim(),
        phone: phone.trim(),
        fullAddress: fullAddress.trim(),
        isPrimary: makePrimary,
      );
      _addresses = _addresses.map((a) {
        if (a.id == id) return updated;
        if (makePrimary) {
          return CheckoutAddressModel(
            id: a.id,
            recipientName: a.recipientName,
            phone: a.phone,
            fullAddress: a.fullAddress,
            isPrimary: false,
          );
        }
        return a;
      }).toList();
      if (_selectedAddress?.id == id) _selectedAddress = updated;
      notifyListeners();
      await refreshSummary();
      return updated;
    }

    final updated = await _service.updateAddress(
      id: id,
      recipientName: recipientName,
      phone: phone,
      fullAddress: fullAddress,
      isPrimary: isPrimary,
    );
    await refreshAddresses(preferSelectedId: updated.id);
    return updated;
  }

  Future<void> setPrimaryAddress(int id) async {
    if (_isPreviewMode) {
      _addresses = _addresses
          .map(
            (a) => CheckoutAddressModel(
              id: a.id,
              recipientName: a.recipientName,
              phone: a.phone,
              fullAddress: a.fullAddress,
              isPrimary: a.id == id,
            ),
          )
          .toList();
      _selectedAddress = _addresses.firstWhere((a) => a.id == id);
      notifyListeners();
      await refreshSummary();
      return;
    }

    await _service.setPrimaryAddress(id);
    await refreshAddresses(preferSelectedId: id);
  }

  Future<void> deleteAddress(int id) async {
    if (_isPreviewMode) {
      final target = _addresses.firstWhere((a) => a.id == id);
      if (target.isPrimary) {
        throw const ApiException('Alamat utama tidak dapat dihapus.');
      }
      _addresses = _addresses.where((a) => a.id != id).toList();
      if (_selectedAddress?.id == id) {
        _selectedAddress = _addresses.isNotEmpty ? _addresses.first : null;
      }
      notifyListeners();
      await refreshSummary();
      return;
    }

    await _service.deleteAddress(id);
    await refreshAddresses();
  }

  Future<void> selectCourier(ShippingCourierModel courier) async {
    _selectedCourier = courier;
    notifyListeners();
    await refreshSummary();
  }

  Future<void> applyVoucher(String? code) async {
    final normalized = code?.trim().toUpperCase();
    _voucherCode = (normalized == null || normalized.isEmpty) ? null : normalized;
    notifyListeners();
    await refreshSummary();
  }

  Future<void> refreshSummary() async {
    if (_selectedAddress == null || _selectedCourier == null || _items.isEmpty) {
      return;
    }

    if (_isPreviewMode) {
      _recalculatePreviewSummary();
      notifyListeners();
      return;
    }

    try {
      _summary = await _service.previewCheckout(
        items: _items,
        addressId: _selectedAddress!.id,
        courierCode: _selectedCourier!.code,
        voucherCode: _voucherCode,
      );
      _errorMessage = null;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _recalculatePreviewSummary();
    } catch (_) {
      _recalculatePreviewSummary();
    } finally {
      notifyListeners();
    }
  }

  /// Terapkan penyesuaian stok/harga dari server ke daftar item lokal.
  Future<void> applyAdjustments(List<StockAdjustmentItem> adjustments) async {
    final updated = <CheckoutCartItemInput>[];
    for (final item in _items) {
      StockAdjustmentItem? adj;
      for (final candidate in adjustments) {
        if (candidate.productId == item.productId) {
          adj = candidate;
          break;
        }
      }

      if (adj == null) {
        updated.add(item);
        continue;
      }

      if (adj.newQty <= 0) continue;

      updated.add(
        item.copyWith(
          qty: adj.newQty,
          clientPrice: adj.newPrice > 0 ? adj.newPrice : item.clientPrice,
        ),
      );
    }

    _items = updated;
    await refreshSummary();
  }

  /// Submit pesanan ke server.
  /// Mengembalikan `CreatedOrderModel` jika sukses, atau melempar
  /// `CheckoutConflictException` jika stok/harga berubah (F08-02).
  Future<CreatedOrderModel?> submitOrder({String? notes}) async {
    if (_selectedAddress == null) {
      throw const ApiException('Pilih alamat pengiriman terlebih dahulu.');
    }
    if (_selectedCourier == null) {
      throw const ApiException('Pilih jasa pengiriman terlebih dahulu.');
    }
    if (_items.isEmpty) {
      throw const ApiException('Keranjang belanja Anda kosong.');
    }

    _isSubmitting = true;
    notifyListeners();

    try {
      if (_isPreviewMode) {
        await Future<void>.delayed(const Duration(milliseconds: 250));
        return CreatedOrderModel(
          id: 84,
          orderNumber: 'ORD-20261221-0084',
          status: 'pending_payment',
          total: _summary?.total ?? 385000,
          paymentDeadline: DateTime.now().add(const Duration(hours: 24)),
        );
      }

      return await _service.createOrder(
        items: _items,
        addressId: _selectedAddress!.id,
        courierCode: _selectedCourier!.code,
        voucherCode: _voucherCode,
        notes: notes,
      );
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  void _recalculatePreviewSummary() {
    final totalQty = _items.fold<int>(0, (sum, item) => sum + item.qty);
    final totalWeight =
        _items.fold<int>(0, (sum, item) => sum + item.totalWeightGrams);
    final subtotal =
        _items.fold<double>(0, (sum, item) => sum + item.subtotal);
    final shippingCost = _selectedCourier?.costForWeight(totalWeight) ?? 18000;

    CheckoutVoucherInfo? voucher;
    double discount = 0;
    if (_voucherCode != null && _voucherCode!.isNotEmpty) {
      if (_voucherCode == 'TENANG15') {
        discount = 15000;
        voucher = const CheckoutVoucherInfo(
          code: 'TENANG15',
          discountAmount: 15000,
          discountType: 'fixed',
        );
      }
    }

    final total = (subtotal + shippingCost - discount).clamp(0, double.infinity).toDouble();

    _summary = CheckoutSummaryModel(
      totalQty: totalQty,
      totalWeightGrams: totalWeight,
      subtotal: subtotal,
      shippingCost: shippingCost,
      discountAmount: discount,
      total: total,
      voucher: voucher,
    );
  }
}

