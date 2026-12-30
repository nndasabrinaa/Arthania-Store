import 'package:flutter/material.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/arthania_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/url_helper.dart';
import '../../state/store_controller.dart';
import '../widgets/coquette_shell.dart';
import '../widgets/header_banner.dart';
import '../widgets/status_badge.dart';
import 'admin_dashboard_page.dart';

class InfoGuidelinesPage extends StatelessWidget {
  const InfoGuidelinesPage({
    super.key,
    required this.controller,
    required this.onSignedOut,
  });

  final StoreController controller;
  final VoidCallback onSignedOut;

  void _openAdmin(BuildContext context) {
    final user = controller.currentUser;
    if (user == null || !user.isAdmin) {
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AdminDashboardPage(controller: controller),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CoquetteShell(
      maxWidth: 640,
      expandToFullHeight: true,
      child: AnimatedBuilder(
        animation: controller,
        builder: (_, _) {
          final orders = controller.myOrders;
          final user = controller.currentUser;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: const BoxDecoration(
                  color: ArthaniaColors.softWhite,
                  border: Border(
                    bottom: BorderSide(color: ArthaniaColors.blush, width: 1.2),
                  ),
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: ArthaniaColors.berry,
                      ),
                    ),
                    const Expanded(
                      child: Text(
                        'Info Toko & Guidelines',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: ArthaniaColors.berry,
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.bottomCenter,
                      children: [
                        const HeaderBanner(height: 145),
                        Positioned(
                          bottom: -42,
                          child: Image.asset(
                            AppConfig.infoChibiAsset,
                            height: 104,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 46),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Profil Toko
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: ArthaniaColors.pastelPink,
                              ),
                            ),
                            child: Column(
                              children: [
                                const Text(
                                  "${AppConfig.storeName} ♡",
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: ArthaniaColors.berry,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'Toko top up game, Robux, joki MLBB & aplikasi premium '
                                  'terpercaya dengan proses cepat dan bergaransi.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: ArthaniaColors.cocoaMuted,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  alignment: WrapAlignment.center,
                                  children: const [
                                    _BadgeTag(text: AppConfig.storeStatus),
                                    _BadgeTag(text: AppConfig.storeWorkHours),
                                    _BadgeTag(text: AppConfig.storeDomain),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Order Guidelines & S&K
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: ArthaniaColors.pastelPink,
                              ),
                            ),
                            child: const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Order Guidelines & S&K',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: ArthaniaColors.berry,
                                  ),
                                ),
                                SizedBox(height: 8),
                                _GuidelineItem(
                                  number: '1',
                                  text: 'Pilih kategori & produk yang kamu inginkan di menu Pricelist.',
                                ),
                                _GuidelineItem(
                                  number: '2',
                                  text: 'Pilih varian nominal, lalu tambahkan ke Keranjang.',
                                ),
                                _GuidelineItem(
                                  number: '3',
                                  text: 'Isi catatan order dengan teliti (ID & Server game / email tujuan).',
                                ),
                                _GuidelineItem(
                                  number: '4',
                                  text: 'Lakukan pembayaran QRIS sesuai total tagihan.',
                                ),
                                _GuidelineItem(
                                  number: '5',
                                  text: 'Unggah bukti transfer & tekan Konfirmasi Pesanan. Estimasi proses 5-30 menit.',
                                ),
                                Divider(height: 18, color: ArthaniaColors.blush),
                                Text(
                                  'Syarat & Ketentuan Singkat:\n'
                                  '• Kesalahan penulisan ID/Server/email bukan tanggung jawab toko.\n'
                                  '• Simpan bukti pembayaran sampai pesanan berstatus Selesai.\n'
                                  '• Klaim garansi berlaku sesuai durasi produk dengan video/screenshot kendala.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: ArthaniaColors.cocoaMuted,
                                    height: 1.45,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Kontak Admin & Proofs
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: ArthaniaColors.pastelPink,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Text(
                                  'Kontak Admin & Testimoni',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: ArthaniaColors.berry,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                _ContactTile(
                                  icon: Icons.chat_rounded,
                                  iconColor: ArthaniaColors.whatsappGreen,
                                  title: 'WhatsApp Admin',
                                  subtitle: AppConfig.whatsappPhoneDisplay,
                                  onTap: () => launchExternalUrl(
                                    context,
                                    AppConfig.whatsappBaseUrl,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                _ContactTile(
                                  icon: Icons.alternate_email_rounded,
                                  iconColor: ArthaniaColors.berry,
                                  title: 'X (Twitter)',
                                  subtitle: AppConfig.xHandle,
                                  onTap: () => launchExternalUrl(
                                    context,
                                    AppConfig.xUrl,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                _ContactTile(
                                  icon: Icons.verified_rounded,
                                  iconColor: ArthaniaColors.rose,
                                  title: 'Proofs & Testimoni',
                                  subtitle: 'Saluran WhatsApp Arthania',
                                  onTap: () => launchExternalUrl(
                                    context,
                                    AppConfig.proofsUrl,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Status Pesanan Saya (Realtime)
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: ArthaniaColors.pastelPink,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  children: [
                                    Icon(
                                      Icons.receipt_long_rounded,
                                      size: 18,
                                      color: ArthaniaColors.berry,
                                    ),
                                    SizedBox(width: 6),
                                    Text(
                                      'Pesanan Saya (Realtime)',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: ArthaniaColors.berry,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                if (orders.isEmpty)
                                  const Text(
                                    'Belum ada pesanan. Yuk checkout pesanan pertamamu!',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: ArthaniaColors.cocoaMuted,
                                    ),
                                  )
                                else
                                  ...orders.map(
                                    (o) => Container(
                                      margin: const EdgeInsets.only(bottom: 8),
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: ArthaniaColors.cream,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: ArthaniaColors.blush,
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  o.orderCode,
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w800,
                                                    color: ArthaniaColors.berry,
                                                  ),
                                                ),
                                              ),
                                              StatusBadge(status: o.status),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${formatRupiah(o.totalAmount)} • ${formatDateTime(o.createdAt)}',
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                              color: ArthaniaColors.cocoa,
                                            ),
                                          ),
                                          if (o.note.isNotEmpty)
                                            Text(
                                              'Catatan: ${o.note}',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: ArthaniaColors.cocoaMuted,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Akses Terpisah Mode Admin / Kasir (khusus role admin)
                          if (user?.isAdmin ?? false) ...[
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: ArthaniaColors.cream,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: ArthaniaColors.dustyRose,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: ArthaniaColors.blush,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Icon(
                                      Icons.admin_panel_settings_rounded,
                                      color: ArthaniaColors.berry,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  const Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Mode Admin / Kasir',
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w800,
                                            color: ArthaniaColors.berry,
                                          ),
                                        ),
                                        Text(
                                          'Akses admin aktif — kelola pesanan & katalog.',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: ArthaniaColors.cocoaMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  OutlinedButton(
                                    onPressed: () => _openAdmin(context),
                                    child: const Text('Buka'),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          const SizedBox(height: 2),
                          OutlinedButton.icon(
                            onPressed: () async {
                              await controller.signOut();
                              if (!context.mounted) return;
                              onSignedOut();
                            },
                            icon: const Icon(Icons.logout_rounded, size: 18),
                            label: const Text('Keluar dari Akun'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BadgeTag extends StatelessWidget {
  const _BadgeTag({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: ArthaniaColors.blush.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: ArthaniaColors.berry,
        ),
      ),
    );
  }
}

class _GuidelineItem extends StatelessWidget {
  const _GuidelineItem({required this.number, required this.text});

  final String number;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 20,
            height: 20,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: ArthaniaColors.blush,
              shape: BoxShape.circle,
            ),
            child: Text(
              number,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: ArthaniaColors.berry,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12.5,
                color: ArthaniaColors.cocoa,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactTile extends StatelessWidget {
  const _ContactTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: ArthaniaColors.cream,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: ArthaniaColors.blush),
        ),
        child: Row(
          children: [
            Icon(icon, color: iconColor, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: ArthaniaColors.cocoa,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: ArthaniaColors.cocoaMuted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.open_in_new_rounded,
              size: 16,
              color: ArthaniaColors.rose,
            ),
          ],
        ),
      ),
    );
  }
}
