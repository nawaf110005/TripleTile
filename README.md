# TripleTile — endless triple-match puzzle

Sheep-a-Sheep / Triple Tile in pure SwiftUI. The board is stacked overlapping
tiles; tap a top tile to drop it into a 7-slot tray; three of a kind clear.
Procedural generation with a solver-verified solvability check; difficulty
scales endlessly.

## Run it

```bash
cd "/Users/nawaf/Desktop/dev/Apple Projects/TripleTile"
"/Users/nawaf/Desktop/dev/Apple Projects/xcodegen-dist/xcodegen/bin/xcodegen" generate
open TripleTile.xcodeproj
```

Then in Xcode: pick a specific simulator (e.g. iPhone 17 Pro Max — not "Any
iOS Simulator") and press ⌘R. Signing is disabled in `project.yml` for the
simulator, so you don't need to set a Team.

## Architecture

```
TripleTile/
├── Logic/             PURE Swift — no SwiftUI. The crown jewels:
│                        • Board / Tile / Tray / GameState
│                        • Difficulty + DifficultyCurve (the 5-dial scale)
│                        • SeededRNG (xorshift64* — reproducible per level)
│                        • BoardGenerator (3-of-a-kind invariant + layered positions)
│                        • Solver (depth-limited DFS, verifies real solvability)
│                        • PowerUp + EventKind
├── Game/              SwiftUI bridge — GameEngine + IconCatalog
├── Views/             BoardView, TileView, TrayView, HUD, GameOver, LevelBanner
├── Services/          Haptics, AdService (stub), IAPService (stub), Persistence
├── DesignSystem/      Theme (colors per icon, tile/tray/HUD)
└── Resources/         difficulty.json — the curve's tunable parameters
TripleTileTests/        Unit tests over generator, solver, match, occlusion, curve
```

**Engine-independent logic.** Everything in `Logic/` has zero SwiftUI or UIKit
imports — only Foundation + CoreGraphics. If you later port to Godot or Unity,
the rules port cleanly; only the view layer is rewritten.

## The rules (precise)

1. Tiles are square, sized 56×56, scattered across `numLayers`.
2. A tile is **collectible** iff no tile on a strictly higher layer overlaps
   its rect by more than **15%** (the `OCCLUSION_THRESHOLD`).
3. Tap a collectible tile → it slides into the tray.
4. Tray = **7 slots** (8 for levels 1–3 as a gentle intro).
5. Three of a kind in the tray → instant clear (animated).
6. Board empty → **level cleared**, advance to next.
7. Tray full + no three-of-a-kind → **game over**.

### The invariant

Tiles are added to a board only in **whole groups of 3 of the same icon**, so
every icon type's count is a multiple of three. Without this, the board is
provably unsolvable. The generator enforces it; `BoardGeneratorTests` proves it.

## Procedural generation

For a level `N`:

1. `DifficultyCurve` resolves `Difficulty` from `N` (see "Difficulty dials").
2. Distribute `numGroups` 3-groups across `numIconTypes` (each type gets at
   least one).
3. Lay positions on a coarse grid with jitter across `numLayers`. Higher
   `overlapDensity` shrinks the grid cells → more occlusion → fewer
   collectible tiles at once.
4. Shuffle the icon multiset and assign to positions.
5. Inject events (locked, hidden) based on `eventChance`.
6. **Solver verifies solvability.** If it can't clear the board within the
   node budget, regenerate. After 5 failures, drop one difficulty tier and
   retry. As a hard floor, an "easiest" difficulty always solves.

The solver is a depth-limited DFS over (board-id-set × tray-multiset) states,
biased to take moves that drain the tray (i.e. prefer moves that match).

## Difficulty dials (config-driven)

In `Resources/difficulty.json`:

| Dial | Effect | Default curve |
|---|---|---|
| `traySlots` | core tension | `8` for N ≤ 3, else `7` |
| `numIconTypes` | more types tie up more slots | `min(3 + (N-1)/3, 8)` |
| `numGroups` | board size | `numIconTypes*2 + N`, cap 40 |
| `numLayers` | occlusion depth | `min(2 + N/4, 6)` |
| `overlapDensity` | fewer free tiles | `min(0.30 + N*0.03, 0.85)` |
| `eventChance` | special tiles appear | `min(max(0, N-3)*0.05, 0.50)` |

Tune any of these in the JSON without touching Swift. Falls back to compiled
defaults if the JSON is missing or malformed.

## Events + power-ups

- **Implemented events:** Locked (unlocks when a neighbor clears), Hidden
  (icon revealed once collectible).
- **Implemented power-ups:** Undo (3/level), Shuffle (1/level), Remove-Three
  (1/level — yanks 3 tiles out of the tray to side storage).
- **Stubbed for later:** Frozen tile (taps required), Bomb (move countdown),
  Bonus tile (coin reward), board events (mid-level fog/shuffle).

## Monetization (interfaces only)

`Services/AdService.swift` and `Services/IAPService.swift` define protocols
with stub implementations. Wire AppLovin MAX (or AdMob) by writing a new
implementation that conforms to `AdService`; the rest of the app needs no
changes. Hook points:

- **Rewarded ad:** on lose ("watch to add a slot / continue"), on power-up
  consumption.
- **Interstitial:** between levels, frequency-capped.
- **IAP:** `IAPService.removeAdsPurchased` disables interstitials.

## Tests

```bash
xcodebuild -project TripleTile.xcodeproj -scheme TripleTile \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro Max' test
```

Coverage:
- generator always produces multiple-of-3 counts (invariant proof);
- solver confirms solvability of generated boards (with budget);
- match-3 clears the right 3 and frees slots;
- occlusion: collectible recompute after each removal;
- difficulty curve clamps and never NaN/negative.

## What's next

1. **Animation polish.** Tiles teleport into the tray; the canonical feel is
   slide → scale-pop → match-burst.
2. **Sound.** Mirror `Haptics.swift` with a `SoundFX.swift` for AVAudioPlayer
   one-shots.
3. **Bomb + frozen events** to bring eventChance into play visually.
4. **Daily seed.** `SeededRNG(seed: calendar.startOfDay.timeIntervalSince1970)`
   for a shared daily challenge.
5. **Wire ads.** Drop an AppLovin MAX impl of `AdService`.
