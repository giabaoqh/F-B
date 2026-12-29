import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/cart_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/order.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';

import '../payment/payment_success_screen.dart';
import 'bank_transfer_screen.dart';
import 'map_picker_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _noteController = TextEditingController();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();

  bool _isLoading = false;
  String _addressOption = 'default'; // 'default' or 'custom'
  String _phoneOption = 'default'; // 'default' or 'custom'
  double? _latitude;
  double? _longitude;
  // Chỉ giữ COD và Chuyển khoản ngân hàng (QR) — đã bỏ thẻ Visa/Master
  String _paymentMethod = 'COD';

  @override
  void initState() {
    super.initState();
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (auth.user?.address != null && auth.user!.address!.isNotEmpty) {
      _addressOption = 'default';
    } else {
      _addressOption = 'custom';
    }
  }

  @override
  void dispose() {
    _noteController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _pickAddressFromMap() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const MapPickerScreen()),
    );

    if (result != null && result is Map) {
      setState(() {
        _addressController.text = result['address'];
        _latitude = result['latitude'];
        _longitude = result['longitude'];
        _addressOption = 'custom';
      });
    }
  }

  Future<void> _placeOrder(BuildContext context) async {
    if (!_formKey.currentState!.validate()) return;

    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    if (cartProvider.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Giỏ hàng trống!'), backgroundColor: AppColors.danger),
      );
      return;
    }

    if (authProvider.user == null || authProvider.selectedBranch == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng đăng nhập và chọn chi nhánh!'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    if (_addressOption == 'custom' && _addressController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng nhập địa chỉ giao hàng!'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    if (_phoneOption == 'custom' && _phoneController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng nhập số điện thoại nhận hàng!'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    if (_addressOption == 'default' &&
        (authProvider.user?.address == null || authProvider.user!.address!.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bạn chưa có địa chỉ mặc định. Vui lòng nhập địa chỉ khác.'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    if (_phoneOption == 'default' && authProvider.user!.phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bạn chưa có số điện thoại mặc định. Vui lòng nhập số điện thoại khác.'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final deliveryAddress = _addressOption == 'default'
          ? authProvider.user!.address!
          : _addressController.text;

      final deliveryPhone = _phoneOption == 'default'
          ? authProvider.user!.phone
          : _phoneController.text;

      final apiService = ApiService();
      final orderData = await apiService.createOrder(
        branchId: authProvider.selectedBranch!.id,
        paymentMethod: _paymentMethod,
        deliveryAddress: deliveryAddress,
        deliveryPhone: deliveryPhone,
        token: authProvider.token!,
        latitude: _addressOption == 'custom' ? _latitude : null,
        longitude: _addressOption == 'custom' ? _longitude : null,
      );

      final order = Order.fromJson(orderData);
      cartProvider.addOrder(order);
      cartProvider.clear();

      setState(() => _isLoading = false);

      if (mounted) {
        if (_paymentMethod == 'BANKING') {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) => BankTransferScreen(
                orderId: order.id,
                amount: order.totalAmount,
              ),
            ),
          );
        } else {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (context) => const PaymentSuccessScreen()),
          );
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Đặt hàng thành công!'),
              backgroundColor: AppColors.success,
            ),
          );
        }
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Đặt hàng thất bại: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartProvider = Provider.of<CartProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);
    final currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');
    final user = authProvider.user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Thanh toán'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: ResponsiveContainer(
        maxWidth: 720,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Order Summary Card
                _CheckoutCard(
                  title: 'Tóm tắt đơn hàng',
                  icon: Icons.receipt_long_rounded,
                  child: Column(
                    children: [
                      ...cartProvider.items.map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  '${item.name} × ${item.quantity}',
                                  style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
                                ),
                              ),
                              Text(
                                currencyFormat.format(item.totalPrice),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Divider(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Tổng cộng',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                          ),
                          Text(
                            currencyFormat.format(cartProvider.totalAmount),
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Delivery Info Card
                if (user != null) ...[
                  _CheckoutCard(
                    title: 'Thông tin giao hàng',
                    icon: Icons.local_shipping_outlined,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Địa chỉ giao hàng',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                        ),
                        RadioListTile<String>(
                          title: Text(
                            user.address != null && user.address!.isNotEmpty
                                ? user.address!
                                : 'Chưa thiết lập địa chỉ mặc định (cập nhật ở mục Tài khoản)',
                            style: const TextStyle(fontSize: 14),
                          ),
                          value: 'default',
                          groupValue: _addressOption,
                          onChanged: (value) {
                            if (user.address == null || user.address!.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Vui lòng cập nhật địa chỉ mặc định trong mục Tài khoản.'),
                                  backgroundColor: AppColors.warning,
                                ),
                              );
                              return;
                            }
                            setState(() => _addressOption = value!);
                          },
                          contentPadding: EdgeInsets.zero,
                          activeColor: AppColors.primary,
                        ),
                        RadioListTile<String>(
                          title: const Text('Địa chỉ khác', style: TextStyle(fontSize: 14)),
                          value: 'custom',
                          groupValue: _addressOption,
                          onChanged: (value) => setState(() => _addressOption = value!),
                          contentPadding: EdgeInsets.zero,
                          activeColor: AppColors.primary,
                        ),
                        if (_addressOption == 'custom') ...[
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _addressController,
                                  decoration: const InputDecoration(hintText: 'Nhập địa chỉ giao hàng mới'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton.filledTonal(
                                onPressed: _pickAddressFromMap,
                                icon: const Icon(Icons.map_rounded),
                                style: IconButton.styleFrom(
                                  backgroundColor: AppColors.primarySoft,
                                  foregroundColor: AppColors.primary,
                                  minimumSize: const Size(48, 48),
                                ),
                                tooltip: 'Chọn từ bản đồ',
                              ),
                            ],
                          ),
                        ],
                        const Divider(height: 24),
                        const Text(
                          'Số điện thoại nhận hàng',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                        ),
                        RadioListTile<String>(
                          title: Text(user.phone, style: const TextStyle(fontSize: 14)),
                          value: 'default',
                          groupValue: _phoneOption,
                          onChanged: (value) => setState(() => _phoneOption = value!),
                          contentPadding: EdgeInsets.zero,
                          activeColor: AppColors.primary,
                        ),
                        RadioListTile<String>(
                          title: const Text('Số điện thoại khác', style: TextStyle(fontSize: 14)),
                          value: 'custom',
                          groupValue: _phoneOption,
                          onChanged: (value) => setState(() => _phoneOption = value!),
                          contentPadding: EdgeInsets.zero,
                          activeColor: AppColors.primary,
                        ),
                        if (_phoneOption == 'custom')
                          TextFormField(
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(hintText: 'Nhập số điện thoại mới'),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Payment Method Card (COD & Bank Transfer QR only — Visa removed)
                _CheckoutCard(
                  title: 'Phương thức thanh toán',
                  icon: Icons.payments_outlined,
                  child: Column(
                    children: [
                      _PaymentOptionTile(
                        selected: _paymentMethod == 'COD',
                        icon: Icons.payments_rounded,
                        title: 'Tiền mặt (COD)',
                        subtitle: 'Thanh toán trực tiếp cho tài xế khi nhận món',
                        onTap: () => setState(() => _paymentMethod = 'COD'),
                      ),
                      const SizedBox(height: 10),
                      _PaymentOptionTile(
                        selected: _paymentMethod == 'BANKING',
                        icon: Icons.qr_code_2_rounded,
                        title: 'Chuyển khoản ngân hàng (Mã QR)',
                        subtitle: 'Quét mã VietQR trên ứng dụng ngân hàng',
                        onTap: () => setState(() => _paymentMethod = 'BANKING'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Note Card
                _CheckoutCard(
                  title: 'Ghi chú cho quán',
                  icon: Icons.edit_note_rounded,
                  child: TextFormField(
                    controller: _noteController,
                    decoration: const InputDecoration(
                      hintText: 'Ví dụ: ít cay, không hành, giao giờ nghỉ trưa...',
                    ),
                    maxLines: 3,
                  ),
                ),
                const SizedBox(height: 24),

                // Place Order Button
                SizedBox(
                  height: 54,
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : () => _placeOrder(context),
                    icon: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : const Icon(Icons.check_circle_outline_rounded, size: 22),
                    label: Text(
                      _isLoading
                          ? 'Đang tạo đơn hàng...'
                          : 'Đặt hàng • ${currencyFormat.format(cartProvider.totalAmount)}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckoutCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _CheckoutCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: AppColors.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _PaymentOptionTile extends StatelessWidget {
  final bool selected;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _PaymentOptionTile({
    required this.selected,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primarySoft.withValues(alpha: 0.45) : AppColors.surfaceMuted,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
              width: selected ? 1.8 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: selected ? AppColors.primary : AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: selected ? Colors.white : AppColors.textSecondary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                color: selected ? AppColors.primary : AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
