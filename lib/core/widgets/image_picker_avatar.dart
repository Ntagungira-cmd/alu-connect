import 'package:flutter/material.dart';

/// A tappable circular avatar that shows the current image (or an initial /
/// icon fallback) and a camera badge to indicate it's editable.
///
/// Pass [onTap] to trigger the upload flow. While [isLoading] is true the
/// badge is replaced with a progress indicator.
class ImagePickerAvatar extends StatelessWidget {
  const ImagePickerAvatar({
    super.key,
    this.imageUrl,
    this.fallbackText,
    this.fallbackIcon,
    required this.onTap,
    this.isLoading = false,
    this.radius = 44,
  }) : assert(
          fallbackText != null || fallbackIcon != null,
          'Provide either fallbackText or fallbackIcon',
        );

  final String? imageUrl;
  final String? fallbackText;
  final IconData? fallbackIcon;
  final VoidCallback onTap;
  final bool isLoading;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hasImage = imageUrl != null && imageUrl!.isNotEmpty;

    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Stack(
        alignment: Alignment.bottomRight,
        children: [
          CircleAvatar(
            radius: radius,
            backgroundColor: scheme.primaryContainer,
            foregroundImage: hasImage ? NetworkImage(imageUrl!) : null,
            child: hasImage
                ? null
                : fallbackText != null
                    ? Text(
                        fallbackText!,
                        style: TextStyle(
                          fontSize: radius * 0.7,
                          color: scheme.onPrimaryContainer,
                        ),
                      )
                    : Icon(
                        fallbackIcon,
                        size: radius * 0.9,
                        color: scheme.onPrimaryContainer,
                      ),
          ),
          Container(
            width: radius * 0.75,
            height: radius * 0.75,
            decoration: BoxDecoration(
              color: scheme.primary,
              shape: BoxShape.circle,
              border: Border.all(color: scheme.surface, width: 2),
            ),
            child: isLoading
                ? Padding(
                    padding: const EdgeInsets.all(4),
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: scheme.onPrimary,
                    ),
                  )
                : Icon(
                    Icons.camera_alt,
                    size: radius * 0.38,
                    color: scheme.onPrimary,
                  ),
          ),
        ],
      ),
    );
  }
}

/// A tappable rounded-rectangle image picker for logos / banners.
class ImagePickerTile extends StatelessWidget {
  const ImagePickerTile({
    super.key,
    this.imageUrl,
    required this.onTap,
    this.isLoading = false,
    this.label = 'Tap to upload logo',
    this.height = 120,
  });

  final String? imageUrl;
  final VoidCallback onTap;
  final bool isLoading;
  final String label;
  final double height;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hasImage = imageUrl != null && imageUrl!.isNotEmpty;

    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: scheme.outlineVariant),
          image: hasImage
              ? DecorationImage(
                  image: NetworkImage(imageUrl!),
                  fit: BoxFit.contain,
                )
              : null,
        ),
        child: hasImage && !isLoading
            ? Align(
                alignment: Alignment.bottomRight,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: CircleAvatar(
                    radius: 16,
                    backgroundColor: scheme.primary,
                    child: Icon(Icons.edit, size: 16, color: scheme.onPrimary),
                  ),
                ),
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isLoading)
                    CircularProgressIndicator(color: scheme.primary)
                  else ...[
                    Icon(Icons.add_photo_alternate_outlined,
                        size: 36, color: scheme.onSurfaceVariant),
                    const SizedBox(height: 8),
                    Text(label,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            )),
                  ],
                ],
              ),
      ),
    );
  }
}
