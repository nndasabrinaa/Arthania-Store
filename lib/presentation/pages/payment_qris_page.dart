import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/arthania_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/url_helper.dart';
import '../../data/models/order.dart';
import '../../services/qris_service.dart';
import '../../state/store_controller.dart';
import '../widgets/coquette_shell.dart';
import '../widgets/dashed_border_box.dart';
import '../widgets/status_badge.dart';

class PaymentQrisPage extends StatefulWidget {
  const PaymentQrisPage({
    super.key,
    required this.controller,
    this.qrisService,
  });

  final StoreController controller;
  final QrisService? qrisService;

  @override
  State<PaymentQrisPage> createState() => _PaymentQrisPageState();
}

class _PaymentQrisPageState extends State<PaymentQrisPage> {
  final ImagePicker _picker = ImagePicker();
  late final QrisService _qrisService;
  late final String _orderCode;
  late Future<QrisPayload> _qrisFuture;

  Uint8List? _proofBytes;
  String? _proofFileName;
  StoreOrder? _createdOrder;

  @override
  void initState() {
    super.initState();
    _qrisService = widget.qrisService ?? QrisService.fromConfig();
    _orderCode = generateOrderCode();
    _qrisFuture = _qrisService.createPaymentQris(
      orderCode: _orderCode,
      amount: widget.controller.cartTotal,
      customerEmail: widget.controller.currentUser?.email,
    );
  }

  void _reloadQris() {
    setState(() {
      _qrisFuture = _qrisService.createPaymentQris(
        orderCode: _orderCode,
        amount: widget.controller.cartTotal,
        customerEmail: widget.controller.currentUser?.email,
      );
    });
  }

