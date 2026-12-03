# Riftosaur

> **ملخص سريع بالعربي:**
> مشروع "Riftosaur" هو إعادة تصور للعبة الديناصور الكلاسيكية (endless runner) كـ Pixel-art 2D مع مسارات رأسية ومهارات عناصر وانتقال بين عوالم متعددة.
> هذا المشروع مبني بمحرك Godot 4.7.2 المستقر. للاطلاع على دليل البداية ودليل المالك، انظر [START_HERE_AR.md](START_HERE_AR.md) (يبدأ من Session 3).

---

## Overview

**Riftosaur 2.0** is an action-combat pixel-art dino platformer built in Godot Engine 4.x. It transforms the classic desert runner into a fast-paced arcade adventure with true algorithmic procedural generation, permanent **Rift Strike** combat, 5 Survivor-style auto-weapon evolutions, **True Fever Overdrive** rampages, wild **Rift Portals** (Gravity-Flip ceiling running, Cyber Rift-Mech, Plasma Surfboard), and a **4-World Stage Campaign** featuring multi-phase World Bosses and Finish Portals (alongside Endless Mode, Practice, Skill Lab, and a 10k Linked Map Builder).

- **Current Version:** `v2.0.0` (Major Action-Combat Overhaul Release)
- **Root Directory:** `C:\Users\Tweety\Desktop\DINO`
- **Target Engine:** Godot Engine 4.7.2-stable official (`ed1daf0bf`)
- **Render Mode:** `gl_compatibility` (OpenGL ES 3.0 compatible for broad mobile and desktop support)
- **Logical Viewport:** 480 × 270 (16:9 pixel-perfect logical grid with nearest-neighbor scaling, locked 60 FPS / 60 Hz physics)
- **Automated Test Suite:** 119 passing tests (100% pass rate) + 24/24 verified procedural patterns (Validator V1 & V2).
- **Windows PC Standalone EXE:** `releases/Riftosaur.exe` (109.38 MB, SHA-256: `504F85B720E7D024F07EA04034946D86B0E1B4FAA46BCDDE87690491FFFDE3EE`)
- **Android Direct Install APK (Signed):** `releases/Riftosaur-debug.apk` (60.06 MB, SHA-256: `9B337215679FF0964B53A42BACE268273D7F78F4D0C4C722E537E7268D3404DB`)
- **Android Unsigned Release APK:** `releases/Riftosaur-release.apk` (55.53 MB, SHA-256: `25BD6CCAEB8BABBC8449F9DCD0DE14E666E86B25DB9594A651CBBF8C32B59158`)

---

## Download & Setup

