import 'package:flutter/material.dart';

/// Raw primitive scales from Figma design tokens.
/// Light-mode orientation: 50 = lightest, 900 = darkest.
/// Do not use these directly in UI — use [AppColors] semantic tokens.
abstract class AppPalette {
  // ── Blue ──────────────────────────────────────────────────────────────────
  static const blue50 = Color(0xFFE9F1F8);
  static const blue100 = Color(0xFFD3E3F1);
  static const blue200 = Color(0xFFA7C7E4);
  static const blue300 = Color(0xFF7CACD6);
  static const blue400 = Color(0xFF5090C9);
  static const blue500 = Color(0xFF2474BB);
  static const blue600 = Color(0xFF2068A8);
  static const blue700 = Color(0xFF1D5D96);
  static const blue800 = Color(0xFF164670);
  static const blue900 = Color(0xFF0E2E4B);

  // ── Bluegray ──────────────────────────────────────────────────────────────
  static const bluegray50 = Color(0xFFF7F8F9);
  static const bluegray100 = Color(0xFFDADEE3);
  static const bluegray200 = Color(0xFFBCC3CD);
  static const bluegray300 = Color(0xFF9FA9B7);
  static const bluegray400 = Color(0xFF818EA1);
  static const bluegray500 = Color(0xFF64748B);
  static const bluegray600 = Color(0xFF556376);
  static const bluegray700 = Color(0xFF465161);
  static const bluegray800 = Color(0xFF37404C);
  static const bluegray900 = Color(0xFF282E38);

  // ── Green ─────────────────────────────────────────────────────────────────
  static const green50 = Color(0xFFE5F9EA);
  static const green100 = Color(0xFFCCF2D6);
  static const green200 = Color(0xFF99E5AC);
  static const green300 = Color(0xFF66D983);
  static const green400 = Color(0xFF33CC59);
  static const green500 = Color(0xFF00BF30);
  static const green600 = Color(0xFF00AC2B);
  static const green700 = Color(0xFF009926);
  static const green800 = Color(0xFF00731D);
  static const green900 = Color(0xFF004C13);

  // ── Red ───────────────────────────────────────────────────────────────────
  static const red50 = Color(0xFFFBE9EA);
  static const red100 = Color(0xFFF8D2D5);
  static const red200 = Color(0xFFF0A5AB);
  static const red300 = Color(0xFFE97980);
  static const red400 = Color(0xFFE14C56);
  static const red500 = Color(0xFFDA1F2C);
  static const red600 = Color(0xFFC41C28);
  static const red700 = Color(0xFFAE1923);
  static const red800 = Color(0xFF83131A);
  static const red900 = Color(0xFF570C12);

  // ── Orange ────────────────────────────────────────────────────────────────
  static const orange50 = Color(0xFFFFF6E5);
  static const orange100 = Color(0xFFFFEDCC);
  static const orange200 = Color(0xFFFFDA99);
  static const orange300 = Color(0xFFFFC866);
  static const orange400 = Color(0xFFFFB533);
  static const orange500 = Color(0xFFFFA300);
  static const orange600 = Color(0xFFE59300);
  static const orange700 = Color(0xFFCC8200);
  static const orange800 = Color(0xFF996200);
  static const orange900 = Color(0xFF664100);

  // ── Yellow ────────────────────────────────────────────────────────────────
  static const yellow50 = Color(0xFFFEFDE8);
  static const yellow100 = Color(0xFFFEFAD2);
  static const yellow200 = Color(0xFFFCF5A4);
  static const yellow300 = Color(0xFFFBF177);
  static const yellow400 = Color(0xFFF9EC49);
  static const yellow500 = Color(0xFFF8E71C);
  static const yellow600 = Color(0xFFDFD019);
  static const yellow700 = Color(0xFFC6B916);
  static const yellow800 = Color(0xFF958B11);
  static const yellow900 = Color(0xFF635C0B);

  // ── Teal ──────────────────────────────────────────────────────────────────
  static const teal50 = Color(0xFFF3FBFB);
  static const teal100 = Color(0xFFC7EEEA);
  static const teal200 = Color(0xFF9AE0D9);
  static const teal300 = Color(0xFF6DD3C8);
  static const teal400 = Color(0xFF41C5B7);
  static const teal500 = Color(0xFF14B8A6);
  static const teal600 = Color(0xFF119C8D);
  static const teal700 = Color(0xFF0E8174);
  static const teal800 = Color(0xFF0B655B);
  static const teal900 = Color(0xFF084A42);

