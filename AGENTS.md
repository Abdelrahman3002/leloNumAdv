# 📱 مغامرة الأرقام (Number Adventure) — Project Blueprint & Roadmap

**App Name:** مغامرة الأرقام (Number Adventure)  
**Target Platform:** Mobile (iOS & Android) — Flutter  
**Language Focus:** Arabic (RTL native)  
**Target Audience:** Children aged 5–11 (KG to Grade 5)  
**Architecture Pattern:** Feature-First with Riverpod State Management  

---

## 📑 Table of Contents

### ⚠️ AI Progress Tracking Rule
**After completing any task or making progress, the AI MUST update this AGENTS.md file with the latest progress status.** Keep the Progress Tracker Checklist (Section 6) current with checkboxes reflecting actual completed work.

---

## 📑 Table of Contents
1. [Project Vision & Target Audience](#1-project-vision--target-audience)
2. [Tech Stack & Dependencies](#2-tech-stack--dependencies)
3. [Folder Structure](#3-folder-structure)
4. [Step-by-Step Implementation Roadmap](#4-step-by-step-implementation-roadmap)
5. [Core Utilities & Mathematical Engine Specs](#5-core-utilities--mathematical-engine-specs)
6. [Progress Tracker Checklist](#6-progress-tracker-checklist)

---

## 1. Project Vision & Target Audience

**مغامرة الأرقام** is a gamified, interactive math learning application built from the ground up for Arabic-speaking children. It turns fundamental arithmetic into a colorful world-based adventure.

### Key Goals:
- **Arabic-First Design:** Complete Right-to-Left (RTL) layout with child-friendly typography (e.g., Cairo, Tajawal).
- **Dual Numeral Support:** Seamlessly switch or mix Eastern Arabic (`١, ٢, ٣`) and Western Arabic (`1, 2, 3`) numerals based on parent/school preferences.
- **Progressive Difficulty:** Age-adaptive problem generation ranging from basic counting to multi-digit multiplication.
- **Gamification:** Star ratings, animated mascot feedback, unlocked stickers, and mini-game variations.
- **Parental Controls:** Protected dashboard for tracking progress, managing play time, and customizing difficulty.

---

## 2. Tech Stack & Dependencies

```yaml
environment:
  sdk: ">=3.4.0 <4.0.0"
  flutter: ">=3.22.0"

dependencies:
  flutter:
    sdk: flutter
  flutter_localizations:
    sdk: flutter
  
  # State Management & Routing
  flutter_riverpod: ^2.5.1
  go_router: ^14.0.0

  # UI & Typography
  google_fonts: ^6.2.0
  flutter_animate: ^4.5.0
  lottie: ^3.1.0

  # Local Storage & Persistence
  hive: ^2.2.3
  hive_flutter: ^1.1.0
  shared_preferences: ^2.2.3

  # Audio & Feedback
  audioplayers: ^6.0.0
  vibration: ^2.0.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^4.0.0
  hive_generator: ^2.0.1
  build_runner: ^2.4.9
```

---

## 3. Folder Structure

```text
lib/
├── main.dart
├── app.dart                          # MaterialApp config, Theme, Localizations (AR)
├── core/
│   ├── constants/
│   │   ├── app_colors.dart           # Bright, child-accessible color palette
│   │   ├── app_assets.dart           # Audio, Lottie, vector asset paths
│   │   └── app_strings.dart          # Arabic localized strings & fallback text
│   ├── theme/
│   │   ├── app_theme.dart            # Primary/Secondary color schemes, shapes
│   │   └── arabic_typography.dart   # GoogleFonts integration (Cairo / Tajawal)
│   ├── audio/
│   │   └── audio_service.dart        # SFX & voice-over manager
│   └── utils/
│       ├── arabic_number_converter.dart # Converts 123 <-> ١٢٣
│       └── math_generator.dart      # Generates dynamic math questions by grade
├── features/
│   ├── splash/                       # Animated splash screen & asset preloader
│   ├── profile/                      # Kid profile creation & avatar picker
│   ├── world_map/                    # Adventure map screen & level selector
│   ├── gameplay/
│   │   ├── models/                   # Question, GameSession, Difficulty
│   │   ├── providers/                # Game state notifier (lives, score, time)
│   │   ├── screens/                  # Stage gameplay screen
│   │   └── widgets/                  # Answer buttons, bridge builder, balloon game
│   ├── rewards/                      # Sticker collection book & shop
│   └── parent_zone/                  # Parent gate (math lock), stats & settings
└── l10n/
    └── app_ar.arb                    # Arabic localization dictionary
```

---

## 4. Step-by-Step Implementation Roadmap

### Phase 1: Foundation & RTL Configuration
* **Step 1.1:** Setup project structure, `pubspec.yaml` with dependencies.
* **Step 1.2:** Implement `ArabicNumberConverter` (bidirectional conversion between `123` and `١٢٣`).
* **Step 1.3:** Setup global App Theme, Arabic custom fonts, and `MaterialApp` with RTL locale enforcement.

### Phase 2: Dynamic Engine & Models
* **Step 2.1:** Build `MathQuestion` and `GameSession` models.
* **Step 2.2:** Build `MathEngine` generator (Addition, Subtraction, Multiplication, Comparison) categorized by grade/world level.
* **Step 2.3:** Setup basic unit tests for question generation and RTL numeral parsing.

### Phase 3: Profile & World Map UI
* **Step 3.1:** Create Profile Selection & Avatar Picker screen.
* **Step 3.2:** Build the interactive World Map (`خريطة المغامرة`) with scrollable levels and locked/unlocked stages.
* **Step 3.3:** Connect local persistence (Hive/SharedPreferences) to remember stars, score, and unlocked levels.

### Phase 4: Core Gameplay Engine
* **Step 4.1:** Build the primary Gameplay UI (Score bar, Hearts/Lives system, Timer, Mascot avatar).
* **Step 4.2:** Build Mini-Game 1: **Balloon Pop (فرقعة البالونات)**.
* **Step 4.3:** Build Mini-Game 2: **Bridge Builder / Fill-in-the-Blank (بناء الجسر)**.
* **Step 4.4:** Build Victory & Defeat dialogs with interactive star rewards and Arabic voice/sound triggers.

### Phase 5: Rewards, Audio & Parent Dashboard
* **Step 5.1:** Audio Manager integration (Background music toggle, SFX on correct/wrong answer, Arabic voice-overs).
* **Step 5.2:** Build Reward Shop / Sticker Book screen (spend earned stars on avatar accessories).
* **Step 5.3:** Build Parental Gate (child-proof security equation) & Parent Control Panel (stats, time limits, numeral system toggle).

---

## 5. Core Utilities & Mathematical Engine Specs

### Dynamic Question Difficulty Matrix

| World | Name (Arabic) | Operations | Age / Level | Numeral Focus |
| :--- | :--- | :--- | :--- | :--- |
| **World 1** | غابة الأرقام | Counting, Number Comparison ($<, >, =$), Basic Addition ($1-10$) | Ages 5–6 (KG/G1) | Visual / Objects |
| **World 2** | صحراء الجمع | Addition up to $100$, Missing numbers ($x + 5 = 12$) | Ages 7–8 (G2) | Numbers & Symbols |
| **World 3** | بحر الطرح | Subtraction up to $100$, Two-step problems | Ages 8–9 (G3) | Equations |
| **World 4** | قلعة الضرب | Multiplication tables ($1$ to $10$), Division basics | Ages 9–11 (G4/G5) | Logic Patterns |

---

## 6. Progress Tracker Checklist

- [x] **Phase 1: Project Setup & Arabic RTL Foundation**
  - [x] `pubspec.yaml` configuration
  - [x] Arabic typography & Theme setup (Cairo/Tajawal fonts)
  - [x] Arabic Number Converter utility (`arabic_number_converter.dart`) — *pending*
  - [x] Main entry point with RTL localization setup (`main.dart`)
- [ ] **Phase 2: Math Engine & Models**
  - [ ] Data models (`QuestionModel`, `StageModel`, `UserModel`)
  - [ ] Algorithmic Math Generator (`math_engine.dart`)
  - [ ] State management providers (`Riverpod` controllers)
- [ ] **Phase 3: Screens & Navigation**
  - [ ] Animated Splash Screen
  - [ ] Profile Setup / Avatar Selection Screen
  - [x] Interactive Adventure Map (World Map) — *implemented*
    - [x] Full-screen world map background (`page2.jpg`) — `BoxFit.cover`, `FilterQuality.high`
    - [x] Upper-center title (`title2.png`) — responsive width `size.width * 0.42`
    - [x] Stage hit areas — 4 stages (lower-left, upper-left, center-right, upper-right) with `Material`+`InkWell`, haptic + SFX on tap
    - [x] Music button — same `SoundControlButton` & sound dialog as page 1
    - [x] Navigation — Stage 1 → `StageOneMapScreen` (carries `coins`); stages 2–4 → `onStageSelected` callback
    - [x] Constructor params — `onStageSelected`, `onBackPressed`, `coins`
  - [ ] Scrollable levels & locked/unlocked stages (world map polish)
  - [x] Stage One Map (`stage_1_discover_numbers/stage_one_map_screen.dart`) — *implemented*
    - [x] 5 level nodes with alignments, badge colors, stars, lock state
    - [x] Coins counter, total stars (0–15), persisted-style `_levelStars` map
    - [x] Forest path painter (`_ForestPathPainter`) connecting level alignments
    - [x] Level unlock logic — complete current level to unlock next (max 5)
    - [x] Back button + `SoundControlButton` in header
    - [x] Navigation to `StageOneLevelScreen` per level; updates coins/stars on return
  - [x] Stage Two Map (`stage_2_count/stage_two_map_screen.dart`) — *implemented*
    - [x] 5 level nodes on winding dashed path, lock/unlock (≥1 star unlocks next), pulse on current level
    - [x] Coins + total stars chips, back button, shared `SoundButtonOverlay`
    - [x] Navigation to `StageTwoLevelScreen`; keeps best stars, adds coins on return
  - [x] Stage Two Level (`stage_2_count/stage_two_level_screen.dart`) — *implemented* (هيا نعد)
    - [x] Tap-to-count emoji items with numbered badges, then choose the correct number (3 choices)
    - [x] 5 rounds/level, range grows with level (5/7/10/12/15), owl mascot + speech bubble
    - [x] Portrait + landscape layouts, animated `MeadowBackground`, shake on wrong answer
    - [x] Victory dialog with confetti — stars by mistakes, coins = stars × 10, pops `{'stars','coins'}`
    - [x] SFX: `correct.mp3` / `wrong.mp3` used in stages 1–4 (taps still `start.mp3`)
  - [x] Stage Three Map (`stage_3_order/stage_three_map_screen.dart`) — *implemented* (same layout as Stage Two map, left → right)
  - [x] Stage Three Level (`stage_3_order/stage_three_level_screen.dart`) — *implemented* (رتب واكتشف)
    - [x] Bridge of stones: drag (or tap stone then tap slot) missing numbers into place, squirrel crosses on completion
    - [x] 5 rounds/level; levels 1–3 ascending, level 4 descending, level 5 mixed; slots 4–7, numbers up to 20
    - [x] Shake + mistake count on wrong slot; stars by mistakes, coins = stars × 10
  - [x] Stage Four Map (`stage_4_play_calc/stage_four_map_screen.dart`) — *implemented* (underwater theme, left → right)
  - [x] Stage Four Level (`stage_4_play_calc/stage_four_level_screen.dart`) — *implemented* (العب واحسب)
    - [x] 3 mini-games per level: 🫧 floating-bubble pop (add/sub), ⚖️ balance scale (missing addend), 🐻 feed the bear (subtraction)
    - [x] 5 rounds/level, max number 5/8/10/15/20, subtraction from level 2, fish progress bar
    - [x] Stars by mistakes, coins = stars × 10, shared `VictoryDialog`
  - [x] Shared `PondBackground` (`core/widgets/pond_background.dart`)
  - [x] Shared `VictoryDialog` (`core/widgets/victory_dialog.dart`) used by Stage 2 & 3
  - [x] Stage One Level (`stage_1_discover_numbers/stage_one_level_screen.dart`) — *implemented, redesigned to match stages 2–4 (MeadowBackground, top bar, banner, fox mascot, SoundButtonOverlay, shared VictoryDialog)*
    - [x] Discovery phase (tap number to hear/see it) + Test phase (choose correct choice)
    - [x] Victory dialog — stars (1–3) by mistakes, coins = stars × 10
    - [x] `Navigator.pop(context, {'stars': stars, 'coins': coins})` on completion
    - [x] Progress indicator, Arabic digit + word labels, RTL layout
- [x] **Phase 4: Gameplay Engine & Games (Home Screen + Stage One Level)**
  - [x] Start Button with animation, SFX, haptic feedback
  - [x] Home Title with gradient text & star accents (enlarged)
  - [x] Audio controls (Music/SFX mute toggles, persisted)
  - [x] **Beautiful Speaker Button** with sound wave pulse animations, elastic bounce, 3D gradient & glow effects
  - [x] **Sound Control Dialog** with volume sliders for Music & SFX, mute toggles, RTL Arabic labels
  - [x] Shared `SoundControlButton` widget (`core/widgets/sound_control.dart`) extracted from home screen
  - [x] **Music button on World Map page (page 2)** — same animated speaker button & sound dialog as page 1
  - [x] **Global music button**: `SoundButtonOverlay` (`core/widgets/sound_button_overlay.dart`) — drop into any `Stack`; used in World Map, Stage 2 map & level
  - [x] `SoundButtonOverlay` now on all level screens (stages 1–4)
  - [x] Shared `MeadowBackground` (`core/widgets/meadow_background.dart`)
  - [x] Navigation from "ابدأ اللعب" (StartButton) to World Map page (`/world-map`)
- [x] **Phase 5: Audio, Rewards & Parent Dashboard (Partial)**
  - [x] Audio Service (Background music loop, SFX, web-safe autoplay handling)
  - [x] Music & SFX mute toggles with SharedPreferences persistence
  - [x] Volume sliders for Music & SFX with persistence
  - [ ] Parent Security Gate & Settings Screen
