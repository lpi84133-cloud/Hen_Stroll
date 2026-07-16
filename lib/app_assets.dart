/// Centralised asset paths for the Hen Stroll shell + game.
///
/// Every path in the codebase must derive from this class — no widget
/// should hard-code an `Image.asset('assets/…')` literal. Renaming the
/// asset folder later then becomes a single-file edit.
class A {
  A._();

  // ── Shell (loading / no-wifi / notifications) backgrounds ─────
  static const String verticalLoading =
      'assets/Vertical_Loading_Screen.webp';
  static const String horizontalLoading =
      'assets/Horizontal_Loading_Screen.webp';
  static const String verticalNoWifi = 'assets/Vertical_Nowifi_Screen.webp';
  static const String horizontalNoWifi =
      'assets/Horizontal_Nowifi_Screen.webp';
  static const String verticalAlerts =
      'assets/Vertical_Notifications_Screen.webp';
  static const String horizontalAlerts =
      'assets/Horizontal_Notifications_Screen.webp';

  // ── Native game (white) ───────────────────────────────────────
  static const String icon = 'assets/Icon.png';
  static const String gameName = 'assets/Game_Name.webp';

  static const String chicken = 'assets/chicken_asset.webp';
  static const String farmer = 'assets/farmer_asset.webp';

  static const String bg1 = 'assets/bg1_asset.webp';
  static const String bg2 = 'assets/bg2_asset.webp';
  static const String bg3 = 'assets/bg3_asset.webp';

  static const String dirt = 'assets/dirt_asset.webp';
  static const String egg = 'assets/egg_asset.webp';
  static const String goldenEgg = 'assets/golden_egg_asset.webp';
  static const String rainbowEgg = 'assets/rainbow_egg_asset.webp';
  static const String goldCoin = 'assets/gold_coin_asset.webp';
  static const String grayRock = 'assets/gray_rock_asset.webp';
  static const String hayBale = 'assets/hay_bale_asset.webp';
  static const String woodenBarrel = 'assets/wooden_barrel_asset.webp';
  static const String woodenCrate = 'assets/wooden_crate_asset.webp';
  static const String farmFence = 'assets/farm_fence_asset.webp';

  /// Images preloaded on the loading screen.
  static const List<String> preload = <String>[
    gameName,
    verticalLoading,
    horizontalLoading,
    verticalNoWifi,
    horizontalNoWifi,
    verticalAlerts,
    horizontalAlerts,
    chicken,
    farmer,
    bg1,
    bg2,
    bg3,
    dirt,
    egg,
    goldenEgg,
    rainbowEgg,
    goldCoin,
    grayRock,
    hayBale,
    woodenBarrel,
    woodenCrate,
    farmFence,
  ];
}
