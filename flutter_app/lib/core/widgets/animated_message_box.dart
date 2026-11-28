import 'package:flutter/material.dart';

enum MessageBoxType { success, info, warning, error }

/// Shows a floating animated top notification message box.
void showAnimatedMessageBox(
  BuildContext context, {
  required String message,
  String? title,
  MessageBoxType type = MessageBoxType.success,
  Duration duration = const Duration(milliseconds: 2600),
}) {
  final overlay = Overlay.maybeOf(context);
  if (overlay == null) return;

  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (context) => _TopAnimatedBanner(
      message: message,
      title: title,
      type: type,
      duration: duration,
      onDismiss: () {
        if (entry.mounted) entry.remove();
      },
    ),
  );

  overlay.insert(entry);
}

class _TopAnimatedBanner extends StatefulWidget {
  const _TopAnimatedBanner({
    required this.message,
    this.title,
    required this.type,
    required this.duration,
    required this.onDismiss,
  });

  final String message;
  final String? title;
  final MessageBoxType type;
  final Duration duration;
  final VoidCallback onDismiss;

  @override
  State<_TopAnimatedBanner> createState() => _TopAnimatedBannerState();
}

class _TopAnimatedBannerState extends State<_TopAnimatedBanner>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _offsetAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );

    _offsetAnimation = Tween<Offset>(
      begin: const Offset(0, -1.2),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeIn),
    );

    _controller.forward();

    Future.delayed(widget.duration, () {
      if (mounted) {
        _controller.reverse().then((_) => widget.onDismiss());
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
    Color bg;
    Color border;
    Color iconColor;
    IconData icon;

    switch (widget.type) {
      case MessageBoxType.success:
        bg = const Color(0xFF143D2B);
        border = const Color(0xFFC7F36A);
        iconColor = const Color(0xFFC7F36A);
        icon = Icons.check_circle_rounded;
        break;
      case MessageBoxType.info:
        bg = const Color(0xFF1E2D24);
        border = const Color(0xFF39A85A);
        iconColor = const Color(0xFF39A85A);
        icon = Icons.auto_awesome_rounded;
        break;
      case MessageBoxType.warning:
        bg = const Color(0xFF4A2500);
        border = const Color(0xFFFF873D);
        iconColor = const Color(0xFFFF873D);
        icon = Icons.warning_amber_rounded;
        break;
      case MessageBoxType.error:
        bg = const Color(0xFF421010);
        border = const Color(0xFFF04438);
        iconColor = const Color(0xFFF04438);
        icon = Icons.error_rounded;
        break;
    }

    final topPadding = MediaQuery.of(context).padding.top;

    return Positioned(
      top: topPadding + 12,
      left: 16,
      right: 16,
      child: SlideTransition(
        position: _offsetAnimation,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Material(
            color: Colors.transparent,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: border.withValues(alpha: 0.6),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.25),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Icon(icon, color: iconColor, size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (widget.title != null &&
                                widget.title!.isNotEmpty)
                              Text(
                                widget.title!,
                                style: TextStyle(
                                  color: iconColor,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            Text(
                              widget.message,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          _controller.reverse().then((_) => widget.onDismiss());
                        },
                        child: const Icon(
                          Icons.close,
                          color: Colors.white54,
                          size: 18,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// An inline animated message box card that can be embedded directly in screens/forms.
class AnimatedMessageBox extends StatefulWidget {
  const AnimatedMessageBox({
    super.key,
    required this.message,
    this.title,
    this.type = MessageBoxType.info,
    this.action,
  });

  final String message;
  final String? title;
  final MessageBoxType type;
  final Widget? action;

  @override
  State<AnimatedMessageBox> createState() => _AnimatedMessageBoxState();
}

class _AnimatedMessageBoxState extends State<AnimatedMessageBox>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );

    _scaleAnimation = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeIn),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color border;
    Color iconColor;
    Color textColor;
    IconData icon;

    switch (widget.type) {
      case MessageBoxType.success:
        bg = const Color(0xFFDCF2E3);
        border = const Color(0xFF39A85A);
        iconColor = const Color(0xFF143D2B);
        textColor = const Color(0xFF0F2E20);
        icon = Icons.check_circle_rounded;
        break;
      case MessageBoxType.info:
        bg = const Color(0xFFE3EFFC);
        border = const Color(0xFF2F80ED);
        iconColor = const Color(0xFF1550A6);
        textColor = const Color(0xFF0D3268);
        icon = Icons.info_rounded;
        break;
      case MessageBoxType.warning:
        bg = const Color(0xFFFFE8D6);
        border = const Color(0xFFFF873D);
        iconColor = const Color(0xFFC95612);
        textColor = const Color(0xFF7A3300);
        icon = Icons.warning_amber_rounded;
        break;
      case MessageBoxType.error:
        bg = const Color(0xFFFEE4E2);
        border = const Color(0xFFF04438);
        iconColor = const Color(0xFFB42318);
        textColor = const Color(0xFF7A271A);
        icon = Icons.error_rounded;
        break;
    }

    return ScaleTransition(
      scale: _scaleAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: border.withValues(alpha: 0.5), width: 1.2),
          ),
          child: Row(
            children: [
              Icon(icon, color: iconColor, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.title != null && widget.title!.isNotEmpty)
                      Text(
                        widget.title!,
                        style: TextStyle(
                          color: iconColor,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    Text(
                      widget.message,
                      style: TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.action != null) widget.action!,
            ],
          ),
        ),
      ),
    );
  }
}
