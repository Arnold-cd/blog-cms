import "dart:io";
import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:path_provider/path_provider.dart";
import "package:share_plus/share_plus.dart";
import "../providers/app_providers.dart";
import "../providers/library_providers.dart";
import "../providers/monetization_provider.dart";
import "../services/cache_service.dart";
import "../theme/app_theme.dart";
import "../widgets/donation_modal.dart";
import "../widgets/inquiry_modal.dart";
import "../widgets/privacy_modal.dart";
import "../widgets/rating_modal.dart";
import "../widgets/monetization_modal.dart";

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _isSyncing = false;
  bool _transliteration = true;
  double _ttsSpeed = 1.0;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final trans = await CacheService.isTransliterationEnabled();
    final speed = await CacheService.getTtsSpeed();
    if (mounted) {
      setState(() {
        _transliteration = trans;
        _ttsSpeed = speed;
      });
    }
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return "$bytes B";
    if (bytes < 1024 * 1024) return "${(bytes / 1024).toStringAsFixed(1)} KB";
    return "${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB";
  }

  Future<void> _syncCatalog() async {
    setState(() => _isSyncing = true);
    try {
      await Future.wait([
        ref.read(postsProvider.notifier).refresh(showLoadingIfEmpty: false),
        ref.read(libraryProvider.notifier).refresh(showLoadingIfEmpty: false),
      ]);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Catalog successfully updated!"),
            backgroundColor: Color(0xFF10B981),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Sync failed: $e"),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  Future<void> _clearPdfDownloads() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Clear Downloaded PDFs?"),
        content: const Text(
          "This will remove all offline PDF documents from your device. You can download them again anytime.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
            child: const Text("Clear"),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(downloadedPdfsProvider.notifier).clearAllDownloads();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("All offline PDFs cleared."),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _clearImageCache() async {
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
    await CacheService.clearCache();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Article and image cache cleared."),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showAboutDialog() {
    showAboutDialog(
      context: context,
      applicationName: "SLLK Reader",
      applicationVersion: "v1.0.0",
      applicationIcon: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.asset(
          "assets/images/app_logo.png",
          width: 48,
          height: 48,
          fit: BoxFit.cover,
        ),
      ),
      children: const [
        SizedBox(height: 12),
        Text(
          "SLLK is a digital platform dedicated to the preservation, transliteration, and study of ancient Manipuri Puya manuscripts and contemporary indigenous literature.",
          style: TextStyle(fontSize: 13, height: 1.4),
        ),
      ],
    );
  }

  Future<void> _shareApp() async {
    final media = MediaQuery.of(context);
    final screenW = media.size.width > 0 ? media.size.width : 375.0;
    final screenH = media.size.height > 0 ? media.size.height : 667.0;
    final box = context.findRenderObject() as RenderBox?;
    final origin = (box != null &&
            box.hasSize &&
            box.size.width > 10 &&
            box.size.height > 10)
        ? (box.localToGlobal(Offset.zero) & box.size)
        : Rect.fromLTWH(0, 0, screenW, screenH / 2);

    const shareText =
        "Read indigenous Puya manuscripts, literary essays & Meetei Mayek script with SLLK!\nhttps://play.google.com/store/apps/details?id=sllk.kangleipak.app";

    try {
      final byteData = await rootBundle.load("assets/images/app_logo.png");
      final tempDir = await getTemporaryDirectory();
      final file = File("${tempDir.path}/app_logo.png");
      await file.writeAsBytes(
        byteData.buffer
            .asUint8List(byteData.offsetInBytes, byteData.lengthInBytes),
      );
      await Share.shareXFiles(
        [XFile(file.path)],
        text: shareText,
        subject: "SLLK - Meetei Mayek & English Reader",
        sharePositionOrigin: origin,
      );
    } catch (_) {
      await Share.share(
        shareText,
        subject: "SLLK - Meetei Mayek & English Reader",
        sharePositionOrigin: origin,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final currentThemeMode = ref.watch(themeModeProvider);
    final currentFontSize = ref.watch(fontSizeProvider);
    final currentPaperTone = ref.watch(paperToneProvider);
    final downloadedPdfs = ref.watch(downloadedPdfsProvider);
    final totalStorageBytes =
        ref.read(downloadedPdfsProvider.notifier).getTotalStorageBytes();
    final monState = ref.watch(monetizationProvider);

    final gold = AppTheme.accent(isDark);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            // Editorial Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Settings",
                      style: AppTheme.serif(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                        color: AppTheme.textPrimary(isDark),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "SLLK Reader & E-Library · v1.0",
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary(isDark),
                      ),
                    ),
                  ],
                ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(
                    "assets/images/app_logo.png",
                    width: 40,
                    height: 40,
                    fit: BoxFit.cover,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),

            // Read Without Ads Hero Card (High-contrast dark card in both modes)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFF1A1712),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppTheme.darkGold.withValues(alpha: 0.35),
                  width: 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.workspace_premium_outlined,
                        color: AppTheme.darkGold,
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              monState.isLifetimeAdFree
                                  ? "Lifetime Pro Active"
                                  : (monState.isAdFreeActive
                                      ? "Ad-Free Pass Active"
                                      : "Read without ads"),
                              style: AppTheme.serif(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.darkTextPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              monState.isLifetimeAdFree
                                  ? "All ads are permanently disabled."
                                  : (monState.isAdFreeActive &&
                                          monState.remainingRewardedTime != null
                                      ? "${monState.remainingRewardedTime!.inHours > 0 ? '${monState.remainingRewardedTime!.inHours}h ' : ''}${monState.remainingRewardedTime!.inMinutes % 60}m remaining on pass."
                                      : "Unlock for life, or try it for an hour."),
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.darkTextSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (!monState.isLifetimeAdFree) ...[
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => MonetizationModal.show(context),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.darkGold,
                              foregroundColor: const Color(0xFF1C1A15),
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                            child: const Text(
                              "Lifetime ad-free",
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => MonetizationModal.show(context),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.darkTextPrimary,
                              backgroundColor: const Color(0xFF26231D),
                              side: BorderSide(
                                color: AppTheme.darkGold.withValues(alpha: 0.25),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                            child: const Text(
                              "Watch video · 1h",
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Grouped Appearance Card (Dark Mode, Text Size, Paper Tone Swatches)
            _buildCard(
              isDark: isDark,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Dark mode",
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14.5,
                              color: AppTheme.textPrimary(isDark),
                            ),
                          ),
                          Text(
                            currentThemeMode == ThemeMode.dark ? "On" : "Off",
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary(isDark),
                            ),
                          ),
                        ],
                      ),
                      Switch.adaptive(
                        value: currentThemeMode == ThemeMode.dark,
                        activeColor: gold,
                        onChanged: (val) {
                          ref.read(themeModeProvider.notifier).toggle();
                        },
                      ),
                    ],
                  ),
                  Divider(height: 22, color: AppTheme.border(isDark)),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Article text size",
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14.5,
                              color: AppTheme.textPrimary(isDark),
                            ),
                          ),
                          Text(
                            "${(currentFontSize * 100).toInt()}%",
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary(isDark),
                            ),
                          ),
                        ],
                      ),
                      Container(
                        decoration: BoxDecoration(
                          color: AppTheme.elevated(isDark),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppTheme.border(isDark)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: currentFontSize > 0.8
                                  ? () => ref
                                      .read(fontSizeProvider.notifier)
                                      .decrease()
                                  : null,
                              icon: Text(
                                "A-",
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: currentFontSize > 0.8
                                      ? AppTheme.textPrimary(isDark)
                                      : AppTheme.textSecondary(isDark),
                                ),
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: currentFontSize < 1.4
                                  ? () => ref
                                      .read(fontSizeProvider.notifier)
                                      .increase()
                                  : null,
                              icon: Text(
                                "A+",
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                  color: currentFontSize < 1.4
                                      ? AppTheme.textPrimary(isDark)
                                      : AppTheme.textSecondary(isDark),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Divider(height: 22, color: AppTheme.border(isDark)),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Reader paper tone",
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14.5,
                          color: AppTheme.textPrimary(isDark),
                        ),
                      ),
                      Text(
                        switch (currentPaperTone) {
                          "sepia" => "Sepia",
                          "cream" => "Cream",
                          "sage" => "Sage",
                          "oled" => "OLED",
                          _ => "Pure",
                        },
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: gold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (final tone in [
                        {
                          "id": "default",
                          "bg": Colors.white,
                          "fg": const Color(0xFF1C1A15),
                        },
                        {
                          "id": "cream",
                          "bg": const Color(0xFFFAF6EE),
                          "fg": const Color(0xFF1C1A15),
                        },
                        {
                          "id": "sepia",
                          "bg": const Color(0xFFF4ECD8),
                          "fg": const Color(0xFF3A2E1B),
                        },
                        {
                          "id": "sage",
                          "bg": const Color(0xFFEAEFE9),
                          "fg": const Color(0xFF1D2920),
                        },
                        {
                          "id": "oled",
                          "bg": Colors.black,
                          "fg": Colors.white,
                        },
                      ])
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                ref
                                    .read(paperToneProvider.notifier)
                                    .setTone(tone["id"] as String);
                              },
                              child: Container(
                                height: 48,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: tone["bg"] as Color,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: currentPaperTone == tone["id"]
                                        ? gold
                                        : AppTheme.border(isDark),
                                    width: currentPaperTone == tone["id"]
                                        ? 2
                                        : 1,
                                  ),
                                ),
                                child: Text(
                                  "Aa",
                                  style: AppTheme.serif(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: tone["fg"] as Color,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Support SLLK Card
            _buildCard(
              isDark: isDark,
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.favorite_outline_rounded,
                  color: gold,
                  size: 22,
                ),
                title: Text(
                  "Support SLLK",
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14.5,
                    color: AppTheme.textPrimary(isDark),
                  ),
                ),
                subtitle: Text(
                  "Help preserve Kanglei Meetei culture",
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary(isDark),
                  ),
                ),
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  color: AppTheme.textSecondary(isDark),
                ),
                onTap: () => DonationModal.show(context),
              ),
            ),

          const SizedBox(height: 20),

          // Section 2: Language & Script
          _buildSectionHeader("Language & Script", Icons.translate_rounded),
          _buildCard(
            isDark: isDark,
            child: SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.spellcheck_rounded,
                  color: Color(0xFF6366F1)),
              title: const Text("Script Transliteration",
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              subtitle: Text(
                "Instant toggle between Bengali/Roman script and Meetei Mayek",
                style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white54 : Colors.black54),
              ),
              value: _transliteration,
              activeColor: const Color(0xFF6366F1),
              onChanged: (val) {
                setState(() => _transliteration = val);
                CacheService.setTransliteration(val);
              },
            ),
          ),

          const SizedBox(height: 20),

          // Section 3: Storage & Offline Cache
          _buildSectionHeader(
              "Storage & Offline Cache", Icons.sd_storage_rounded),
          _buildCard(
            isDark: isDark,
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.picture_as_pdf_rounded,
                      color: Color(0xFFEF4444)),
                  title: const Text("Downloaded PDF Documents",
                      style:
                          TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  subtitle: Text(
                    "${downloadedPdfs.length} offline files (${_formatBytes(totalStorageBytes)})",
                    style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.white54 : Colors.black54),
                  ),
                  trailing: downloadedPdfs.isNotEmpty
                      ? TextButton(
                          onPressed: _clearPdfDownloads,
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.redAccent,
                            visualDensity: VisualDensity.compact,
                          ),
                          child: const Text("Clear All"),
                        )
                      : Text(
                          "Empty",
                          style: TextStyle(
                              fontSize: 12,
                              color: isDark ? Colors.white38 : Colors.black38),
                        ),
                ),
                const Divider(height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.cleaning_services_rounded,
                      color: Color(0xFF6366F1)),
                  title: const Text("Clear Image & Data Cache",
                      style:
                          TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  subtitle: Text(
                    "Re-downloads fresh thumbnail images and post covers",
                    style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.white54 : Colors.black54),
                  ),
                  trailing: TextButton(
                    onPressed: _clearImageCache,
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF6366F1),
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text("Free Up"),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Section 4: Audio Narration (TTS)
          _buildSectionHeader(
              "Audio Narration (TTS)", Icons.record_voice_over_rounded),
          _buildCard(
            isDark: isDark,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading:
                      const Icon(Icons.speed_rounded, color: Color(0xFF6366F1)),
                  title: const Text("Narration Speed",
                      style:
                          TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  subtitle: Text(
                    "${_ttsSpeed.toStringAsFixed(2)}x reading speed",
                    style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.white54 : Colors.black54),
                  ),
                ),
                Slider(
                  value: _ttsSpeed,
                  min: 0.5,
                  max: 1.75,
                  divisions: 5,
                  activeColor: const Color(0xFF6366F1),
                  label: "${_ttsSpeed.toStringAsFixed(2)}x",
                  onChanged: (val) {
                    setState(() => _ttsSpeed = val);
                    CacheService.setTtsSpeed(val);
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Section 5: Content & Sync
          _buildSectionHeader("Content & Sync", Icons.sync_rounded),
          _buildCard(
            isDark: isDark,
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                Icons.cloud_sync_rounded,
                color: _isSyncing
                    ? const Color(0xFFD97706)
                    : const Color(0xFF10B981),
              ),
              title: const Text("Sync Latest Content",
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              subtitle: Text(
                "Checks for newly published articles and documents",
                style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white54 : Colors.black54),
              ),
              trailing: _isSyncing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Color(0xFFD97706)),
                    )
                  : ElevatedButton(
                      onPressed: _syncCatalog,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF6366F1),
                        foregroundColor: Colors.white,
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      child: const Text("Sync Now",
                          style: TextStyle(fontSize: 12)),
                    ),
            ),
          ),

          const SizedBox(height: 20),

          // Section 6: Community & Project
          _buildSectionHeader(
              "Community & Project", Icons.info_outline_rounded),
          _buildCard(
            isDark: isDark,
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.volunteer_activism_rounded,
                      color: Color(0xFFF43F5E)),
                  title: const Text("Support & Contribute",
                      style:
                          TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  subtitle: Text(
                    "Donate towards preserving ancient Manipuri scripts",
                    style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.white54 : Colors.black54),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => DonationModal.show(context),
                ),
                const Divider(height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.mail_outline_rounded,
                      color: Color(0xFF0284C7)),
                  title: const Text("App Inquiries & Contact",
                      style:
                          TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  subtitle: Text(
                    "sanamaheelainingleechatkanglei@gmail.com",
                    style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.white54 : Colors.black54),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => InquiryModal.show(context),
                ),
                const Divider(height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.info_outline_rounded,
                      color: Color(0xFF6366F1)),
                  title: const Text("About SLLK",
                      style:
                          TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  subtitle: Text(
                    "Mission to preserve indigenous manuscripts",
                    style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.white54 : Colors.black54),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: _showAboutDialog,
                ),
                const Divider(height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.shield_outlined,
                      color: Color(0xFF10B981)),
                  title: const Text("Privacy & Data Safety",
                      style:
                          TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  subtitle: Text(
                    "Zero tracking, strictly local device storage",
                    style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.white54 : Colors.black54),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => PrivacyPolicyModal.show(context),
                ),
                const Divider(height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading:
                      const Icon(Icons.star_rounded, color: Color(0xFFF59E0B)),
                  title: const Text("Rate & Review SLLK",
                      style:
                          TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  subtitle: Text(
                    "Share your experience & support the archive",
                    style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.white54 : Colors.black54),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => RatingModal.show(context),
                ),
                const Divider(height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading:
                      const Icon(Icons.share_rounded, color: Color(0xFF6366F1)),
                  title: const Text("Share SLLK",
                      style:
                          TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: _shareApp,
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),
        ],
      ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppTheme.accent(isDark)),
          const SizedBox(width: 6),
          Text(
            title.toUpperCase(),
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: AppTheme.textSecondary(isDark),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard({required bool isDark, required Widget child}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
      ),
      child: Material(
        color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: AppTheme.border(isDark)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: child,
        ),
      ),
    );
  }
}
