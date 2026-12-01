import "dart:io";
import "dart:ui";
import "package:flutter/foundation.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:google_fonts/google_fonts.dart";
import "package:in_app_update/in_app_update.dart";
import "package:upgrader/upgrader.dart";
import "../providers/app_providers.dart";
import "../providers/library_providers.dart";
import "../providers/monetization_provider.dart";
import "../services/ad_service.dart";
import "../services/notification_service.dart";
import "../theme/app_theme.dart";
import "../widgets/app_drawer.dart";
import "bookmarks_screen.dart";
import "home_screen.dart";
import "mayek_explorer_screen.dart";
import "pdf_library_screen.dart";
import "settings_screen.dart";

class MainNavigationScreen extends ConsumerStatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  ConsumerState<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends ConsumerState<MainNavigationScreen> {
  final List<Widget> _screens = const [
    HomeScreen(),
    PdfLibraryScreen(),
    MayekExplorerScreen(),
    BookmarksScreen(),
    SettingsScreen(),
  ];

  late final Upgrader _iosUpgrader = Upgrader(
    durationUntilAlertAgain: const Duration(days: 3),
    debugLogging: kDebugMode,
  );

  @override
  void initState() {
    super.initState();
    if (!kIsWeb && Platform.isAndroid) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _checkAndroidUpdate();
      });
    }
  }

  Future<void> _checkAndroidUpdate() async {
    try {
      final info = await InAppUpdate.checkForUpdate();
      if (info.updateAvailability != UpdateAvailability.updateAvailable &&
          info.updateAvailability !=
              UpdateAvailability.developerTriggeredUpdateInProgress) {
        return;
      }

      if (info.flexibleUpdateAllowed) {
        final result = await InAppUpdate.startFlexibleUpdate();
        if (result == AppUpdateResult.success && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text("An update is ready to install."),
              duration: const Duration(seconds: 8),
              action: SnackBarAction(
                label: "Restart",
                onPressed: () {
                  InAppUpdate.completeFlexibleUpdate().catchError((_) {});
                },
              ),
            ),
          );
        }
      } else if (info.immediateUpdateAllowed) {
        await InAppUpdate.performImmediateUpdate();
      }
    } catch (e) {
      // Expected on debug/sideloaded builds not installed from Google Play
      debugPrint("[InAppUpdate] Update check skipped: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bookmarks = ref.watch(bookmarksProvider);
    final downloadedMap = ref.watch(downloadedPdfsProvider);
    final currentIndex = ref.watch(selectedNavIndexProvider);
    final scaffoldKey = ref.watch(mainScaffoldKeyProvider);
    final isAdFree = ref.watch(monetizationProvider).isAdFreeActive;
    final bottomInset = MediaQuery.of(context).padding.bottom;

    final scaffold = Scaffold(
      key: scaffoldKey,
      drawer: AppDrawer(
        currentIndex: currentIndex,
        onSelectIndex: (index) {
          ref.read(selectedNavIndexProvider.notifier).state = index;
          scaffoldKey.currentState?.closeDrawer();
        },
      ),
      body: Stack(
        children: [
          // Screen contents with bottom clearance for frosted nav bar and banner ad
          Padding(
            padding: EdgeInsets.only(bottom: (isAdFree ? 58 : 110) + bottomInset),
            child: IndexedStack(
              index: currentIndex,
              children: _screens,
            ),
          ),

          // Floating Frosted Glass Bottom Navigation Bar with Banner Ad
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!isAdFree)
                  Container(
                    width: double.infinity,
                    color: isDark ? AppTheme.darkBg : AppTheme.lightBg,
                    alignment: Alignment.center,
                    child: const BannerAdWidget(),
                  ),
                ClipRect(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
                    child: Container(
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppTheme.darkBg.withValues(alpha: 0.94)
                            : AppTheme.lightBg.withValues(alpha: 0.96),
                        border: Border(
                          top: BorderSide(
                            color: AppTheme.border(isDark),
                            width: 0.8,
                          ),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.04),
                            blurRadius: 16,
                            offset: const Offset(0, -4),
                          ),
                        ],
                      ),
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildNavItem(
                            index: 0,
                            icon: Icons.article_outlined,
                            activeIcon: Icons.article_rounded,
                            label: "Feed",
                            isDark: isDark,
                          ),
                          _buildNavItem(
                            index: 1,
                            icon: Icons.menu_book_outlined,
                            activeIcon: Icons.menu_book_rounded,
                            label: "Library",
                            isDark: isDark,
                          ),
                          _buildNavItem(
                            index: 2,
                            icon: Icons.translate_rounded,
                            activeIcon: Icons.translate_rounded,
                            glyph: "ꯏ",
                            label: "Explorer",
                            isDark: isDark,
                          ),
                          _buildNavItem(
                            index: 3,
                            icon: Icons.bookmark_outline_rounded,
                            activeIcon: Icons.bookmark_rounded,
                            label: "Saved",
                            badgeCount: bookmarks.length + downloadedMap.length,
                            isDark: isDark,
                          ),
                          _buildNavItem(
                            index: 4,
                            icon: Icons.settings_outlined,
                            activeIcon: Icons.settings_rounded,
                            label: "Settings",
                            isDark: isDark,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
        ],
      ),
    );

    if (!kIsWeb && Platform.isIOS) {
      return UpgradeAlert(
        upgrader: _iosUpgrader,
        navigatorKey: NotificationService.instance.navigatorKey,
        child: scaffold,
      );
    }
    return scaffold;
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required IconData activeIcon,
    String? glyph,
    required String label,
    int badgeCount = 0,
    required bool isDark,
  }) {
    final isSelected = ref.watch(selectedNavIndexProvider) == index;
    final activeColor = AppTheme.accent(isDark);
    final inactiveColor = AppTheme.textSecondary(isDark);

    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          ref.read(selectedNavIndexProvider.notifier).state = index;
        },
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Pill Indicator & Icon
              Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppTheme.accentSurface(isDark)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(16),
                      border: isSelected
                          ? Border.all(
                              color: activeColor.withValues(alpha: 0.25),
                              width: 0.8,
                            )
                          : null,
                    ),
                    child: glyph != null
                        ? Text(
                            glyph,
                            style: TextStyle(
                              fontFamily: "NotoSansMeeteiMayek",
                              fontSize: 18,
                              height: 1.15,
                              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                              color: isSelected ? activeColor : inactiveColor,
                            ),
                          )
                        : Icon(
                            isSelected ? activeIcon : icon,
                            size: 21,
                            color: isSelected ? activeColor : inactiveColor,
                          ),
                  ),
                  if (badgeCount > 0)
                    Positioned(
                      right: 4,
                      top: -2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4.5, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: AppTheme.roseAccent,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isDark ? AppTheme.darkBg : AppTheme.lightBg,
                            width: 1.5,
                          ),
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 16,
                          minHeight: 14,
                        ),
                        child: Text(
                          badgeCount > 9 ? "9+" : "$badgeCount",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 8.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 3),

              // Label
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 180),
                style: GoogleFonts.inter(
                  fontSize: 10.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  letterSpacing: -0.1,
                  color: isSelected ? activeColor : inactiveColor,
                ),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
