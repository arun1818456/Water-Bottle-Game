/// Application constants and game balance values
class AppConstants {
  AppConstants._();

  // App Metadata
  static const String appName = 'AIS Water Bottle';
  static const String appVersion = '1.9.0';

  // Game Rules
  static const int maxBottleCapacity = 4;
  static const int maxExtraBottles = 2;
  static const int freeHintsPerLevel = 2;
  static const int totalHandcraftedLevels = 600;

  // Economy & Rewards
  static const int coinsPerLevelClear = 25;
  static const int coinsFor3Stars = 15;
  static const int coinsFor2Stars = 10;
  static const int coinsFor1Star = 5;
  static const int rewardedAdCoins = 50;

  // Daily Rewards by Day (1 to 7)
  static const List<int> dailyRewards = [50, 75, 100, 150, 200, 300, 500];

  // Ad triggers
  static const int interstitialLevelInterval = 2; // Every 2 completed levels

  // In-Game Power-Up & Streak Coin Costs
  static const int extraBottleCoinCost = 150;
  static const int hintCoinCost = 50;
  static const int revealHiddenLayersCoinCost = 100;
  static const int skipLevelCoinCost = 400;
  static const int streakRepairCoinCost = 150;

  // In-App Review Prompt Rules (3-Star Milestone Wins)
  static const List<int> reviewMilestoneLevels = [5, 15, 35, 65];
  static const int reviewCooldownDays = 21;
  static const int maxAutoReviewPrompts = 4;

  // Google Cloud Sign-In Promo Reminder Interval (local-only repeat until signed in)
  static const int googlePromoRepeatDays = 2;

  // Star scoring rules:
  // 3 stars = 0 undos used
  // 2 stars = <= 2 undos or 1 hint used
  // 1 star = completed with multiple assists
}

/// Bottle Skins available in Shop
enum BottleSkinType {
  glass('Glass Bottle', 0, 'Sleek transparent glass with subtle reflection'),
  neon('Neon Bottle', 200, 'Luminescent glowing border with cyberpunk vibe'),
  crystal('Crystal Bottle', 350, 'Faceted geometric cuts reflecting brilliant light'),
  gold('Gold Bottle', 500, 'Luxurious 24K gilded rim and golden luster'),
  dark('Dark Bottle', 750, 'Smoked obsidian glass with mystic dark aura'),
  diamond('Diamond Bottle', 1200, 'Radiant diamond prism facets with icy sapphire brilliance'),
  emerald('Emerald Jade', 1600, 'Translucent jade-emerald glass with gilded filigree & mist'),
  galaxy('Galaxy Bottle', 2200, 'Deep cosmic nebula glass speckled with twinkling starlight'),
  aurora('Aurora Frost', 2800, 'Northern-lights cyan-violet crystal with frost shimmer'),
  lava('Lava Bottle', 3500, 'Obsidian magma core pulsing with fiery ember rim'),
  roseGold('Rose Quartz', 4200, 'Champagne rose-gold glass with pearlescent sparkle sheen'),
  cyber('Cyber Core', 5000, 'Ultimate holographic matrix glass with dual-neon circuitry');

  final String title;
  final int price;
  final String description;

  const BottleSkinType(this.title, this.price, this.description);
}

/// Bottle Shapes available in Shop
enum BottleShapeType {
  classic('Classic Tube', 0, 'Sleek cylindrical alchemy bottle with rounded base'),
  potion('Potion Bulb', 450, 'Round alchemist potion flask with narrow tapered neck'),
  diamond('Gem Facet', 900, 'Crisp diamond-cut crystal decanter with angled walls'),
  amphora('Hourglass', 1400, 'Pinched-waist royal amphora with graceful flared curves'),
  teardrop('Genie Vial', 2000, 'Sweeping teardrop elixir bottle with wide lower chamber'),
  hexagon('Hex Prism', 2800, 'Chamfered hexagonal prism vial with sharp geometric lines');

  final String title;
  final int price;
  final String description;

  const BottleShapeType(this.title, this.price, this.description);
}

/// Background Themes available in Shop
enum BackgroundThemeType {
  classic('Classic Deep', 0, 'Original deep-blue stage with soft ambient glow'),
  coralReef('Coral Reef', 1200, 'Animated underwater coral reef with fish & light rays'),
  cozyStudio('Cozy Studio', 1400, 'Sunlit room with pendant lamp, plants & oak table'),
  waterfallValley('Waterfall Valley', 1600, 'Lush meadow with pine trees & cascading waterfall'),
  candyLand('Rose Pavilion', 1800, 'Pastel rose hills, sunset pavilion & twilight glow'),
  iceOcean('Ice Ocean', 2000, 'Arctic crystal cavern in ice blue, white & cyan'),
  sakuraNight('Sakura Night', 2400, 'Moonlit cherry blossoms, lanterns & pagoda lake');

