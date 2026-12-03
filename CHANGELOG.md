# Changelog

All notable changes to the Riftosaur project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [2.0.0] - 2026-12-03 (Riftosaur 2.0: Dynamic Procedural Levels, Action-Combat & Weapon Evolutions, Rift Portals, and 4-World Boss Campaign)

### Added & Improved
- **True Algorithmic Procedural Generation (`scripts/world/dynamic_chunk_composer.gd`, `scripts/objects/rift_ring.gd`, `scripts/gameplay/endless_runner.gd`):**
  - Replaced hardcoded identical opening chunks with dynamically composed, speed-fair algorithmic segments across 6 archetypes (*Split-Lane Action*, *Bounce Aerial*, *Combat Swarm*, *Rhythm Hurdle Mix*, *High-Risk Terrace*, *Biome Signature*) blended ~70/30 with signature handcrafted set-pieces.
  - Added glowing procedural **Rift Boost Rings** awarding forward speed surge (`+95 px/s`), combo, and bonus score.
- **Permanent Action-Combat, Active Enemy AI, Weapon Evolutions & True Fever Overdrive (`scripts/player/player.gd`, `scripts/obstacles/hazard.gd`, `scripts/objects/combat_projectile.gd`, `scripts/objects/xp_shard.gd`, `scripts/systems/weapon_evolution_system.gd`):**
  - Added permanent `1.1s` cooldown **Rift Strike** (`F`/`K`/`X`/Right-Click + dedicated `⚔ ATK` button) firing a melee cleave + piercing Ember Bolt that slays enemies, breaks barriers, shatters traps, and damages bosses.
  - Upgraded `Hazard` with active AI (swooping Pterodactyls, lunging Crawlers with Stomp-Chain multipliers, pulsing Storm Clouds) and HP + hit-flash `take_damage()`.
  - Added 5 Survivor-style evolving auto-weapons (*Bone Sawblades*, *Plasma Spit*, *Tesla Rift Arc*, *Sky Claws* unlocking Mid-Air Double Jump & Dive Shockwaves, *Apex Overdrive* with Vampiric healing) drafted via snappy 1-tap level-up cards fueled by magnetized Combat XP Shards.
  - Upgraded Fever Mode into **True Rift Overdrive Rampage** (invincible 6s obstacle-smashing surge at 10-combo with wider gem magnet and `0.65s` safe exit shield), plus **Dive-Slam Super-Bounce**, **Flow-Hop**, visible Near-Miss callouts, and **Trap Survival Bounties**.
- **Wild Rift Portals & Dimensions (`scripts/objects/rift_portal.gd`, `scripts/gameplay/rift_dimension_manager.gd`):**
  - Added mid-run neon Rift Portals warping gameplay for 10.5–11.5s into **Gravity-Flip** (neon ceiling track + tap-to-flip upside-down gravity), **Cyber Rift-Mech** (rapid twin lasers + 1-hit Mech Armor Eject shield), or **Plasma Surfboard** (`+105 px/s` wave-carving through Boost Rings & Gem Streams).
- **4-World Stage Campaign, Multi-Phase World Bosses & Finish Portals (`scripts/gameplay/boss_encounter.gd`, `scripts/ui/riftosaur_2_ui.gd`, `scripts/systems/save_service.gd`):**
  - Added Start Menu Campaign Stage selector (`∞ ENDLESS`, `S1–S4` with `★` star tracking), slim Stage Progress & Combat XP HUD bars, Boss HP/Phase banner, 1-tap Evolution Draft UI, and Stage Clear 3-Star Victory screen.
  - Implemented 4 distinct multi-phase World Bosses (**Iron Rex**, **Canopy Hydra**, **Frost Wyrm**, **Magma Titan**) with Phase 2 Enrage at 50% HP, reflectable **Golden Counter-Orbs**, and victory **Finish Portals**.
  - Extended `SaveService` with sanitized, HMAC-verified `campaign_progress` persistence (`unlocked_stage`, `stage_stars`, `bosses_defeated`).
