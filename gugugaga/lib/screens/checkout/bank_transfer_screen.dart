import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../payment/payment_success_screen.dart';

/// Mã BIN Napas của các ngân hàng phổ biến tại Việt Nam (chuẩn EMVCo VietQR).
const Map<String, String> _vietQrBins = {
  'MB': '970422',
  'MBBANK': '970422',
  'VCB': '970436',
  'VIETCOMBANK': '970436',
  'TCB': '970407',
  'TECHCOMBANK': '970407',
  'BIDV': '970418',
  'ICB': '970415',
  'VIETINBANK': '970415',
  'ACB': '970416',
  'TPB': '970423',
  'TPBANK': '970423',
  'VPB': '970432',
  'VPBANK': '970432',
  'STB': '970403',
  'SACOMBANK': '970403',
  'SHB': '970443',
  'HDB': '970437',
  'MSB': '970426',
  'OCB': '970448',
  'VIB': '970441',
  'AGRIBANK': '970405',
  'VBA': '970405',
};

String _tlv(String id, String value) =>
    '$id${value.length.toString().padLeft(2, '0')}$value';

/// Tính CRC16-CCITT (polynomial 0x1021, initial 0xFFFF) theo chuẩn EMVCo.
String _crc16Ccitt(String input) {
  var crc = 0xFFFF;
  for (final code in input.codeUnits) {
    crc ^= code << 8;
    for (var i = 0; i < 8; i++) {
      if ((crc & 0x8000) != 0) {
        crc = ((crc << 1) ^ 0x1021) & 0xFFFF;
      } else {
        crc = (crc << 1) & 0xFFFF;
      }
    }
  }
  return crc.toRadixString(16).toUpperCase().padLeft(4, '0');
}

/// Tạo chuỗi EMVCo VietQR Napas247 ngay trên máy — hiển thị sắc nét trên mọi nền tảng
/// (Web Chrome, Android, iOS), không bị lỗi CORS hay redirect SVG từ img.vietqr.io.
String _buildVietQrPayload({
  required String bankId,
  required String accountNo,
  required int amount,
  required String addInfo,
}) {
  final bin = _vietQrBins[bankId.trim().toUpperCase()] ?? '970422';
  final beneficiary = _tlv('00', bin) + _tlv('01', accountNo.trim());
  final merchantAccount = _tlv('00', 'A000000727') +
      _tlv('01', beneficiary) +
      _tlv('02', 'QRIBFTTA');
  final additionalData = _tlv('08', addInfo);

  final body = _tlv('00', '01') + // Payload Format Indicator
      _tlv('01', '12') + // Dynamic QR (with amount)
      _tlv('38', merchantAccount) + // Napas247 VietQR
      _tlv('53', '704') + // VND
      _tlv('54', amount.toString()) +
      _tlv('58', 'VN') +
      _tlv('62', additionalData) +
      '6304';
  return body + _crc16Ccitt(body);
}

class BankTransferScreen extends StatefulWidget {
  final String orderId;
  final int amount;

  const BankTransferScreen({
    super.key,
    required this.orderId,
    required this.amount,
  });

  @override
  State<BankTransferScreen> createState() => _BankTransferScreenState();
}

class _BankTransferScreenState extends State<BankTransferScreen> {
  bool _isSuccess = false;
  bool _isChecking = false;
  Timer? _paymentTimer;

  String _bankId = 'MB';
  String _accountNo = '0123456789';
  String _accountName = 'QUAN AN GUGUGAGA';
  bool _isLoadingConfig = true;
  bool _manualConfirm = true;

  @override
  void initState() {
    super.initState();
    _loadBankConfig();
    _startPaymentCheckTimer();
  }

