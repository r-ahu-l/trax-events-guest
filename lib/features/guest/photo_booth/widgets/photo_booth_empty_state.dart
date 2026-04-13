import 'package:flutter/material.dart';
import 'package:trax_guest_portal/helper/screen_size.dart';
import 'package:trax_guest_portal/theme/app_colors.dart';

/// Elegant empty state widget for when no photos are available
class PhotoBoothEmptyState extends StatelessWidget {
  const PhotoBoothEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    final isDesktop = ScreenSize.isDesktop(context);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFF9FBFF),
            Color(0xFFF4F8FF),
            Colors.white,
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppColors.primaryAccent.withValues(alpha: 0.12),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                vertical: isDesktop ? 56 : 42,
                horizontal: isDesktop ? 28 : 20,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.primaryAccent.withValues(alpha: 0.08),
                    AppColors.primaryAccent.withValues(alpha: 0.03),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Column(
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: isDesktop ? 148 : 126,
                        height: isDesktop ? 148 : 126,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color:
                                AppColors.primaryAccent.withValues(alpha: 0.12),
                            width: 2,
                          ),
                        ),
                      ),
                      Container(
                        width: isDesktop ? 112 : 98,
                        height: isDesktop ? 112 : 98,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color:
                              AppColors.primaryAccent.withValues(alpha: 0.08),
                        ),
                      ),
                      Container(
                        width: isDesktop ? 82 : 72,
                        height: isDesktop ? 82 : 72,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              AppColors.primaryAccent.withValues(alpha: 0.18),
                              AppColors.primaryAccent.withValues(alpha: 0.1),
                            ],
                          ),
                          border: Border.all(
                            color:
                                AppColors.primaryAccent.withValues(alpha: 0.2),
                            width: 1.5,
                          ),
                        ),
                        child: Icon(
                          Icons.camera_alt_outlined,
                          size: isDesktop ? 36 : 32,
                          color: AppColors.primaryAccent,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: isDesktop ? 32 : 28),
                  Text(
                    'No photos yet',
                    style: TextStyle(
                      fontSize: isDesktop ? 28 : 24,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                      height: 1.08,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: isDesktop ? 400 : 320,
                    ),
                    child: Text(
                      'Photo booth captures will appear here once they\'re uploaded by the event host.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: isDesktop ? 15 : 14,
                        color: AppColors.secondary,
                        fontWeight: FontWeight.w600,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: EdgeInsets.all(isDesktop ? 24 : 20),
              child: Column(
                children: [
                  PhotoBoothInfoTile(
                    icon: Icons.cloud_upload_outlined,
                    iconColor: AppColors.primaryAccent,
                    title: 'Photos uploaded automatically',
                    subtitle: 'Check back soon for the memories',
                  ),
                  const SizedBox(height: 12),
                  PhotoBoothInfoTile(
                    icon: Icons.notifications_active_outlined,
                    iconColor: Colors.green,
                    title: 'Stay tuned',
                    subtitle: 'New photos may be added later',
                  ),
                  const SizedBox(height: 12),
                  PhotoBoothInfoTile(
                    icon: Icons.celebration_outlined,
                    iconColor: Colors.orange,
                    title: 'Enjoy the event',
                    // subtitle: 'Strike a pose at the photo booth',
                    subtitle: '',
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

/// Info tile for empty state instructions
class PhotoBoothInfoTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;

  const PhotoBoothInfoTile({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final hasSubtitle = subtitle.trim().isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.borderSubtle.withValues(alpha: 0.8),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              size: 20,
              color: iconColor,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                if (hasSubtitle) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.secondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