- **Verification & Builds (`tests/unit/test_v5_riftosaur_2_overhaul.gd`, `tests/unit/test_save_service.gd`, `export_presets.cfg`, `docs/index.html`):**
  - Expanded L2 automated suite to **119/119 passing tests** (100% pass rate), L1 static validation (0 errors), Validator V1 & V2 (24/24 fair patterns), and L4 Android APK verification (`versionCode=6`, `versionName="2.0.0"`), plus refreshed `docs/index.html` with Windows PC `.exe` and Android APK downloads.

---

## [1.4.0] - 2026-11-20 (Normal Game Skill Deck, Animated Enemies Guide, Fair Placement & Spacing, 10k Linked Builder, PS4 Overhaul, Flying Skill Rework & Overhang Fix)

### Added & Improved
- **Normal Game Skill Selection & Distance-Rarity Spawning (scripts/ui/hud.gd, scripts/gameplay/endless_runner.gd, scripts/systems/save_service.gd):**
  - Added direct Start Menu SKILLS DECK button (StartSkillsBtn) allowing players to configure their active 4-skill loadout specifically for standard runs without entering the Practice Hub.
  - Contextual skill placement: skills spawn based on meters traversed and tier rarity (70m / 105m / 145m / 195m), positioned fairly where they can be effectively utilized rather than purely random coordinates.
- **Enemies Encyclopedia with Real Sprite Animations (scripts/ui/practice_hub_ui.gd, scripts/ui/hud.gd):**
  - Added dedicated ENEMIES GUIDE (StartEnemiesBtn) directly accessible from the main start menu as well as the Practice Hub.
  - Features real game sprite rendering with ~1.0s animated loops, spawn lane indicators (Ground, Air, Elevated), obstacle classifications, and tactical counters (Slide, Jump, Stomp, Bone Blade, Boomerang, Dash).
- **Difficulty Rebalancing & Hearts Model (scripts/gameplay/endless_runner.gd, scripts/ui/hud.gd):**
  - Inverted & refined hearts system: Easy Mode features 1♥ (focused on baseline reflexes), Medium Mode features 2♥ (allows 1 hit recovery before defeat), and Hard Mode features 3♥ (high obstacle density & rapid speed progression requiring extra resilience).
- **Fair Procedural Obstacle Placement & Spacing (scripts/gameplay/endless_runner.gd, scripts/world/level_generator.gd):**
  - Implemented _is_hazard_placement_fair validation ensuring minimum reaction clearance between adjacent hazards based on player speed and jump arc physics.
  - Added deterministic micro-shuffling to keep layouts dynamic and unpredictable while strictly preserving fair, passable clear windows.
- **Flight Pickup & Skill Mechanics Overhaul (scripts/objects/flight_pickup.gd, scripts/systems/skill_manager.gd, scenes/obstacles/obstacle_overhang.tscn):**
  - Flight pickups (Mechanical Wings, Rocket Relic) no longer activate automatically upon pickup; they equip into active skill slots and trigger only on deliberate player activation.
  - Removed top obstacle collision pillar on overhang hazards (obstacle_high.png, obstacle_overhang.tscn), allowing flying dinosaurs to soar cleanly over obstacles without fatal clipping when sliding is disabled during flight.
- **Dynamic Map Builder Enhancements (scripts/ui/practice_hub_ui.gd, scripts/systems/save_service.gd):**
  - Extended custom map builder capacity from 5,000 px to 10,000 px (up to 300 placed objects).
  - Added zoom toggles (1x/2x), meter distance grid markers, live reachability ghost previews, +NEW canvas reset, undo support, right-click eraser, and linked map course chains.
- **Transient Tips & Builder Mortality Shield Fix (scripts/gameplay/endless_runner.gd, scripts/ui/hud.gd):**
  - Fixed persistent gameplay tips: tips and toasts automatically dismiss immediately upon game over, pause, quitting to menu, or starting a new run.
  - Fixed immortality shield visual aura appearing in Builder mode when mortality is explicitly enabled (Mortality: ON / immortal: false).