  Future<void> _copyOrderCode(String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('Kode pesanan $code disalin ♡')),
      );
  }

  Future<void> _copyAmount(int amount) async {
    await Clipboard.setData(ClipboardData(text: amount.toString()));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Nominal ${formatRupiah(amount)} ($amount) disalin ♡'),
        ),
      );
  }

  Future<void> _pickProof() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      setState(() {
        _proofBytes = bytes;
        _proofFileName = file.name;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memilih gambar: $e')),
      );
    }
  }

  Future<void> _confirmOrder() async {
    final bytes = _proofBytes;
    final fileName = _proofFileName;
    if (bytes == null || fileName == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unggah bukti transfer QRIS terlebih dahulu ya.'),
        ),
      );
      return;
    }

    final created = await widget.controller.submitOrder(
      proofBytes: bytes,
      proofFileName: fileName,
      preferredOrderCode: _orderCode,
    );

    if (!mounted) return;
    if (created != null) {
      setState(() => _createdOrder = created);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Pesanan ${created.orderCode} berhasil dibuat! ♡'),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.controller.errorMessage ?? 'Gagal membuat pesanan.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = _createdOrder;
    return Scaffold(
      body: CoquetteShell(
        maxWidth: 500,
        child: order != null
            ? _OrderSuccessView(
                order: order,
                onCopyCode: () => _copyOrderCode(order.orderCode),
                onDone: () => Navigator.of(context).pop(true),
              )
            : _buildPaymentForm(context),
      ),
    );
  }

  Widget _buildPaymentForm(BuildContext context) {
    final total = widget.controller.cartTotal;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: const BoxDecoration(
              color: ArthaniaColors.softWhite,
              border: Border(
                bottom: BorderSide(color: ArthaniaColors.blush, width: 1.2),
              ),
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    color: ArthaniaColors.berry,
                  ),
                ),
                Expanded(
                  child: Text(
                    'Pembayaran QRIS',
                    textAlign: TextAlign.center,
                    style: ArthaniaTypography.display(
                      fontSize: 17.5,
                      color: ArthaniaColors.berry,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _reloadQris,
                  tooltip: 'Muat ulang QRIS',
                  icon: const Icon(
                    Icons.refresh_rounded,
                    color: ArthaniaColors.rose,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: FutureBuilder<QrisPayload>(
              future: _qrisFuture,
              builder: (context, snapshot) {
                final payload = snapshot.data;
                final isLoading =
                    snapshot.connectionState == ConnectionState.waiting &&
                        payload == null;
                final isDynamic = payload?.isDynamic ?? false;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Payment ke sini ya! ♡',
                      textAlign: TextAlign.center,
                      style: ArthaniaTypography.display(
                        fontSize: 16.5,
                        color: ArthaniaColors.berry,
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Badge mode QRIS (dinamis vs statis fallback)
                    if (payload != null) ...[
                      _QrisModeBadge(isDynamic: isDynamic),
                      const SizedBox(height: 10),
                    ],

                    // Kartu QRIS (EMVCo qr_flutter / remote image / static fallback)
                    DashedBorderBox(
                      color: isDynamic
                          ? ArthaniaColors.successMint.withValues(alpha: 0.6)
                          : ArthaniaColors.pastelPink,
                      backgroundColor: Colors.white,
                      borderRadius: 20,
                      strokeWidth: 1.4,
                      dashWidth: 6,
                      dashGap: 4,
                      padding: const EdgeInsets.all(12),
                      child: isLoading
                          ? const SizedBox(
                              height: 240,
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: ArthaniaColors.rose,
                                ),
                              ),
                            )
                          : _buildQrisVisual(payload),
                    ),
                    if (!isDynamic || payload?.notice != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        payload?.notice ??
                            'Mode Statis (Preview): nominal belum terkunci otomatis. '
                                'Mohon cek/masukkan nominal sesuai total pesanan.',
                        textAlign: TextAlign.center,
                        style: ArthaniaTypography.body(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: ArthaniaColors.cocoaMuted,
                          height: 1.35,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),

                    // Kode Pesanan + Tombol Salin
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: ArthaniaColors.cream,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: ArthaniaColors.pastelPink),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Kode Pesanan',
                                  style: ArthaniaTypography.body(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: ArthaniaColors.cocoaMuted,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _orderCode,
                                  style: ArthaniaTypography.tabular(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                    color: ArthaniaColors.berry,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _copyOrderCode(_orderCode),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 7,
                              ),
                              minimumSize: Size.zero,
                            ),
                            icon: const Icon(Icons.copy_rounded, size: 15),
                            label: const Text(
                              'Salin',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Nominal Pembayaran (tabularFigures + indikator terkunci)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: ArthaniaColors.blush.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: ArthaniaColors.pastelPink),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                isDynamic
                                    ? Icons.lock_rounded
                                    : Icons.info_outline_rounded,
                                size: 14,
                                color: isDynamic
                                    ? ArthaniaColors.successMint
                                    : ArthaniaColors.warningAmber,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  isDynamic
                                      ? 'Total Pembayaran (Terkunci Otomatis)'
                                      : 'Total Pembayaran',
                                  textAlign: TextAlign.center,
                                  style: ArthaniaTypography.body(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: ArthaniaColors.cocoaMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            formatRupiah(total),
                            style: ArthaniaTypography.tabular(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: ArthaniaColors.berry,
                            ),
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: () => _copyAmount(total),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              minimumSize: Size.zero,
                            ),
                            icon: const Icon(Icons.copy_rounded, size: 14),
                            label: Text(
                              'Salin Nominal ($total)',
                              style: ArthaniaTypography.tabular(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: ArthaniaColors.berry,
                              ),
                            ),
                          ),
                          if (payload?.expiresAt != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Berlaku hingga ${formatDateTime(payload!.expiresAt!)}',
                              style: ArthaniaTypography.tabular(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: ArthaniaColors.cocoaMuted,
                              ),
                            ),
                          ],
                          if (widget.controller.orderNote.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Catatan: ${widget.controller.orderNote}',
                              textAlign: TextAlign.center,
                              style: ArthaniaTypography.body(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: ArthaniaColors.cocoa,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Unggah Bukti Transfer
                    InkWell(
                      onTap: _pickProof,
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: _proofBytes != null
                                ? ArthaniaColors.successMint
                                : ArthaniaColors.dustyRose,
                            width: 1.4,
                          ),
                        ),
                        child: _proofBytes == null
                            ? const Column(
                                children: [
                                  Icon(
                                    Icons.upload_file_rounded,
                                    size: 32,
                                    color: ArthaniaColors.berry,
                                  ),
                                  SizedBox(height: 6),
                                  Text(
                                    'Unggah Bukti Transfer',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: ArthaniaColors.berry,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Format PNG / JPG / WebP (maks. 5 MB)',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: ArthaniaColors.cocoaMuted,
                                    ),
                                  ),
                                ],
                              )
                            : Column(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Image.memory(
                                      _proofBytes!,
                                      height: 160,
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _proofFileName ?? 'bukti_transfer.png',
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: ArthaniaColors.successMint,
                                    ),
                                  ),
                                  const Text(
                                    'Ketuk untuk ganti gambar',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: ArthaniaColors.cocoaMuted,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    AnimatedBuilder(
                      animation: widget.controller,
                      builder: (_, _) {
                        final loading = widget.controller.isSubmittingOrder;
                        return ElevatedButton(
                          onPressed: loading ? null : _confirmOrder,
                          child: loading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Konfirmasi Pesanan ♡'),
                        );
                      },
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQrisVisual(QrisPayload? payload) {
    if (payload != null && payload.isDynamic && payload.hasQrString) {
      return Center(
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              QrImageView(
                data: payload.qrString!,
                version: QrVersions.auto,
                size: 240,
                backgroundColor: Colors.white,
                eyeStyle: const QrEyeStyle(
                  eyeShape: QrEyeShape.square,
                  color: Color(0xFF1F1F1F),
                ),
                dataModuleStyle: const QrDataModuleStyle(
                  dataModuleShape: QrDataModuleShape.square,
                  color: Color(0xFF1F1F1F),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Scan dengan e-wallet / m-banking',
                style: ArthaniaTypography.body(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: ArthaniaColors.cocoaMuted,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (payload != null && payload.isDynamic && payload.hasQrImageUrl) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Image.network(
          payload.qrImageUrl!,
          height: 280,
          fit: BoxFit.contain,
          loadingBuilder: (_, child, progress) {
            if (progress == null) return child;
            return const SizedBox(
              height: 240,
              child: Center(
                child: CircularProgressIndicator(color: ArthaniaColors.rose),
              ),
            );
          },
          errorBuilder: (_, _, _) => Image.asset(
            AppConfig.qrisAsset,
            fit: BoxFit.contain,
          ),
        ),
      );
    }

    // Fallback statis lokal
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Image.asset(
        AppConfig.qrisAsset,
        fit: BoxFit.contain,
      ),
    );
  }
}

class _QrisModeBadge extends StatelessWidget {
  const _QrisModeBadge({required this.isDynamic});

  final bool isDynamic;

  @override
  Widget build(BuildContext context) {
    final bg = isDynamic ? const Color(0xFFE6F6EE) : const Color(0xFFFFF4E5);
    final fg = isDynamic
        ? ArthaniaColors.successMint
        : ArthaniaColors.warningAmber;
    final icon = isDynamic ? Icons.verified_rounded : Icons.warning_amber_rounded;
    final text = isDynamic
        ? 'QRIS Dinamis • Nominal Terkunci'
        : 'QRIS Statis (Preview) • Cek nominal manual';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: fg.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 16, color: fg),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: ArthaniaTypography.body(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderSuccessView extends StatelessWidget {
  const _OrderSuccessView({
    required this.order,
    required this.onCopyCode,
    required this.onDone,
  });

  final StoreOrder order;
  final VoidCallback onCopyCode;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final waUrl = AppConfig.whatsappOrderUrl(
      orderCode: order.orderCode,
      totalFormatted: formatRupiah(order.totalAmount),
      note: order.note,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),
          Center(
            child: Container(
              width: 82,
              height: 82,
              decoration: BoxDecoration(
                color: ArthaniaColors.blush,
                borderRadius: BorderRadius.circular(28),
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                size: 46,
                color: ArthaniaColors.berry,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Pesanan Diterima! ♡',
            textAlign: TextAlign.center,
            style: ArthaniaTypography.display(
              fontSize: 22,
              color: ArthaniaColors.berry,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Terima kasih sudah belanja di Arthania\'s Store. '
            'Admin akan segera memverifikasi bukti pembayaran kamu.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: ArthaniaColors.cocoaMuted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: ArthaniaColors.cream,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: ArthaniaColors.pastelPink),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        order.orderCode,
                        overflow: TextOverflow.ellipsis,
                        style: ArthaniaTypography.tabular(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: ArthaniaColors.berry,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: onCopyCode,
                      tooltip: 'Salin kode pesanan',
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      icon: const Icon(
                        Icons.copy_rounded,
                        size: 16,
                        color: ArthaniaColors.rose,
                      ),
                    ),
                    const Spacer(),
                    StatusBadge(status: order.status),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Total: ${formatRupiah(order.totalAmount)}',
                  style: ArthaniaTypography.tabular(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: ArthaniaColors.cocoa,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Catatan: ${order.note}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: ArthaniaColors.cocoaMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => launchExternalUrl(context, waUrl),
            style: ElevatedButton.styleFrom(
              backgroundColor: ArthaniaColors.whatsappGreen,
            ),
            icon: const Icon(Icons.chat_rounded, size: 19),
            label: const Text('Konfirmasi Cepat via WhatsApp'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: onDone,
            child: const Text('Lihat Status Pesanan di Tab Info'),
          ),
        ],
      ),
    );
  }
}
