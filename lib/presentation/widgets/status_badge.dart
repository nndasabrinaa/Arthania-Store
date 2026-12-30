import 'package:flutter/material.dart';

import '../../core/theme/arthania_theme.dart';
import '../../data/models/order.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    switch (status) {
      case OrderStatus.pending:
        bg = const Color(0xFFFFF3E0);
        fg = ArthaniaColors.warningAmber;
        break;
      case OrderStatus.processing:
        bg = const Color(0xFFE8F1FC);
        fg = ArthaniaColors.infoBlue;
        break;
      case OrderStatus.completed:
        bg = const Color(0xFFE6F6EE);
        fg = ArthaniaColors.successMint;
        break;
      case OrderStatus.cancelled:
        bg = const Color(0xFFFDE8EE);
        fg = ArthaniaColors.dangerRose;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: fg.withValues(alpha: 0.25)),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}
