import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../../constants.dart';
import '../../models/order.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../services/route_service.dart';
import '../../theme/app_theme.dart';

class TrackingScreen extends StatefulWidget {
  final String orderId;

  const TrackingScreen({super.key, required this.orderId});

  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen> {
  final ApiService _apiService = ApiService();
  final RouteService _routeService = RouteService();
  final MapController _mapController = MapController();
  final Distance _distance = const Distance();

  Order? _order;
  Timer? _timer;
  bool _isLoading = true;
  bool _isRefreshing = false;
  bool _didFitInitialBounds = false;
  String? _errorMessage;

  List<LatLng> _routePoints = [];
  double? _distanceKm;
  double? _durationMin;
  bool _isEstimateRoute = false;
  LatLng? _lastRouteStart;
  LatLng? _lastRouteEnd;

  double _driverHeading = 0.0;
  LatLng? _lastDriverPos;
  DateTime? _lastUpdatedAt;

  @override
  void initState() {
    super.initState();
    _fetchOrderDetails();
    // Tự động cập nhật vị trí tài xế mỗi 10 giây
    _timer = Timer.periodic(const Duration(seconds: 10), (_) {
      _fetchOrderDetails(silent: true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  ({LatLng branchPos, LatLng deliveryPos, LatLng? driverPos}) _resolvePositions(Order order) {
    final branchLat = order.branch?.latitude ?? 16.0544;
    final branchLng = order.branch?.longitude ?? 108.2022;
    final branchPos = LatLng(branchLat, branchLng);

    final deliveryLat = order.latitude ?? branchLat;
    final deliveryLng = order.longitude ?? branchLng;
    final deliveryPos = LatLng(deliveryLat, deliveryLng);

    LatLng? driverPos;
    if (order.driver?.latitude != null && order.driver?.longitude != null) {
      driverPos = LatLng(order.driver!.latitude!, order.driver!.longitude!);
    }

    return (branchPos: branchPos, deliveryPos: deliveryPos, driverPos: driverPos);
  }

  Future<void> _fetchOrderDetails({bool silent = false}) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.token == null) return;

    if (!silent && mounted) {
      setState(() => _isRefreshing = true);
    }

    try {
      final orderData = await _apiService.getOrderDetail(widget.orderId, authProvider.token!);
      if (!mounted) return;

      final order = Order.fromJson(orderData);
      final pos = _resolvePositions(order);

      if (pos.driverPos != null) {
        if (_lastDriverPos != null && pos.driverPos != _lastDriverPos) {
          _driverHeading = _calculateBearing(_lastDriverPos!, pos.driverPos!);
        }
        _lastDriverPos = pos.driverPos;
      }

      setState(() {
        _order = order;
        _isLoading = false;
        _isRefreshing = false;
        _errorMessage = null;
        _lastUpdatedAt = DateTime.now();
      });

      // Vẽ tuyến đường từ Shipper -> Khách (hoặc tạm từ Chi nhánh -> Khách nếu Shipper chưa bật GPS)
      final routeStart = pos.driverPos ?? pos.branchPos;
      final samePoint = _distance.as(LengthUnit.Meter, routeStart, pos.deliveryPos) < 15;
      if (samePoint) {
        if (mounted) {
          setState(() {
            _routePoints = [routeStart, pos.deliveryPos];
            _distanceKm = 0;
            _durationMin = 0;
            _isEstimateRoute = false;
          });
        }
      } else {
        await _fetchRoute(routeStart, pos.deliveryPos);
      }

      if (!_didFitInitialBounds && mounted) {
        _didFitInitialBounds = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _fitRouteBounds();
        });
      }
    } catch (e) {
      if (mounted && !silent) {
        setState(() {
          _isLoading = false;
          _isRefreshing = false;
          _errorMessage = 'Không thể tải thông tin đơn hàng';
        });
      } else if (mounted) {
        setState(() => _isRefreshing = false);
      }
    }
  }

  Future<void> _fetchRoute(LatLng start, LatLng end) async {
    if (_lastRouteStart != null && _lastRouteEnd != null && _routePoints.isNotEmpty) {
      if (_distance.as(LengthUnit.Meter, start, _lastRouteStart!) < 20 &&
          _distance.as(LengthUnit.Meter, end, _lastRouteEnd!) < 20) {
        return;
      }
    }

    final result = await _routeService.getRoute(start, end);
    if (!mounted) return;
    setState(() {
      _routePoints = result.points;
      _distanceKm = result.distanceKm;
      _durationMin = result.durationMin;
      _isEstimateRoute = result.isEstimate;
      _lastRouteStart = start;
      _lastRouteEnd = end;
    });
  }

  void _fitRouteBounds() {
    if (_order == null) return;
    final pos = _resolvePositions(_order!);
    final pts = <LatLng>[
      pos.deliveryPos,
      pos.driverPos ?? pos.branchPos,
      ..._routePoints,
    ];
    if (pts.length < 2) return;
    final same = _distance.as(LengthUnit.Meter, pts.first, pts.last) < 20;
    if (same) {
      _mapController.move(pos.deliveryPos, 15.5);
      return;
    }
    try {
      final bounds = LatLngBounds.fromPoints(pts);
      _mapController.fitCamera(
        CameraFit.bounds(
          bounds: bounds,
          padding: const EdgeInsets.fromLTRB(56, 92, 56, 56),
        ),
      );
    } catch (_) {
      _mapController.move(pos.deliveryPos, 14.0);
    }
  }

  double _calculateBearing(LatLng start, LatLng end) {
    final lat1 = start.latitude * (math.pi / 180);
    final lon1 = start.longitude * (math.pi / 180);
    final lat2 = end.latitude * (math.pi / 180);
    final lon2 = end.longitude * (math.pi / 180);

    final dLon = lon2 - lon1;
    final y = math.sin(dLon) * math.cos(lat2);
    final x = math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLon);
    final bearing = math.atan2(y, x);
    return (bearing * (180 / math.pi) + 360) % 360;
  }