  final String title;
  final int price;
  final String description;

  const BackgroundThemeType(this.title, this.price, this.description);
}

/// App-wide Background Themes selectable in Settings (applies to all screens except Home)
enum AppBackgroundThemeType {
  deepOcean('Deep Ocean', 'Rich sapphire depths & cyan glow'),
  midnightAurora('Midnight Aurora', 'Nordic night sky with emerald aurora'),
  royalNebula('Royal Nebula', 'Cosmic violet depths & starlight shimmer'),
  emeraldLagoon('Emerald Lagoon', 'Jade abyss with luminous aqua ripples'),
  sunsetDusk('Sunset Dusk', 'Twilight plum with warm amber-rose glow'),
  obsidianGold('Obsidian Gold', 'Sleek dark obsidian with royal gold aura');

  final String title;
  final String description;

  const AppBackgroundThemeType(this.title, this.description);
}

/// Pour Trail & Bottle Completion Effects available in Shop
enum EffectStyleType {
  classic('Classic Splash', 0, 'Standard liquid stream & golden completion sparkles'),
  prism('Prism Rainbow', 600, 'Iridescent rainbow pour trail & prismatic completion burst'),
  golden('Royal Crown', 1200, 'Golden stardust pour aura, crown-gem seal & starburst'),
  plasma('Neon Plasma', 2000, 'Electric cyan-violet plasma stream & hyper shockwave'),
  confetti('Celestial Confetti', 3500, 'Festival ribbon pour trail & grand multi-color confetti');

  final String title;
  final int price;
  final String description;

  const EffectStyleType(this.title, this.price, this.description);
}

enum BoosterCategory {
  hint,
  extraBottle,
  revealHidden,
  bundle,
}

/// Booster Packs sold in Shop Boosters tab (usable anytime, even offline)
enum BoosterPackType {
  hintsPack(
    '5 Hints Pack',
    200,
    5,
    BoosterCategory.hint,
    'Save 50 Coins! 5 solver hints ready anytime — even offline.',
  ),
  extraBottlesPack(
    '3 Extra Bottles Pack',
    350,
    3,
    BoosterCategory.extraBottle,
    'Save 100 Coins! 3 extra empty bottles usable without watching ads.',
  ),
  revealsPack(
    '3 Reveal ? Pack',
    240,
    3,
    BoosterCategory.revealHidden,
    'Save 60 Coins! Reveal all hidden mystery layers 3 times.',
  ),
  megaBundle(
    'Mega Booster Bundle',
    650,
    1,
    BoosterCategory.bundle,
    'Best Value (Save 140)! +5 Hints, +3 Extra Bottles & +3 Reveals.',
  );

  final String title;
  final int price;
  final int quantity;
  final BoosterCategory category;
  final String description;

  const BoosterPackType(
    this.title,
    this.price,
    this.quantity,
    this.category,
    this.description,
  );
}

/// Leaderboard Profile Avatar Frames unlocked with Coins
enum LeaderboardFrameType {
  classic('Default Frame', 0, 'Standard leaderboard avatar ring'),
  cyan('Neon Pulse', 300, 'Electric cyan halo around your leaderboard avatar'),
  gold('Royal Gold', 650, 'Luxurious 24K golden champion avatar ring'),
  ember('Crimson Flame', 1100, 'Blazing ember aura frame for fierce competitors'),
  diamond('Celestial Prism', 2000, 'Mythic astral diamond frame with prism glow');

  final String title;
  final int price;
  final String description;

  const LeaderboardFrameType(this.title, this.price, this.description);
}

/// Leaderboard Profile Badges & Nameplate Flairs unlocked with Coins
enum LeaderboardBadgeType {
  none('No Badge', 0, '', 'Classic nameplate without badge'),
  starAce('Star Ace', 350, '⭐', 'Golden Star Ace badge beside your name'),
  aquaMaster('Aqua Master', 700, '💧', 'Master Alchemist crystal crest beside your name'),
  grandChamp('Grand Champion', 1500, '👑', 'Royal Crown badge & golden nameplate flair');

  final String title;
  final int price;
  final String iconEmoji;
  final String description;

  const LeaderboardBadgeType(
    this.title,
    this.price,
    this.iconEmoji,
    this.description,
  );
}
