import 'package:flutter/material.dart';
import 'package:trax_guest_portal/theme/app_colors.dart';

class GuestPreviewWelcomeSurface extends StatelessWidget {
  final String guestName;
  final DateTime rsvpDeadline;
  final int guestCount;
  final bool canEditCompanionResponses;
  final bool isMobile;

  const GuestPreviewWelcomeSurface({
    super.key,
    required this.guestName,
    required this.rsvpDeadline,
    required this.guestCount,
    required this.canEditCompanionResponses,
    required this.isMobile,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(isMobile ? 16 : 22),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.98),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppColors.borderSubtle,
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.035),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primaryAccent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.waving_hand_rounded,
                  color: AppColors.primaryAccent,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Welcome back, ${_friendlyGuestName(guestName)}',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: isMobile ? 20 : 24,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Review your event details and guest profile below before editing responses.',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _buildInfoBadge(
                icon: Icons.event_available_outlined,
                label: 'RSVP by ${_formatMediumDate(rsvpDeadline)}',
              ),
              _buildInfoBadge(
                icon: Icons.groups_outlined,
                label:
                    'Party size: $guestCount ${guestCount == 1 ? 'guest' : 'guests'}',
              ),
              _buildInfoBadge(
                icon: canEditCompanionResponses
                    ? Icons.edit_note_outlined
                    : Icons.lock_outline_rounded,
                label: canEditCompanionResponses
                    ? 'Companion edits enabled'
                    : 'Companion edits disabled',
                highlighted: canEditCompanionResponses,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoBadge({
    required IconData icon,
    required String label,
    bool highlighted = false,
  }) {
    final backgroundColor = highlighted
        ? AppColors.primaryAccent.withValues(alpha: 0.1)
        : AppColors.surfaceCard;
    final textColor = highlighted ? AppColors.primaryAccent : AppColors.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: highlighted
              ? AppColors.primaryAccent.withValues(alpha: 0.22)
              : AppColors.borderSubtle,
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: textColor),
          const SizedBox(width: 7),
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  String _friendlyGuestName(String value) {
    final cleaned = value.trim();
    if (cleaned.isEmpty) return 'Guest';

    final firstName = cleaned.split(RegExp(r'\s+')).first;
    return firstName[0].toUpperCase() + firstName.substring(1);
  }

  String _formatMediumDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return '${months[(date.month - 1) % 12]} ${date.day}, ${date.year}';
  }
}

class GuestPreviewSectionIntro extends StatelessWidget {
  const GuestPreviewSectionIntro({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: AppColors.primaryAccent.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(
            Icons.view_quilt_outlined,
            size: 20,
            color: AppColors.primaryAccent,
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Preview Details',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              'Event and selected guest information',
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