- **PlayStation 4 Controller Navigation & Gameplay Polish (scripts/ui/hud.gd):**
  - Fixed Circle button (○) behavior during active gameplay so it slides/ducks cleanly without firing ui_cancel pause events.
  - Enabled full D-pad and shoulder bumper navigation across all subdialogs and skill/enemy menus.
- **60 FPS Performance & Pixel Shimmering Fix (scripts/main.gd, scripts/world/game_camera.gd, project.godot):**
  - Adaptive VSync (VSYNC_ADAPTIVE) and integer-aligned ground camera zoom lock (1.0) eliminate pixel shimmer at high runner speeds.
- **Asset Visual Pass (scripts/effects/asset_juice.gd, 	ools/enhance_asset_pop.py):**
  - Sprites re-shaded with enhanced rim light, faceted gem crystal redraw, and particle glow/sparkle bursts via AssetJuice.

## [1.3.0] - 2026-11-15 (60 FPS Clarity, Controls, Skill Deck & Lab, 4 Traps, Hearts, Linked Map Builder & PS4 Overhaul)

### Added & Improved
- **60 FPS Clarity & Responsive Controls (`project.godot`, `scripts/ui/hud.gd`, `scripts/player/player.gd`, `scripts/gameplay/endless_runner.gd`):**
  - Locked `max_fps=60`, `vsync_mode=1`, `physics_ticks_per_second=60`, `physics_jitter_fix=0.0`; clamped `GameCamera` zoom (`0.94..1.04`) and moved speed-line FX to screen edges only.
  - Added `96×92` corner `HitZoneLayer` pads behind `84×44` `JumpButton` & `SlideButton` with direct multi-touch `gui_input` routing (zero overlap with Steer/Skill buttons), enabled Slide & Steer across all 4 modes, guarded `trigger_jump_press()` at `velocity.y >= -10.0`, and wired Jump/Slide taps on idle launch to auto-start and act on frame 1.
- **Difficulty Speeds, Hearts & 4 Hazard Traps (`scripts/gameplay/endless_runner.gd`, `scripts/objects/trap_pickup.gd`, `scripts/ui/hud.gd`):**
  - Tuned opening speeds and difficulty hearts: `Easy (196→400 px/s, 2♥)`, `Medium (216→460 px/s, 1♥)`, `Hard (232→495 px/s, 3♥, dense spawn profile)`, `Practice (196→310 px/s)`, with forward-assist recovery when surviving environmental hazards via hearts/immortality.
  - Expanded `TrapPickup` to 4 distinct traps (`SPEED_SURGE`, `HEAVY_GRAVITY` with `1.55×` gravity, `VISION_GLITCH` overlay, `SKILL_JAM`) with independent debuff timers, multi-lane placement, and dedicated HUD debuff feedback.
- **4-Skill Loadout, Distance-Rarity Spawning & Infinite Skill Lab (`scripts/systems/save_service.gd`, `scripts/systems/skill_manager.gd`, `scripts/ui/practice_hub_ui.gd`):**
  - Enforced `MAX_ENABLED_MAP_SKILLS = 4` (starter deck `[1, 2, 3, 5]`) with `4-STARTER`/`CLEAR` toggles and distance-based rarity intervals (`70m / 105m / 145m / 195m`) placed with horizontal hazard clearance at contextually relevant obstacles.
  - Added infinite Skill Lab mode (`skill_lab_infinite` keeps charges `>= 1` and cooldown `<= 0.30s`) inside dedicated obstacle-matched test arenas.