### Android (Direct APK Install)
1. Download **`Riftosaur-debug.apk`** (ready-to-install signed Android APK) from the [Latest GitHub Release](https://github.com/lam3y35/riftosaur-pixel-adventure/releases/latest) or the [Riftosaur Website](https://lam3y35.github.io/riftosaur-pixel-adventure/). *(Note: `Riftosaur-release.apk` is an unsigned pre-store export for developer signing.)*
2. Open the downloaded `.apk` on your Android device (Android 7.0+ / API 24+, `arm64-v8a` & `x86_64`) and allow installation from your browser/file manager if prompted.
3. Verify checksum (optional):
   ```powershell
   Get-FileHash Riftosaur-debug.apk -Algorithm SHA256
   ```
   Expected: `8A03B0D2567FE41BA3DD28492F9805424BA07C9B7AE36EA2C3730DA3B02E60B9`
4. See [docs/ANDROID_INSTALL_GUIDE_AR.md](docs/ANDROID_INSTALL_GUIDE_AR.md) for a step-by-step Arabic installation guide.

### Desktop / Run from Source
1. Clone the repository:
   ```bash
   git clone https://github.com/lam3y35/riftosaur-pixel-adventure.git
   cd riftosaur-pixel-adventure
   ```
2. Open the folder in **Godot Engine 4.7.2-stable** and press `F5` (or run from CLI):
   ```powershell
   & "C:\Users\Tweety\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe" --path .
   ```

---

## What's New in v2.0.0 (Riftosaur 2.0 Core Overhaul)

- **True Algorithmic Procedural Generation (`DynamicChunkComposer`):** Eliminates identical hardcoded opening runs—every new game composes fresh, speed-fair obstacle, platform, enemy, bounce-pad, and Rift Boost Ring layouts from meter 1 across 6 archetypes.
- **Permanent Rift Strike Attack & Active Enemy AI:** Always-available `1.1s` cooldown fiery melee cleave + piercing Ember Bolt (`F`/`K`/`X`/Right-Click or `⚔ ATK` touch button), paired with swooping Pterodactyls, lunging chain-stompable Crawlers, pulsing Storm Clouds, and magnetized Combat XP Shards.
- **5 Survivor Auto-Weapon Evolutions & True Fever Overdrive:** Level up mid-run via crisp 1-tap 3-card drafts (`Bone Sawblades` → *Inferno Chakrams*, `Plasma Spit` → *Homing Meteor Volley*, `Tesla Rift Arc` → *4-Target Thunder Storm*, `Sky Claws` → *Mid-Air Double Jump & Dive Shockwave*, `Apex Overdrive` → *Vampiric Heal & Perma-Magnet*). Hitting 10-combo unleashes 6s invincible **Rift Overdrive Rampage** smashing straight through obstacles + Dive-Slam Super-Bounces, Flow-Hops, and Trap Survival Bounties!
- **Wild Rift Portals & Dimensions (`RiftDimensionManager`):** Mid-run spinning neon portals warp gameplay for 10–12s into **⇅ Gravity-Flip** (run upside-down on neon ceilings), **🤖 Cyber Rift-Mech** (armored twin-laser exosuit with eject shield), or **⚡ Plasma Surfboard** (`+105 px/s` wave-carving through Boost Rings & Gem Streams).
- **4-World Stage Campaign, Multi-Phase Bosses & Finish Portals:** Play **Stages 1–4** or **∞ Endless** directly from the Start Menu, fight 4 unique multi-phase World Bosses (**Iron Rex**, **Canopy Hydra**, **Frost Wyrm**, **Magma Titan**) with Golden Counter-Orbs and Phase 2 Enrage, and cross the **Finish Portal** to unlock stages and earn 1–3 ★ Stars!

## What's New in v1.4.0

- **Normal Game Skill Selection & Distance-Rarity Spawning:** Direct Start Menu SKILLS DECK button to customize your 4 active skills for regular runs. In-game skills spawn contextually by meters run (70m / 105m / 145m / 195m) at clearable obstacles.
- **Animated Enemies Guide:** Start Menu & Practice Hub guide featuring real ~1.0s animated loops, spawn lane indicators (Ground, Air, Elevated), and tactical counter maneuvers (Slide, Jump, Stomp, Bone Blade, Boomerang, Dash).
- **Difficulty Hearts Inversion:** Easy Mode features 1♥, Medium Mode features 2♥, and Hard Mode features 3♥ to match difficulty dynamics and obstacle density.
- **Fair Procedural Obstacle Placement & Spacing:** Algorithmic gap checks and deterministic micro-shuffling ensure every hazard combination has fair reaction clearance and passability.
- **Flight Skill Rework & Overhang Clear:** Flight pickups (Mechanical Wings, Rocket Relic) now equip into active skill slots and trigger only on deliberate player press. The top overhang pillar is removed so flying players cleanly pass above.
- **Dynamic 10k Linked Map Builder:** Canvas length expanded to 10,000 px (300 items), with 1x/2x zoom, meter distance grid, reachability ghost preview, and course chain linking.
- **Transient Tips & Builder Mortality Fix:** Tips cleanly disappear on game over, pause, menu quit, or new run. Immortal shield aura is disabled in builder mode when mortality is turned on.
- **PlayStation 4 Controller Polish:** Circle button (○) ducks/slides during gameplay without triggering ui_cancel pause; full D-pad/shoulder navigation across all subdialogs.
- **60 FPS Performance & Shimmer Elimination:** Adaptive VSync and integer-locked ground camera zoom eliminate pixel jitter at high speeds.

## What's New in v1.3.0

- **60 FPS Visual Clarity & Responsive Touch Controls:** Locked `60 FPS` (`vsync_mode=1`, `60 Hz` physics with zero jitter), clamped camera zoom (`0.94..1.04`), edge-only FX, non-overlapping `96×92` multi-touch hit-zones around `Jump` & `Slide`, Slide & Steer across all modes, and instant Frame-1 auto-start directly from a Jump/Slide tap.
- **Difficulty Speeds, Hearts & 4 Hazard Traps:** Gradual opening speeds (`Easy: 196→400 w/ 2♥`, `Medium: 216→460 w/ 1♥`, `Hard: 232→495 w/ 3♥`), HUD hearts & persistent shield aura when immortal, plus 4 independent trap debuffs (`Speed Surge`, `Heavy Gravity`, `Vision Glitch`, `Skill Jam`).
- **4-Skill Loadout, Distance-Rarity Spawning & Infinite Skill Lab:** Pick up to 4 active skills from the 12-skill catalog (default starter deck `[1, 2, 3, 5]`), spawn skills every `70m / 105m / 145m / 195m` by rarity at contextually clearable obstacles, and test any single skill endlessly inside targeted Skill Lab arenas.
- **Interactive 7-Step Tutorial, Animated Enemies Encyclopedia & Linked Map Builder:** Input-gated 7-step tutorial covering every obstacle family, clean HUD with tutorial-only tips, animated ~1.2s Enemies Guide showing jump/slide/stomp/slash tactics, swipe-guarded Skin Shop previews, non-repeatable quest claims, and a 3-size (`2.6k / 3.8k / 5.0k`) Custom Map Builder with live jump-arc/gap-passability validation, per-trap selection, & live linked map progression.
- **Full PS4 Controller Mode & 113/113 Verified Tests:** Complete PS4 menu, pause/game-over, Practice Entry Panel, D-Pad/analog Y release, Slide/Jump/Skill, and flight Y-axis bindings plus `tests/unit/test_v4_overhaul.gd` regression coverage.

---

## Directory Structure

```
Riftosaur/
├── .gitignore               # Git ignore rules for engine cache, builds, keystores
├── CHANGELOG.md             # Milestone changelog
├── project.godot            # Godot 4.x project configuration
├── README.md                # Project documentation and developer overview
├── assets/                  # Original sprites, tiles, audio, and source maps
│   ├── sources/             # Human-readable text source maps for pixel art
│   └── sprites/             # Compiled pixel-art sheets (dinosaur, tiles, particles)
├── docs/                    # Technical architecture, worklogs, test reports
│   ├── ARCHITECTURE.md      # Key decisions and technical trade-offs
│   ├── ASSET_LICENSES.md    # Provenance register and CC0 licensing
│   ├── DEVELOPER_GUIDE.md   # Developer setup, conventions, and extension guide
│   ├── WORKLOG.md           # Autonomous session execution log and resume state
│   └── evidence/            # Verification logs and silhouette checks
├── resources/               # Central gameplay configuration and data resources
│   └── gameplay_config/     # Central GameplayConfig resource (.tres)
├── scenes/                  # Game scenes (main, player, obstacles, gameplay)
│   ├── gameplay/            # Flat test track with pooling
│   ├── main/                # Main entry point
│   ├── obstacles/           # Low rocks and overhang hazards
│   └── player/              # Player scene with animations and collision
├── scripts/                 # Typed GDScript modular logic
│   ├── gameplay/            # Test track generation controller
│   ├── obstacles/           # Hazard damage dispatchers
│   ├── player/              # Player movement & 14-state machine
│   ├── resources/           # Configuration schema definitions
│   └── systems/             # Replay and helper systems
├── tests/                   # Headless SceneTree automated testing framework
│   ├── test_runner.gd       # Headless test runner
│   └── unit/                # Unit, smoke, replay, and movement physics tests
└── tools/                   # Validation, testing, and automation scripts
    ├── generate_sprites.py  # Procedural pixel-art sheet generator
    ├── run_desktop_playtest.gd # 2-minute L3 desktop playtest runner
    ├── run_tests.ps1        # PowerShell test execution wrapper
    ├── validate_l1.gd       # L1 static validation script
    └── verify_silhouette.py # Solid silhouette 1x/3x validation tool
```

---

## Dependencies & Requirements

- **Engine:** Godot Engine 4.7.2-stable (`Godot_v4.7.2-stable_win64_console.exe` pinned at `C:\Users\Tweety\Godot\4.7.2\`)
- **Export Templates:** Godot 4.7.2.stable installed in `%APPDATA%\Godot\export_templates\4.7.2.stable\`
- **Java:** JDK 17 (Microsoft HotSpot 17.0.20 pinned at `C:\Program Files\Microsoft\jdk-17.0.20.101-hotspot\`)
- **Python:** 3.12 (for build tools and source map generators)
- **Version Control:** Git with active GitHub CLI authentication (`gh`)

---

## Controls (Default Keybindings)

| Action | Primary Key | Alternate Key | Mobile / Touch |
|---|---|---|---|
| **Jump** | `Space` | `Up Arrow`, `W` | Screen Tap / Jump Virtual Button |
| **Slide / Duck** | `Down Arrow` | `S` | Slide Virtual Button |
| **Skill** | `E` | `J` | Skill Virtual Button |
| **Pause** | `Escape` | `P` | Pause Virtual Button |

---

## Running Validation and Tests

### L1 Static Validation
Runs headless static checks verifying project settings, viewport dimensions, nearest-neighbor filtering, required input actions, and scene existence:
```powershell
& "C:\Users\Tweety\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe" --headless --path . --script tools/validate_l1.gd
```

### L2 Automated Test Suite
Runs the headless unit test runner executing all registered test suites:
```powershell
& "C:\Users\Tweety\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe" --headless --path . --script tests/test_runner.gd
```

### Combined Runner (PowerShell)
```powershell
powershell -ExecutionPolicy Bypass -File tools/run_tests.ps1
```