  // ── Cyan ──────────────────────────────────────────────────────────────────
  static const cyan50 = Color(0xFFF1FAFE);
  static const cyan100 = Color(0xFFE3F5FD);
  static const cyan200 = Color(0xFFC7EBFB);
  static const cyan300 = Color(0xFFAAE1F8);
  static const cyan400 = Color(0xFF8ED7F6);
  static const cyan500 = Color(0xFF72CDF4);
  static const cyan600 = Color(0xFF67B8DC);
  static const cyan700 = Color(0xFF5BA4C3);
  static const cyan800 = Color(0xFF447B92);
  static const cyan900 = Color(0xFF2E5262);

  // ── Indigo ────────────────────────────────────────────────────────────────
  static const indigo50 = Color(0xFFF7F7FE);
  static const indigo100 = Color(0xFFDADAFC);
  static const indigo200 = Color(0xFFBCBDF9);
  static const indigo300 = Color(0xFF9EA0F6);
  static const indigo400 = Color(0xFF8183F4);
  static const indigo500 = Color(0xFF6366F1);
  static const indigo600 = Color(0xFF5457CD);
  static const indigo700 = Color(0xFF4547A9);
  static const indigo800 = Color(0xFF363885);
  static const indigo900 = Color(0xFF282960);

  // ── Purple ────────────────────────────────────────────────────────────────
  static const purple50 = Color(0xFFFBF7FF);
  static const purple100 = Color(0xFFEAD6FD);
  static const purple200 = Color(0xFFDAB6FC);
  static const purple300 = Color(0xFFC996FA);
  static const purple400 = Color(0xFFB975F9);
  static const purple500 = Color(0xFFA855F7);
  static const purple600 = Color(0xFF8F48D2);
  static const purple700 = Color(0xFF763CAD);
  static const purple800 = Color(0xFF5C2F88);
  static const purple900 = Color(0xFF432263);

  // ── Pink ──────────────────────────────────────────────────────────────────
  static const pink50 = Color(0xFFFEF6FA);
  static const pink100 = Color(0xFFFAD3E7);
  static const pink200 = Color(0xFFF7B0D3);
  static const pink300 = Color(0xFFF38EC0);
  static const pink400 = Color(0xFFF06BAC);
  static const pink500 = Color(0xFFEC4899);
  static const pink600 = Color(0xFFC93D82);
  static const pink700 = Color(0xFFA5326B);
  static const pink800 = Color(0xFF822854);
  static const pink900 = Color(0xFF5E1D3D);

  // ── Surface scale (Light — white-based) ──────────────────────────────────
  static const surfaceScale0 = Color(0xFFFFFFFF);
  static const surfaceScale100 = Color(0xFFF7F8F9);
  static const surfaceScale200 = Color(0xFFF3F5F7);
  static const surfaceScale300 = Color(0xFFEFF2F4);
  static const surfaceScale400 = Color(0xFFE2E6EB);
  static const surfaceScale500 = Color(0xFFC6CCD6);
  static const surfaceScale600 = Color(0xFFA9B3C2);
  static const surfaceScale700 = Color(0xFF8D9AAE);
  static const surfaceScale800 = Color(0xFF717B8B);
  static const surfaceScale900 = Color(0xFF5A626F);

  // ── Surface scale (Dark — black-based) ───────────────────────────────────
  static const darkSurfaceScale0 = Color(0xFF000000);
  static const darkSurfaceScale100 = Color(0xFF02050A);
  static const darkSurfaceScale200 = Color(0xFF04070C);
  static const darkSurfaceScale300 = Color(0xFF060A10);
  static const darkSurfaceScale400 = Color(0xFF080D14);
  static const darkSurfaceScale500 = Color(0xFF0A1018);
  static const darkSurfaceScale600 = Color(0xFF0D131C);
  static const darkSurfaceScale700 = Color(0xFF111722);
  static const darkSurfaceScale800 = Color(0xFF151C29);
  static const darkSurfaceScale900 = Color(0xFF1E2633);

  // ── Root surfaces — Light ─────────────────────────────────────────────────
  static const lightSurfaceBg = Color(0xFFFFFFFF);
  static const lightSurfaceCard = Color(0xFFFFFFFF);
  static const lightSurfaceGround = Color(0xFFEFF2F4);
  static const lightSurfaceOverlay = Color(0xFFFFFFFF);
  static const lightSurfaceSection = Color(0xFFFFFFFF);
  static const lightSurfaceHover = Color(0xFFF6F9FC);
  static const lightSurfaceBorder = Color(0xFFE2E6EB);

