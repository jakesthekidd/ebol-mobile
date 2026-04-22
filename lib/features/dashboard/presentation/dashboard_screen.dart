import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_router.dart';

// ─── Design tokens (from Figma) ──────────────────────────────────────────────

const _kBlue = Color(0xFF2474BB);
const _kBorder = Color(0xFFDFDFDF);
const _kChevron = Color(0xFFEEEEEE);
const _kGrey = Color(0xFF666666);
const _kNavHighlightFill = Color(0x40B8E6F9);
const _kNavHighlightBorder = Color(0xFF95D9F7);

/// Main dashboard blue bar — Figma `EBOL-Mobile` frame `22:334` → `Company-logo` (`22:350`).
/// Asset exported from Figma (TRANSFLO® wordmark); not the eBOL module mark (`ebol_logo.svg`).
const _kDashboardHeaderLogoAsset = 'assets/images/transflo_header_logo.svg';

// ─── Menu item data ───────────────────────────────────────────────────────────

class _MenuItemData {
  const _MenuItemData({required this.icon, required this.label, this.route});
  final IconData icon;
  final String label;
  final String? route;
}

const _kMenuItems = <_MenuItemData>[
  _MenuItemData(icon: Icons.description_outlined, label: 'eBOL', route: AppRoutes.ebolHome),
  _MenuItemData(icon: Icons.document_scanner_outlined, label: 'Document scan'),
  _MenuItemData(icon: Icons.local_shipping_outlined, label: 'Shipping'),
  _MenuItemData(icon: Icons.directions_outlined, label: 'Navigate'),
  _MenuItemData(icon: Icons.calendar_month_outlined, label: 'Scheduler'),
  _MenuItemData(icon: Icons.videocam_outlined, label: 'Video'),
];

// ─── Screen ──────────────────────────────────────────────────────────────────

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedNavIndex = 0;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Column(
          children: [
            _DashboardHeader(
              selectedNavIndex: _selectedNavIndex,
            ),
            Expanded(
              child: ListView.builder(
                padding: EdgeInsets.zero,
                itemCount: _kMenuItems.length,
                itemBuilder: (_, i) => _MenuRow(item: _kMenuItems[i]),
              ),
            ),
            _BottomNavBar(
              selectedIndex: _selectedNavIndex,
              onTap: (i) => setState(() => _selectedNavIndex = i),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Header (blue area + tiles, overlapping) ─────────────────────────────────

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({required this.selectedNavIndex});
  final int selectedNavIndex;

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;

    // From Figma: blue area is 168px (including 47px iOS status bar).
    // Non-status-bar blue portion ≈ 121px.
    // Tiles (153px tall) start below nav lockup (wordmark + tagline).
    const nonStatusBlue = 121.0;
    const tilesOffsetFromStatusBottom = 62.0;
    const tilesHeight = 153.0;

    final blueHeight = topPad + nonStatusBlue;
    final totalHeight = topPad + tilesOffsetFromStatusBottom + tilesHeight;

    return SizedBox(
      height: totalHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Blue background
          Positioned(
            top: 0, left: 0, right: 0,
            height: blueHeight,
            child: const ColoredBox(color: _kBlue),
          ),
          // Nav row — must have bounded height: Positioned(top/left/right) alone
          // leaves maxHeight unbounded on web, so Row/SvgPicture often paint nothing.
          Positioned(
            top: topPad + 10,
            left: 0,
            right: 0,
            height: 44,
            child: const _HeaderNavRow(),
          ),
          // Tiles (overlapping blue → white)
          Positioned(
            top: topPad + tilesOffsetFromStatusBottom,
            left: 7.5, right: 7.5,
            child: const _TilesSection(),
          ),
        ],
      ),
    );
  }
}

// ─── Header nav row ───────────────────────────────────────────────────────────

class _HeaderNavRow extends StatelessWidget {
  const _HeaderNavRow();

  /// Figma `22:341` / `22:347`: logo frame 167×26 (viewBox 166.274×26).
  static const double _logoW = 167;
  static const double _logoH = 26;

  @override
  Widget build(BuildContext context) {
    // Figma `Transflo Header buttons` (22:341): menu+logo left, actions right, px-16.
    final logo = SvgPicture.asset(
      _kDashboardHeaderLogoAsset,
      width: _logoW,
      height: _logoH,
      fit: BoxFit.contain,
      // Wordmark is white in the SVG; no ColorFilter (avoids wiping ® / subtle paths).
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 23,
                height: 16,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Icon(Icons.menu, color: Colors.white, size: 20),
                ),
              ),
              const SizedBox(width: 17),
              SizedBox(width: _logoW, height: _logoH, child: logo),
            ],
          ),
          const Spacer(),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.account_circle_outlined, color: Colors.white, size: 30),
              Container(
                width: 1,
                height: 22,
                margin: const EdgeInsets.symmetric(horizontal: 8),
                color: Colors.white54,
              ),
              const Icon(Icons.grid_view_rounded, color: Colors.white, size: 28),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Tiles ────────────────────────────────────────────────────────────────────

class _TilesSection extends StatelessWidget {
  const _TilesSection();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 153,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(top: 14),
            child: _WeatherTile(),
          ),
          _HosTile(),
          Padding(
            padding: EdgeInsets.only(top: 14),
            child: _ScanHistoryTile(),
          ),
        ],
      ),
    );
  }
}

// ── Shared circle tile container ──────────────────────────────────────────────

class _CircleTile extends StatelessWidget {
  const _CircleTile({required this.size, required this.child});
  final double size;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 10,
            spreadRadius: 1,
          ),
        ],
      ),
      child: child,
    );
  }
}

// ── Weather tile ──────────────────────────────────────────────────────────────

class _WeatherTile extends StatelessWidget {
  const _WeatherTile();