  void _startPaymentCheckTimer() {
    _paymentTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (!_isSuccess && !_isChecking) {
        _checkPaymentStatus(isManual: false, force: false);
      }
    });
  }

  Future<void> _loadBankConfig() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final config = await ApiService().getPaymentConfig(authProvider.token!);
      if (!mounted) return;
      setState(() {
        _bankId = (config['bankId'] ?? 'MB').toString();
        _accountNo = (config['accountNo'] ?? '0123456789').toString();
        _accountName = (config['accountName'] ?? 'QUAN AN GUGUGAGA').toString();
        _manualConfirm = config['manualConfirm'] != false;
        _isLoadingConfig = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingConfig = false);
    }
  }

  @override
  void dispose() {
    _paymentTimer?.cancel();
    super.dispose();
  }

  Future<void> _checkPaymentStatus({bool isManual = false, bool force = false}) async {
    if (_isSuccess) return;

    if (isManual) setState(() => _isChecking = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final response = await ApiService().checkOrderPayment(
        widget.orderId,
        authProvider.token!,
        force: force,
      );

      if (mounted) setState(() => _isChecking = false);

      if (response['paid'] == true) {
        _triggerSuccess();
      } else if (isManual && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Hệ thống chưa ghi nhận giao dịch. Vui lòng đợi trong giây lát hoặc kiểm tra lại nội dung chuyển khoản.',
            ),
            backgroundColor: AppColors.warning,
          ),
        );
      }
    } catch (e) {
      if (mounted) setState(() => _isChecking = false);
      if (isManual && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi khi kiểm tra giao dịch: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  void _triggerSuccess() {
    if (_isSuccess) return;
    _paymentTimer?.cancel();
    setState(() => _isSuccess = true);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Đã nhận được ${NumberFormat.currency(locale: 'vi_VN', symbol: '₫').format(widget.amount)}. Giao dịch thành công!',
        ),
        backgroundColor: AppColors.success,
      ),
    );

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (context) => const PaymentSuccessScreen()),
    );
  }

  void _copyToClipboard(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Đã sao chép $label!'),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');
    final formattedAmount = currencyFormat.format(widget.amount);
    final shortOrderId = widget.orderId.length > 8
        ? widget.orderId.substring(widget.orderId.length - 8)
        : widget.orderId;
    final addInfo = 'GUGUGAGA_$shortOrderId'.toUpperCase();
    final qrPayload = _buildVietQrPayload(
      bankId: _bankId,
      accountNo: _accountNo,
      amount: widget.amount,
      addInfo: addInfo,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Thanh toán chuyển khoản'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: _isLoadingConfig
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: AppColors.primary),
                  SizedBox(height: 16),
                  Text('Đang tải thông tin ngân hàng...'),
                ],
              ),
            )
          : ResponsiveContainer(
              maxWidth: 600,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Quét mã QR bằng ứng dụng ngân hàng hoặc chuyển khoản theo thông tin bên dưới.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // VietQR Vector Card (rendered locally via qr_flutter — works offline & on Web without CORS/SVG errors)
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
                          border: Border.all(color: AppColors.border),
                          boxShadow: AppTheme.cardShadow,
                        ),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: QrImageView(
                                data: qrPayload,
                                version: QrVersions.auto,
                                size: 232,
                                backgroundColor: Colors.white,
                                eyeStyle: const QrEyeStyle(
                                  eyeShape: QrEyeShape.square,
                                  color: AppColors.textPrimary,
                                ),
                                dataModuleStyle: const QrDataModuleStyle(
                                  dataModuleShape: QrDataModuleShape.square,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: AppColors.accentSoft,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.qr_code_2_rounded, size: 16, color: AppColors.accent),
                                  const SizedBox(width: 6),
                                  Text(
                                    'VietQR · $_bankId · $formattedAmount',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.accent,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Bank Details Card
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                        border: Border.all(color: AppColors.border),
                        boxShadow: AppTheme.cardShadow,
                      ),
                      child: Column(
                        children: [
                          _buildDetailRow(label: 'Ngân hàng', value: _bankId),
                          const Divider(height: 20),
                          _buildDetailRow(
                            label: 'Số tài khoản',
                            value: _accountNo,
                            onCopy: () => _copyToClipboard(_accountNo, 'số tài khoản'),
                          ),
                          const Divider(height: 20),
                          _buildDetailRow(label: 'Chủ tài khoản', value: _accountName),
                          const Divider(height: 20),
                          _buildDetailRow(
                            label: 'Số tiền',
                            value: formattedAmount,
                            highlight: true,
                            onCopy: () => _copyToClipboard(widget.amount.toString(), 'số tiền'),
                          ),
                          const Divider(height: 20),
                          _buildDetailRow(
                            label: 'Nội dung CK',
                            value: addInfo,
                            highlight: true,
                            onCopy: () => _copyToClipboard(addInfo, 'nội dung chuyển khoản'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: _isChecking
                              ? const CircularProgressIndicator(strokeWidth: 2, color: AppColors.accent)
                              : const Icon(Icons.info_outline_rounded, size: 16, color: AppColors.accent),
                        ),
                        const SizedBox(width: 8),
                        const Flexible(
                          child: Text(
                            'Hệ thống tự kiểm tra mỗi 4 giây sau khi bạn chuyển khoản.',
                            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    if (_manualConfirm)
                      SizedBox(
                        height: 52,
                        child: ElevatedButton.icon(
                          onPressed: _isChecking
                              ? null
                              : () => _checkPaymentStatus(isManual: true, force: true),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.success,
                            foregroundColor: Colors.white,
                          ),
                          icon: _isChecking
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                  ),
                                )
                              : const Icon(Icons.check_circle_outline_rounded, size: 20),
                          label: const Text(
                            'Tôi đã chuyển khoản, kiểm tra ngay',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildDetailRow({
    required String label,
    required String value,
    VoidCallback? onCopy,
    bool highlight = false,
  }) {
    return Row(
      children: [
        SizedBox(
          width: 112,
          child: Text(
            label,
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: highlight ? AppColors.primary : AppColors.textPrimary,
            ),
          ),
        ),
        if (onCopy != null)
          IconButton(
            icon: const Icon(Icons.copy_rounded, size: 18),
            onPressed: onCopy,
            color: AppColors.primary,
            constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
            tooltip: 'Sao chép $label',
          ),
      ],
    );
  }
}
