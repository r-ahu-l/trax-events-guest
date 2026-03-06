import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:trax_guest_portal/theme/app_colors.dart';

class GuestPortalBanner extends StatelessWidget {
  final String title;
  final String subtitle;
  final String chipLabel;
  final bool isPhone;
  final IconData chipIcon;

  const GuestPortalBanner({
    super.key,
    required this.title,
    required this.subtitle,
    required this.isPhone,
    this.chipLabel = 'Guest Portal',
    this.chipIcon = Icons.person_outline_rounded,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primary,
            AppColors.primary.withValues(alpha: 0.95),
            AppColors.primaryAccent,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.16),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          isPhone ? 18 : 24,
          isPhone ? 16 : 20,
          isPhone ? 18 : 24,
          isPhone ? 16 : 20,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: GoogleFonts.poppins(
                fontSize: isPhone ? 25 : 31,
                fontWeight: FontWeight.w700,
                color: AppColors.white,
                height: 1.15,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              subtitle,
              style: GoogleFonts.poppins(
                fontSize: isPhone ? 13 : 14,
                color: AppColors.white.withValues(alpha: 0.9),
                fontWeight: FontWeight.w400,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 11),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: AppColors.white.withValues(alpha: 0.26),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    chipIcon,
                    size: 14,
                    color: AppColors.white,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    chipLabel,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.white,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