  String _formatDistance(double km) {
    if (km < 1.0) {
      return '${(km * 1000).round()} m';
    }
    return '${km.toStringAsFixed(1)} km';
  }

  String _formatEta(double minutes) {
    final m = minutes.ceil();
    if (m <= 1) return '~1 phút';
    if (m >= 60) {
      final h = m ~/ 60;
      final rem = m % 60;
      return rem > 0 ? '${h}g ${rem}p' : '$h giờ';
    }
    return '~$m phút';
  }

  int _statusStepIndex(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return 0;
      case OrderStatus.accepted:
        return 1;
      case OrderStatus.driverAssigned:
      case OrderStatus.shipping:
        return 2;
      case OrderStatus.completed:
        return 3;
      case OrderStatus.cancelled:
        return -1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final shortId = widget.orderId.length > 6
        ? widget.orderId.substring(widget.orderId.length - 6).toUpperCase()
        : widget.orderId.toUpperCase();

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: Text('Theo dõi đơn #$shortId'),
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
        ),
        body: const Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }

    if (_errorMessage != null || _order == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text('Theo dõi đơn #$shortId'),
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.location_off_rounded, size: 52, color: AppColors.textMuted),
                const SizedBox(height: 12),
                Text(
                  _errorMessage ?? 'Lỗi không xác định',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () {
                    setState(() => _isLoading = true);
                    _fetchOrderDetails();
                  },
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Thử lại'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final order = _order!;
    final pos = _resolvePositions(order);
    final routeStart = pos.driverPos ?? pos.branchPos;
    final hasDriverGps = pos.driverPos != null;
    final hasCustomerCoords = order.latitude != null && order.longitude != null;

    // Khoảng cách hiển thị (ưu tiên quãng đường lái xe thực tế từ RouteService)
    final displayDistanceKm = _distanceKm ??
        (_distance.as(LengthUnit.Meter, routeStart, pos.deliveryPos) / 1000.0);
    final displayDurationMin = _durationMin ?? ((displayDistanceKm / 25.0) * 60.0);
    final stepIndex = _statusStepIndex(order.status);

    final initialCenter = LatLng(
      (routeStart.latitude + pos.deliveryPos.latitude) / 2,
      (routeStart.longitude + pos.deliveryPos.longitude) / 2,
    );

    final hasDistinctBranchAndDriver =
        hasDriverGps && _distance.as(LengthUnit.Meter, pos.branchPos, pos.driverPos!) > 30;

    return Scaffold(
      appBar: AppBar(
        title: Text('Theo dõi đơn #$shortId'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Làm mới vị trí',
            onPressed: _isRefreshing ? null : () => _fetchOrderDetails(),
            icon: _isRefreshing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          // --- BẢN ĐỒ THEO DÕI (kiểu Google Maps) ---
          Expanded(
            flex: 3,
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: initialCenter,
                    initialZoom: 14.0,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: AppConstants.mapTileUrl,
                      userAgentPackageName: 'com.example.GuGuGaGa',
                    ),
                    // Tuyến đường
                    PolylineLayer(
                      polylines: [
                        // Đường mờ từ Quán -> Shipper (để biết tài xế đã đi được đoạn nào)
                        if (hasDistinctBranchAndDriver)
                          Polyline(
                            points: [pos.branchPos, pos.driverPos!],
                            strokeWidth: 3.5,
                            color: AppColors.primary.withValues(alpha: 0.45),
                            pattern: const StrokePattern.dotted(spacingFactor: 2.0),
                          ),
                        // Viền trắng nổi bật dưới tuyến đường chính (kiểu Google Maps)
                        if (_routePoints.isNotEmpty)
                          Polyline(
                            points: _routePoints,
                            strokeWidth: 8.5,
                            color: Colors.white.withValues(alpha: 0.9),
                            borderStrokeWidth: 0,
                          ),
                        // Đường đi chính từ Shipper (hoặc Quán) -> Khách hàng
                        if (_routePoints.isNotEmpty)
                          Polyline(
                            points: _routePoints,
                            strokeWidth: 5.0,
                            color: hasDriverGps ? AppColors.accent : AppColors.primaryBright,
                            pattern: _isEstimateRoute
                                ? StrokePattern.dashed(segments: const [10, 8])
                                : const StrokePattern.solid(),
                          ),
                      ],
                    ),
                    // Điểm đánh dấu (Markers)
                    MarkerLayer(
                      markers: [
                        // Quán / Chi nhánh
                        Marker(
                          point: pos.branchPos,
                          width: 44,
                          height: 44,
                          child: _PinMarker(
                            icon: Icons.storefront_rounded,
                            color: AppColors.primary,
                            tooltip: order.branch?.name ?? 'Chi nhánh',
                          ),
                        ),
                        // Khách hàng (điểm nhận)
                        Marker(
                          point: pos.deliveryPos,
                          width: 48,
                          height: 48,
                          child: const _PinMarker(
                            icon: Icons.home_rounded,
                            color: AppColors.danger,
                            tooltip: 'Địa chỉ giao hàng',
                            size: 46,
                          ),
                        ),
                        // Shipper
                        if (hasDriverGps)
                          Marker(
                            point: pos.driverPos!,
                            width: 48,
                            height: 48,
                            child: Tooltip(
                              message: order.driver?.name ?? 'Tài xế',
                              child: Transform.rotate(
                                angle: _driverHeading * (math.pi / 180),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: AppColors.success,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 3),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.success.withValues(alpha: 0.45),
                                        blurRadius: 12,
                                        spreadRadius: 1,
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.delivery_dining_rounded,
                                    color: Colors.white,
                                    size: 24,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),

                // --- CHIP KHOẢNG CÁCH & ETA NỔI TRÊN ĐẦU MAP (kiểu Google Maps) ---
                Positioned(
                  top: 12,
                  left: 12,
                  right: 12,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppColors.surface.withValues(alpha: 0.96),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.12),
                              blurRadius: 14,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: hasDriverGps ? AppColors.accentSoft : AppColors.primarySoft,
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Icon(
                                hasDriverGps ? Icons.route_rounded : Icons.storefront_rounded,
                                color: hasDriverGps ? AppColors.accent : AppColors.primary,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Flexible(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    hasDriverGps
                                        ? 'Shipper cách bạn ${_formatDistance(displayDistanceKm)}'
                                        : 'Cách chi nhánh ${_formatDistance(displayDistanceKm)}',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    hasDriverGps
                                        ? 'Dự kiến ${_formatEta(displayDurationMin)}${_isEstimateRoute ? ' (ước lượng)' : ' theo đường bộ'}'
                                        : hasCustomerCoords
                                            ? 'Tài xế chưa chia sẻ GPS • dự kiến ${_formatEta(displayDurationMin)}'
                                            : 'Đơn chưa có toạ độ GPS — hãy chọn vị trí trên bản đồ khi đặt',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // --- NÚT ĐIỀU KHIỂN BẢN ĐỒ (+ / - / Căn giữa toàn tuyến) ---
                Positioned(
                  right: 12,
                  bottom: 14,
                  child: Column(
                    children: [
                      _MapControlButton(
                        icon: Icons.my_location_rounded,
                        tooltip: 'Căn giữa tuyến đường',
                        onPressed: _fitRouteBounds,
                      ),
                      const SizedBox(height: 8),
                      _MapControlButton(
                        icon: Icons.add_rounded,
                        tooltip: 'Phóng to',
                        onPressed: () {
                          final z = _mapController.camera.zoom + 1;
                          _mapController.move(_mapController.camera.center, z.clamp(3.0, 19.0));
                        },
                      ),
                      const SizedBox(height: 6),
                      _MapControlButton(
                        icon: Icons.remove_rounded,
                        tooltip: 'Thu nhỏ',
                        onPressed: () {
                          final z = _mapController.camera.zoom - 1;
                          _mapController.move(_mapController.camera.center, z.clamp(3.0, 19.0));
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // --- THÔNG TIN TRẠNG THÁI & TÀI XẾ ---
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: const Border(top: BorderSide(color: AppColors.border)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 16,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: ResponsiveContainer(
                maxWidth: 760,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Header trạng thái + badge khoảng cách
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            order.statusText,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (displayDistanceKm > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: AppColors.accentSoft,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${_formatDistance(displayDistanceKm)} • ${_formatEta(displayDurationMin)}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppColors.accent,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Progress 4 bước
                    if (stepIndex >= 0) _OrderProgressStepper(currentStep: stepIndex),
                    const SizedBox(height: 14),

                    // Thông tin tài xế
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: order.driver != null ? AppColors.successSoft : AppColors.warningSoft,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              order.driver != null
                                  ? Icons.delivery_dining_rounded
                                  : Icons.hourglass_top_rounded,
                              color: order.driver != null ? AppColors.success : AppColors.warning,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  order.driver != null
                                      ? order.driver!.name
                                      : 'Đang chờ tài xế nhận đơn',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  order.driver != null
                                      ? 'SĐT: ${order.driver!.phone} • ${_lastUpdatedAt != null ? 'Cập nhật mỗi 10s' : ''}'
                                      : 'Khi có tài xế nhận, vị trí và tuyến đường sẽ tự cập nhật mỗi 10 giây.',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Chú thích màu đường & điểm
                    const Wrap(
                      spacing: 14,
                      runSpacing: 6,
                      children: [
                        _LegendItem(color: AppColors.primary, label: 'Chi nhánh'),
                        _LegendItem(color: AppColors.success, label: 'Shipper'),
                        _LegendItem(color: AppColors.danger, label: 'Bạn'),
                        _LegendItem(color: AppColors.accent, label: 'Đường giao hàng', isLine: true),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PinMarker extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String tooltip;
  final double size;

  const _PinMarker({
    required this.icon,
    required this.color,
    required this.tooltip,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Center(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.35),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(icon, color: Colors.white, size: size * 0.52),
        ),
      ),
    );
  }
}

class _MapControlButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  const _MapControlButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      elevation: 2,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: 42,
            height: 42,
            child: Icon(icon, color: AppColors.textPrimary, size: 20),
          ),
        ),
      ),
    );
  }
}

class _OrderProgressStepper extends StatelessWidget {
  final int currentStep;
  const _OrderProgressStepper({required this.currentStep});

  static const _labels = ['Chờ duyệt', 'Đã nhận', 'Đang giao', 'Hoàn thành'];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(_labels.length, (i) {
        final active = i <= currentStep;
        return Expanded(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    Container(
                      height: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: active ? AppColors.primary : AppColors.border,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _labels[i],
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                        color: active ? AppColors.primary : AppColors.textMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final bool isLine;

  const _LegendItem({
    required this.color,
    required this.label,
    this.isLine = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isLine)
          Container(
            width: 16,
            height: 4,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          )
        else
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
