import "../widgets/monetization_modal.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:shimmer/shimmer.dart";
import "package:google_mobile_ads/google_mobile_ads.dart";
import "../providers/app_providers.dart";
import "../providers/monetization_provider.dart";
import "../services/ad_service.dart";
import "../theme/app_theme.dart";
import "../widgets/post_card.dart";
import "post_detail_screen.dart";

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    ref.read(searchQueryProvider.notifier).state = "";
    setState(() {
      _isSearching = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final postsAsync = ref.watch(postsProvider);
    final filteredPosts = ref.watch(filteredPostsProvider);
    final categories = ref.watch(categoriesProvider);
    final selectedCategory = ref.watch(selectedCategoryProvider);

    final isAdFree = ref.watch(monetizationProvider).isAdFreeActive;
    final isLifetimeAdFree = ref.watch(monetizationProvider).isLifetimeAdFree;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top App Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              IconButton(
                                tooltip: "Open Navigation Menu",
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                icon: Icon(
                                  Icons.notes_rounded,
                                  size: 24,
                                  color: AppTheme.textPrimary(isDark),
                                ),
                                onPressed: () => ref
                                    .read(mainScaffoldKeyProvider)
                                    .currentState
                                    ?.openDrawer(),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => ref
                                      .read(mainScaffoldKeyProvider)
                                      .currentState
                                      ?.openDrawer(),
                                  behavior: HitTestBehavior.opaque,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "SLLK",
                                        style: AppTheme.serif(
                                          fontSize: 23,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.4,
                                          color: AppTheme.textPrimary(isDark),
                                        ),
                                      ),
                                      Text(
                                        "ꯁꯥꯅꯥꯃꯍꯤ  ꯂꯥꯏꫫꯅꯡ  ꯂꯤꯆꯠ ꫰  ꯀꯪꯂꯩꯄꯥꯛ",
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.accent(isDark),
                                          fontFamilyFallback:
                                              AppTheme.fontFallbacks,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Top Right Circular Action Buttons
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (!isLifetimeAdFree) ...[
                              _HeaderCircleButton(
                                tooltip: "Read Without Ads",
                                icon: Icons.workspace_premium_outlined,
                                iconColor: AppTheme.accent(isDark),
                                backgroundColor: AppTheme.accentSurface(isDark),
                                borderColor: AppTheme.accent(isDark)
                                    .withValues(alpha: 0.25),
                                onTap: () => MonetizationModal.show(context),
                              ),
                              const SizedBox(width: 8),
                            ],
                            _HeaderCircleButton(
                              tooltip: isDark
                                  ? "Switch to Light Mode"
                                  : "Switch to Dark Mode",
                              icon: isDark
                                  ? Icons.nights_stay_outlined
                                  : Icons.light_mode_outlined,
                              iconColor: AppTheme.textPrimary(isDark),
                              backgroundColor: isDark
                                  ? AppTheme.darkSurface
                                  : AppTheme.lightSurface,
                              borderColor: AppTheme.border(isDark),
                              onTap: () =>
                                  ref.read(themeModeProvider.notifier).toggle(),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Pill Search Bar
                    Container(
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppTheme.darkSurface
                            : AppTheme.lightSurface,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: AppTheme.border(isDark),
                        ),
                      ),
                      child: TextField(
                        controller: _searchController,
                        style: const TextStyle(fontSize: 14),
                        decoration: InputDecoration(
                          hintText: "Search titles, topics, or authors",
                          hintStyle: TextStyle(
                            fontSize: 14,
                            color: AppTheme.textSecondary(isDark),
                          ),
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            size: 20,
                            color: AppTheme.textSecondary(isDark),
                          ),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.close_rounded,
                                      size: 18),
                                  onPressed: _clearSearch,
                                )
                              : null,
                          border: InputBorder.none,
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onChanged: (val) {
                          ref.read(searchQueryProvider.notifier).state = val;
                          setState(() {
                            _isSearching = val.isNotEmpty;
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 14),
                    // Horizontal Categories Scroll
                    if (categories.length > 1)
                      SizedBox(
                        height: 36,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          itemCount: categories.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final cat = categories[index];
                            final isSelected = cat.toLowerCase() ==
                                selectedCategory.toLowerCase();
                            final gold = AppTheme.accent(isDark);

                            return GestureDetector(
                              onTap: () {
                                ref
                                    .read(selectedCategoryProvider.notifier)
                                    .state = cat;
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 8),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? gold
                                      : (isDark
                                          ? AppTheme.darkSurface
                                          : AppTheme.lightSurface),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: isSelected
                                        ? Colors.transparent
                                        : AppTheme.border(isDark),
                                  ),
                                ),
                                child: Text(
                                  cat,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: isSelected
                                        ? (isDark
                                            ? const Color(0xFF1C1A15)
                                            : Colors.white)
                                        : AppTheme.textPrimary(isDark),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
          body: RefreshIndicator(
            color: const Color(0xFF6366F1),
            onRefresh: () async {
              await ref.read(postsProvider.notifier).refresh(showLoadingIfEmpty: false);
            },
            child: postsAsync.when(
              loading: () => _buildLoadingList(isDark),
              error: (err, _) => _buildErrorState(context, err.toString()),
              data: (posts) {
                if (filteredPosts.isEmpty) {
                  return _buildEmptyState(context, _searchController.text.isNotEmpty);
                }

                final pinnedIds = ref.watch(pinnedPostsProvider);
                final showPinnedSection =
                    !_isSearching && selectedCategory == "All";
                final pinnedPosts = showPinnedSection
                    ? pinnedIds
                        .map((id) => posts.where((p) => p.id == id).firstOrNull)
                        .whereType<dynamic>()
                        .toList()
                    : const [];

                final bool showFeaturedCarousel =
                    !_isSearching &&
                    selectedCategory == "All" &&
                    filteredPosts.length > 2;
                final featuredPosts = showFeaturedCarousel
                    ? filteredPosts.take(4).toList()
                    : const [];
                final listPosts = showFeaturedCarousel
                    ? filteredPosts.skip(4).toList()
                    : filteredPosts;

                const int adInterval = 6;
                const int adCycle = adInterval + 1;
                final bool injectAds = !isAdFree && listPosts.length > adInterval;
                final int adCount =
                    injectAds ? (listPosts.length - 1) ~/ adInterval : 0;
                final int listCount = listPosts.length + adCount;
                final int pinnedOffset = pinnedPosts.isNotEmpty ? 1 : 0;
                final int headerOffset =
                    pinnedOffset + (showFeaturedCarousel ? 2 : 0);

                return ListView.builder(
                  padding: const EdgeInsets.only(top: 6, bottom: 32),
                  physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                  itemCount: headerOffset + listCount,
                  itemBuilder: (context, rawIndex) {
                    if (pinnedOffset > 0 && rawIndex == 0) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.push_pin_rounded,
                                  size: 16,
                                  color: AppTheme.accent(isDark),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  "Pinned",
                                  style: AppTheme.serif(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.textPrimary(isDark),
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  "${pinnedPosts.length}/3",
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.accent(isDark),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          for (final pPost in pinnedPosts)
                            PostCard(
                              post: pPost,
                              isFeatured: false,
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => PostDetailScreen(post: pPost),
                                  ),
                                );
                              },
                            ),
                          const SizedBox(height: 10),
                        ],
                      );
                    }

                    final contentIndex = rawIndex - pinnedOffset;

                    if (showFeaturedCarousel && contentIndex == 0) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  "Featured",
                                  style: AppTheme.serif(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.textPrimary(isDark),
                                  ),
                                ),
                                Text(
                                  "${featuredPosts.length} stories",
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.accent(isDark),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(
                            height: 196,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              physics: const BouncingScrollPhysics(),
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              itemCount: featuredPosts.length,
                              separatorBuilder: (_, __) => const SizedBox(width: 12),
                              itemBuilder: (context, fIdx) {
                                final fPost = featuredPosts[fIdx];
                                return PostCard(
                                  post: fPost,
                                  isFeatured: true,
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => PostDetailScreen(post: fPost),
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

                    if (showFeaturedCarousel && contentIndex == 1) {
                      if (listPosts.isEmpty) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 6),
                        child: Text(
                          "Latest Articles",
                          style: AppTheme.serif(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary(isDark),
                          ),
                        ),
                      );
                    }

                    final index = rawIndex - headerOffset;

                    // Sponsored Ad insertion after every 6 posts (index 6, 13, 20...)
                    if (injectAds && index % adCycle == adInterval) {
                      return Container(
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: AppTheme.border(isDark),
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppTheme.elevated(isDark),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      "SPONSORED",
                                      style: TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.8,
                                        color: AppTheme.textSecondary(isDark),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Center(
                              child: Padding(
                                padding: EdgeInsets.only(bottom: 8),
                                child: BannerAdWidget(adSize: AdSize.banner),
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    final dataIndex = injectAds ? index - (index ~/ adCycle) : index;
                    if (dataIndex >= listPosts.length) return const SizedBox.shrink();

                    final post = listPosts[dataIndex];

                    return PostCard(
                      post: post,
                      isFeatured: false,
                      onTap: () {
                        // Instant article entry without disruption (pure reading zone)
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => PostDetailScreen(post: post),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    ],
  ),
),
);
  }

  Widget _buildLoadingList(bool isDark) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      itemCount: 4,
      itemBuilder: (_, __) => Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Shimmer.fromColors(
          baseColor: isDark ? const Color(0xFF1C1C22) : const Color(0xFFE5E5E9),
          highlightColor: isDark ? const Color(0xFF282830) : const Color(0xFFF3F3F7),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 180,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                height: 20,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                height: 14,
                width: 180,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, bool hasSearch) {
    final theme = Theme.of(context);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(32),
      children: [
        const SizedBox(height: 60),
        Icon(
          hasSearch ? Icons.search_off_rounded : Icons.article_outlined,
          size: 64,
          color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.3),
        ),
        const SizedBox(height: 16),
        Text(
          hasSearch ? "No matching articles found" : "No articles published yet",
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          hasSearch
              ? "Try adjusting your search terms or selecting a different category."
              : "Newly published articles will instantly appear here with zero app updates required.",
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.6),
          ),
        ),
        const SizedBox(height: 24),
        if (hasSearch)
          Center(
            child: TextButton.icon(
              onPressed: _clearSearch,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text("Clear Search Filters"),
            ),
          ),
      ],
    );
  }

  Widget _buildErrorState(BuildContext context, String message) {
    final theme = Theme.of(context);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(32),
      children: [
        const SizedBox(height: 60),
        Icon(
          Icons.cloud_off_rounded,
          size: 64,
          color: theme.colorScheme.error.withValues(alpha: 0.7),
        ),
        const SizedBox(height: 16),
        Text(
          "Unable to load articles",
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          "Check your internet connection and tap retry below to reload.",
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.6),
          ),
        ),
        const SizedBox(height: 24),
        Center(
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accent(theme.brightness == Brightness.dark),
              foregroundColor: theme.brightness == Brightness.dark
                  ? const Color(0xFF1C1A15)
                  : Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            ),
            onPressed: () {
              ref.read(postsProvider.notifier).refresh(showLoadingIfEmpty: true);
            },
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text("Try Again"),
          ),
        ),
      ],
    );
  }
}

class _HeaderCircleButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final Color iconColor;
  final Color backgroundColor;
  final Color borderColor;
  final VoidCallback onTap;

  const _HeaderCircleButton({
    required this.tooltip,
    required this.icon,
    required this.iconColor,
    required this.backgroundColor,
    required this.borderColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: backgroundColor,
        shape: CircleBorder(side: BorderSide(color: borderColor, width: 0.8)),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 38,
            height: 38,
            child: Icon(icon, size: 19, color: iconColor),
          ),
        ),
      ),
    );
  }
}
