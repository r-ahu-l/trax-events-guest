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
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.borderSubtle.withOpacity(0.8),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Column(
          children: [
            // Decorative top section with gradient
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                vertical: isDesktop ? 60 : 48,
                horizontal: 24,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.primaryAccent.withOpacity(0.06),
                    AppColors.primaryAccent.withOpacity(0.02),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Column(
                children: [
                  // Animated camera icon container
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      // Outer pulse ring
                      Container(
                        width: isDesktop ? 140 : 120,
                        height: isDesktop ? 140 : 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.primaryAccent.withOpacity(0.1),
                            width: 2,
                          ),
                        ),
                      ),
                      // Middle ring
                      Container(
                        width: isDesktop ? 110 : 95,
                        height: isDesktop ? 110 : 95,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primaryAccent.withOpacity(0.06),
                        ),
                      ),
                      // Inner circle with icon
                      Container(
                        width: isDesktop ? 80 : 70,
                        height: isDesktop ? 80 : 70,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              AppColors.primaryAccent.withOpacity(0.15),
                              AppColors.primaryAccent.withOpacity(0.08),
                            ],
                          ),
                          border: Border.all(
                            color: AppColors.primaryAccent.withOpacity(0.2),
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
                  // Title
                  Text(
                    'No photos yet',
                    style: TextStyle(
                      fontSize: isDesktop ? 24 : 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Description
                  Container(
                    constraints: BoxConstraints(
                      maxWidth: isDesktop ? 400 : 320,
                    ),
                    child: Text(
                      'Photo booth captures will appear here once they\'re uploaded by the event host.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: isDesktop ? 15 : 14,
                        color: AppColors.textMuted,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Info cards section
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
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard.withOpacity(0.6),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.borderSubtle.withOpacity(0.6),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.1),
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
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textMuted,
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
