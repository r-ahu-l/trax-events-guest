import 'package:flutter/material.dart';
import 'package:trax_guest_portal/theme/app_colors.dart';

class AttachButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool isPhone;

  const AttachButton({
    super.key,
    required this.onPressed,
    required this.isPhone,
  });

  @override
  Widget build(BuildContext context) {
    final size = isPhone ? 46.0 : 50.0;
    final iconSize = isPhone ? 20.0 : 22.0;

    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: onPressed != null
              ? const Color(0xFFF4F8FF)
              : const Color(0xFFF5F6F8),
          shape: BoxShape.circle,
          border: Border.all(
            color: onPressed != null
                ? AppColors.primaryAccent.withValues(alpha: 0.16)
                : AppColors.borderSubtle.withValues(alpha: 0.9),
          ),
        ),
        child: Icon(
          Icons.add_rounded,
          size: iconSize,
          color:
              onPressed != null ? AppColors.primaryAccent : AppColors.textMuted,
        ),
      ),
    );
  }
}

class SendButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool isPhone;

  const SendButton({
    super.key,
    required this.onPressed,
    required this.isPhone,
  });

  @override
  Widget build(BuildContext context) {
    final size = isPhone ? 46.0 : 50.0;
    final iconSize = isPhone ? 19.0 : 21.0;
    final isActive = onPressed != null;

    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: isActive
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF4A7BFF),
                    Color(0xFF2F6AF6),
                  ],
                )
              : null,
          color: isActive ? null : const Color(0xFFF1F3F7),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: AppColors.primaryAccent.withValues(alpha: 0.24),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ]
              : null,
        ),
        child: Icon(
          Icons.send_rounded,
          size: iconSize,
          color: isActive ? Colors.white : AppColors.textMuted,
        ),
      ),
    );
  }
}
