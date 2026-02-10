import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:trax_guest_portal/theme/app_colors.dart';
import 'package:trax_guest_portal/helper/screen_size.dart';

/// A beautiful, modern photo gallery widget with thumbnail navigation
/// and smooth animations. Designed for both mobile and desktop.
class PhotoBoothSlider extends StatefulWidget {
  final List<String> photos;
  final double height;
  final double borderRadius;

  const PhotoBoothSlider({
    super.key,
    required this.photos,
    this.height = 220,
    this.borderRadius = 16,
  });

  @override
  State<PhotoBoothSlider> createState() => PhotoBoothSliderState();
}

class PhotoBoothSliderState extends State<PhotoBoothSlider>
    with SingleTickerProviderStateMixin {
  late final PageController _controller;
  late final List<String> _photos;
  late final AnimationController _fadeController;
  int _index = 0;
  Timer? _timer;
  bool _isHovering = false;

  @override
  void initState() {
    super.initState();
    _photos = widget.photos;
    _controller = PageController();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    if (_photos.length > 1) {
      _startAutoPlay();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _precacheImages());
  }

  void _startAutoPlay() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!_isHovering) _next();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  void _next() {
    final next = (_index + 1) % _photos.length;
    _animateTo(next);
  }

  void _prev() {
    final prev = (_index - 1 + _photos.length) % _photos.length;
    _animateTo(prev);
  }

  Future<void> _precacheImages() async {
    if (!mounted) return;
    final futures = _photos.map((url) {
      final image = NetworkImage(url);
      return precacheImage(image, context).catchError((_) {});
    }).toList();
    await Future.wait(futures);
  }

  void _animateTo(int target) {
    if (!mounted) return;
    _controller.animateToPage(
      target,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
    );
  }

  void _onHover(bool hovering) {
    setState(() => _isHovering = hovering);
    if (hovering) {
      _fadeController.forward();
    } else {
      _fadeController.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_photos.isEmpty) return const SizedBox.shrink();

    final isDesktop = ScreenSize.isDesktop(context);
    final isTablet = ScreenSize.isTablet(context);
    final showThumbnails = _photos.length > 1 && (isDesktop || isTablet);
    final thumbnailHeight = isDesktop ? 64.0 : 52.0;
    final mainHeight = widget.height;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Main image viewer
        MouseRegion(
          onEnter: (_) => _onHover(true),
          onExit: (_) => _onHover(false),
          child: Container(
            height: mainHeight,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.borderRadius),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(widget.borderRadius),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Page view for images
                  PageView.builder(
                    controller: _controller,
                    itemCount: _photos.length,
                    onPageChanged: (i) => setState(() => _index = i),
                    itemBuilder: (_, i) => _MainImage(url: _photos[i]),
                  ),

                  // Gradient overlay for better contrast
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    height: 80,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withOpacity(0.4),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Navigation arrows (visible on hover for desktop, always visible on mobile)
                  if (_photos.length > 1)
                    AnimatedBuilder(
                      animation: _fadeController,
                      builder: (context, child) {
                        final showAlways = !isDesktop && !isTablet;
                        final opacity =
                            showAlways ? 1.0 : _fadeController.value;
                        return Opacity(
                          opacity: opacity,
                          child: child,
                        );
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _ModernNavButton(
                            icon: Icons.chevron_left_rounded,
                            onTap: _prev,
                            alignment: Alignment.centerLeft,
                          ),
                          _ModernNavButton(
                            icon: Icons.chevron_right_rounded,
                            onTap: _next,
                            alignment: Alignment.centerRight,
                          ),
                        ],
                      ),
                    ),

                  // Photo counter badge
                  if (_photos.length > 1)
                    Positioned(
                      bottom: 12,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: _PhotoCounterBadge(
                          current: _index + 1,
                          total: _photos.length,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),

        // Thumbnail strip for tablet/desktop
        if (showThumbnails) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: thumbnailHeight,
            child: _ThumbnailStrip(
              photos: _photos,
              currentIndex: _index,
              onTap: _animateTo,
              thumbnailHeight: thumbnailHeight,
            ),
          ),
        ],

        // Dot indicators for mobile (only if no thumbnails shown)
        if (_photos.length > 1 && !showThumbnails) ...[
          const SizedBox(height: 12),
          _DotIndicators(
            count: _photos.length,
            currentIndex: _index,
            onTap: _animateTo,
          ),
        ],
      ],
    );
  }
}