- **7-Step Live Tutorial, Animated Enemies Encyclopedia, Quests, Skin Shop & Linked Map Builder:**
  - Upgraded tutorial to 7 input-gated phases (`player.jumped` required on Step 1) with persistent `active_immortal_shield` visual in Practice & immortal custom maps, and restricted tip popups exclusively to Tutorial/Practice mode while clearing them on exit/restart.
  - Added 9-entry Enemies Encyclopedia dialog with ~1.2s animated `_EnemyPreviewCanvas` sprites and counter-strategy notes; added visual `_CosmeticPreviewCanvas` swatches, persistent map tint across biome transitions, and swipe-guarded horizontal drag scrolling in `ShopScroll`; enforced single-claim quest guards in `ChallengeService`.
  - Switched `LevelGenerator` to shuffled bag pattern ordering (`_shuffled_bag_ids`) + biome-exclusive chunks (lava volcanic-only).
  - Expanded Custom Map Builder to `2.6k / 3.8k / 5.0k` (`5000px` save cap) with per-trap variant cycling, live jump-arc & green/amber/red gap-passability checks, visual obstacle silhouettes, and live multi-map progression & course completion (`linked_next_id`).
- **PS4 Controller & Verification (`scripts/ui/hud.gd`, `tests/unit/test_v4_overhaul.gd`):**
  - Fixed PS4 menu, Practice Entry Panel, Pause/GameOver/dialog navigation, analog Y release tracking without Cross-button jitter, and `clear_touch_inputs()` state reset.
  - Verified **113/113** automated unit tests (`test_v4_overhaul.gd` added with full v1.3.0 regression coverage), `L1` static validation (0 errors), `Validator V1 & V2` (`24/24` patterns), and L4 Android APK verification (`versionCode=4`, `versionName="1.3.0"`).

---

## [1.2.0] - 2026-11-15 (Multi-Skill Slots, 16+ Skins, Practice Hub, Leveling & Controls Overhaul)

### Added & Improved
- **Multi-Skill System & Traps:**
  - Upgraded `SkillManager` and HUD to support 3 simultaneous skill slots with independent activation buttons (`scripts/systems/skill_manager.gd`, `scripts/ui/hud.gd`).
  - Expanded to 12 skills with tiers, rarity, short tags, usage hints, and `SkillTagBadge` visuals on `SkillPickup` (`scenes/objects/skill_pickup.tscn`, `scripts/objects/skill_pickup.gd`).
  - Added `TrapPickup` (`scenes/objects/trap_pickup.tscn`, `scripts/objects/trap_pickup.gd`) applying speed-surge debuffs.
- **Expanded Skins, Cosmetics & Perks:**
  - Added 11 new dinosaur skins (`Amethyst`, `Celestial`, `Chromatic God`, `Cobalt`, `Crimson Rex`, `Diamond Apex`, `Inferno`, `Jade Emperor`, `Obsidian`, `Plasma`, `Void Walker`) with sprite sheets and shop icons (`assets/sprites/`).
  - Added obstacle, map, and trail cosmetics in the Skin Shop plus passive/starter skin perks (`scripts/systems/save_service.gd`, `scripts/player/player.gd`).
- **Tutorial & Practice Hub:**
  - Added `PracticeHubUI` (`scripts/ui/practice_hub_ui.gd`) with first-launch auto-tutorial flow, live tutorial steps & skip, practice immortality with adaptive hints, section practice, and custom map builder.
  - Isolated per-mode high scores (`mode_best_scores`) with score/best hidden in Tutorial & Practice mode.
- **Quests & Player Leveling:**
  - Expanded `ChallengeService` to 25+ quests and added XP-based player leveling with diamond bonus rewards (`scripts/systems/challenge_service.gd`).
- **Controls & PS4 Gamepad Support:**
  - Added slide-hold continuation, air-only left steering, crawler stomp from above/dive (+1 gem), and PS4 controller mode with custom remapping (`scripts/player/player.gd`, `scripts/obstacles/hazard.gd`, `scripts/ui/hud.gd`).
- **Rendering, Camera & Parallax Polish:**
  - Enabled `physics_interpolation` and disabled pixel-snap jitter in `project.godot`.
  - Improved high-jump camera ground locking (`scripts/world/game_camera.gd`) and 1440px parallax tiling with `SkyBackdropLayer` (`scripts/world/parallax_controller.gd`).
