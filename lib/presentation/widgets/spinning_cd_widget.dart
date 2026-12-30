import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/arthania_theme.dart';

/// Animasi piringan CD interaktif ("Putar CD") untuk halaman katalog.
/// Tidak membutuhkan file audio eksternal sehingga ringan & aman di web.
class SpinningCdWidget extends StatefulWidget {
  const SpinningCdWidget({super.key});

  @override
  State<SpinningCdWidget> createState() => _SpinningCdWidgetState();
}

class _SpinningCdWidgetState extends State<SpinningCdWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _isPlaying = true;
  double _speed = 1.0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
  }

  void _togglePlay() {
    setState(() {
      _isPlaying = !_isPlaying;
      if (_isPlaying) {
        _controller.repeat();
      } else {
        _controller.stop();
      }
    });
  }

  void _updateSpeed(double value) {
    setState(() {
      _speed = value;
      final ms = (6000 / _speed).round().clamp(1500, 12000);
      _controller.duration = Duration(milliseconds: ms);
      if (_isPlaying) {
        _controller.repeat();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFDE4EC), Color(0xFFF8CAD8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ArthaniaColors.pastelPink, width: 1.2),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: _togglePlay,
            borderRadius: BorderRadius.circular(24),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: ArthaniaColors.dustyRose),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _isPlaying
                        ? Icons.pause_circle_filled_rounded
                        : Icons.play_circle_filled_rounded,
                    color: ArthaniaColors.berry,
                    size: 20,
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    'Putar CD',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: ArthaniaColors.berry,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 4,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                activeTrackColor: ArthaniaColors.berry,
                inactiveTrackColor: Colors.white.withValues(alpha: 0.75),
                thumbColor: ArthaniaColors.berry,
              ),
              child: Slider(
                value: _speed,
                min: 0.5,
                max: 2.5,
                onChanged: _updateSpeed,
              ),
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: _togglePlay,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (_, child) => Transform.rotate(
                angle: _controller.value * 2 * math.pi,
                child: child,
              ),
              child: const _PastelDisc(),
            ),
          ),
        ],
      ),
    );
  }
}

class _PastelDisc extends StatelessWidget {
  const _PastelDisc();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const SweepGradient(
          colors: [
            Color(0xFFFDF2F6),
            Color(0xFFF4B6C9),
            Color(0xFFE7D9FF),
            Color(0xFFFDF2F6),
            Color(0xFFFFE5B8),
            Color(0xFFF4B6C9),
            Color(0xFFFDF2F6),
          ],
        ),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: ArthaniaColors.berry.withValues(alpha: 0.2),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Center(
        child: Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: ArthaniaColors.berry.withValues(alpha: 0.85),
            border: Border.all(color: Colors.white, width: 2.5),
          ),
        ),
      ),
    );
  }
}
