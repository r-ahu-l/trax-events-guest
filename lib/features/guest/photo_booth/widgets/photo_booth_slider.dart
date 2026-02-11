import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:trax_guest_portal/helper/screen_size.dart';
import 'package:trax_guest_portal/theme/app_colors.dart';

/// Responsive gallery slider for the Photo Booth page.
class PhotoBoothSlider extends StatefulWidget {
  final List<String> photos;
  final double borderRadius;
  final bool autoPlay;
  final void Function(String url)? onImageTap;

  const PhotoBoothSlider({
    super.key,
    required this.photos,
    this.borderRadius = 16,
    this.autoPlay = true,
    this.onImageTap,
  });

  @override
  State<PhotoBoothSlider> createState() => _PhotoBoothSliderState();
}

class _PhotoBoothSliderState extends State<PhotoBoothSlider>
    with SingleTickerProviderStateMixin {
  late final PageController _controller;
  late final AnimationController _hoverController;
  late final List<String> _photos;
  int _index = 0;
  Timer? _timer;
  bool _isHovering = false;

  @override
  void initState() {
    super.initState();
    _photos = widget.photos;
    _controller = PageController();
    _hoverController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    if (widget.autoPlay && _photos.length > 1) {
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

  Future<void> _precacheImages() async {
    if (!mounted) return;
    final futures = _photos.map((url) {
      final image = NetworkImage(url);
      return precacheImage(image, context).catchError((_) {});
    }).toList();
    await Future.wait(futures);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    _hoverController.dispose();
    super.dispose();
  }

  void _next() {
    if (_photos.isEmpty) return;
    final next = (_index + 1) % _photos.length;
    _animateTo(next);
  }

  void _prev() {
    if (_photos.isEmpty) return;
    final prev = (_index - 1 + _photos.length) % _photos.length;
    _animateTo(prev);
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
      _hoverController.forward();
    } else {
      _hoverController.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_photos.isEmpty) return const SizedBox.shrink();

    final isDesktop = ScreenSize.isDesktop(context);
    final isTablet = ScreenSize.isTablet(context);
    final heroHeight = ScreenSize.pick<double>(
      context,
      phone: 260,
      tablet: 340,
      desktop: 400,
      largeDesktop: 460,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MouseRegion(
          onEnter: (_) => _onHover(true),
          onExit: (_) => _onHover(false),
          child: Container(
            height: heroHeight,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.borderRadius),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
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
                  PageView.builder(
                    controller: _controller,
                    itemCount: _photos.length,
                    onPageChanged: (i) => setState(() => _index = i),
                    itemBuilder: (_, i) {
                      final url = _photos[i];
                      return GestureDetector(
                        onTap: widget.onImageTap == null
                            ? null
                            : () => widget.onImageTap!(url),
                        child: _HeroImage(url: url),
                      );
                    },
                  ),
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    height: 100,
                    child: IgnorePointer(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withOpacity(0.5),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (_photos.length > 1 && (isDesktop || isTablet))
                    AnimatedBuilder(
                      animation: _hoverController,
                      builder: (context, child) {
                        return Opacity(
                          opacity: 0.6 + (_hoverController.value * 0.4),
                          child: child,
                        );
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _GlassNavButton(
                              icon: Icons.chevron_left_rounded, onTap: _prev),
                          _GlassNavButton(
                              icon: Icons.chevron_right_rounded, onTap: _next),
                        ],
                      ),
                    ),
                  if (!isDesktop && !isTablet && _photos.length > 1) ...[
                    Positioned(
                      left: 8,
                      top: 0,
                      bottom: 0,
                      child: Center(
                          child: _GlassNavButton(
                              icon: Icons.chevron_left_rounded,
                              onTap: _prev,
                              small: true)),
                    ),
                    Positioned(
                      right: 8,
                      top: 0,
                      bottom: 0,
                      child: Center(
                          child: _GlassNavButton(
                              icon: Icons.chevron_right_rounded,
                              onTap: _next,
                              small: true)),
                    ),
                  ],
                  // if (_photos.length > 1)
                  //   Positioned(
                  //     bottom: 14,
                  //     left: 0,
                  //     right: 0,
                  //     child: Center(
                  //         child: _PhotoCounterBadge(
                  //             current: _index + 1, total: _photos.length)),
                  //   ),
                  if (widget.onImageTap != null && (isDesktop || isTablet))
                    Positioned(
                      top: 14,
                      right: 14,
                      child: AnimatedBuilder(
                        animation: _hoverController,
                        builder: (context, child) => Opacity(
                            opacity: _hoverController.value, child: child),
                        child: const _TapToViewBadge(),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (_photos.length > 1 && (isDesktop || isTablet)) ...[
          const SizedBox(height: 16),
          _ThumbnailStrip(
              photos: _photos,
              currentIndex: _index,
              onTap: _animateTo,
              thumbnailHeight: isDesktop ? 72.0 : 60.0),
        ],
        if (_photos.length > 1 && !isDesktop && !isTablet) ...[
          const SizedBox(height: 14),
          _DotsIndicator(
              count: _photos.length, index: _index, onTap: _animateTo),
        ],
      ],
    );
  }
}

class _HeroImage extends StatelessWidget {
  final String url;
  const _HeroImage({required this.url});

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
            Icon(Icons.image_not_supported_outlined,
                size: 48, color: AppColors.textMuted.withOpacity(0.5)),
            const SizedBox(height: 12),
            Text('Unable to load image',
                style: TextStyle(color: AppColors.textMuted, fontSize: 14)),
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
                    width: 40,
                    height: 40,
                    child: CircularProgressIndicator(
                        value: percent,
                        strokeWidth: 3,
                        backgroundColor: AppColors.borderSubtle,
                        valueColor:
                            AlwaysStoppedAnimation(AppColors.primaryAccent))),
                if (percent != null) ...[
                  const SizedBox(height: 10),
                  Text('${(percent * 100).toInt()}%',
                      style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 13,
                          fontWeight: FontWeight.w500))
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _GlassNavButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool small;
  const _GlassNavButton(
      {required this.icon, required this.onTap, this.small = false});
  @override
  State<_GlassNavButton> createState() => _GlassNavButtonState();
}

class _GlassNavButtonState extends State<_GlassNavButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final size = widget.small ? 36.0 : 44.0;
    final iconSize = widget.small ? 22.0 : 26.0;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: widget.small ? 4 : 12),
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
                width: size,
                height: size,
                decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: Colors.white.withOpacity(0.3), width: 1)),
                child: Icon(widget.icon, color: Colors.white, size: iconSize),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// class _PhotoCounterBadge extends StatelessWidget {
