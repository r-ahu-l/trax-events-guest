import 'package:flutter/material.dart';
import 'package:trax_guest_portal/models/guest_model.dart';
import 'package:trax_guest_portal/theme/app_colors.dart';

class GuestInfoCard extends StatelessWidget {
  final GuestModel guest;

  const GuestInfoCard({
    super.key,
    required this.guest,
  });

  @override
  Widget build(BuildContext context) {
    final details = <_GuestDetailItem>[
      _GuestDetailItem(
          label: 'Name', value: guest.name.trim(), emphasized: true),
      _GuestDetailItem(label: 'Email', value: guest.email.trim()),
      _GuestDetailItem(
        label: 'Batch ID',
        value: (guest.batchId ?? '').trim().isEmpty
            ? 'Not available'
            : guest.batchId!.trim(),
      ),
      _GuestDetailItem(
        label: 'Guest Type',
        value: guest.isCompanion ? 'Companion' : 'Main guest',
        chip: true,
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
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: AppColors.primaryAccent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.person_outline_rounded,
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
                        'Your Information',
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
            ),
            const SizedBox(height: 18),
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 520;
                final tileWidth = isWide
                    ? (constraints.maxWidth - 14) / 2
                    : constraints.maxWidth;

                return Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: details
                      .map(
                        (detail) => SizedBox(
                          width: detail.emphasized
                              ? constraints.maxWidth
                              : tileWidth,
                          child: _GuestDetailTile(item: detail),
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
}

class _GuestDetailItem {
  final String label;
  final String value;
  final bool emphasized;
  final bool chip;

  const _GuestDetailItem({
    required this.label,
    required this.value,
    this.emphasized = false,
    this.chip = false,
  });
}

class _GuestDetailTile extends StatelessWidget {
  final _GuestDetailItem item;

  const _GuestDetailTile({
    required this.item,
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.label,
            style: TextStyle(
              color: AppColors.secondary,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          if (item.chip)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.primaryAccent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                item.value,
                style: TextStyle(
                  color: AppColors.primaryAccent,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            )
          else
            Text(
              item.value.isEmpty ? 'Not available' : item.value,
              style: TextStyle(
                color:
                    item.emphasized ? AppColors.primary : AppColors.secondary,
                fontSize: item.emphasized ? 20 : 15.5,
                fontWeight: item.emphasized ? FontWeight.w800 : FontWeight.w700,
                height: 1.35,
              ),
            ),
        ],
      ),
    );
  }
}
