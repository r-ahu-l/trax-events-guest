import 'package:flutter/material.dart';
import 'package:trax_guest_portal/models/event.dart';
import 'package:trax_guest_portal/theme/app_colors.dart';

class EventInfoCard extends StatelessWidget {
  final Event event;

  const EventInfoCard({
    super.key,
    required this.event,
  });

  @override
  Widget build(BuildContext context) {
    final tiles = <_EventDetailTile>[
      _EventDetailTile(
        label: 'Event',
        value: event.name,
        icon: Icons.event_outlined,
        highlighted: true,
        fullWidth: true,
      ),
      _EventDetailTile(
        label: 'Date',
        value: _formatDate(event.date),
        icon: Icons.calendar_today_outlined,
      ),
      _EventDetailTile(
        label: 'Time',
        value: _formatTime(event.startTime, event.endTime),
        icon: Icons.schedule_outlined,
      ),
      _EventDetailTile(
        label: 'Service Type',
        value: _prettyServiceType(event.serviceType.name),
        icon: Icons.restaurant_outlined,
      ),
      _EventDetailTile(
        label: 'RSVP By',
        value: _formatDate(event.rsvpDeadline),
        icon: Icons.event_available_outlined,
      ),
      if (event.address.trim().isNotEmpty)
        _EventDetailTile(
          label: 'Location',
          value: event.address.trim(),
          icon: Icons.location_on_outlined,
          fullWidth: true,
        ),
      if ((event.description ?? '').trim().isNotEmpty)
        _EventDetailTile(
          label: 'Description',
          value: event.description!.trim(),
          icon: Icons.notes_rounded,
          fullWidth: true,
        ),
      if ((event.dressCode ?? '').trim().isNotEmpty)
        _EventDetailTile(
          label: 'Dress Code',
          value: event.dressCode!.trim(),
          icon: Icons.checkroom_outlined,
          fullWidth: true,
          chipStyle: true,
        ),
      if ((event.specialNotes ?? '').trim().isNotEmpty)
        _EventDetailTile(
          label: 'Special Notes',
          value: event.specialNotes!.trim(),
          icon: Icons.info_outline_rounded,
          fullWidth: true,
        ),
    ];

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFFFFF),
            Color(0xFFFBFCFF),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.05),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 18),
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 620;
                final tileWidth = isWide
                    ? (constraints.maxWidth - 14) / 2
                    : constraints.maxWidth;

                return Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: tiles
                      .map(
                        (tile) => SizedBox(
                          width:
                              tile.fullWidth ? constraints.maxWidth : tileWidth,
                          child: _EventDetailsTileWidget(tile: tile),
                        ),
                      )
                      .toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: AppColors.primaryAccent.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            Icons.auto_awesome_outlined,
            color: AppColors.primaryAccent,
            size: 24,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Event Details',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    const months = [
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
      'December',
    ];
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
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

    return '${formatTimeOfDay(start)} - ${formatTimeOfDay(end)}';
  }

  String _prettyServiceType(String value) {
    final cleaned = value.trim();
    if (cleaned.isEmpty) return 'Not specified';

    return cleaned
        .replaceAll('_', ' ')
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
        .join(' ');
  }
}

class _EventDetailTile {
  final String label;
  final String value;
  final IconData icon;
  final bool highlighted;
  final bool fullWidth;
  final bool chipStyle;

  const _EventDetailTile({
    required this.label,
    required this.value,
    required this.icon,
    this.highlighted = false,
    this.fullWidth = false,
    this.chipStyle = false,
  });
}

class _EventDetailsTileWidget extends StatelessWidget {
  final _EventDetailTile tile;

  const _EventDetailsTileWidget({
    required this.tile,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF7FAFF),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        crossAxisAlignment: tile.fullWidth
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              tile.icon,
              size: 20,
              color: AppColors.primaryAccent,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tile.label,
                  style: TextStyle(
                    color: AppColors.secondary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                if (tile.chipStyle)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.primaryAccent.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      tile.value,
                      style: TextStyle(
                        color: AppColors.primaryAccent,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  )
                else
                  Text(
                    tile.value,
                    style: TextStyle(
                      color: tile.highlighted
                          ? AppColors.primary
                          : AppColors.secondary,
                      fontSize: tile.highlighted ? 20 : 15.5,
                      fontWeight:
                          tile.highlighted ? FontWeight.w800 : FontWeight.w700,
                      height: 1.35,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
