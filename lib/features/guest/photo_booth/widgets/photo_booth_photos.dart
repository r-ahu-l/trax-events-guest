import 'package:flutter/material.dart';
import 'package:trax_guest_portal/theme/app_colors.dart';
import 'package:intl/intl.dart';
import 'package:trax_guest_portal/helper/screen_size.dart';

/// PhotoBoothSlider now renders a Google-Photos‑style grid gallery with
/// search and view toggles (dense/comfortable). The public API is unchanged.
class PhotoBoothPhotos extends StatefulWidget {
  final List<String> photos;
  final double borderRadius;
  final bool autoPlay; // kept for backwards compatibility, no-op
  final void Function(String url, int index)? onImageTap;

  const PhotoBoothPhotos({
    super.key,
    required this.photos,
    this.borderRadius = 16,
    this.autoPlay = true,
    this.onImageTap,
  });

  @override
  State<PhotoBoothPhotos> createState() => _PhotoBoothPhotosState();
}

class _PhotoBoothPhotosState extends State<PhotoBoothPhotos> {
  late List<String> _photos;
  String _query = '';
  bool _dense = true;

  @override
  void initState() {
    super.initState();
    _photos = widget.photos;
  }

  @override
  void didUpdateWidget(covariant PhotoBoothPhotos oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.photos != widget.photos) {
      _photos = widget.photos;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_photos.isEmpty) return const SizedBox.shrink();

    final filtered = _query.isEmpty
        ? _photos
        : _photos
            .where((p) => p.toLowerCase().contains(_query.toLowerCase()))
            .toList();

    final isDesktop = ScreenSize.isDesktop(context);
    final isTablet = ScreenSize.isTablet(context);
    final crossAxisCount = ScreenSize.pick<int>(
      context,
      phone: _dense ? 2 : 2,
      tablet: _dense ? 3 : 2,
      desktop: _dense ? 5 : 4,
      largeDesktop: _dense ? 6 : 5,
    );
    final spacing = _dense ? 12.0 : 16.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _GalleryToolbar(
          total: _photos.length,
          onSearch: (value) => setState(() => _query = value),
          dense: _dense,
          onToggleDensity: () => setState(() => _dense = !_dense),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: filtered.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            mainAxisSpacing: spacing,
            crossAxisSpacing: spacing,
            childAspectRatio: 1,
          ),
          itemBuilder: (context, index) {
            final url = filtered[index];
            final originalIndex = widget.photos.indexOf(url);
            return _PhotoTile(
              url: url,
              index: originalIndex >= 0 ? originalIndex : index,
              borderRadius: widget.borderRadius,
              onTap: widget.onImageTap,
              showHoverBadge: isDesktop || isTablet,
            );
          },
        ),
      ],
    );
  }
}

class _GalleryToolbar extends StatelessWidget {
  final int total;
  final ValueChanged<String> onSearch;
  final bool dense;
  final VoidCallback onToggleDensity;

  const _GalleryToolbar({
    required this.total,
    required this.onSearch,
    required this.dense,
    required this.onToggleDensity,
  });

  @override
  Widget build(BuildContext context) {
    final dateLabel = DateFormat('MMMM d, yyyy').format(DateTime.now());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Photos',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            const Spacer(),
            _ViewToggle(dense: dense, onToggle: onToggleDensity),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          '$total ${total == 1 ? 'image' : 'images'}',
          style: TextStyle(
            color: AppColors.textMuted,
            fontSize: 14,
          ),
        ),
      ],
    );
  }
}

class _ViewToggle extends StatelessWidget {
  final bool dense;
  final VoidCallback onToggle;
  const _ViewToggle({required this.dense, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        children: [
          _ToggleIcon(
            icon: Icons.grid_view_rounded,
            active: !dense,
            onTap: !dense ? null : onToggle,
          ),
          _ToggleIcon(
            icon: Icons.view_comfy_alt_rounded,
            active: dense,
            onTap: dense ? null : onToggle,
          ),
        ],
      ),
    );
  }
}

class _ToggleIcon extends StatelessWidget {
  final IconData icon;
  final bool active;
  final VoidCallback? onTap;
  const _ToggleIcon(
      {required this.icon, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: active ? AppColors.primaryAccent.withOpacity(0.08) : null,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          icon,
          size: 18,
          color: active ? AppColors.primaryAccent : AppColors.textMuted,
        ),
      ),
    );
  }
}

class _PhotoTile extends StatelessWidget {
  final String url;
  final int index;
  final double borderRadius;
  final void Function(String url, int index)? onTap;
  final bool showHoverBadge;
  const _PhotoTile({
    required this.url,
    required this.index,
    required this.borderRadius,
    required this.onTap,
    required this.showHoverBadge,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Material(
        color: Colors.white,
        child: InkWell(
          onTap: onTap == null ? null : () => onTap!(url, index),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: AppColors.surfaceCard,
                  child: Icon(Icons.image_outlined,
                      size: 36, color: AppColors.textMuted),
                ),
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return Container(
                    color: AppColors.surfaceCard,
                    child: Center(
                      child: SizedBox(
                        width: 26,
                        height: 26,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          valueColor:
                              AlwaysStoppedAnimation(AppColors.primaryAccent),
                        ),
                      ),
                    ),
                  );
                },
              ),
              if (showHoverBadge)
                Positioned(
                  top: 10,
                  right: 10,
                  child: _TapToViewBadge(),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TapToViewBadge extends StatelessWidget {
  const _TapToViewBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.55),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: const [
          Icon(Icons.zoom_in_rounded, color: Colors.white, size: 14),
          SizedBox(width: 5),
          Text(
            'View',
            style: TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
