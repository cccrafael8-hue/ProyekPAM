import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../models/dashboard_model.dart';
import '../services/admin_dashboard_service.dart';

class AdminDashboardProvider extends ChangeNotifier {
  AdminDashboardProvider({AdminDashboardService? service})
    : _service = service ?? AdminDashboardService();

  final AdminDashboardService _service;

  DashboardPeriod _period = DashboardPeriod.last30Days;
  DashboardSummaryModel _summary = DashboardSummaryModel.empty();
  bool _isLoading = false;
  String? _errorMessage;

  DashboardPeriod get period => _period;
  DashboardSummaryModel get summary => _summary;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> load({DashboardPeriod? period}) async {
    if (period != null) _period = period;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _summary = await _service.fetchSummary(period: _period);
    } on ApiException catch (e) {
      _summary = DashboardSummaryModel.empty();
      _errorMessage = e.message;
    } catch (e) {
      _summary = DashboardSummaryModel.empty();
      _errorMessage = e.toString().replaceFirst('Exception: ', '').trim();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> changePeriod(DashboardPeriod period) async {
    if (_period == period) return;
    await load(period: period);
  }
}
