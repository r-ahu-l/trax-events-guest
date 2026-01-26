import 'package:flutter/material.dart';
import 'package:trax_guest_portal/theme/app_colors.dart';

/// A reusable scaffold with full-screen background image and transparent content wrapper
///
/// This widget provides a consistent layout pattern for screens that need:
/// - Full-screen background image
/// - Transparent content overlay
/// - Responsive content wrapper
///
/// Usage:
/// ```dart
/// BackgroundScaffold(
///   child: YourContentWidget(),
/// )
/// ```
class BackgroundScaffold extends StatelessWidget {
  /// The main content to display over the background
  final Widget child;

  /// Optional app bar widget
  final PreferredSizeWidget? appBar;

  /// Whether to extend the body behind the app bar
  final bool extendBodyBehindAppBar;

  /// Background color for the scaffold (shows if background image fails to load)
  final Color? backgroundColor;

  /// Optional maximum width for the content wrapper
  final double? maxWidth;

  /// Alignment for the content wrapper
  final Alignment contentAlignment;

  const BackgroundScaffold({
    super.key,
    required this.child,
    this.appBar,
    this.extendBodyBehindAppBar = true,
    this.backgroundColor,
    this.maxWidth,
    this.contentAlignment = Alignment.center,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: extendBodyBehindAppBar,
      backgroundColor: backgroundColor ?? AppColors.borderSubtle,
      appBar: appBar,
      body: Stack(
        children: [
          // Full Screen Background Layer with image
          Positioned.fill(
            child: Stack(
              children: [
                // Background Image
                Positioned.fill(
                  child: Image.asset(
                    'assets/photos/welcome_background.jpg',
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      // Fallback to gradient if image fails to load
                      return Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              AppColors.primaryAccent,
                              AppColors.primary,
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                // Transparent color overlay
                Positioned.fill(
                  child: Container(
                    color: AppColors.primaryAccent.withOpacity(0.6),
                  ),
                ),
              ],
            ),
          ),
          // Content Layer with wrapper
          child,
        ],
      ),
    );
  }
}
