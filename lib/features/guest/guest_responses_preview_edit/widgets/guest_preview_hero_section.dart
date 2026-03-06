import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:trax_guest_portal/models/event.dart';
import 'package:trax_guest_portal/models/guest_model.dart';
import 'package:trax_guest_portal/theme/app_colors.dart';

class GuestPreviewHeroSection extends StatelessWidget {
  final Event event;
  final GuestModel guest;
  final String? imageUrl;
  final bool isDesktop;
  final bool isTablet;
  final bool isMobile;
  final int partySize;

  const GuestPreviewHeroSection({
    super.key,
    required this.event,
    required this.guest,
    required this.imageUrl,
    required this.isDesktop,
    required this.isTablet,
    required this.isMobile,
    required this.partySize,
  });

  @override
  Widget build(BuildContext context) {
    final hasImage = (imageUrl ?? '').trim().isNotEmpty;
    final radius = BorderRadius.circular(isMobile ? 22 : 30);
    final contentPadding = isMobile ? 16.0 : 24.0;
    final heroHeight = isDesktop
        ? 420.0
        : isTablet
            ? 360.0
            : 300.0;

    final heroStack = Stack(
      fit: StackFit.expand,
      children: [
        if (hasImage)
          Image.network(
            imageUrl!,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _buildMissingHeroImage(),
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;
              return Container(
                color: AppColors.surfaceCard,
                alignment: Alignment.center,
                child: CircularProgressIndicator(
                  strokeWidth: 2.6,
                  color: AppColors.primaryAccent,
                  value: progress.expectedTotalBytes != null
                      ? progress.cumulativeBytesLoaded /
                          progress.expectedTotalBytes!
                      : null,
                ),
              );
            },
          ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.black.withValues(alpha: hasImage ? 0.16 : 0.12),
                  AppColors.black.withValues(alpha: hasImage ? 0.36 : 0.26),
                  AppColors.black.withValues(alpha: 0.76),
                ],
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
          ),
        ),
        if (isDesktop || isTablet)
          Positioned(
            right: -40,
            bottom: -56,
            child: Container(
              width: 210,
              height: 210,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primaryAccent.withValues(alpha: 0.12),
              ),
            ),
          ),
        Positioned(
          top: contentPadding,
          left: contentPadding,
          right: contentPadding,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: _buildHeroPill(
                  icon: Icons.auto_awesome_outlined,
                  label: _eventTypeLabel(event.eventType),
                ),
              ),
              const Spacer(),
              if (!isMobile || partySize > 1)
                _buildHeroPill(
                  icon: Icons.groups_2_outlined,
                  label: '$partySize ${partySize == 1 ? 'Guest' : 'Guests'}',
                ),
            ],
          ),
        ),
        Positioned(
          left: contentPadding,
          right: contentPadding,
          bottom: contentPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                event.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: isMobile ? 25 : 34,
                  fontWeight: FontWeight.w700,
                  color: AppColors.white,
                  height: 1.12,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Welcome, ${_friendlyGuestName(guest.name)}',
                style: TextStyle(
                  color: AppColors.white.withValues(alpha: 0.88),
                  fontSize: isMobile ? 14 : 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _buildHeroMetaChip(
                    icon: Icons.calendar_today_outlined,
                    label: _formatMediumDate(event.date),
                  ),
                  _buildHeroMetaChip(
                    icon: Icons.schedule_outlined,
                    label: _formatTimeRange(event.startTime, event.endTime),
                  ),
                  if (event.address.trim().isNotEmpty)
                    _buildHeroMetaChip(
                      icon: Icons.location_on_outlined,
                      label: _compactAddress(event.address),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );

    return Container(
      height: heroHeight,
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: AppColors.borderSubtle, width: 1),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.08),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
        gradient: hasImage
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.primary,
                  AppColors.primary.withValues(alpha: 0.88),
                  AppColors.secondary,
                ],
              ),
      ),
      clipBehavior: Clip.antiAlias,
      child: hasImage
          ? Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => _showHeroImagePopup(context, imageUrl!),
                child: heroStack,
              ),
            )
          : heroStack,
    );
  }

  Widget _buildMissingHeroImage() {
    return Container(
      color: AppColors.surfaceCard,
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.image_not_supported_outlined,
            size: 46,
            color: AppColors.textMuted.withValues(alpha: 0.7),
          ),
          const SizedBox(height: 10),
          Text(
            'Cover image is unavailable',
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroPill({
    required IconData icon,
    required String label,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: AppColors.white.withValues(alpha: 0.35),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 15,
                color: AppColors.white,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroMetaChip({
    required IconData icon,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: AppColors.white.withValues(alpha: 0.25),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: AppColors.white.withValues(alpha: 0.94),
            size: 14,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: AppColors.white.withValues(alpha: 0.92),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showHeroImagePopup(
    BuildContext context,
    String imageUrl,
  ) async {
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close image preview',
      barrierColor: AppColors.black.withValues(alpha: 0.92),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (context, animation, secondaryAnimation) {
        return SafeArea(
          child: Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.of(context).maybePop(),
                  child: const SizedBox.expand(),
                ),
              ),
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 24,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.sizeOf(context).width * 0.95,
                      maxHeight: MediaQuery.sizeOf(context).height * 0.84,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.black,
                          border: Border.all(
                            color: AppColors.white.withValues(alpha: 0.2),
                            width: 1,
                          ),
                        ),
                        child: InteractiveViewer(
                          minScale: 1,
                          maxScale: 4,
                          child: Image.network(
                            imageUrl,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => Container(
                              color: AppColors.surfaceCard,
                              alignment: Alignment.center,
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                'Unable to load full image',
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 12,
                right: 12,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => Navigator.of(context).maybePop(),
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.white.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.white.withValues(alpha: 0.24),
                          width: 1,
                        ),
                      ),
                      child: Icon(
                        Icons.close,
                        color: AppColors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.98, end: 1).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  String _eventTypeLabel(String value) {
    final cleaned = value.trim();
    if (cleaned.isEmpty) return 'Invited Event';

    final normalized = cleaned.replaceAll('_', ' ').replaceAll('-', ' ');
    final words = normalized
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .map((w) => '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
        .toList();
    final label = words.join(' ');
    return label.length > 22 ? '${label.substring(0, 22)}...' : label;
  }

  String _friendlyGuestName(String value) {
    final cleaned = value.trim();
    if (cleaned.isEmpty) return 'Guest';

    final firstName = cleaned.split(RegExp(r'\s+')).first;
    return firstName[0].toUpperCase() + firstName.substring(1);
  }

  String _compactAddress(String value) {
    final cleaned = value.replaceAll('\n', ' ').trim();
    if (cleaned.length <= 46) return cleaned;
    return '${cleaned.substring(0, 46)}...';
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

  String _formatTimeRange(TimeOfDay start, TimeOfDay end) {
    String format(TimeOfDay t) {
      final hour = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
      final minute = t.minute.toString().padLeft(2, '0');
      final suffix = t.period == DayPeriod.am ? 'AM' : 'PM';
      return '$hour:$minute $suffix';
    }

    return '${format(start)} - ${format(end)}';
  }
}