  @override
  Widget build(BuildContext context) {
    return _CircleTile(
      size: 125,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          Icon(Icons.wb_sunny, color: Colors.orange, size: 30),
          SizedBox(height: 4),
          Text(
            '34°',
            style: TextStyle(
              color: _kGrey,
              fontSize: 34,
              fontWeight: FontWeight.w300,
              fontFamily: 'Roboto',
              height: 1.1,
            ),
          ),
          SizedBox(height: 2),
          Text(
            'Chicago, IL',
            style: TextStyle(
              color: _kGrey,
              fontSize: 11,
              fontWeight: FontWeight.w300,
              fontFamily: 'Roboto',
            ),
          ),
        ],
      ),
    );
  }
}

// ── HOS tile (with green arc) ─────────────────────────────────────────────────

class _HosTile extends StatelessWidget {
  const _HosTile();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 153,
      height: 153,
      child: Stack(
        children: [
          // White circle + shadow
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.14),
                  blurRadius: 12,
                  spreadRadius: 2,
                ),
              ],
            ),
          ),
          // Green progress arc
          const CustomPaint(
            size: Size(153, 153),
            painter: _HosArcPainter(),
          ),
          // Center content
          const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'ON',
                  style: TextStyle(
                    color: Colors.orange,
                    fontSize: 46,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'Roboto',
                    height: 1,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'REST IN',
                  style: TextStyle(
                    color: _kGrey,
                    fontSize: 13,
                    fontWeight: FontWeight.w300,
                    fontFamily: 'Roboto',
                    letterSpacing: 0.5,
                  ),
                ),
                Text(
                  '2:45',
                  style: TextStyle(
                    color: _kGrey,
                    fontSize: 24,
                    fontWeight: FontWeight.w300,
                    fontFamily: 'Roboto',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HosArcPainter extends CustomPainter {
  const _HosArcPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 9.0;
    const inset = 8.0;
    final rect = Rect.fromLTWH(
      inset, inset, size.width - inset * 2, size.height - inset * 2,
    );

    // Background track (light grey)
    canvas.drawArc(
      rect,
      math.pi * 0.75,   // start: bottom-left (~7 o'clock)
      math.pi * 1.5,    // sweep: 270°
      false,
      Paint()
        ..color = const Color(0xFFE0E0E0)
        ..strokeWidth = strokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    // Green progress (~80% full)
    canvas.drawArc(
      rect,
      math.pi * 0.75,
      math.pi * 1.2,
      false,
      Paint()
        ..color = const Color(0xFF4CAF50)
        ..strokeWidth = strokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ── Scan History tile ─────────────────────────────────────────────────────────

class _ScanHistoryTile extends StatelessWidget {
  const _ScanHistoryTile();

  @override
  Widget build(BuildContext context) {
    return _CircleTile(
      size: 125,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          Icon(Icons.document_scanner_outlined, color: _kBlue, size: 36),
          SizedBox(height: 8),
          Text(
            'Scan\nHistory',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _kBlue,
              fontSize: 13,
              fontWeight: FontWeight.w500,
              fontFamily: 'Roboto',
              letterSpacing: -0.3,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Menu item row ────────────────────────────────────────────────────────────

class _MenuRow extends StatelessWidget {
  const _MenuRow({required this.item});
  final _MenuItemData item;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: item.route != null ? () => context.go(item.route!) : null,
      behavior: HitTestBehavior.opaque,
      child: Container(
      height: 74,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: _kBorder, width: 1),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            // Icon (38px wide, as in Figma)
            SizedBox(
              width: 38,
              child: Icon(item.icon, color: _kBlue, size: 30),
            ),
            const SizedBox(width: 24),
            // Label
            Text(
              item.label,
              style: const TextStyle(
                fontFamily: 'Roboto',
                fontWeight: FontWeight.w500,
                fontSize: 18,
                color: Colors.black,
              ),
            ),
            const Spacer(),
            // Chevron
            const Icon(Icons.chevron_right, color: _kChevron, size: 22),
          ],
        ),
      ),
      ),
    );
  }
}

// ─── Bottom navigation bar ───────────────────────────────────────────────────

class _BottomNavBar extends StatelessWidget {
  const _BottomNavBar({
    required this.selectedIndex,
    required this.onTap,
  });
  final int selectedIndex;
  final ValueChanged<int> onTap;

  // Font Awesome 5 equivalents using Material icons
  static const _icons = [
    Icons.home_outlined,
    Icons.notifications_none,
    Icons.mic,
    Icons.chat_bubble_outline,
    Icons.help_outline,
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Blue nav icons row (61px tall)
        Container(
          height: 61,
          color: _kBlue,
          child: Row(
            children: List.generate(_icons.length, (i) {
              final isSelected = i == selectedIndex;
              final isCenterAction = i == 2; // mic — always shows highlight box

              return Expanded(
                child: GestureDetector(
                  onTap: () => onTap(i),
                  behavior: HitTestBehavior.opaque,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Rounded highlight box (center action button style)
                      if (isCenterAction)
                        Container(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _kNavHighlightFill,
                            border: Border.all(color: _kNavHighlightBorder),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      // Icon
                      Icon(_icons[i], color: Colors.white, size: 26),
                      // White underline for selected non-center items
                      if (isSelected && !isCenterAction)
                        Positioned(
                          bottom: 0,
                          left: 0, right: 0,
                          child: Container(height: 3, color: Colors.white),
                        ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
        // Black fleet info bar (56px tall)
        Container(
          height: 56,
          color: Colors.black,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                'TESTFLEET',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontFamily: 'Roboto',
                  fontWeight: FontWeight.w400,
                ),
              ),
              Text(
                'email@email.com',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontFamily: 'Roboto',
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
