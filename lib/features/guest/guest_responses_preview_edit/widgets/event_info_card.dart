import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:trax_guest_portal/models/event.dart';
import 'package:trax_guest_portal/theme/styled_app_text.dart';
import 'package:trax_guest_portal/theme/app_colors.dart';
import 'package:trax_guest_portal/helper/screen_size.dart';
import 'package:trax_guest_portal/controller/global_controllers/guest_controllers/guest_session_controller.dart';
import 'package:trax_guest_portal/features/guest/widgets/photo_booth_slider.dart';

/// Card displaying event information with integrated photo gallery
class EventInfoCard extends StatelessWidget {
  final Event event;

  const EventInfoCard({
    super.key,
    required this.event,
  });

  @override
  Widget build(BuildContext context) {
    final session = Get.find<GuestSessionController>();

    return Obx(() {
      final photos = session.photoBoothUrls.toList();
      final hasPhotos = photos.isNotEmpty;
      final isDesktop = ScreenSize.isDesktop(context);
      final isTablet = ScreenSize.isTablet(context);
      final isWideLayout = hasPhotos && (isTablet || isDesktop);

      return Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.borderSubtle, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Main content area
              Padding(
                padding: EdgeInsets.all(isDesktop ? 28 : (isTablet ? 24 : 20)),
                child: isWideLayout
                    ? _buildWideLayout(context, photos)
                    : _buildNarrowLayout(context, photos, hasPhotos),
              ),
            ],
          ),
        ),
      );
    });
  }

  /// Wide layout for tablet/desktop with side-by-side arrangement
  Widget _buildWideLayout(BuildContext context, List<String> photos) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Event info section
        Expanded(
          flex: 5,
          child: _buildInfoSection(context),
        ),
        const SizedBox(width: 32),
        // Photo gallery section
        Expanded(
          flex: 4,
          child: _buildPhotoSection(context, photos),
        ),
      ],
    );
  }

  /// Narrow layout for mobile with stacked arrangement
  Widget _buildNarrowLayout(
      BuildContext context, List<String> photos, bool hasPhotos) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Photo section at top for mobile (if photos exist)
        if (hasPhotos) ...[
          _buildPhotoSection(context, photos),
          const SizedBox(height: 24),
        ],
        // Event info section
        _buildInfoSection(context),
      ],
    );
  }

  Widget _buildInfoSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section header
        _buildSectionHeader(
          context,
          icon: Icons.celebration_outlined,
          title: 'Event Details',
        ),
        const SizedBox(height: 20),

        // Info items in a clean grid-like layout
        _buildInfoItem(
          context,
          icon: Icons.event_outlined,
          label: 'Event',
          value: event.name,
          isHighlighted: true,
        ),
        _buildDivider(),
        _buildInfoItem(
          context,
          icon: Icons.calendar_today_outlined,
          label: 'Date',
          value: _formatDate(event.date),
        ),
        _buildDivider(),
        _buildInfoItem(
          context,
          icon: Icons.schedule_outlined,
          label: 'Time',
          value: _formatTime(event.startTime, event.endTime),
        ),
        if (event.address.isNotEmpty) ...[
          _buildDivider(),
          _buildInfoItem(
            context,
            icon: Icons.location_on_outlined,
            label: 'Location',
            value: event.address,
          ),
        ],
        if (event.description != null && event.description!.isNotEmpty) ...[
          _buildDivider(),
          _buildInfoItem(
            context,
            icon: Icons.info_outline,
            label: 'About',
            value: event.description!,
            isMultiLine: true,
          ),
        ],
        if (event.dressCode != null && event.dressCode!.isNotEmpty) ...[
          _buildDivider(),
          _buildInfoItem(
            context,
            icon: Icons.checkroom_outlined,
            label: 'Dress Code',
            value: event.dressCode!,
            chipStyle: true,
          ),
        ],
        _buildDivider(),
        _buildInfoItem(
          context,
          icon: Icons.event_available_outlined,
          label: 'RSVP By',
          value: _formatDate(event.rsvpDeadline),
          isDeadline: true,
        ),
        if (event.specialNotes != null && event.specialNotes!.isNotEmpty) ...[
          _buildDivider(),
          _buildInfoItem(
            context,
            icon: Icons.note_outlined,
            label: 'Notes',
            value: event.specialNotes!,
            isMultiLine: true,
          ),
        ],
      ],
    );
  }

  Widget _buildPhotoSection(BuildContext context, List<String> photos) {
    final isDesktop = ScreenSize.isDesktop(context);
    final isTablet = ScreenSize.isTablet(context);

    // Calculate appropriate height based on screen size
    final sliderHeight = isDesktop ? 260.0 : (isTablet ? 220.0 : 200.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(
          context,
          icon: Icons.photo_library_outlined,
          title: 'Event Gallery',
          subtitle:
              '${photos.length} ${photos.length == 1 ? 'photo' : 'photos'}',
        ),
        const SizedBox(height: 16),
        PhotoBoothSlider(
          photos: photos,
          height: sliderHeight,
          borderRadius: 14,
        ),
      ],
    );
  }

  Widget _buildSectionHeader(
    BuildContext context, {
    required IconData icon,
    required String title,
    String? subtitle,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.primaryAccent.withOpacity(0.12),
                AppColors.primaryAccent.withOpacity(0.06),
              ],
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            color: AppColors.primaryAccent,
            size: 22,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText.styledHeadingSmall(
                context,
                title,
                weight: FontWeight.w600,
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Divider(
        height: 1,
        color: AppColors.borderSubtle,
      ),
    );
  }

  Widget _buildInfoItem(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    bool isHighlighted = false,
    bool isMultiLine = false,
    bool chipStyle = false,
    bool isDeadline = false,
  }) {
    return Row(
      crossAxisAlignment:
          isMultiLine ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        // Icon
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: isDeadline
                ? Colors.amber.withOpacity(0.1)
                : AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            size: 18,
            color: isDeadline ? Colors.amber.shade700 : AppColors.primaryAccent,
          ),
        ),
        const SizedBox(width: 14),
        // Content
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 3),
              if (chipStyle)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primaryAccent.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    value,
                    style: TextStyle(
                      color: AppColors.primaryAccent,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                )
              else
                Text(
                  value,
                  style: TextStyle(
                    color:
                        isHighlighted ? AppColors.primary : AppColors.secondary,
                    fontSize: isHighlighted ? 16 : 14,
                    fontWeight:
                        isHighlighted ? FontWeight.w600 : FontWeight.w500,
                    height: isMultiLine ? 1.5 : 1.3,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    final months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    final days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday'
    ];
    final weekday = days[(date.weekday - 1) % 7];
    final month = months[date.month - 1];
    return '$weekday, $month ${date.day}, ${date.year}';
  }

  String _formatTime(TimeOfDay start, TimeOfDay end) {
    String formatTimeOfDay(TimeOfDay time) {
      final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
      final minute = time.minute.toString().padLeft(2, '0');
      final period = time.period == DayPeriod.am ? 'AM' : 'PM';
      return '$hour:$minute $period';
    }

    return '${formatTimeOfDay(start)} – ${formatTimeOfDay(end)}';
  }
}