/// Main image display with loading and error states
class _MainImage extends StatelessWidget {
  final String url;

  const _MainImage({required this.url});

  @override
  Widget build(BuildContext context) {
    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Container(
        color: AppColors.surfaceCard,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.image_not_supported_outlined,
              size: 40,
              color: AppColors.textMuted.withOpacity(0.5),
            ),
            const SizedBox(height: 8),
            Text(
              'Unable to load image',
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        final percent = progress.expectedTotalBytes != null
            ? progress.cumulativeBytesLoaded / progress.expectedTotalBytes!
            : null;
        return Container(
          color: AppColors.surfaceCard,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 36,
                  height: 36,
                  child: CircularProgressIndicator(
                    value: percent,
                    strokeWidth: 2.5,
                    backgroundColor: AppColors.borderSubtle,
                    valueColor: AlwaysStoppedAnimation(AppColors.primaryAccent),
                  ),
                ),
                if (percent != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    '${(percent * 100).toInt()}%',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Modern navigation button with glass morphism effect
class _ModernNavButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Alignment alignment;

  const _ModernNavButton({
    required this.icon,
    required this.onTap,
    required this.alignment,
  });

  @override
  State<_ModernNavButton> createState() => _ModernNavButtonState();
}

class _ModernNavButtonState extends State<_ModernNavButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) => setState(() => _isPressed = false),
        onTapCancel: () => setState(() => _isPressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _isPressed ? 0.9 : 1.0,
          duration: const Duration(milliseconds: 100),
          child: ClipOval(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Icon(
                  widget.icon,
                  color: Colors.white,
                  size: 24,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Photo counter badge with glass morphism
class _PhotoCounterBadge extends StatelessWidget {
  final int current;
  final int total;

  const _PhotoCounterBadge({
    required this.current,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.3),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withOpacity(0.2),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.camera_alt_outlined,
                color: Colors.white.withOpacity(0.9),
                size: 14,
              ),
              const SizedBox(width: 6),
              Text(
                '$current / $total',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Thumbnail strip for tablet/desktop navigation
class _ThumbnailStrip extends StatefulWidget {
  final List<String> photos;
  final int currentIndex;
  final Function(int) onTap;
  final double thumbnailHeight;

  const _ThumbnailStrip({
    required this.photos,
    required this.currentIndex,
    required this.onTap,
    required this.thumbnailHeight,
  });

  @override
  State<_ThumbnailStrip> createState() => _ThumbnailStripState();
}

class _ThumbnailStripState extends State<_ThumbnailStrip> {
  late final ScrollController _scrollController;
  final List<GlobalKey> _thumbnailKeys = [];

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    // Create keys for each thumbnail
    for (int i = 0; i < widget.photos.length; i++) {
      _thumbnailKeys.add(GlobalKey());
    }
    // Scroll to initial position after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToThumbnail(widget.currentIndex, animate: false);
    });
  }

  @override
  void didUpdateWidget(_ThumbnailStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    // If the current index changed, scroll to show it
    if (oldWidget.currentIndex != widget.currentIndex) {
      _scrollToThumbnail(widget.currentIndex, animate: true);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  /// Scrolls to make the thumbnail at [index] visible, preferably centered
  void _scrollToThumbnail(int index, {required bool animate}) {
    if (!_scrollController.hasClients) return;
    if (index < 0 || index >= _thumbnailKeys.length) return;

    final key = _thumbnailKeys[index];
    final context = key.currentContext;
    if (context == null) return;

    // Get the RenderBox of the thumbnail
    final RenderBox thumbnailBox = context.findRenderObject() as RenderBox;
    final thumbnailWidth = thumbnailBox.size.width;

    // Get the position of the thumbnail relative to the scroll view
    final RenderBox? scrollBox =
        _scrollController.position.context.storageContext.findRenderObject()
            as RenderBox?;
    if (scrollBox == null) return;

    final thumbnailPosition = thumbnailBox.localToGlobal(Offset.zero);
    final scrollPosition = scrollBox.localToGlobal(Offset.zero);
    final relativePosition = thumbnailPosition.dx - scrollPosition.dx;

    // Calculate viewport width
    final viewportWidth = _scrollController.position.viewportDimension;

    // Calculate desired scroll offset to center the thumbnail
    final currentOffset = _scrollController.offset;
    final thumbnailCenter = relativePosition + (thumbnailWidth / 2);
    final viewportCenter = viewportWidth / 2;
    final desiredOffset = currentOffset + (thumbnailCenter - viewportCenter);

    // Clamp to valid scroll range
    final minScroll = _scrollController.position.minScrollExtent;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final targetOffset = desiredOffset.clamp(minScroll, maxScroll);

    // Scroll to the target position
    if (animate) {
      _scrollController.animateTo(
        targetOffset,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    } else {
      _scrollController.jumpTo(targetOffset);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(widget.photos.length, (index) {
            final isSelected = index == widget.currentIndex;
            return Padding(
              padding: EdgeInsets.only(
                left: index == 0 ? 0 : 8,
              ),
              child: _ThumbnailItem(
                key: _thumbnailKeys[index],
                url: widget.photos[index],
                isSelected: isSelected,
                height: widget.thumbnailHeight,
                onTap: () => widget.onTap(index),
              ),
            );
          }),
        ),
      ),
    );
  }
}

/// Individual thumbnail with selection state
class _ThumbnailItem extends StatefulWidget {
  final String url;
  final bool isSelected;
  final double height;
  final VoidCallback onTap;

  const _ThumbnailItem({
    super.key,
    required this.url,
    required this.isSelected,
    required this.height,
    required this.onTap,
  });

  @override
  State<_ThumbnailItem> createState() => _ThumbnailItemState();
}

class _ThumbnailItemState extends State<_ThumbnailItem> {
  bool _isHovering = false;

  @override
  Widget build(BuildContext context) {
    final width = widget.height * 1.4; // Aspect ratio ~16:11

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovering = true),
      onExit: (_) => setState(() => _isHovering = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          width: width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: widget.isSelected
                  ? AppColors.primaryAccent
                  : _isHovering
                      ? AppColors.primaryAccent.withOpacity(0.5)
                      : Colors.transparent,
              width: 2.5,
            ),
            boxShadow: widget.isSelected
                ? [
                    BoxShadow(
                      color: AppColors.primaryAccent.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.network(
                  widget.url,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: AppColors.surfaceCard,
                    child: Icon(
                      Icons.image_outlined,
                      size: 20,
                      color: AppColors.textMuted.withOpacity(0.5),
                    ),
                  ),
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return Container(
                      color: AppColors.surfaceCard,
                      child: Center(
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.5,
                            valueColor:
                                AlwaysStoppedAnimation(AppColors.textMuted),
                          ),
                        ),
                      ),
                    );
                  },
                ),
                // Darkening overlay for unselected items
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  color: widget.isSelected || _isHovering
                      ? Colors.transparent
                      : Colors.black.withOpacity(0.25),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Dot indicators for mobile navigation
class _DotIndicators extends StatelessWidget {
  final int count;
  final int currentIndex;
  final Function(int) onTap;

  const _DotIndicators({
    required this.count,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(count, (index) {
            final isSelected = index == currentIndex;
            return GestureDetector(
              onTap: () => onTap(index),
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: EdgeInsets.only(left: index == 0 ? 0 : 6),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutCubic,
                  width: isSelected ? 20 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primaryAccent
                        : AppColors.textMuted.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
