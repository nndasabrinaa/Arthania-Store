import 'package:flutter/material.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/arthania_theme.dart';

class HeaderBanner extends StatelessWidget {
  const HeaderBanner({
    super.key,
    this.height = 148,
    this.borderRadius = BorderRadius.zero,
  });

  final double height;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: SizedBox(
        width: double.infinity,
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              AppConfig.headerBannerAsset,
              fit: BoxFit.cover,
              alignment: Alignment.center,
              errorBuilder: (_, _, _) => Container(
                color: ArthaniaColors.blush,
                alignment: Alignment.center,
                child: const Text(
                  "Arthania's Store ♡",
                  style: TextStyle(
                    color: ArthaniaColors.berry,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 28,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withValues(alpha: 0),
                      ArthaniaColors.softWhite.withValues(alpha: 0.92),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
