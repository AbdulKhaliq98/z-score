import 'dart:ui';
import 'package:flutter/material.dart';

class DisclaimerTicker extends StatefulWidget {
  const DisclaimerTicker({super.key});

  @override
  State<DisclaimerTicker> createState() => _DisclaimerTickerState();
}

class _DisclaimerTickerState extends State<DisclaimerTicker>
    with SingleTickerProviderStateMixin {

  late final AnimationController _controller;
  bool isPaused = false;

  /// 🧠 CLEAN ENTERPRISE MESSAGES
  final List<String> messages = const [
    "Data is provisional — Final PMR may vary",
    "Metrics are refreshed daily",
    "Use insights for reference, not official reporting",
  ];

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();
  }

  void _toggle() {
    setState(() {
      isPaused = !isPaused;
      isPaused ? _controller.stop() : _controller.repeat();
    });
  }

  void _details() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F0F0F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Text(
                "System Notices",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 12),
              Text(
                "Data shown in this app is for analytical purposes only and may differ from official records.",
                style: TextStyle(color: Colors.white70),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {

    final fullText = messages.join("   •   ");

    return GestureDetector(
      onTap: _toggle,
      onLongPress: _details,

      child: Container(
        height: 36,

        decoration: BoxDecoration(
          color: const Color(0xFF0B0F0C),
          border: Border(
            bottom: BorderSide(
              color: Colors.green.withOpacity(0.15),
              width: 1,
            ),
          ),
        ),

        child: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),

            child: Row(
              children: [

                /// 🔔 ICON
                AnimatedBuilder(
                  animation: _controller,
                  builder: (_, __) {
                    final pulse =
                        0.85 + (0.15 * (1 - (_controller.value * 2 - 1).abs()));

                    return Transform.scale(
                      scale: pulse,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 10),
                        child: Icon(
                          Icons.campaign_rounded,
                          color: Color(0xFFFFB020),
                          size: 18,
                        ),
                      ),
                    );
                  },
                ),

                /// 🧾 FIXED MARQUEE (NO MOBILE BUG)
                Expanded(
                  child: ClipRect(
                    child: LayoutBuilder(
                      builder: (context, constraints) {

                        return AnimatedBuilder(
                          animation: _controller,
                          builder: (_, child) {

                            double move = _controller.value *
                                (constraints.maxWidth + 400);

                            return Transform.translate(
                              offset: Offset(-move, 0),
                              child: child,
                            );
                          },

                          /// 🔥 DUPLICATED TEXT FOR INFINITE LOOP
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                fullText,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(width: 80),
                              Text(
                                fullText,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),

                /// ⏸ PAUSE INDICATOR
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 250),
                    opacity: isPaused ? 1 : 0,
                    child: const Icon(
                      Icons.pause_circle_filled,
                      color: Colors.white38,
                      size: 16,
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