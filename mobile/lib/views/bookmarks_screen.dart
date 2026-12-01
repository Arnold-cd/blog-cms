import "package:cached_network_image/cached_network_image.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "../models/pdf_document.dart";
import "../providers/app_providers.dart";
import "../providers/library_providers.dart";
import "../providers/monetization_provider.dart";
import "../theme/app_theme.dart";
import "../widgets/monetization_modal.dart";
import "../widgets/post_card.dart";
import "pdf_viewer_screen.dart";
import "post_detail_screen.dart";

class BookmarksScreen extends ConsumerWidget {
  const BookmarksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bookmarks = ref.watch(bookmarksProvider);
    final postsAsync = ref.watch(postsProvider);
    final downloadedDocs = ref.watch(downloadedDocumentsProvider);
    final isLifetimeAdFree = ref.watch(monetizationProvider).isLifetimeAdFree;

    final savedPosts = postsAsync.maybeWhen(
      data: (posts) => posts.where((p) => bookmarks.contains(p.id)).toList(),
      orElse: () => [],
    );

    final gold = AppTheme.accent(isDark);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Editorial Header
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Saved",
                          style: AppTheme.serif(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.4,
                            color: AppTheme.textPrimary(isDark),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          "Available offline",
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppTheme.textSecondary(isDark),
                          ),
                        ),
                      ],
                    ),
                    if (!isLifetimeAdFree)
                      Tooltip(
                        message: "Read Without Ads",
                        child: Material(
                          color: AppTheme.accentSurface(isDark),
                          shape: CircleBorder(
                            side: BorderSide(
                              color: gold.withValues(alpha: 0.25),
                              width: 0.8,
                            ),
                          ),
                          child: InkWell(
                            onTap: () => MonetizationModal.show(context),
                            customBorder: const CircleBorder(),
                            child: SizedBox(
                              width: 38,
                              height: 38,
                              child: Icon(
                                Icons.workspace_premium_outlined,
                                size: 19,
                                color: gold,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // Segmented Pill Switcher
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppTheme.elevated(isDark),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppTheme.border(isDark), width: 0.8),
                  ),
                  child: TabBar(
                    dividerColor: Colors.transparent,
                    indicatorSize: TabBarIndicatorSize.tab,
                    indicator: BoxDecoration(
                      color: isDark ? AppTheme.darkSurface : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppTheme.border(isDark),
                        width: 0.8,
                      ),
                    ),
                    labelColor: AppTheme.textPrimary(isDark),
                    unselectedLabelColor: AppTheme.textSecondary(isDark),
                    labelStyle: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                    unselectedLabelStyle: const TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 13,
                    ),
                    tabs: [
                      Tab(text: "Articles · ${savedPosts.length}"),
                      Tab(text: "PDF Books · ${downloadedDocs.length}"),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 8),

              Expanded(
                child: TabBarView(
                  children: [
                    // Tab 1: Saved Articles
                    _buildArticlesTab(context, ref, savedPosts, theme, isDark),

                    // Tab 2: Downloaded Offline PDFs
                    _buildPdfTab(context, ref, downloadedDocs, isDark, theme),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildArticlesTab(
    BuildContext context,
    WidgetRef ref,
    List<dynamic> savedPosts,
    ThemeData theme,
    bool isDark,
  ) {
    final gold = AppTheme.accent(isDark);
    if (savedPosts.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.border(isDark), width: 1),
                ),
                alignment: Alignment.center,
                child: Container(
                  width: 66,
                  height: 66,
                  decoration: BoxDecoration(
                    color: AppTheme.accentSurface(isDark),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.bookmark_outline_rounded,
                    size: 28,
                    color: gold,
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Text(
                "No saved articles yet",
                style: AppTheme.serif(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary(isDark),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "Bookmark articles from the SLLK feed to read them anytime, even offline.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.45,
                  color: AppTheme.textSecondary(isDark),
                ),
              ),
              const SizedBox(height: 22),
              ElevatedButton(
                onPressed: () {
                  ref.read(selectedNavIndexProvider.notifier).state = 0;
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: gold,
                  foregroundColor:
                      isDark ? const Color(0xFF1C1A15) : Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 26,
                    vertical: 13,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                child: const Text(
                  "Browse the feed",
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        if (savedPosts.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "${savedPosts.length} saved article${savedPosts.length == 1 ? '' : 's'}",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.6),
                  ),
                ),
                TextButton.icon(
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text("Clear Bookmarks?"),
                        content: const Text("Are you sure you want to remove all saved articles?"),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            child: const Text("Cancel"),
                          ),
                          TextButton(
                            onPressed: () {
                              for (final p in savedPosts) {
                                ref.read(bookmarksProvider.notifier).toggle(p.id);
                              }
                              Navigator.of(ctx).pop();
                            },
                            child: const Text(
                              "Clear All",
                              style: TextStyle(color: Colors.redAccent),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                  icon: const Icon(Icons.delete_sweep_outlined, size: 16, color: Colors.redAccent),
                  label: const Text("Clear All", style: TextStyle(fontSize: 12, color: Colors.redAccent)),
                ),
              ],
            ),
          ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 4),
            physics: const BouncingScrollPhysics(),
            itemCount: savedPosts.length,
            itemBuilder: (context, index) {
              final post = savedPosts[index];
              return PostCard(
                post: post,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => PostDetailScreen(post: post),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPdfTab(
    BuildContext context,
    WidgetRef ref,
    List<PdfDocument> downloadedDocs,
    bool isDark,
    ThemeData theme,
  ) {
    final gold = AppTheme.accent(isDark);
    if (downloadedDocs.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.border(isDark), width: 1),
                ),
                alignment: Alignment.center,
                child: Container(
                  width: 66,
                  height: 66,
                  decoration: BoxDecoration(
                    color: AppTheme.accentSurface(isDark),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.menu_book_outlined,
                    size: 28,
                    color: gold,
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Text(
                "No downloaded PDFs yet",
                style: AppTheme.serif(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary(isDark),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "Download manuscripts and books from the Library tab to read anytime without an internet connection.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.45,
                  color: AppTheme.textSecondary(isDark),
                ),
              ),
              const SizedBox(height: 22),
              ElevatedButton(
                onPressed: () {
                  ref.read(selectedNavIndexProvider.notifier).state = 1;
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: gold,
                  foregroundColor:
                      isDark ? const Color(0xFF1C1A15) : Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 26,
                    vertical: 13,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                child: const Text(
                  "Browse the library",
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "${downloadedDocs.length} downloaded PDF${downloadedDocs.length == 1 ? '' : 's'} available offline",
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.6),
                ),
              ),
              TextButton.icon(
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text("Clear Offline PDFs?"),
                      content: const Text("Are you sure you want to remove all downloaded PDF files from offline storage?"),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          child: const Text("Cancel"),
                        ),
                        TextButton(
                          onPressed: () async {
                            Navigator.of(ctx).pop();
                            await ref.read(downloadedPdfsProvider.notifier).clearAllDownloads();
                          },
                          child: const Text(
                            "Clear All",
                            style: TextStyle(color: Colors.redAccent),
                          ),
                        ),
                      ],
                    ),
                  );
                },
                icon: const Icon(Icons.delete_sweep_outlined, size: 16, color: Colors.redAccent),
                label: const Text("Clear All", style: TextStyle(fontSize: 12, color: Colors.redAccent)),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
            physics: const BouncingScrollPhysics(),
            itemCount: downloadedDocs.length,
            itemBuilder: (context, index) {
              final doc = downloadedDocs[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1C1C22) : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.06),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PdfViewerScreen(document: doc),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(14),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Cover or Icon
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            width: 60,
                            height: 84,
                            color: isDark ? const Color(0xFF282830) : const Color(0xFFF3F4F6),
                            child: doc.coverUrl.isNotEmpty
                                ? CachedNetworkImage(
                                    imageUrl: doc.coverUrl,
                                    fit: BoxFit.cover,
                                    errorWidget: (context, url, error) => const Center(
                                      child: Icon(Icons.picture_as_pdf_rounded, color: Color(0xFFD97706), size: 30),
                                    ),
                                  )
                                : const Center(
                                    child: Icon(Icons.picture_as_pdf_rounded, color: Color(0xFFD97706), size: 30),
                                  ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Details
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF10B981).withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 10),
                                        SizedBox(width: 3),
                                        Text(
                                          "Ready Offline",
                                          style: TextStyle(
                                            color: Color(0xFF10B981),
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    doc.category,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      color: isDark ? Colors.white54 : Colors.black54,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                doc.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  height: 1.25,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "${doc.author} • ${doc.displayFileSize}",
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: isDark ? Colors.white54 : Colors.black54,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Delete Button
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 20),
                          tooltip: "Remove from offline storage",
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text("Delete Offline PDF?"),
                                content: Text("Remove '${doc.title}' from your device storage?"),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.of(ctx).pop(),
                                    child: const Text("Cancel"),
                                  ),
                                  TextButton(
                                    onPressed: () async {
                                      Navigator.of(ctx).pop();
                                      await ref.read(downloadedPdfsProvider.notifier).deletePdf(doc.fileName);
                                    },
                                    child: const Text(
                                      "Delete",
                                      style: TextStyle(color: Colors.redAccent),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
