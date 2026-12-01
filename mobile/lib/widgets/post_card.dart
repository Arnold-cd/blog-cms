import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:intl/intl.dart";
import "../models/post.dart";
import "../providers/app_providers.dart";
import "../services/meetei_mayek_service.dart";
import "../theme/app_theme.dart";
import "adaptive_image.dart";

class PostCard extends ConsumerWidget {
  final Post post;
  final VoidCallback onTap;
  final bool isFeatured;

  const PostCard({
    super.key,
    required this.post,
    required this.onTap,
    this.isFeatured = false,
  });

  String _formatDate(String rawDate) {
    if (rawDate.isEmpty) return "";
    try {
      final parsed = DateTime.parse(rawDate);
      return DateFormat("MMM d, yyyy").format(parsed);
    } catch (_) {
      return rawDate;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final gold = AppTheme.accent(isDark);
    final isBookmarked = ref.watch(bookmarksProvider).contains(post.id);
    final isPinned = ref.watch(pinnedPostsProvider).contains(post.id);

    if (isFeatured) {
      return _buildFeaturedCard(
          context, ref, isDark, gold, isBookmarked, isPinned);
    }

    return _buildCompactCard(
        context, ref, isDark, gold, isBookmarked, isPinned);
  }

  Future<void> _togglePin(
    BuildContext context,
    WidgetRef ref,
    bool isPinned,
  ) async {
    HapticFeedback.mediumImpact();
    final ok = await ref.read(pinnedPostsProvider.notifier).toggle(post.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        content: Text(
          ok
              ? (isPinned ? "Removed from pinned" : "Pinned to top of feed")
              : "You can pin up to 3 articles",
        ),
      ),
    );
  }

  Widget _buildFeaturedCard(
    BuildContext context,
    WidgetRef ref,
    bool isDark,
    Color gold,
    bool isBookmarked,
    bool isPinned,
  ) {
    return SizedBox(
      width: 280,
      height: 196,
      child: Material(
        color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: AppTheme.border(isDark)),
        ),
        child: InkWell(
          onTap: onTap,
          onLongPress: () => _togglePin(context, ref, isPinned),
          child: Stack(
            fit: StackFit.expand,
            children: [
              AdaptiveImage(
                imageUrl: post.thumbnailUrl,
                fit: BoxFit.cover,
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.08),
                      Colors.black.withValues(alpha: 0.35),
                      Colors.black.withValues(alpha: 0.88),
                    ],
                    stops: const [0.0, 0.45, 1.0],
                  ),
                ),
              ),
              Positioned(
                top: 12,
                left: 12,
                right: 12,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.darkGold,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        post.category.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                          color: Color(0xFF1C1A15),
                        ),
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isPinned) ...[
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.45),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.push_pin_rounded,
                              size: 14,
                              color: AppTheme.darkGold,
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Material(
                          color: Colors.black.withValues(alpha: 0.45),
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () {
                              HapticFeedback.selectionClick();
                              ref.read(bookmarksProvider.notifier).toggle(post.id);
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(7),
                              child: Icon(
                                isBookmarked
                                    ? Icons.bookmark_rounded
                                    : Icons.bookmark_outline_rounded,
                                size: 16,
                                color: isBookmarked ? AppTheme.darkGold : Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 14,
                right: 14,
                bottom: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      post.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.serif(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            "${post.author}  ·  ${post.readingTimeMin} min read",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: Colors.white.withValues(alpha: 0.8),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCompactCard(
    BuildContext context,
    WidgetRef ref,
    bool isDark,
    Color gold,
    bool isBookmarked,
    bool isPinned,
  ) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isPinned
              ? gold.withValues(alpha: 0.45)
              : AppTheme.border(isDark),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          onLongPress: () => _togglePin(context, ref, isPinned),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Left Rounded Thumbnail
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 94,
                    height: 94,
                    child: AdaptiveImage(
                      imageUrl: post.thumbnailUrl,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // Right Content Column
                Expanded(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 94),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Category Eyebrow + Bookmark
                        Row(
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      post.category.toUpperCase(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.8,
                                        color: gold,
                                      ),
                                    ),
                                  ),
                                  if (post.language == "mni") ...[
                                    const SizedBox(width: 6),
                                    Text(
                                      MeeteiMayekService
                                          .convertUnicodeToPukokFont("ꯃꯤ"),
                                      style: TextStyle(
                                        fontFamily: "PukokEeyek",
                                        fontSize: 11,
                                        color: gold,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            if (isPinned)
                              GestureDetector(
                                onTap: () => _togglePin(context, ref, isPinned),
                                behavior: HitTestBehavior.opaque,
                                child: Padding(
                                  padding: const EdgeInsets.only(left: 8),
                                  child: Icon(
                                    Icons.push_pin_rounded,
                                    size: 16,
                                    color: gold,
                                  ),
                                ),
                              ),
                            GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                ref
                                    .read(bookmarksProvider.notifier)
                                    .toggle(post.id);
                              },
                              behavior: HitTestBehavior.opaque,
                              child: Padding(
                                padding: const EdgeInsets.only(left: 8),
                                child: Icon(
                                  isBookmarked
                                      ? Icons.bookmark_rounded
                                      : Icons.bookmark_outline_rounded,
                                  size: 18,
                                  color: isBookmarked
                                      ? gold
                                      : AppTheme.textSecondary(isDark),
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 6),

                        // 2-Line Serif Title
                        Text(
                          post.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.serif(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                            color: AppTheme.textPrimary(isDark),
                          ),
                        ),

                        const SizedBox(height: 8),

                        // Author Avatar + Name + Date
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 9,
                              backgroundColor: AppTheme.accentSurface(isDark),
                              child: Text(
                                post.author.isNotEmpty
                                    ? post.author[0].toUpperCase()
                                    : "A",
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  color: gold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                post.author,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.textPrimary(isDark),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _formatDate(post.date),
                              style: TextStyle(
                                fontSize: 10.5,
                                color: AppTheme.textSecondary(isDark),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
