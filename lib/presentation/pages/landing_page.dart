import 'package:flutter/material.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/arthania_theme.dart';
import '../../core/utils/url_helper.dart';
import '../../state/store_controller.dart';
import '../widgets/coquette_shell.dart';
import '../widgets/dashed_border_box.dart';
import '../widgets/header_banner.dart';
import 'category_page.dart';
import 'store_shell_page.dart';

class LandingPage extends StatelessWidget {
  const LandingPage({
    super.key,
    required this.controller,
    required this.onSignedOut,
  });

  final StoreController controller;
  final VoidCallback onSignedOut;

  void _openCategories(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CategoryPage(
          controller: controller,
          onSignedOut: onSignedOut,
        ),
      ),
    );
  }

  void _openInfo(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StoreShellPage(
          controller: controller,
          initialTabIndex: 2,
          onSignedOut: onSignedOut,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CoquetteShell(
        maxWidth: 480,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top bar bersih: domain + ikon sosmed (X & WhatsApp saja, tanpa teks Proofs)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: const BoxDecoration(
                  color: ArthaniaColors.softWhite,
                  border: Border(
                    bottom: BorderSide(color: ArthaniaColors.blush, width: 1.2),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: ArthaniaColors.blush,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.storefront_rounded,
                        size: 16,
                        color: ArthaniaColors.berry,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        AppConfig.storeDomain,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: ArthaniaColors.berry,
                        ),
                      ),
                    ),
                    _SocialIconButton(
                      tooltip: 'X (${AppConfig.xHandle})',
                      onTap: () => launchExternalUrl(context, AppConfig.xUrl),
                      child: const Text(
                        '𝕏',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: ArthaniaColors.berry,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    _SocialIconButton(
                      tooltip: 'WhatsApp (${AppConfig.whatsappPhoneDisplay})',
                      onTap: () => launchExternalUrl(
                        context,
                        AppConfig.whatsappBaseUrl,
                      ),
                      child: const Icon(
                        Icons.chat_rounded,
                        size: 16,
                        color: ArthaniaColors.whatsappGreen,
                      ),
                    ),
                  ],
                ),
              ),
              const HeaderBanner(height: 156),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Status buka & jam operasional
                    Row(
                      children: [
                        Expanded(
                          child: _StatusPill(
                            icon: Icons.circle,
                            iconSize: 8,
                            iconColor: ArthaniaColors.whatsappGreen,
                            text: AppConfig.storeStatus,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: _StatusPill(
                            icon: Icons.schedule_rounded,
                            iconSize: 13,
                            iconColor: ArthaniaColors.berry,
                            text: AppConfig.storeWorkHours,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    // Kartu utama ala mockup landing card
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 10,
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFFFF0F5), Color(0xFFFDE2EC)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: ArthaniaColors.pastelPink,
                                width: 1.2,
                              ),
                            ),
                            child: Column(
                              children: [
                                const Text(
                                  "Arthania's Page! ♡",
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                    color: ArthaniaColors.berry,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  AppConfig.storeTagline,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: ArthaniaColors.cocoaMuted,
                                    height: 1.3,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Image.asset(
                                  AppConfig.infoChibiAsset,
                                  height: 112,
                                  fit: BoxFit.contain,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 11,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _LandingMenuButton(
                                title: 'Guidelines &\nInfo Toko',
                                trailing: const Icon(
                                  Icons.favorite_border_rounded,
                                  size: 16,
                                  color: ArthaniaColors.berry,
                                ),
                                onTap: () => _openInfo(context),
                              ),
                              const SizedBox(height: 8),
                              _LandingMenuButton(
                                title: 'Pricelist',
                                highlighted: true,
                                trailing: const Icon(
                                  Icons.favorite_rounded,
                                  size: 16,
                                  color: Colors.white,
                                ),
                                onTap: () => _openCategories(context),
                              ),
                              const SizedBox(height: 8),
                              _LandingMenuButton(
                                title: 'Proofs',
                                trailing: const Icon(
                                  Icons.open_in_new_rounded,
                                  size: 16,
                                  color: ArthaniaColors.berry,
                                ),
                                onTap: () => launchExternalUrl(
                                  context,
                                  AppConfig.proofsUrl,
                                ),
                              ),
                              const SizedBox(height: 8),
                              InkWell(
                                onTap: () => launchExternalUrl(
                                  context,
                                  AppConfig.whatsappBaseUrl,
                                ),
                                borderRadius: BorderRadius.circular(14),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE9FBF1),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: ArthaniaColors.whatsappGreen
                                          .withValues(alpha: 0.45),
                                    ),
                                  ),
                                  child: const Row(
                                    children: [
                                      Icon(
                                        Icons.chat_rounded,
                                        color: ArthaniaColors.whatsappGreen,
                                        size: 18,
                                      ),
                                      SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'order here\nWhatsApp',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            height: 1.2,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF1A7C44),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    AnimatedBuilder(
                      animation: controller,
                      builder: (_, _) {
                        final user = controller.currentUser;
                        if (user == null) return const SizedBox.shrink();
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: ArthaniaColors.cream,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: ArthaniaColors.blush,
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.verified_rounded,
                                size: 16,
                                color: ArthaniaColors.rose,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Hai, ${user.fullName.isEmpty ? user.email : user.fullName}!'
                                  '${user.isAdmin ? ' (Admin)' : ''}',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: ArthaniaColors.cocoaMuted,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: () async {
                                  await controller.signOut();
                                  onSignedOut();
                                },
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  minimumSize: Size.zero,
                                ),
                                child: const Text(
                                  'Keluar',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: ArthaniaColors.berry,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    Text(
                      "( ${AppConfig.storeName} • ${AppConfig.storeDomain} )",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: ArthaniaColors.cocoaMuted.withValues(alpha: 0.8),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SocialIconButton extends StatelessWidget {
  const _SocialIconButton({
    required this.tooltip,
    required this.onTap,
    required this.child,
  });

  final String tooltip;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: ArthaniaColors.cream,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: ArthaniaColors.pastelPink),
          ),
          alignment: Alignment.center,
          child: child,
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.icon,
    required this.iconSize,
    required this.iconColor,
    required this.text,
  });

  final IconData icon;
  final double iconSize;
  final Color iconColor;
  final String text;

  @override
  Widget build(BuildContext context) {
    return DashedBorderBox(
      color: ArthaniaColors.dustyRose,
      backgroundColor: ArthaniaColors.cream,
      borderRadius: 999,
      strokeWidth: 1.2,
      dashWidth: 4,
      dashGap: 3,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: iconSize, color: iconColor),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: ArthaniaTypography.body(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: ArthaniaColors.berry,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LandingMenuButton extends StatelessWidget {
  const _LandingMenuButton({
    required this.title,
    required this.trailing,
    required this.onTap,
    this.highlighted = false,
  });

  final String title;
  final Widget trailing;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: highlighted ? ArthaniaColors.rose : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: highlighted
                  ? ArthaniaColors.berry.withValues(alpha: 0.25)
                  : ArthaniaColors.pastelPink,
              width: 1.2,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.25,
                    fontWeight: FontWeight.w800,
                    color: highlighted ? Colors.white : ArthaniaColors.berry,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              trailing,
            ],
          ),
        ),
      ),
    );
  }
}
