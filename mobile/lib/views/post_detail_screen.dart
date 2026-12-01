import "package:flutter/material.dart";
import "package:flutter_markdown_plus/flutter_markdown_plus.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_tts/flutter_tts.dart";
import "package:intl/intl.dart";
import "package:share_plus/share_plus.dart";
import "package:url_launcher/url_launcher.dart";
import "package:google_mobile_ads/google_mobile_ads.dart";
import "../models/post.dart";
import "../providers/app_providers.dart";
import "../providers/monetization_provider.dart";
import "../services/ad_service.dart";
import "../services/api_service.dart";
import "../services/cache_service.dart";
import "../services/meetei_mayek_service.dart";
import "../theme/app_theme.dart";
import "../widgets/adaptive_image.dart";
import "../widgets/donation_modal.dart";
import "../widgets/monetization_modal.dart";
import "../widgets/youtube_embed_player.dart";

class _ArticleSegment {
  final bool isYoutube;
  final String content;
  final String? title;

  const _ArticleSegment({
    required this.isYoutube,
    required this.content,
    this.title,
  });
}

class PostDetailScreen extends ConsumerStatefulWidget {
  final Post post;

  const PostDetailScreen({super.key, required this.post});

  @override
  ConsumerState<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends ConsumerState<PostDetailScreen> {
  late Future<String> _contentFuture;
  late FlutterTts _flutterTts;
  bool _isPlayingTts = false;
  bool _isTranslated = false;
  String _rawMarkdown = "";

  @override
  void initState() {
    super.initState();
    _initTts();
    _contentFuture = _loadContent();
  }

  void _initTts() {
    _flutterTts = FlutterTts();
    _flutterTts.setStartHandler(() {
      if (mounted) setState(() => _isPlayingTts = true);
    });
    _flutterTts.setCompletionHandler(() {
      if (mounted) setState(() => _isPlayingTts = false);
    });
    _flutterTts.setCancelHandler(() {
      if (mounted) setState(() => _isPlayingTts = false);
    });
    _flutterTts.setErrorHandler((msg) {
      if (mounted) setState(() => _isPlayingTts = false);
    });
  }

  @override
  void dispose() {
    _flutterTts.stop();
    super.dispose();
  }

  Future<String> _loadContent() async {
    // 1. Try local offline cache first
    final cached = await CacheService.getCachedContent(widget.post.id);
    if (cached != null && cached.isNotEmpty) {
      _rawMarkdown = cached;
      _revalidateContentInBackground();
      return cached;
    }

    // 2. Fetch from GitHub raw
    try {
      final api = ref.read(apiServiceProvider);
      final text = await api.fetchPostContent(widget.post.contentUrl);
      _rawMarkdown = text;
      await CacheService.saveContent(widget.post.id, text);
      return text;
    } catch (e) {
      if (widget.post.content != null && widget.post.content!.isNotEmpty) {
        _rawMarkdown = widget.post.content!;
        return widget.post.content!;
      }
      rethrow;
    }
  }

  Future<void> _revalidateContentInBackground() async {
    try {
      final api = ref.read(apiServiceProvider);
      final text = await api.fetchPostContent(widget.post.contentUrl);
      if (text != _rawMarkdown && mounted) {
        setState(() {
          _rawMarkdown = text;
        });
        await CacheService.saveContent(widget.post.id, text);
      }
    } catch (_) {}
  }

  void _toggleTts() async {
    if (_isPlayingTts) {
      await _flutterTts.stop();
      if (mounted) setState(() => _isPlayingTts = false);
    } else {
      if (_rawMarkdown.isEmpty) return;
      final speed = await CacheService.getTtsSpeed();
      await _flutterTts.setSpeechRate(speed * 0.5);
      final cleanText = _stripMarkdown(_rawMarkdown);
      final title = _isTranslated
          ? MeeteiMayekService.translateToMeeteiMayekWithVocab(widget.post.title)
          : widget.post.title;
      final author = _isTranslated
          ? MeeteiMayekService.translateToMeeteiMayekWithVocab(widget.post.author)
          : widget.post.author;
      final body = _isTranslated
          ? MeeteiMayekService.translateToMeeteiMayekWithVocab(cleanText)
          : cleanText;
      final spokenText = "$title. By $author. $body";
      await _flutterTts.speak(spokenText);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Playing audio narration..."),
            duration: Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  /// Strip all YAML frontmatters, metadata blocks, and ID fields so they never pollute article text
  String _cleanContent(String markdown) {
    var content = markdown.trim();

    // 1. Repeatedly strip all standard frontmatter blocks delimited by --- or +++
    // (handles multiple/chained frontmatters from multi-saved files)
    final frontmatterRegex = RegExp(
      r'^(?:---|\+\+\+)\s*[\r\n]+[\s\S]*?[\r\n]+(?:---|\+\+\+)\s*',
      multiLine: false,
    );
    while (frontmatterRegex.hasMatch(content)) {
      content = content.replaceFirst(frontmatterRegex, '').trim();
    }

    // 2. Strip any naked/un-delimited YAML metadata blocks at the start of the article
    final metadataKeyRegex = RegExp(
      r'^\s*(?:id|title|summary|date|author|category|thumbnail|language|featured|tags|slug)\s*:\s*.*$',
      caseSensitive: false,
    );
    final lines = content.split(RegExp(r'\r?\n'));
    int dropUntil = 0;
    for (int i = 0; i < lines.length; i++) {
      final line = lines[i].trim();
      if (line.isEmpty || line == '---' || line == '***' || line == '___' || metadataKeyRegex.hasMatch(line)) {
        dropUntil = i + 1;
      } else {
        break;
      }
    }
    if (dropUntil > 0) {
      content = lines.sublist(dropUntil).join('\n').trim();
    }

    // 3. Remove any metadata blocks collapsed onto one or more lines (e.g. id: "..." title: "..." summary: "...")
    final inlineMetadataBlockRegex = RegExp(
      r'(?:^|\n)\s*id:\s*["\x27]?[^"\x27\n\r]+["\x27]?(?:\s+(?:title|summary|date|author|category|thumbnail|language|featured|tags):\s*["\x27]?[^"\x27\n\r]+["\x27]?)+[^\n\r]*(?:\r?\n|$)',
      caseSensitive: false,
    );
    content = content.replaceAll(inlineMetadataBlockRegex, '\n');

    // 4. Remove any isolated `id: "..."` or `id: ...` lines throughout the article
    content = content.replaceAll(
      RegExp(r'^\s*id\s*:\s*["\x27]?[^"\x27\r\n]*["\x27]?\s*$', multiLine: true, caseSensitive: false),
      '',
    );

    // 5. Clean up any leading horizontal dividers (---, ***, ___) left orphaned at the start
    content = content.replaceFirst(RegExp(r'^(?:(?:\-{3,}|\*{3,}|_{3,})\s*[\r\n]+)+'), '').trim();

    return content;
  }

  String _stripMarkdown(String markdown) {
    final clean = _cleanContent(markdown);
    return clean
        .replaceAll(RegExp(r'!\[.*?\]\(.*?\)', dotAll: true), '')
        .replaceAll(RegExp(r'<iframe.*?<\/iframe>', caseSensitive: false, dotAll: true), '')
        .replaceAll(RegExp(r'(?:https?:\/\/)?(?:www\.|m\.)?(?:youtube\.com\/(?:watch\?.*?v=|embed\/|shorts\/|v\/)|youtu\.be\/)[a-zA-Z0-9_-]{11}[^\s]*', caseSensitive: false), '')
        .replaceAll(RegExp(r'#+\s*'), '')
        .replaceAll(RegExp(r'(\*\*|__)(.*?)\1'), r'$2')
        .replaceAll(RegExp(r'(\*|_)(.*?)\1'), r'$2')
        .replaceAll(RegExp(r'\[(.*?)\]\(.*?\)'), r'$1')
        .replaceAll(RegExp(r'`{1,3}.*?`{1,3}', dotAll: true), '')
        .replaceAll(RegExp(r'>\s*'), '');
  }

  /// Parses markdown content into alternating segments of standard Markdown and YouTube embeds.
  List<_ArticleSegment> _parseArticleSegments(String markdown) {
    final lines = markdown.split(RegExp(r'\r?\n'));
    final segments = <_ArticleSegment>[];
    final currentBuffer = StringBuffer();

    void flushBuffer() {
      final text = currentBuffer.toString().trim();
      if (text.isNotEmpty) {
        segments.add(_ArticleSegment(isYoutube: false, content: text));
      }
      currentBuffer.clear();
    }

    for (final line in lines) {
      final trimmed = line.trim();

      String? videoId;
      String? title;

      // 1. Raw standalone YouTube URL
      if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
        if (!trimmed.contains(' ')) {
          videoId = YoutubeEmbedPlayer.extractVideoId(trimmed);
        }
      }

      // 2. Markdown link [Title](url)
      if (videoId == null) {
        final mdMatch = RegExp(
          r'^\[(.*?)\]\(((?:https?:\/\/)?(?:www\.|m\.)?(?:youtube\.com|youtu\.be)[^\s)]+)\)$',
          caseSensitive: false,
        ).firstMatch(trimmed);
        if (mdMatch != null) {
          title = mdMatch.group(1);
          videoId = YoutubeEmbedPlayer.extractVideoId(mdMatch.group(2) ?? '');
        }
      }

      // 3. Inverted link syntax [url](https://)
      if (videoId == null) {
        final invMatch = RegExp(
          r'^\[((?:https?:\/\/)?(?:www\.|m\.)?(?:youtube\.com|youtu\.be)[^\s\]]+)\]\((?:https?:\/\/)?\)$',
          caseSensitive: false,
        ).firstMatch(trimmed);
        if (invMatch != null) {
          videoId = YoutubeEmbedPlayer.extractVideoId(invMatch.group(1) ?? '');
        }
      }

      // 4. Iframe embed
      if (videoId == null) {
        final iframeMatch = RegExp(
          r'<iframe.*?src=["\x27](?:https?:)?\/\/(?:www\.)?youtube(?:-nocookie)?\.com\/embed\/([a-zA-Z0-9_-]{11})[^"\x27]*["\x27].*?<\/iframe>',
          caseSensitive: false,
        ).firstMatch(trimmed);
        if (iframeMatch != null) {
          videoId = iframeMatch.group(1);
        }
      }

      if (videoId != null) {
        flushBuffer();
        segments.add(_ArticleSegment(isYoutube: true, content: videoId, title: title));
      } else {
        currentBuffer.writeln(line);
      }
    }

    flushBuffer();
    if (segments.isEmpty) {
      segments.add(_ArticleSegment(isYoutube: false, content: markdown));
    }
    return segments;
  }

  String _formatDate(String rawDate) {
    if (rawDate.isEmpty) return "";
    try {
      final parsed = DateTime.parse(rawDate);
      return DateFormat("MMMM d, yyyy").format(parsed);
    } catch (_) {
      return rawDate;
    }
  }

  void _openFullScreenImage(BuildContext context, String imageUrl) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black.withValues(alpha: 0.6),
            elevation: 0,
            iconTheme: const IconThemeData(color: Colors.white),
          ),
          body: Center(
            child: InteractiveViewer(
              minScale: 0.8,
              maxScale: 4.0,
              child: AdaptiveImage(
                imageUrl: imageUrl,
                fit: BoxFit.contain,
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<String> _splitMarkdownForInlineAds(
    String markdown, {
    int maxAdsRemaining = 2,
  }) {
    if (maxAdsRemaining <= 0 || markdown.trim().isEmpty) {
      return [markdown];
    }

    // Split on blank lines while keeping fenced code blocks intact
    final lines = markdown.split("\n");
    final blocks = <String>[];
    final buffer = StringBuffer();
    bool inCodeFence = false;

    for (final line in lines) {
      final trimmed = line.trimLeft();
      if (trimmed.startsWith("```")) {
        inCodeFence = !inCodeFence;
      }

      if (!inCodeFence && line.trim().isEmpty && buffer.isNotEmpty) {
        blocks.add(buffer.toString().trimRight());
        buffer.clear();
      } else {
        if (buffer.isNotEmpty) buffer.writeln();
        buffer.write(line);
      }
    }
    if (buffer.isNotEmpty) {
      blocks.add(buffer.toString().trimRight());
    }

    // Short articles (< 4 paragraphs): 0 inline ads
    if (blocks.length < 4) {
      return [markdown];
    }

    // Medium articles (4–7 paragraphs) or only 1 ad slot left: 1 ad after paragraph 2
    if (blocks.length < 8 || maxAdsRemaining == 1) {
      return [
        blocks.sublist(0, 2).join("\n\n"),
        blocks.sublist(2).join("\n\n"),
      ];
    }

    // Long articles (8+ paragraphs): 2 ads (after paragraph 2 and paragraph 6)
    return [
      blocks.sublist(0, 2).join("\n\n"),
      blocks.sublist(2, 6).join("\n\n"),
      blocks.sublist(6).join("\n\n"),
    ];
  }

  Widget _buildInlineSponsoredAd(bool isDark, Color? containerColor) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 18),
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      decoration: BoxDecoration(
        color: containerColor ??
            (isDark ? AppTheme.darkSurface : AppTheme.lightSurface),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border(isDark)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              "SPONSORED",
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.9,
                color: AppTheme.textSecondary(isDark),
              ),
            ),
          ),
          const Center(
            child: BannerAdWidget(adSize: AdSize.banner),
          ),
        ],
      ),
    );
  }

  void _navigateToArticle(BuildContext context, Post target) {
    if (_isPlayingTts) {
      _flutterTts.stop();
      _isPlayingTts = false;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => PostDetailScreen(post: target),
      ),
    );
  }

  void _handleExit(BuildContext context) {
    if (context.mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isAdFree = ref.watch(monetizationProvider).isAdFreeActive;
    final isLifetimeAdFree = ref.watch(monetizationProvider).isLifetimeAdFree;
    final bookmarks = ref.watch(bookmarksProvider);
    final isBookmarked = bookmarks.contains(widget.post.id);
    final isPinned = ref.watch(pinnedPostsProvider).contains(widget.post.id);
    final allPosts = ref.watch(postsProvider).value ?? [];
    final currentIndex = allPosts.indexWhere((p) => p.id == widget.post.id);
    final previousPost = currentIndex > 0 ? allPosts[currentIndex - 1] : null;
    final nextPost = (currentIndex >= 0 && currentIndex < allPosts.length - 1)
        ? allPosts[currentIndex + 1]
        : null;
    final fontScale = ref.watch(fontSizeProvider);
    final paperTone = ref.watch(paperToneProvider);

    // Dynamic paper tone styling
    final Color? customBgColor = switch (paperTone) {
      "sepia" => const Color(0xFFFBF0D9),
      "cream" => const Color(0xFFFAF7F0),
      "sage" => const Color(0xFFEBF2EB),
      "navy" => const Color(0xFF0F172A),
      "oled" => Colors.black,
      _ => null,
    };

    final Color? customTextColor = switch (paperTone) {
      "sepia" => const Color(0xFF2C241E),
      "cream" => const Color(0xFF1F2421),
      "sage" => const Color(0xFF1C2B1E),
      "navy" => const Color(0xFFE2E8F0),
      "oled" => const Color(0xFFEDEDED),
      _ => null,
    };

    final Color? customSubtitleColor = switch (paperTone) {
      "sepia" => const Color(0xFF6B5847),
      "cream" => const Color(0xFF5C635E),
      "sage" => const Color(0xFF4B5E4D),
      "navy" => const Color(0xFF94A3B8),
      "oled" => Colors.white60,
      _ => null,
    };

    final Color? customContainerColor = switch (paperTone) {
      "sepia" => const Color(0xFFF2E4C4),
      "cream" => const Color(0xFFF0EBE0),
      "sage" => const Color(0xFFDEE9DE),
      "navy" => const Color(0xFF1E293B),
      "oled" => const Color(0xFF141418),
      _ => null,
    };

    // Derived translated or original text
    final unicodeTitle = _isTranslated
        ? MeeteiMayekService.translateToMeeteiMayekWithVocab(widget.post.title)
        : widget.post.title;
    final unicodeCategory = _isTranslated
        ? MeeteiMayekService.translateToMeeteiMayekWithVocab(widget.post.category)
        : widget.post.category;
    final unicodeAuthor = _isTranslated
        ? MeeteiMayekService.translateToMeeteiMayekWithVocab(widget.post.author)
        : widget.post.author;

    final effectiveTitle = _isTranslated
        ? MeeteiMayekService.convertUnicodeToPukokFont(unicodeTitle)
        : unicodeTitle;
    final effectiveCategory = _isTranslated
        ? MeeteiMayekService.convertUnicodeToPukokFont(unicodeCategory)
        : unicodeCategory;
    final effectiveAuthor = _isTranslated
        ? MeeteiMayekService.convertUnicodeToPukokFont(unicodeAuthor)
        : unicodeAuthor;

    return PopScope(
      canPop: true,
      child: Scaffold(
        backgroundColor: customBgColor,
        body: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // Immersive Collapsible Hero Header
            SliverAppBar(
              expandedHeight: widget.post.thumbnailUrl.isNotEmpty ? 310 : 96,
              pinned: true,
              backgroundColor: customBgColor ?? theme.scaffoldBackgroundColor,
              leading: IconButton(
                icon: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.black.withValues(alpha: 0.55)
                        : Colors.white.withValues(alpha: 0.9),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.arrow_back_rounded,
                    color: isDark ? Colors.white : Colors.black,
                    size: 19,
                  ),
                ),
                onPressed: () => _handleExit(context),
              ),
            actions: [
              if (!isLifetimeAdFree)
                IconButton(
                  tooltip: "Read Without Ads",
                  icon: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.black.withValues(alpha: 0.55)
                          : Colors.white.withValues(alpha: 0.9),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.workspace_premium_outlined,
                      color: AppTheme.accent(isDark),
                      size: 19,
                    ),
                  ),
                  onPressed: () => MonetizationModal.show(context),
                ),
              IconButton(
                tooltip: isPinned ? "Unpin from Feed" : "Pin to Top of Feed",
                icon: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.black.withValues(alpha: 0.55)
                        : Colors.white.withValues(alpha: 0.9),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isPinned
                        ? Icons.push_pin_rounded
                        : Icons.push_pin_outlined,
                    color: isPinned
                        ? AppTheme.accent(isDark)
                        : (isDark ? Colors.white : Colors.black),
                    size: 19,
                  ),
                ),
                onPressed: () async {
                  final ok = await ref
                      .read(pinnedPostsProvider.notifier)
                      .toggle(widget.post.id);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      duration: const Duration(seconds: 2),
                      behavior: SnackBarBehavior.floating,
                      content: Text(
                        ok
                            ? (isPinned
                                ? "Removed from pinned"
                                : "Pinned to top of feed")
                            : "You can pin up to 3 articles",
                      ),
                    ),
                  );
                },
              ),
              IconButton(
                tooltip: "Adjust Font Size",
                icon: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.black.withValues(alpha: 0.55)
                        : Colors.white.withValues(alpha: 0.9),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.format_size_rounded,
                    color: isDark ? Colors.white : Colors.black,
                    size: 19,
                  ),
                ),
                onPressed: () => _showFontSizeModal(context),
              ),
              IconButton(
                tooltip: "Share Article",
                icon: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.black.withValues(alpha: 0.55)
                        : Colors.white.withValues(alpha: 0.9),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.share_outlined,
                    color: isDark ? Colors.white : Colors.black,
                    size: 19,
                  ),
                ),
                onPressed: () {
                  final media = MediaQuery.of(context);
                  final screenW = media.size.width > 0 ? media.size.width : 375.0;
                  final screenH = media.size.height > 0 ? media.size.height : 667.0;
                  final box = context.findRenderObject() as RenderBox?;
                  final origin = (box != null && box.hasSize && box.size.width > 10 && box.size.height > 10)
                      ? (box.localToGlobal(Offset.zero) & box.size)
                      : Rect.fromLTWH(0, 0, screenW, screenH / 2);

                  Share.share(
                    "${widget.post.title}\n\nRead on SLLK app:\nhttps://play.google.com/store/apps/details?id=sllk.kangleipak.app",
                    sharePositionOrigin: origin,
                  );
                },
              ),
              const SizedBox(width: 8),
            ],
            flexibleSpace: widget.post.thumbnailUrl.isNotEmpty
                ? FlexibleSpaceBar(
                    background: Hero(
                      tag: "post-thumbnail-${widget.post.id}",
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          AdaptiveImage(
                            imageUrl: widget.post.thumbnailUrl,
                            fit: BoxFit.cover,
                          ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.black.withValues(alpha: 0.28),
                                  Colors.black.withValues(alpha: 0.15),
                                  Colors.black.withValues(alpha: 0.82),
                                ],
                                stops: const [0.0, 0.4, 1.0],
                              ),
                            ),
                          ),
                          Positioned(
                            left: 20,
                            right: 20,
                            bottom: 36,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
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
                                    _isTranslated
                                        ? effectiveCategory
                                        : effectiveCategory.toUpperCase(),
                                    style: TextStyle(
                                      color: const Color(0xFF1C1A15),
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.7,
                                      fontFamily:
                                          _isTranslated ? "PukokEeyek" : null,
                                      fontFamilyFallback:
                                          AppTheme.fontFallbacks,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  effectiveTitle,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: (_isTranslated
                                          ? const TextStyle(
                                              fontFamily: "PukokEeyek",
                                              fontSize: 22,
                                              height: 1.3,
                                            )
                                          : AppTheme.serif(
                                              fontSize: 24,
                                              fontWeight: FontWeight.w700,
                                              height: 1.2,
                                            ))
                                      .copyWith(color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: -1,
                            child: Container(
                              height: 22,
                              decoration: BoxDecoration(
                                color: customBgColor ??
                                    theme.scaffoldBackgroundColor,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(24),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : null,
          ),

          // Article Header & Metadata
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Dedicated Language View Toggle Bar (Matches Web App)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: customContainerColor ?? (isDark ? const Color(0xFF141418) : const Color(0xFFF1F5F9)),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark ? Colors.white.withValues(alpha: 0.07) : Colors.black.withValues(alpha: 0.06),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.translate_rounded, size: 16, color: Color(0xFF6366F1)),
                            const SizedBox(width: 8),
                            Text(
                              "Language View:",
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: customTextColor ?? (isDark ? Colors.white : const Color(0xFF0F172A)),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                "(Authentic Wakoklon Pukok Eeyek)",
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: customSubtitleColor ?? theme.textTheme.bodySmall?.color?.withValues(alpha: 0.6),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: customBgColor ?? (isDark ? const Color(0xFF09090B) : Colors.white),
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(
                              color: isDark ? Colors.white.withValues(alpha: 0.06) : Colors.black.withValues(alpha: 0.05),
                            ),
                          ),
                          child: Row(
                            children: [
                              // English button
                              Expanded(
                                child: GestureDetector(
                                  onTap: () {
                                    if (_isTranslated) setState(() => _isTranslated = false);
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 180),
                                    padding: const EdgeInsets.symmetric(vertical: 8),
                                    decoration: BoxDecoration(
                                      color: !_isTranslated
                                          ? (isDark ? const Color(0xFF6366F1) : const Color(0xFF4F46E5))
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(7),
                                      boxShadow: !_isTranslated
                                          ? [
                                              BoxShadow(
                                                color: const Color(0xFF6366F1).withValues(alpha: 0.3),
                                                blurRadius: 4,
                                                offset: const Offset(0, 2),
                                              ),
                                            ]
                                          : null,
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      "English",
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: !_isTranslated ? FontWeight.w700 : FontWeight.w500,
                                        color: !_isTranslated ? Colors.white : (customTextColor ?? (isDark ? Colors.white70 : Colors.black87)),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              // Meetei Mayek button
                              Expanded(
                                child: GestureDetector(
                                  onTap: () {
                                    if (!_isTranslated) setState(() => _isTranslated = true);
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 180),
                                    padding: const EdgeInsets.symmetric(vertical: 8),
                                    decoration: BoxDecoration(
                                      color: _isTranslated
                                          ? (isDark ? const Color(0xFF6366F1) : const Color(0xFF4F46E5))
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(7),
                                      boxShadow: _isTranslated
                                          ? [
                                              BoxShadow(
                                                color: const Color(0xFF6366F1).withValues(alpha: 0.3),
                                                blurRadius: 4,
                                                offset: const Offset(0, 2),
                                              ),
                                            ]
                                          : null,
                                    ),
                                    alignment: Alignment.center,
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          "ꯃꯤꯇꯩ ꯃꯌꯦꯛ",
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: _isTranslated ? FontWeight.w700 : FontWeight.w500,
                                            fontFamilyFallback: AppTheme.fontFallbacks,
                                            color: _isTranslated ? Colors.white : (customTextColor ?? (isDark ? Colors.white70 : Colors.black87)),
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          "(Meetei)",
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            color: _isTranslated ? Colors.white.withValues(alpha: 0.85) : (customSubtitleColor ?? (isDark ? Colors.white54 : Colors.black54)),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Category & Language Tags
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF6366F1).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          _isTranslated ? effectiveCategory : effectiveCategory.toUpperCase(),
                          style: TextStyle(
                            color: const Color(0xFF6366F1),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                            fontFamily: _isTranslated ? "PukokEeyek" : null,
                            fontFamilyFallback: AppTheme.fontFallbacks,
                          ),
                        ),
                      ),
                      if (widget.post.language.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.teal.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            _isTranslated
                                ? MeeteiMayekService.convertUnicodeToPukokFont("ꯃꯤꯇꯩ ꯃꯌꯦꯛ")
                                : (widget.post.language == "mni" ? MeeteiMayekService.convertUnicodeToPukokFont("ꯃꯤꯇꯩ ꯃꯌꯦꯛ") : widget.post.language.toUpperCase()),
                            style: TextStyle(
                              color: Colors.teal.shade300,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              fontFamily: _isTranslated || widget.post.language == "mni" ? "PukokEeyek" : null,
                              fontFamilyFallback: AppTheme.fontFallbacks,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Post Title
                  Text(
                    effectiveTitle,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: customTextColor,
                      fontWeight: _isTranslated ? FontWeight.normal : FontWeight.w800,
                      letterSpacing: _isTranslated ? 0.8 : -0.5,
                      height: 1.3,
                      fontFamily: _isTranslated ? "PukokEeyek" : null,
                      fontFamilyFallback: AppTheme.fontFallbacks,
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Metadata Pills (Author, Date, Read Time)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.fromLTRB(6, 5, 12, 5),
                        decoration: BoxDecoration(
                          color: AppTheme.accent(isDark),
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircleAvatar(
                              radius: 12,
                              backgroundColor: isDark
                                  ? const Color(0xFF1C1A15)
                                  : Colors.white,
                              child: Text(
                                effectiveAuthor.isNotEmpty
                                    ? (_isTranslated
                                        ? effectiveAuthor[0]
                                        : effectiveAuthor[0].toUpperCase())
                                    : "A",
                                style: TextStyle(
                                  color: AppTheme.accent(isDark),
                                  fontWeight: _isTranslated
                                      ? FontWeight.normal
                                      : FontWeight.w700,
                                  fontSize: 11,
                                  fontFamily:
                                      _isTranslated ? "PukokEeyek" : null,
                                  fontFamilyFallback: AppTheme.fontFallbacks,
                                ),
                              ),
                            ),
                            const SizedBox(width: 7),
                            Text(
                              effectiveAuthor,
                              style: TextStyle(
                                color: isDark
                                    ? const Color(0xFF1C1A15)
                                    : Colors.white,
                                fontSize: 12,
                                fontWeight: _isTranslated
                                    ? FontWeight.normal
                                    : FontWeight.w700,
                                fontFamily:
                                    _isTranslated ? "PukokEeyek" : null,
                                fontFamilyFallback: AppTheme.fontFallbacks,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: customContainerColor ??
                              AppTheme.elevated(isDark),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppTheme.border(isDark)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.calendar_today_rounded,
                              size: 13,
                              color: customSubtitleColor ??
                                  AppTheme.textSecondary(isDark),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              _isTranslated
                                  ? MeeteiMayekService
                                      .convertUnicodeToPukokFont(
                                      MeeteiMayekService
                                          .translateToMeeteiMayekWithVocab(
                                        _formatDate(widget.post.date),
                                      ),
                                    )
                                  : _formatDate(widget.post.date),
                              style: TextStyle(
                                color: customSubtitleColor ??
                                    AppTheme.textSecondary(isDark),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                fontFamily:
                                    _isTranslated ? "PukokEeyek" : null,
                                fontFamilyFallback: AppTheme.fontFallbacks,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: customContainerColor ??
                              AppTheme.elevated(isDark),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppTheme.border(isDark)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.schedule_rounded,
                              size: 13,
                              color: customSubtitleColor ??
                                  AppTheme.textSecondary(isDark),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              _isTranslated
                                  ? "${MeeteiMayekService.convertUnicodeToPukokFont(MeeteiMayekService.translateToMeeteiMayekWithVocab(widget.post.readingTimeMin.toString()))} ${MeeteiMayekService.convertUnicodeToPukokFont("ꯃꯤꯅꯤꯠ ꯄꯥꯕ")}"
                                  : "${widget.post.readingTimeMin} min read",
                              style: TextStyle(
                                color: customSubtitleColor ??
                                    AppTheme.textSecondary(isDark),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                fontFamily:
                                    _isTranslated ? "PukokEeyek" : null,
                                fontFamilyFallback: AppTheme.fontFallbacks,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Divider(
                    height: 1,
                    color: switch (paperTone) {
                      "sepia" => const Color(0xFFD6C6A8),
                      "cream" => const Color(0xFFE2DDD3),
                      "sage" => const Color(0xFFCFDDCF),
                      "navy" => const Color(0xFF334155),
                      _ => null,
                    },
                  ),
                ],
              ),
            ),
          ),

          // Markdown Content Body
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: FutureBuilder<String>(
                future: _contentFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting && _rawMarkdown.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(40),
                      child: Center(
                        child: CircularProgressIndicator(color: Color(0xFF6366F1)),
                      ),
                    );
                  }

                  if (snapshot.hasError && _rawMarkdown.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        children: [
                          Icon(Icons.broken_image_outlined, size: 48, color: theme.colorScheme.error),
                          const SizedBox(height: 12),
                          Text(
                            "Unable to load markdown content",
                            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            snapshot.error.toString(),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: () {
                              setState(() {
                                _contentFuture = _loadContent();
                              });
                            },
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text("Retry"),
                          ),
                        ],
                      ),
                    );
                  }

                  final raw = _rawMarkdown.isNotEmpty ? _rawMarkdown : (snapshot.data ?? "");
                  final cleaned = _cleanContent(raw);
                  final markdownData = _isTranslated
                      ? MeeteiMayekService.translateMarkdownToPukok(cleaned)
                      : cleaned;
                  final segments = _parseArticleSegments(markdownData);

                  final markdownStyleSheet = MarkdownStyleSheet(
                    p: theme.textTheme.bodyLarge?.copyWith(
                      fontSize: 16 * fontScale,
                      height: 1.7,
                      color: customTextColor,
                      fontFamily: _isTranslated ? "PukokEeyek" : null,
                      fontFamilyFallback: AppTheme.fontFallbacks,
                    ),
                    h1: theme.textTheme.headlineMedium?.copyWith(
                      fontSize: 24 * fontScale,
                      fontWeight: _isTranslated ? FontWeight.normal : FontWeight.bold,
                      color: customTextColor,
                      fontFamily: _isTranslated ? "PukokEeyek" : null,
                      fontFamilyFallback: AppTheme.fontFallbacks,
                    ),
                    h2: theme.textTheme.titleLarge?.copyWith(
                      fontSize: 20 * fontScale,
                      fontWeight: _isTranslated ? FontWeight.normal : FontWeight.w700,
                      color: customTextColor,
                      fontFamily: _isTranslated ? "PukokEeyek" : null,
                      fontFamilyFallback: AppTheme.fontFallbacks,
                    ),
                    h3: theme.textTheme.titleMedium?.copyWith(
                      fontSize: 18 * fontScale,
                      fontWeight: _isTranslated ? FontWeight.normal : FontWeight.w600,
                      color: customTextColor,
                      fontFamily: _isTranslated ? "PukokEeyek" : null,
                      fontFamilyFallback: AppTheme.fontFallbacks,
                    ),
                    blockquote: theme.textTheme.bodyMedium?.copyWith(
                      fontSize: 15 * fontScale,
                      fontStyle: FontStyle.italic,
                      height: 1.6,
                      color: customSubtitleColor ?? theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.8),
                      fontFamilyFallback: AppTheme.fontFallbacks,
                    ),
                    blockquoteDecoration: BoxDecoration(
                      border: const Border(
                        left: BorderSide(color: Color(0xFF6366F1), width: 4),
                      ),
                      color: customContainerColor ?? (isDark ? const Color(0xFF1B1B21) : const Color(0xFFF4F4F8)),
                      borderRadius: const BorderRadius.only(
                        topRight: Radius.circular(8),
                        bottomRight: Radius.circular(8),
                      ),
                    ),
                    code: TextStyle(
                      fontFamily: "monospace",
                      fontSize: 14 * fontScale,
                      backgroundColor: isDark ? const Color(0xFF24242D) : const Color(0xFFE9E9F0),
                      color: isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
                    ),
                    codeblockDecoration: BoxDecoration(
                      color: customContainerColor ?? (isDark ? const Color(0xFF141418) : const Color(0xFFF3F3F7)),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.06),
                      ),
                    ),
                    em: TextStyle(
                      fontStyle: FontStyle.italic,
                      fontFamily: _isTranslated ? "PukokEeyek" : null,
                      fontFamilyFallback: AppTheme.fontFallbacks,
                    ),
                    strong: TextStyle(
                      fontWeight: _isTranslated ? FontWeight.normal : FontWeight.bold,
                      fontFamily: _isTranslated ? "PukokEeyek" : null,
                      fontFamilyFallback: AppTheme.fontFallbacks,
                    ),
                    tableBody: TextStyle(
                      fontFamily: _isTranslated ? "PukokEeyek" : null,
                      color: customTextColor,
                      fontFamilyFallback: AppTheme.fontFallbacks,
                    ),
                    listBullet: TextStyle(
                      fontSize: 16 * fontScale,
                      color: customTextColor,
                      fontFamily: _isTranslated ? "PukokEeyek" : null,
                      fontFamilyFallback: AppTheme.fontFallbacks,
                    ),
                  );

                  Widget buildMarkdownChunk(String data) {
                    return MarkdownBody(
                      data: data,
                      selectable: true,
                      onTapLink: (text, href, title) {
                        if (href != null) {
                          final uri = Uri.tryParse(href);
                          if (uri != null &&
                              (uri.scheme == 'http' || uri.scheme == 'https')) {
                            launchUrl(uri,
                                mode: LaunchMode.externalApplication);
                          }
                        }
                      },
                      imageBuilder: (uri, title, alt) {
                        final resolved = ApiService.resolveUrl(uri.toString());
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          child: GestureDetector(
                            onTap: () =>
                                _openFullScreenImage(context, resolved),
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(
                                        alpha: isDark ? 0.3 : 0.08),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: AdaptiveImage(
                                  imageUrl: resolved,
                                  width: double.infinity,
                                  fit: BoxFit.fitWidth,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                      styleSheet: markdownStyleSheet,
                    );
                  }

                  int inlineAdsInjected = 0;
                  final List<Widget> bodyWidgets = [];

                  for (final segment in segments) {
                    if (segment.isYoutube) {
                      bodyWidgets.add(
                        YoutubeEmbedPlayer(
                          key: ValueKey(segment.content),
                          videoId: segment.content,
                          videoTitle: segment.title,
                        ),
                      );
                      continue;
                    }

                    if (isAdFree || inlineAdsInjected >= 2) {
                      bodyWidgets.add(buildMarkdownChunk(segment.content));
                      continue;
                    }

                    final chunks = _splitMarkdownForInlineAds(
                      segment.content,
                      maxAdsRemaining: 2 - inlineAdsInjected,
                    );
                    for (int i = 0; i < chunks.length; i++) {
                      bodyWidgets.add(buildMarkdownChunk(chunks[i]));
                      if (i < chunks.length - 1 && inlineAdsInjected < 2) {
                        inlineAdsInjected++;
                        bodyWidgets.add(
                          _buildInlineSponsoredAd(isDark, customContainerColor),
                        );
                      }
                    }
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: bodyWidgets,
                  );
                },
              ),
            ),
          ),
          // Previous / Next Article Navigation
          if (previousPost != null || nextPost != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Divider(
                      height: 24,
                      color: customContainerColor ?? AppTheme.border(isDark),
                    ),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                        if (previousPost != null)
                          Expanded(
                            child: _ArticleNavCard(
                              label: "← PREVIOUS",
                              title: previousPost.title,
                              isNext: false,
                              isDark: isDark,
                              containerColor: customContainerColor,
                              textColor: customTextColor,
                              subtitleColor: customSubtitleColor,
                              onTap: () =>
                                  _navigateToArticle(context, previousPost),
                            ),
                          ),
                        if (previousPost != null && nextPost != null)
                          const SizedBox(width: 10),
                        if (nextPost != null)
                          Expanded(
                            child: _ArticleNavCard(
                              label: "UP NEXT →",
                              title: nextPost.title,
                              isNext: true,
                              isDark: isDark,
                              containerColor: customContainerColor,
                              textColor: customTextColor,
                              subtitleColor: customSubtitleColor,
                              onTap: () =>
                                  _navigateToArticle(context, nextPost),
                            ),
                          ),
                      ],
                    ),
                    ),
                  ],
                ),
              ),
            ),
          // Article Footer Donation Card
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF141418) : const Color(0xFFFFF1F2),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFFF43F5E).withValues(alpha: 0.2),
                  ),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF43F5E).withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.volunteer_activism_rounded,
                        color: Color(0xFFF43F5E),
                        size: 24,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      "Support Independent Indigenous Writing",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      "ꯃꯤꯇꯩ ꯃꯌꯦꯛ ꯑꯃꯁꯨꯡ ꯋꯥꯔꯦꯡ ꯁꯧꯒꯠꯄ",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFF43F5E),
                        fontFamilyFallback: AppTheme.fontFallbacks,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "If you found this article valuable, support our preservation and publication initiatives with a small contribution.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).textTheme.bodySmall?.color?.withValues(alpha: 0.7),
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFF43F5E),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () => DonationModal.show(context),
                      icon: const Icon(Icons.qr_code_rounded, size: 18),
                      label: const Text(
                        "Donate via QR Code",
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Natural Chapter / Article End Inline Banner (Pure Reading Zone)
          if (!isAdFree)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Container(
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF141418) : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : Colors.black.withValues(alpha: 0.06),
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          "SPONSORED",
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                            color: isDark ? Colors.white60 : Colors.black54,
                          ),
                        ),
                      ),
                      const Center(
                        child: BannerAdWidget(adSize: AdSize.mediumRectangle),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SliverToBoxAdapter(
            child: SizedBox(height: 116),
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1F1C16) : const Color(0xFF1C1A15),
          borderRadius: BorderRadius.circular(32),
          border: Border.all(
            color: AppTheme.darkGold.withValues(alpha: 0.35),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _FloatingPillAction(
              label: _isTranslated ? "ꯃꯤ" : "EN",
              isActive: _isTranslated,
              isMeetei: _isTranslated,
              onTap: () => setState(() => _isTranslated = !_isTranslated),
            ),
            _pillDivider(),
            _FloatingPillAction(
              icon: _isPlayingTts
                  ? Icons.pause_rounded
                  : Icons.headphones_rounded,
              label: _isPlayingTts ? "Pause" : "Listen",
              isActive: _isPlayingTts,
              onTap: _toggleTts,
            ),
            _pillDivider(),
            _FloatingPillAction(
              icon: isBookmarked
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_outline_rounded,
              isActive: isBookmarked,
              onTap: () {
                ref.read(bookmarksProvider.notifier).toggle(widget.post.id);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    duration: const Duration(seconds: 1),
                    content: Text(
                      isBookmarked
                          ? "Removed from bookmarks"
                          : "Article saved for offline reading",
                    ),
                  ),
                );
              },
            ),
            _pillDivider(),
            _FloatingPillAction(
              icon: Icons.favorite_outline_rounded,
              onTap: () => DonationModal.show(context),
            ),
          ],
        ),
      ),
      bottomNavigationBar: null,
    ),
  );
  }

  Widget _pillDivider() => Container(
        width: 1,
        height: 18,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        color: Colors.white.withValues(alpha: 0.14),
      );

  void _showFontSizeModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Consumer(
          builder: (context, ref, _) {
            final scale = ref.watch(fontSizeProvider);
            final percent = (scale * 100).round();

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      "Text Size",
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.text_decrease_rounded),
                          onPressed: () {
                            ref.read(fontSizeProvider.notifier).decrease();
                          },
                        ),
                        const SizedBox(width: 16),
                        Text(
                          "$percent%",
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(width: 16),
                        IconButton(
                          icon: const Icon(Icons.text_increase_rounded),
                          onPressed: () {
                            ref.read(fontSizeProvider.notifier).increase();
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () {
                        ref.read(fontSizeProvider.notifier).reset();
                      },
                      child: const Text("Reset to Default"),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _FloatingPillAction extends StatelessWidget {
  final IconData? icon;
  final String? label;
  final bool isActive;
  final bool isMeetei;
  final VoidCallback onTap;

  const _FloatingPillAction({
    this.icon,
    this.label,
    this.isActive = false,
    this.isMeetei = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fgColor = isActive ? AppTheme.darkGold : Colors.white;
    return Material(
      color: isActive
          ? AppTheme.darkGold.withValues(alpha: 0.16)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) Icon(icon, size: 18, color: fgColor),
              if (icon != null && label != null) const SizedBox(width: 5),
              if (label != null)
                Text(
                  label!,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: fgColor,
                    fontFamilyFallback:
                        isMeetei ? AppTheme.fontFallbacks : null,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArticleNavCard extends StatelessWidget {
  final String label;
  final String title;
  final bool isNext;
  final bool isDark;
  final Color? containerColor;
  final Color? textColor;
  final Color? subtitleColor;
  final VoidCallback onTap;

  const _ArticleNavCard({
    required this.label,
    required this.title,
    required this.isNext,
    required this.isDark,
    this.containerColor,
    this.textColor,
    this.subtitleColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final gold = AppTheme.accent(isDark);
    return Material(
      color: containerColor ??
          (isNext
              ? AppTheme.accentSurface(isDark)
              : (isDark ? AppTheme.darkSurface : AppTheme.lightSurface)),
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isNext
                  ? gold.withValues(alpha: 0.45)
                  : AppTheme.border(isDark),
            ),
          ),
          child: Column(
            crossAxisAlignment:
                isNext ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: isNext
                      ? gold
                      : (subtitleColor ?? AppTheme.textSecondary(isDark)),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: isNext ? TextAlign.right : TextAlign.left,
                style: AppTheme.serif(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                  color: textColor ?? AppTheme.textPrimary(isDark),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