- **Testing & Post-Release Regression Fixes:**
  - Expanded the L2 automated test suite to 104/104 passing tests across all suites, including regression coverage for `PracticeHubUI` viewport bounds & non-overlapping overlays, visible/unblocked Jump & Slide touch controls with `FOCUS_NONE`, and step-by-step live tutorial progression & ground alignment.
  - Fixed `v1.2.0` regressions in `scripts/ui/practice_hub_ui.gd`, `scripts/ui/hud.gd`, and `scripts/gameplay/endless_runner.gd` (full-viewport anchoring and panel clamping for dialogs/banners, TopBar non-overlapping Practice quick bar, restored visible Jump/Slide touch buttons and removed the bottom dead-zone, real mechanic checks and respawn recovery for the 5-step interactive tutorial with ground-aligned obstacles).

---

## [1.1.0] - 2026-11-15 (Security Hardening, Visual/Audio Upgrade & Biome Expansion)

### Added & Improved
- **Save Security & Input Replay Hardening:**
  - Added HMAC-SHA256 signature verification, tamper rejection/quarantine, canonical skin pricing validation, and type-confusion guards in `scripts/systems/save_service.gd`.
  - Added action whitelist and monotonic timestamp guards in `scripts/systems/input_replay.gd`.
- **Visuals, VFX & Audio:**
  - Added `FXManager` (`scripts/effects/fx_manager.gd`) for pixel-art particles, shockwaves, slash arcs, afterimages, speed lines, and biome ambient effects.
  - Upgraded character sprite sheets, parallax backgrounds, subground strata (`assets/sprites/subground_strata.png`), and launcher icons (`tools/generate_enhanced_art.py`, `tools/generate_icon.py`).
  - Added looping menu and gameplay background music (`assets/audio/bgm_menu.wav`, `assets/audio/bgm_run.wav`) and expanded synthesized SFX in `scripts/systems/audio_manager.gd` (`tools/generate_enhanced_audio.py`).
- **Biomes, Hazards & Procedural Patterns:**
  - Added 4 biome-specific chunks (`scenes/obstacles/chunks/chunk_20_jungle_canopy_run.tscn` through `chunk_23_plains_sky_trail.tscn`) and `scenes/obstacles/hazard_lava_pit.tscn`, bringing total verified chunks/patterns to 24/24.
  - Added near-miss combo/fever feedback, HUD layout/safe-area refinements, and practice mode state resets (`scripts/gameplay/endless_runner.gd`, `scripts/ui/hud.gd`).
- **Testing & Android Packaging:**
  - Expanded the L2 automated test suite to 90/90 passing tests with `tests/unit/test_v2_improvements_and_security.gd`.
  - Configured strict APK exclusion filters in `export_presets.cfg` (`gini/*,docs/*,tests/*,tools/*,.agents/*,.godot_tmp/*,releases/*,*.md,*.ps1,*.py`) and privacy leak checks in `tools/verify_apk.ps1`.

---

## [1.0.0] - 2026-11-06 (Milestones M3 - M10: Production Release)

### Added
- **Full Release & Production Signing (M10):**
  - Production release APK (`releases/Riftosaur-release.apk`, 60.07 MB) signed with dedicated release keystore (`riftosaur-release.keystore`).
  - Debug APK (`releases/Riftosaur-debug.apk`, 64.52 MB).
  - Clean source distribution archive `Riftosaur-source-v1.0.0.zip`.
  - Zero-internet permission guarantee (`android.permission.INTERNET: False`) and enabled haptic vibration (`android.permission.VIBRATE: True`).
  - Standard MIT License in `LICENSE` file.
  - Comprehensive troubleshooting guide `docs/TROUBLESHOOTING_AR.md`.
