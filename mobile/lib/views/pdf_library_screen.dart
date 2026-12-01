import "package:cached_network_image/cached_network_image.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:shimmer/shimmer.dart";
import "../models/pdf_document.dart";
import "../providers/app_providers.dart";
import "../providers/library_providers.dart";
import "../providers/monetization_provider.dart";
import "../theme/app_theme.dart";
import "../widgets/monetization_modal.dart";
import "pdf_viewer_screen.dart";

class PdfLibraryScreen extends ConsumerStatefulWidget {
  const PdfLibraryScreen({super.key});

  @override
  ConsumerState<PdfLibraryScreen> createState() => _PdfLibraryScreenState();
}

class _PdfLibraryScreenState extends ConsumerState<PdfLibraryScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    ref.read(librarySearchQueryProvider.notifier).state = "";
    setState(() {
      _isSearching = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final libraryAsync = ref.watch(libraryProvider);
    final documents = ref.watch(filteredLibraryProvider);
    final categories = ref.watch(libraryCategoriesProvider);
    final selectedCategory = ref.watch(libraryCategoryProvider);
    final downloadedMap = ref.watch(downloadedPdfsProvider);
    final isLifetimeAdFree = ref.watch(monetizationProvider).isLifetimeAdFree;

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          color: AppTheme.accent(isDark),
          onRefresh: () async {
            await ref.read(libraryProvider.notifier).refresh(showLoadingIfEmpty: false);
          },
          child: CustomScrollView(
            slivers: [
              // Header Sliver
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Brand & Top Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              IconButton(
                                tooltip: "Open Navigation Menu",
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.only(right: 10),
                                constraints: const BoxConstraints(),
                                icon: Icon(
                                  Icons.notes_rounded,
                                  size: 24,
                                  color: AppTheme.textPrimary(isDark),
                                ),
                                onPressed: () => ref.read(mainScaffoldKeyProvider).currentState?.openDrawer(),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Library",
                                    style: AppTheme.serif(
                                      fontSize: 26,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.4,
                                      color: AppTheme.textPrimary(isDark),
                                    ),
                                  ),
                                  Text(
                                    "Manuscripts & e-books",
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.textSecondary(isDark),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Search toggle circle button
                              Material(
                                color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
                                shape: CircleBorder(
                                  side: BorderSide(color: AppTheme.border(isDark), width: 0.8),
                                ),
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: () {
                                    setState(() {
                                      _isSearching = !_isSearching;
                                      if (!_isSearching) {
                                        _clearSearch();
                                      }
                                    });
                                  },
                                  child: SizedBox(
                                    width: 38,
                                    height: 38,
                                    child: Icon(
                                      _isSearching ? Icons.close_rounded : Icons.search_rounded,
                                      size: 19,
                                      color: AppTheme.textPrimary(isDark),
                                    ),
                                  ),
                                ),
                              ),
                              if (!isLifetimeAdFree) ...[
                                const SizedBox(width: 8),
                                Material(
                                  color: AppTheme.accentSurface(isDark),
                                  shape: CircleBorder(
                                    side: BorderSide(
                                      color: AppTheme.accent(isDark).withValues(alpha: 0.25),
                                      width: 0.8,
                                    ),
                                  ),
                                  child: InkWell(
                                    customBorder: const CircleBorder(),
                                    onTap: () => MonetizationModal.show(context),
                                    child: SizedBox(
                                      width: 38,
                                      height: 38,
                                      child: Icon(
                                        Icons.workspace_premium_outlined,
                                        color: AppTheme.accent(isDark),
                                        size: 19,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),

                      // Animated Search Bar
                      if (_isSearching) ...[
                        const SizedBox(height: 12),
                        TextField(
                          controller: _searchController,
                          autofocus: true,
                          onChanged: (val) {
                            ref.read(librarySearchQueryProvider.notifier).state = val;
                          },
                          decoration: InputDecoration(
                            hintText: "Search books, authors, or tags...",
                            prefixIcon: const Icon(Icons.search, size: 20),
                            suffixIcon: _searchController.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear, size: 18),
                                    onPressed: _clearSearch,
                                  )
                                : null,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: isDark ? Colors.white12 : Colors.black12,
                              ),
                            ),
                          ),
                        ),
                      ],

                      const SizedBox(height: 16),

                      // Category Selector Chips
                      SizedBox(
                        height: 36,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: categories.length,
                          separatorBuilder: (context, index) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final cat = categories[index];
                            final isSelected = selectedCategory == cat;
                            final gold = AppTheme.accent(isDark);
                            return GestureDetector(
                              onTap: () {
                                ref.read(libraryCategoryProvider.notifier).state = cat;
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? gold
                                      : (isDark ? AppTheme.darkSurface : AppTheme.lightSurface),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: isSelected ? Colors.transparent : AppTheme.border(isDark),
                                  ),
                                ),
                                child: Text(
                                  cat,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                    color: isSelected
                                        ? (isDark ? const Color(0xFF1C1A15) : Colors.white)
                                        : AppTheme.textPrimary(isDark),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                  ),
                ),
              ),

              // Document Cards Content
              libraryAsync.when(
                data: (_) {
                  if (documents.isEmpty) {
                    return SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.auto_stories_outlined,
                              size: 56,
                              color: isDark ? Colors.white24 : Colors.black26,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              "No documents found",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white70 : Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              "Check back later or try different filters.",
                              style: TextStyle(
                                fontSize: 13,
                                color: isDark ? Colors.white38 : Colors.black45,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final doc = documents[index];
                          final isDownloaded = downloadedMap.containsKey(doc.fileName);
                          return _buildPdfCard(context, doc, isDark, isDownloaded);
                        },
                        childCount: documents.length,
                      ),
                    ),
                  );
                },
                loading: () => SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => _buildShimmerCard(isDark),
                      childCount: 3,
                    ),
                  ),
                ),
                error: (err, _) {
                  if (downloadedMap.isNotEmpty) {
                    final downloadedDocs = ref.watch(downloadedDocumentsProvider);
                    return SliverMainAxisGroup(
                      slivers: [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 8),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFF10B981)
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFF10B981)
                                      .withValues(alpha: 0.3),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.wifi_off_rounded,
                                      color: Color(0xFF10B981), size: 20),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      "Offline Mode • Showing ${downloadedDocs.length} downloaded document${downloadedDocs.length == 1 ? '' : 's'}",
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF10B981),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 6),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                final doc = downloadedDocs[index];
                                return _buildPdfCard(context, doc, isDark, true);
                              },
                              childCount: downloadedDocs.length,
                            ),
                          ),
                        ),
                      ],
                    );
                  }

                  return SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.cloud_off_rounded,
                                size: 48, color: Colors.redAccent),
                            const SizedBox(height: 12),
                            const Text(
                              "Unable to load PDF Library",
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              "You are currently offline and have no saved documents. Connect to the internet to browse manuscripts.",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark ? Colors.white54 : Colors.black54,
                              ),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              onPressed: () {
                                ref
                                    .read(libraryProvider.notifier)
                                    .refresh(showLoadingIfEmpty: true);
                              },
                              icon: const Icon(Icons.refresh),
                              label: const Text("Retry"),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFD97706),
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPdfCard(BuildContext context, PdfDocument doc, bool isDark, bool isDownloaded) {
    final gold = AppTheme.accent(isDark);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border(isDark)),
      ),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PdfViewerScreen(document: doc),
            ),
          );
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Cover Thumbnail
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 82,
                  height: 114,
                  color: isDark ? const Color(0xFF282830) : const Color(0xFFF3F4F6),
                  child: doc.coverUrl.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: doc.coverUrl,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Center(
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: const Color(0xFFD97706).withValues(alpha: 0.5),
                              ),
                            ),
                          ),
                          errorWidget: (context, url, error) => const Center(
                            child: Icon(Icons.picture_as_pdf_rounded, color: Color(0xFFD97706), size: 36),
                          ),
                        )
                      : const Center(
                          child: Icon(Icons.picture_as_pdf_rounded, color: Color(0xFFD97706), size: 36),
                        ),
                ),
              ),

              const SizedBox(width: 14),

              // Document Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top Category & Offline Status
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            doc.category.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: gold,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                        if (isDownloaded) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFF10B981).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 11),
                                SizedBox(width: 3),
                                Text(
                                  "Offline",
                                  style: TextStyle(
                                    color: Color(0xFF10B981),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),

                    const SizedBox(height: 6),

                    // Title
                    Text(
                      doc.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.serif(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        height: 1.22,
                        color: AppTheme.textPrimary(isDark),
                      ),
                    ),

                    const SizedBox(height: 4),

                    // Author & Date
                    Text(
                      doc.publishedDate.isNotEmpty
                          ? "${doc.author} • ${doc.publishedDate}"
                          : doc.author,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? Colors.white54 : Colors.black54,
                      ),
                    ),

                    const SizedBox(height: 8),

                    // Metrics (Pages & Size) & Read CTA
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _formatDocMetrics(doc),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: isDark ? Colors.white38 : Colors.black45,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                          decoration: BoxDecoration(
                            color: AppTheme.accentSurface(isDark),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            "Read",
                            style: TextStyle(
                              color: gold,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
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

  String _formatDocMetrics(PdfDocument doc) {
    final sizeOrSource = doc.displayFileSize;
    if (doc.pageCount > 0) {
      return "📄 ${doc.pageCount} pages • $sizeOrSource";
    } else {
      final isCloud = sizeOrSource.toLowerCase().contains("drive") ||
          sizeOrSource.toLowerCase().contains("archive") ||
          sizeOrSource.toLowerCase().contains("cloud");
      return "${isCloud ? '☁️' : '📄'} $sizeOrSource";
    }
  }

  Widget _buildShimmerCard(bool isDark) {
    return Shimmer.fromColors(
      baseColor: isDark ? const Color(0xFF202028) : const Color(0xFFE5E7EB),
      highlightColor: isDark ? const Color(0xFF2C2C36) : const Color(0xFFF3F4F6),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        height: 130,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1C1C22) : Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }
}
