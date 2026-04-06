import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_colors.dart';

/// iOS navigation bar hairline (separator between bar and content).
const _kIosSeparator = Color(0xFFC6C6C8);

/// Full-screen eBOL host: edge-to-edge content with a standard iOS navigation
/// bar only (no sheet, grabber, or inset card).
class EbolModuleShell extends StatelessWidget {
  const EbolModuleShell({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final parent = Theme.of(context);
    final platform = parent.platform;
    final isCupertinoHost = platform == TargetPlatform.iOS ||
        platform == TargetPlatform.macOS;

    final textTheme = isCupertinoHost
        ? parent.textTheme.apply(
            fontFamily: '.SF Pro Text',
            fontFamilyFallback: const [
              '.SF Pro Display',
              '.SF UI Text',
              'Roboto',
            ],
          )
        : GoogleFonts.robotoTextTheme(parent.textTheme).apply(
            bodyColor: const Color(0xFF1A1A2E),
            displayColor: const Color(0xFF1A1A2E),
          );

    final primaryTextTheme = isCupertinoHost
        ? parent.primaryTextTheme.apply(
            fontFamily: '.SF Pro Text',
            fontFamilyFallback: const [
              '.SF Pro Display',
              '.SF UI Text',
              'Roboto',
            ],
          )
        : GoogleFonts.robotoTextTheme(parent.primaryTextTheme);

    final navBg = CupertinoColors.systemBackground.resolveFrom(context);

    return ColoredBox(
      color: AppColors.backgroundLight,
      child: CupertinoTheme(
        data: CupertinoTheme.of(context).copyWith(
          brightness: Brightness.light,
          primaryColor: AppColors.primary,
          barBackgroundColor: navBg,
          scaffoldBackgroundColor: AppColors.backgroundLight,
        ),
        child: Theme(
          data: parent.copyWith(
            textTheme: textTheme,
            primaryTextTheme: primaryTextTheme,
          ),
          child: SafeArea(
            bottom: true,
            left: true,
            right: true,
            top: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CupertinoNavigationBar(
                  automaticallyImplyLeading: false,
                  backgroundColor: navBg,
                  border: Border(
                    bottom: BorderSide(
                      color: _kIosSeparator,
                      width: 1 / MediaQuery.of(context).devicePixelRatio,
                    ),
                  ),
                  middle: Text(
                    'eBOL',
                    style: TextStyle(
                      inherit: false,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.41,
                      color: CupertinoColors.label.resolveFrom(context),
                    ),
                  ),
                  trailing: Semantics(
                    label: 'Done, return to main app',
                    button: true,
                    child: CupertinoButton(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      minimumSize: const Size(44, 44),
                      onPressed: () => context.go(AppRoutes.dashboard),
                      child: Text(
                        'Done',
                        style: TextStyle(
                          inherit: false,
                          fontSize: 17,
                          fontWeight: FontWeight.w400,
                          letterSpacing: -0.41,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