- **Quality Assurance & Optimization (M9):**
  - Full automated QA matrix `tools/verify_session11_qa_matrix.gd` executing 12 end-to-end scenarios (10-minute stability run over 30km, rapid retries, simultaneous touches, flight pause retention, 50 atomic save cycles, corrupted save recovery).
  - Multi-resolution layout verification across 5 aspect ratios (16:9 480x270, 16:9 FHD, 19.5:9, 20:9, 4:3).
  - Benchmarked 301ms startup time, 1.77ms immediate retry, 0.055ms average frame pacing, and 0 orphan nodes.
  - Bug tracker `docs/BUG_TRACKER.md` documenting all 11 resolved defects.
  - Release checklist `docs/RELEASE_CHECKLIST.md` verifying all 18 acceptance criteria as PASS.
- **Progression, Migrations & Android Lifecycle (M8 part 2):**
  - Save schema v2 with automated migration pipeline (`migrate_data`) initializing mastery challenges and milestones.
  - Android application lifecycle pause (`NOTIFICATION_APPLICATION_PAUSED` / `NOTIFICATION_APPLICATION_FOCUS_OUT`) auto-pausing the runner, releasing held touches, and retaining pause on focus return.
  - Hierarchical Android back-button navigation: modal dismissal -> active run pause -> paused run resume.
- **Screens, Settings & Audio Synthesis (M8 part 1):**
  - 12 synthesized 16-bit retro PCM WAV sound effects (`assets/audio/`) and pooled `AudioManager`.
  - Complete menu suite: Mode Selection (Spicy, Runner, Freestyle, Practice), Skin Shop, Quests, Settings Dialog, 5-Step Illustrated Tutorial, Credits Dialog, and DevOverlay.
  - Practice Mode: 70% speed, 1.5x coyote time & jump buffer, free hit Stone Shield protection, high score isolation.
  - Comprehensive Arabic gameplay guide `docs/GAMEPLAY_GUIDE_AR.md`.
- **Procedural Generation & Fairness (M7):**
  - Deterministic `LevelGenerator` with seed reproduction, 5 difficulty progression bands, and camera-lead chunk spawning/cleanup.
  - 20 chunk patterns including 960px gauntlets (`chunk_18_grand_ruins_gauntlet.tscn`, `chunk_19_volcanic_aerial_chasm.tscn`).
  - Validator V1 (analytic reach/rise limits) and Validator V2 (simulated reference controller at 520 px/s with 0.25s reaction window) verifying 100% fair patterns.
- **World Themes & Transitions (M6):**
  - 4 distinct biomes: Plains, Jungle, Frozen, and Volcanic, each with custom color palettes, background layers, and hazards.
  - Guaranteed zero-hazard transition chunk `chunk_00_transition.tscn` with parallax crossfading.
- **Flight System (M5):**
  - 2 distinct flight pickup mechanics: Mechanical Wings (gliding) and Rocket Relic (high-thrust).
  - Flight controls: vertical up/down steering without ground slide collisions, 2.0s flashing expiry warning, and cushioned glide descent landing.
- **Skills & Collectibles (M4):**
  - 8 distinct abilities: Bone Blade, Boomerang, Stone Shield, Ground Slam, Time Shard, Magnet Relic, Air Dash, and Bounce Power.
  - Amber gem collectibles with audio pickups and magnet attraction.
  - Multi-hit breakable barriers and aerial hazards.
- **Vertical Platforms & Springs (M3):**
  - Stepped elevated platforms, one-way platforms with downward drop-through, spring bounce pads, and vertical camera lead.

---

## [0.3.0] - 2026-11-05 (Milestone M2: Session 3)

