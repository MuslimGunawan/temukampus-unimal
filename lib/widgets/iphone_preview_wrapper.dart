import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Membungkus aplikasi dengan frame iPhone 13 Pro (390x844) saat dibuka di Chrome/Web layar lebar.
class IPhonePreviewWrapper extends StatefulWidget {
  final Widget child;

  const IPhonePreviewWrapper({super.key, required this.child});

  @override
  State<IPhonePreviewWrapper> createState() => _IPhonePreviewWrapperState();
}

class _IPhonePreviewWrapperState extends State<IPhonePreviewWrapper> {
  bool _usePhoneFrame = true;

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final showWrapper = kIsWeb && screenSize.width > 520;

    if (!showWrapper) {
      return widget.child;
    }

    if (!_usePhoneFrame) {
      return Stack(
        children: [
          widget.child,
          Positioned(
            bottom: 16,
            right: 16,
            child: _buildToggleButton(),
          ),
        ],
      );
    }

    const double phoneWidth = 390;
    const double phoneHeight = 844;
    final availableHeight = (screenSize.height - 40).clamp(520.0, phoneHeight);
    final scale = availableHeight / phoneHeight;

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: Stack(
        children: [
          Center(
            child: Transform.scale(
              scale: scale,
              child: Container(
                width: phoneWidth + 20,
                height: phoneHeight + 20,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(52),
                  border: Border.all(color: const Color(0xFF475569), width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.55),
                      blurRadius: 36,
                      offset: const Offset(0, 18),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(42),
                  child: Stack(
                    children: [
                      MediaQuery(
                        data: MediaQuery.of(context).copyWith(
                          size: const Size(phoneWidth, phoneHeight),
                          padding: const EdgeInsets.only(top: 34, bottom: 16),
                        ),
                        child: SizedBox(
                          width: phoneWidth,
                          height: phoneHeight,
                          child: widget.child,
                        ),
                      ),
                      // Notch iPhone 13 Pro
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: Container(
                            width: 145,
                            height: 26,
                            decoration: const BoxDecoration(
                              color: Color(0xFF0F172A),
                              borderRadius: BorderRadius.vertical(
                                bottom: Radius.circular(18),
                              ),
                            ),
                            child: Center(
                              child: Container(
                                width: 46,
                                height: 4.5,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF334155),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 16,
            right: 16,
            child: _buildToggleButton(),
          ),
        ],
      ),
    );
  }

  Widget _buildToggleButton() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => setState(() => _usePhoneFrame = !_usePhoneFrame),
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B).withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFF475569)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _usePhoneFrame
                    ? Icons.fullscreen_rounded
                    : Icons.phone_iphone_rounded,
                color: Colors.white,
                size: 16,
              ),
              const SizedBox(width: 6),
              Text(
                _usePhoneFrame ? 'Layar Penuh' : 'iPhone 13 Pro',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