//   final int current;
//   final int total;
//   const _PhotoCounterBadge({required this.current, required this.total});

//   @override
//   Widget build(BuildContext context) {
//     return ClipRRect(
//       borderRadius: BorderRadius.circular(20),
//       child: BackdropFilter(
//         filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
//         child: Container(
//           padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
//           decoration: BoxDecoration(
//               color: Colors.black.withOpacity(0.3),
//               borderRadius: BorderRadius.circular(20),
//               border:
//                   Border.all(color: Colors.white.withOpacity(0.2), width: 1)),
//           child: Row(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               Icon(Icons.photo_library_outlined,
//                   color: Colors.white.withOpacity(0.9), size: 14),
//               const SizedBox(width: 6),
//               Text('\$current / \$total',
//                   style: const TextStyle(
//                       color: Colors.white,
//                       fontSize: 12,
//                       fontWeight: FontWeight.w600,
//                       letterSpacing: 0.5)),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }

class _TapToViewBadge extends StatelessWidget {
  const _TapToViewBadge();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.3),
              borderRadius: BorderRadius.circular(20),
              border:
                  Border.all(color: Colors.white.withOpacity(0.2), width: 1)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.zoom_in_rounded,
                  color: Colors.white.withOpacity(0.9), size: 14),
              const SizedBox(width: 5),
              Text('Tap to view',
                  style: TextStyle(
                      color: Colors.white.withOpacity(0.95),
                      fontSize: 11,
                      fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThumbnailStrip extends StatefulWidget {
  final List<String> photos;
  final int currentIndex;
  final Function(int) onTap;
  final double thumbnailHeight;
  const _ThumbnailStrip(
      {required this.photos,
      required this.currentIndex,
      required this.onTap,
      required this.thumbnailHeight});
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
    for (int i = 0; i < widget.photos.length; i++) {
      _thumbnailKeys.add(GlobalKey());
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToThumbnail(widget.currentIndex, animate: false);
    });
  }

  @override
  void didUpdateWidget(_ThumbnailStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) {
      _scrollToThumbnail(widget.currentIndex, animate: true);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToThumbnail(int index, {required bool animate}) {
    if (!_scrollController.hasClients) return;
    if (index < 0 || index >= _thumbnailKeys.length) return;
    final key = _thumbnailKeys[index];
    final ctx = key.currentContext;
    if (ctx == null) return;
    final RenderBox thumbnailBox = ctx.findRenderObject() as RenderBox;
    final thumbnailWidth = thumbnailBox.size.width;
    final RenderBox? scrollBox =
        _scrollController.position.context.storageContext.findRenderObject()
            as RenderBox?;
    if (scrollBox == null) return;
    final thumbnailPosition = thumbnailBox.localToGlobal(Offset.zero);
    final scrollPosition = scrollBox.localToGlobal(Offset.zero);
    final relativePosition = thumbnailPosition.dx - scrollPosition.dx;
    final viewportWidth = _scrollController.position.viewportDimension;
    final currentOffset = _scrollController.offset;
    final thumbnailCenter = relativePosition + (thumbnailWidth / 2);
    final viewportCenter = viewportWidth / 2;
    final desiredOffset = currentOffset + (thumbnailCenter - viewportCenter);
    final minScroll = _scrollController.position.minScrollExtent;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final targetOffset = desiredOffset.clamp(minScroll, maxScroll);
    if (animate) {
      _scrollController.animateTo(targetOffset,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic);
    } else {
      _scrollController.jumpTo(targetOffset);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.thumbnailHeight,
      child: Center(
        child: SingleChildScrollView(
          controller: _scrollController,
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(widget.photos.length, (index) {
              final isSelected = index == widget.currentIndex;
              return Padding(
                padding: EdgeInsets.only(left: index == 0 ? 0 : 10),
                child: _ThumbnailItem(
                    key: _thumbnailKeys[index],
                    url: widget.photos[index],
                    isSelected: isSelected,
                    height: widget.thumbnailHeight,
                    onTap: () => widget.onTap(index)),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _ThumbnailItem extends StatefulWidget {
  final String url;
  final bool isSelected;
  final double height;
  final VoidCallback onTap;
  const _ThumbnailItem(
      {super.key,
      required this.url,
      required this.isSelected,
      required this.height,
      required this.onTap});
  @override
  State<_ThumbnailItem> createState() => _ThumbnailItemState();
}

class _ThumbnailItemState extends State<_ThumbnailItem> {
  bool _isHovering = false;

  @override
  Widget build(BuildContext context) {
    final width = widget.height * 1.5;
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
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: widget.isSelected
                    ? AppColors.primaryAccent
                    : _isHovering
                        ? AppColors.primaryAccent.withOpacity(0.5)
                        : AppColors.borderSubtle,
                width: widget.isSelected ? 2.5 : 1.5),
            boxShadow: widget.isSelected
                ? [
                    BoxShadow(
                        color: AppColors.primaryAccent.withOpacity(0.25),
                        blurRadius: 10,
                        offset: const Offset(0, 4))
                  ]
                : null,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.network(widget.url,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                        color: AppColors.surfaceCard,
                        child: Icon(Icons.image_outlined,
                            size: 20,
                            color: AppColors.textMuted.withOpacity(0.5))),
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      return Container(
                          color: AppColors.surfaceCard,
                          child: Center(
                              child: SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation(
                                          AppColors.textMuted)))));
                    }),
                AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    color: widget.isSelected || _isHovering
                        ? Colors.transparent
                        : Colors.black.withOpacity(0.2)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DotsIndicator extends StatelessWidget {
  final int count;
  final int index;
  final Function(int) onTap;
  const _DotsIndicator(
      {required this.count, required this.index, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.borderSubtle),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2))
            ]),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(count, (i) {
            final active = i == index;
            return GestureDetector(
              onTap: () => onTap(i),
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: EdgeInsets.only(left: i == 0 ? 0 : 8),
                child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOutCubic,
                    width: active ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                        color: active
                            ? AppColors.primaryAccent
                            : AppColors.textMuted.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(4))),
              ),
            );
          }),
        ),
      ),
    );
  }
}