  // ── Root surfaces — Dark ──────────────────────────────────────────────────
  static const darkSurfaceBg = Color(0xFF000000);
  static const darkSurfaceCard = Color(0xFF1C1F2A);
  static const darkSurfaceGround = Color(0xFF0F1115);
  static const darkSurfaceSection = Color(0xFF151821);
  static const darkSurfaceOverlay = Color(0xFF232736);
  static const darkSurfaceHover = Color(0xFF2B3042);
  static const darkSurfaceBorder = Color(0xFF25283C);

  // ── Stroke — Light ────────────────────────────────────────────────────────
  static const lightStroke400 = Color(0xFFE2E6EB);
  static const lightStroke500 = Color(0xFFC6CCD6);
  static const lightStroke600 = Color(0xFFA9B3C2);
  static const lightStroke700 = Color(0xFF8D9AAE);

  // ── Stroke — Dark ─────────────────────────────────────────────────────────
  static const darkStroke500 = Color(0xFF282E38);
  static const darkStroke600 = Color(0xFF37404C);
  static const darkStroke700 = Color(0xFF465161);
  static const darkStroke800 = Color(0xFF556376);
}

/// Semantic color tokens. Use these throughout the app.
abstract class AppColors {
  // ── Brand primary / secondary ────────────────────────────────────────────
  static const primary = AppPalette.blue500; // #2474BB
  static const primaryLight = AppPalette.blue400; // #5090C9
  static const primaryDark = AppPalette.blue700; // #1D5D96
  static const secondary = AppPalette.cyan500; // #72CDF4

  // ── Status ────────────────────────────────────────────────────────────────
  static const success = AppPalette.green500; // #00BF30
  static const warning = AppPalette.orange500; // #FFA300
  static const error = AppPalette.red500; // #DA1F2C
  static const info = AppPalette.blue500; // #2474BB

  // ── EBOL Workflow status ──────────────────────────────────────────────────
  static const statusPending = AppPalette.orange500; // #FFA300
  static const statusInProgress = AppPalette.blue500; // #2474BB
  static const statusCompleted = AppPalette.green500; // #00BF30
  static const statusRejected = AppPalette.red500; // #DA1F2C
  static const statusDraft = AppPalette.bluegray500; // #64748B

  // ── Light theme surfaces ──────────────────────────────────────────────────
  static const backgroundLight = AppPalette.lightSurfaceGround; // #EFF2F4
  static const surfaceLight = AppPalette.lightSurfaceCard; // #FFFFFF
  static const surfaceVariantLight = AppPalette.lightSurfaceHover; // #F6F9FC
  static const borderLight = AppPalette.lightSurfaceBorder; // #E2E6EB

  // ── Light theme text ──────────────────────────────────────────────────────
  static const textPrimaryLight = Color(0xFF3D3D3D); // text.main
  static const textSecondaryLight = Color(0x80000000); // text.mid (50% black)
  static const textTertiaryLight = Color(0x4D000000); // text.light (30% black)

  // ── Dark theme surfaces ───────────────────────────────────────────────────
  static const backgroundDark = AppPalette.darkSurfaceGround; // #0F1115
  static const surfaceDark = AppPalette.darkSurfaceCard; // #1C1F2A
  static const surfaceVariantDark = AppPalette.darkSurfaceHover; // #2B3042
  static const borderDark = AppPalette.darkSurfaceBorder; // #25283C

  // ── Dark theme text ───────────────────────────────────────────────────────
  static const textPrimaryDark = Color(0xE6FFFFFF); // text.main (90% white)
  static const textSecondaryDark = Color(0x80FFFFFF); // text.mid (50% white)
  static const textTertiaryDark = Color(0x4DFFFFFF); // text.light (30% white)

  // ── Aliases for light-mode default (used by AppTextStyles) ───────────────
  static const background = backgroundLight;
  static const surface = surfaceLight;
  static const surfaceVariant = surfaceVariantLight;
  static const border = borderLight;
  static const divider = borderLight;
  static const textPrimary = textPrimaryLight;
  static const textSecondary = textSecondaryLight;
  static const textTertiary = textTertiaryLight;
  static const textDisabled = AppPalette.bluegray300;
  static const textOnPrimary = Color(0xFFFFFFFF);
}