### Added
- Endless runner core gameplay loop (`scenes/gameplay/endless_runner.tscn`, `scripts/gameplay/endless_runner.gd`).
- 5 modular hand-authored ground chunks (480px width each) with low hurdles, overhangs, double hurdles, and jump-and-slide sequences (`scenes/obstacles/chunks/chunk_01` to `chunk_05`).
- Chunk base controller `scripts/world/ground_chunk.gd` and generator `tools/build_chunks.py`.
- Dynamic chunk spawning ahead of camera and automated cleanup of recycled chunks behind camera.
- HUD system (`scenes/ui/hud.tscn`, `scripts/ui/hud.gd`) featuring distance tracking, real-time score, all-time best score display, and pause overlay.
- Game Over screen with cause-of-death display, final distance, final score, and instant retry (<1s) mechanism.
- Touch controls: full-height right-side tap-and-hold jump zone and left-side downward swipe gesture detection for slide/dive. Minimum 48 dp touch targets.
- Versioned atomic save system (`scripts/systems/save_service.gd`) with schema v1, temporary-file write staging, automatic backup, and corrupted save recovery.
- Automated tests for save system (`tests/unit/test_save_service.gd`) and endless runner loop (`tests/unit/test_endless_runner.gd`), bringing test suite to 22 passing tests.
- High-res original pixel-art Android app launcher icons in 48px, 72px, 96px, 144px, 192px, and 512px resolutions (`tools/generate_icon.py`, `assets/icons/android/`).
- Android export preset configured with ETC2/ASTC compression, landscape orientation, package `com.riftosaur.game`, arm64-v8a and x86_64 binaries.
- Automated APK verification script `tools/verify_apk.ps1` inspecting aapt2 badging, zipalign, apksigner, and inner assets (L4).
- First signed debug APK release artifact: `releases/Riftosaur-debug.apk` (54.6 MB, SHA-256 verified).
- Arabic user guides: `START_HERE_AR.md`, `docs/ANDROID_INSTALL_GUIDE_AR.md`, and `docs/ANDROID_BUILD_GUIDE_AR.md`.

---

## [0.2.0] - 2026-11-05 (Milestone M1: Session 2)

### Added
- Original 32×32 pixel-art dinosaur sprite sheet (`assets/sprites/dinosaur_sheet.png`) with 27 frames (idle, 6-frame run, rise, apex, fall, land squash, slide, dive, hurt, 6-frame death).
- Text source maps in `assets/sources/dinosaur_sourcemap.txt` and compilation tool `tools/generate_sprites.py`.
- 1× and 3× solid black silhouette verification in `tools/verify_silhouette.py` and `docs/evidence/`.
- Central gameplay tuning resource `resources/gameplay_config/gameplay_config.tres` and `scripts/resources/gameplay_config.gd`.
- Player state machine `scripts/player/player_state_machine.gd` with 14 discrete states.
- Responsive movement system `scripts/player/player.gd` featuring variable jump, coyote timing (0.11s), jump buffering (0.12s), sliding collision shrink, dive descent, and landing dust puff.
- Pixel-snapped horizontal camera `scripts/world/game_camera.gd` positioning dinosaur in the left third of the 480×270 viewport.
- Flat test track `scenes/gameplay/flat_test_track.tscn` with dynamic chunk pooling and test hazards.
- 8 automated physics movement unit tests in `tests/unit/test_movement.gd` (total 14 passing automated tests).
- 2-minute autonomous desktop playtest runner `tools/run_desktop_playtest.gd` with evidence log in `docs/evidence/desktop_run_2min.log`.
- `docs/DEVELOPER_GUIDE.md`, `docs/ARCHITECTURE.md`, and `docs/ASSET_LICENSES.md`.

---

## [0.1.0] - 2026-11-05 (Milestone M0: Session 1)

### Added
- Pinned Godot Engine 4.7.2-stable official and matching export templates.
- Project skeleton with standard directories (`scenes/`, `scripts/`, `assets/`, `resources/`, `tests/`, `docs/`, `tools/`).
- Configured 480×270 logical viewport with nearest-neighbor texture filtering and 2D pixel snapping in `project.godot`.
- Input action mappings for `jump`, `slide`, `skill`, and `pause`.
- Headless test runner (`tests/test_runner.gd`) and initial smoke test suite (`tests/unit/test_smoke.gd`).
- L1 static project validation script (`tools/validate_l1.gd`).
- Foundation for timestamped input recording and replay (`scripts/systems/input_replay.gd`) with test verification (`tests/unit/test_replay.gd`).
- Automated PowerShell runner (`tools/run_tests.ps1`).
- Initial preflight survey and session tracking in `docs/WORKLOG.md`.
