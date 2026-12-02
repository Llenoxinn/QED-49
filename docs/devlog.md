# Devlog

Newest entry at the top (`AGENTS.md` M3, W8).

---

## 2026-12-02 (Session 7) — KR/JP Motion Pass, Procedural SFX & Milestone 3
- **Model:** Gemini Execution + Planning
- **Done:**
  - **Track A (KR/JP Motion & Game Feel):** Two-beat weighted cube roll & slab recoil, `CPUParticles3D` chalk landing puffs, cube selection hop & reticle breath, staggered diagonal `blind_mix` lockdown sweep across all 6 cubes, `-130°` bottom-face landing reveal lift + damped `Camera3D` micro-impact, speech-bubble arrow pop & live step consumption, animated pen-stroke `Tally` & `TickBox`, rubber-stamp slams (`To move`, ready `출발`, bottom `○/—/×` `OutcomeStamp`), *University War* `CutInStrip` banners, step-count slot flip, urgent countdown beat, card phase slip, and persisted `Motion: full / reduced` toggle.
  - **Track B (Offline Procedural Audio):** Added `SoundBank` (`scripts/audio/sound_bank.gd`) synthesizing 13 in-memory 16-bit `22050 Hz` `AudioStreamWAV` clips across a 6-voice player pool (`clack`, `chalk_tick`, `chalk_undo`, `paper_flip`, `stamp_thump`, `tally_scratch`, result chimes/tap/thud, timer ticks, `keypad_press`, `fanfare`), wired into `ArenaMatch` + `BroadcastHUD` with persisted `M` sound toggle.
  - **Track C (Milestone 3):** Added pure `ChallengeBank` (`a ⋄ b` round operators, sequences, modular arithmetic, quick linear proofs; 250 seeded integer checks), `MatchState` operator lifecycle, `MemorizeLab3D` (`SubViewport` 6-hinge origami cross-net + `F` toggle + orbit drag + face anchors + `Peek` perk view), and 15s `ChallengeKeypad` terminal with graded verdict beat. Re-subsetted EN/KO/JA fonts cleanly.
  - **Verification:** Inspected 1920×1080 GL Compatibility captures (`memorize_lab`, `path_stamp`, `challenge_keypad`), cleared row-G skirt with `OutcomeStamp`, ran W5 fresh-eyes subagent review (zero critical findings), and flushed headless test teardown cleanly (`1529 passed, 0 failed`, zero ObjectDB leaks).
- **Stopped at:** M3 + KR/JP motion + procedural SFX complete and verified.
- **Open decisions:**
  1. KO/JA copy across M3 strings still awaits native-speaker review before release.
- **Next step:** On "go M4", implement tiered `AIController` (*Cadet / Scholar / Elite*), Local 2P Memorize privacy curtain, and Ending Title Cards.

---

## 2026-11-28 (Session 6d) — English, Korean and Japanese
- **Model:** Claude Opus 5.5
- **Done:**
  - Godot CSV translations: `assets/i18n/strings.csv` (`keys,en,ko,ja`, 61 strings, English source text as key; generated `*.translation` gitignored, rebuilt by `--import`). HUD formats through `tr()`; static labels auto-translate; the status line is stored as key + args (`_set_status`/`_status_text`) so switching re-renders it.
  - Language switch: **L** or the controls-card key (labelled in each language's own name), saved to `user://settings.cfg`; first launch follows the OS language. Korean `출발`/`칸 이동` stays in every language.
  - Japanese fallbacks: QED Mincho JP (Zen Old Mincho) and QED Hand JP (Yomogi), OFL, subset; six fonts total ≈ 600 KB.
  - Tests: every row has 3 languages with matching `%d`/`%s`, all fonts (with fallbacks) draw every character, every literal `tr()` key exists in the CSV (verified it fails on a broken key). `1130 passed, 0 failed`.
  - W5 review (Haiku): accepted bold-font + arrow-glyph coverage, missing-key check, strict CSV rows; rejected "Unknown" symbol fallback (unreachable), fresh-clone/null-font concerns (`--import` already required before tests).
  - Verified KO and JA renders at 1920x1080 (no tofu).
- **Stopped at:** Localization committed locally (not pushed).
- **Open decisions:**
  1. KO/JA copy needs a native-speaker review before release.
  2. Push? (G5.)
  3. Owner "go M3" (unchanged).
- **Next step:** On "go M3", the Net Fold Lab + Challenge Keypad; add their strings to `strings.csv` and re-run `tools/subset_fonts.py`.

---

## 2026-11-28 (Session 6c) — Art Direction: Q.E.D. Exam Paper
- **Model:** Claude Opus 5.5
- **Done:**
  - Pushed `main` (`b472576..1393e23`) before starting, as asked.
  - Owner picked the "Q.E.D. exam paper" direction over a night broadcast set and a modern tabletop. Slate board with worn white-chalk glyphs (`slate_slab`), graph-paper desk (`paper_desk`), plaster cubes with ink glyphs and graphite outlines (`plaster_cube_face`); paper and plaster shade with pencil cross-hatching through a custom `light()` (`pencil_hatch.gdshaderinc`, `PENCIL_GAIN` 0.25 calibrated on `gl_compatibility` + Linear tonemap: without it lit paper clipped to 255).
  - Accessibility: each RPS face has its own pencil pattern (Rock stipple, Paper ruled, Scissors dashed cut line) besides the glyph; legal steps = dashed white chalk, path = solid team chalk + numbers, spent Challenge = dashed diamond. No meaning by red/green alone.
  - HUD as an exam answer sheet: QED Myeongjo (Nanum Myeongjo subset) print + QED Hand (Gaegu subset) handwriting, pen tallies, tick boxes, rubber-stamp "To move", drawn ①② answer-choice marks, sentence-case copy with shortcuts in parentheses. Removed Archivo/JetBrains Mono.
  - Added `tools/subset_fonts.py` (OFL sources not committed; subsets ~32–41 KB, renamed for the "Nanum" RFN).
  - W5 review (Haiku): fixed spent-Challenge shape cue, 18px step-box numbers, PLAN/DESIGN drift, dead code; rejected "varyings can't go fragment→light" (renders compile clean), selected-key colour-only (fill/lightness differs too), emission-as-glow (0.25 legibility lift, no bloom).
  - Verified: 1920x1080 renders (memorize + path), `105 passed, 0 failed`.
- **Stopped at:** Art pass committed locally (not pushed). Gotcha: Godot 4.6 headless `--import` can segfault on the first reimport of a replaced .ttf, and the second run succeeds; a stale `.godot/` cache pointing at deleted fonts also crashed it (moved aside; regenerated).
- **Open decisions:**
  1. Push this art pass? (G5: only on request.)
  2. Owner "go M3" (unchanged).
- **Next step:** Queue item 2, English, Korean and Japanese localization (needs Japanese fallback fonts and a translation CSV; re-run the subsetter).

---

## 2026-11-28 (Session 6b) — HUD Revamp: Side Columns
- **Model:** Claude Opus 5.5
- **Done:**
  - Rewrote `BroadcastHUD` (same signals and `refresh_all` signature): RED/BLUE team panels (score figure + `+5` track, round pips, perk keys) and phase card / controls card in side columns on the empty floor; turn module (contestant, step ribbon, `출발`, `[N]칸 이동` + clock bar) stays top-centre. The old floating banner that covered the red fleet during Memorize is gone.
  - One paper-and-ink language: square `2px` ink borders, palette tokens only (removed stock Tailwind greys/pinks/blues), `14/18/24/44` type scale (was 11–13px), `40px` keys with every shortcut printed, active team = border + `TO MOVE` tag. Speech-bubble drop shadow removed.
  - HUD no longer rebuilds arrows/actions/StyleBoxes every frame (keyed caches).
  - W5 review (Haiku): added bot-turn guards on roll and phase actions; replaced the "arrives in M3" dev copy. Rejected "Label has no `normal` StyleBox" (it does; the tag renders filled).
  - Verified: renders at 1920x1080 in Memorize and Path phases; `105 passed, 0 failed`.
- **Stopped at:** HUD revamp done. Not checked: other aspect ratios (only 16:9 rendered), challenge/reaction/round-over cards (code-reviewed, not rendered).
- **Open decisions:**
  1. Owner "go M3" (unchanged).
- **Next step:** Owner playtest; on "go M3", the Net Fold Lab + Challenge Keypad slot into the phase card.

---

## 2026-11-28 (Session 6) — Rugged Lit Material Pass
- **Model:** Claude Opus 5.5
- **Done:**
  - Diagnosed the "AI-slop" look: every 3D material was `unshaded`, so the sun and its shadows did nothing and the board read as flat clip-art on boxes.
  - Switched `obsidian_slab`, `studio_cube_face`, `studio_concrete` to lit materials with wear: honed basalt (edge grime, chipped arrises, scuffs), chipped enamel cubes exposing dark steel, stained poured concrete. New `worn_decal.gdshader` scuffs the RPS glyphs (alpha never below ~45%).
  - Real `DirectionalLight3D` shadows replace the per-slab fake drop-shadow quads; sun moved to a low front-left key `(-40, -50, 0)`; Filmic tonemap; baked per-face light multipliers removed. Cube wear seeded per face so it never swims during a roll.
  - W5 review (Haiku): fixed DESIGN.md drift, highlight emission, gold diamond going bronze, pore aliasing, unused `wear` uniform. Rejected: removing cube contact-AO (it grounds the cube where its real shadow is hidden), chip "ring" wording, unset-texture and negative-seed nits.
  - Verified: renders at 1920x1080 in memorize and path phases (legal/path/charged slabs still read), `105 passed, 0 failed`.
- **Stopped at:** Render pass done; Web export not re-checked (shadows + Filmic on WebGL2 unverified).
- **Open decisions:**
  1. Owner "go M3" (unchanged).
- **Next step:** Owner playtest of the new look; on "go M3", build the Net Fold Lab + Challenge Keypad.

---

## 2026-11-27 (Session 5) — Studio Concrete, Anodized Obsidian & Lacquered Cube Render Polish
- **Model:** Gemini 4 Carbon (High)
- **Done:**
  - Replaced flat untextured surfaces with custom `gl_compatibility` spatial shaders: `studio_concrete.gdshader` (multi-scale `FastNoiseLite` mineral plaster, architectural expansion joints, studio softbox vignette), `obsidian_slab.gdshader` (sandblasted grain, 45° machined outer bevel, surgical corner reticles & brushed gold `⋄` frame), and `studio_cube_face.gdshader` (directional face lighting, edge ambient occlusion, calibrated non-neon *University War* lacquer palette).
  - Removed the plastic black base tray so all 49 obsidian slabs sit directly on the poured concrete floor with individual soft drop shadows visible in every gutter, plus radial contact AO shadows under all 6 cubes.
  - Redrew anatomical broadcast Rock/Paper/Scissors SVGs and crisp vector Hangul wordmarks (`출발`, `칸 이동`), replaced `Label3D` text outlines on cubes with minimalist inlaid unit pips (`• / •• / •••`) + 4-corner slab reticles, bundled SIL-OFL `Archivo-Bold.ttf` & `JetBrainsMono-Bold.ttf` (`DESIGN.md` §5), and streamlined the bottom HUD into quiet broadcast plaques.
- **Stopped at:** Upgraded studio renders verified in Godot 4.6 (`105 passed, 0 failed`); awaiting owner "go M3".
- **Open decisions:**
  1. Owner "go M3" (and whether to `git push` commits to `origin/main`).
- **Next step:** On "go M3", build the interactive 2D↔3D Net Fold Lab and 15s *University War* Challenge Keypad.

---

## 2026-11-27 (Session 4) — Milestone 2: 3D Perspective Studio Arena & Broadcast HUD
- **Model:** Gemini 4 Carbon (High)
- **Done:**
  - Authored crisp geometric vector SVG icons (`assets/icons/rps_rock.svg`, `rps_paper.svg`, `rps_scissors.svg`, `arrow_right.svg`, `contestant_bust.svg`) with zero emoji.
  - Built `UWPalette`, `DashedFrame` (`draw_dashed_line`), `SpeechBubble`, and `BroadcastHUD` matching the *University War* schematic layout (`[N]칸 이동`, speech-bubble arrow ribbon, `출발` pedestal, fleet/perk/score bar).
  - Built `CubeRig3D` (edge-hinge `±90°` 3D roll tween + zero-drift canonical snap, *University War* Lime/Amber/Coral faces + Blind Mode mask) and `Arena3D` (pitched perspective `Camera3D` `fov = 34°`, 49 beveled obsidian slabs, `⋄` Gold Diamond markers, 3D `AABB` + `Plane` raycast click picking, green legal highlights, crimson path waypoints).
  - Wired `ArenaMatch` (`scenes/arena_match.tscn` set as `run/main_scene`), including `WASD`/Arrows/Mouse input, `Tab` Practice Face toggle, and `vs Bot` / `Local 2P` switch.
  - Verified headless test suite (`105 passed, 0 failed`), captured real `1920×1080` Godot 4.6 OpenGL3 screenshots, ran `W5` review, and committed atomically.
- **Stopped at:** Milestone 2 playable on **F5** in Godot 4.6; awaiting owner "go M3" (Interactive 2D↔3D Net Fold Lab + 15s Challenge Keypad + `ChallengeBank`).
- **Open decisions:**
  1. Owner "go M3" (and whether to `git push` M1+M2 commits to `origin/main`).
- **Next step:** On "go M3", replace M2's Memorize & Challenge placeholders with the interactive 3D Net Fold Lab and parameterized 15s *University War* Keypad Terminal.

---

## 2026-11-27 (Session 3) — Milestone 1: Godot 4.6 Pure Core & Headless Test Suite
- **Model:** Gemini 4 Carbon (High)
- **Done:**
  - Scaffolded `project.godot` (Godot 4.6, `1920×1080`, `gl_compatibility`) and custom vector `icon.svg`.
  - Implemented pure `RefCounted` simulation core in `scripts/core/`: `DiceState` (exact 6-face cyclic rotations, `2R/2P/2S` seeded shuffle, RPS resolution), `BoardState` (balanced 49-slab grid + 5 `⋄` Challenge Cells with cooldown recharge), `PathValidator` (cardinal steps, bounds, no 180° reversal, 4-step loops, occupied-slab blocking, DFS deadlock detection), `PerkSystem` (5 deterministic perks), and `MatchState` (progressive 5-round fleet ramp, pre-move/reaction perk windows, `clone()` isolation, Best-of-5 match state machine).
  - Built and passed `tests/run_tests.gd` headlessly on `Godot_v4.6-stable_win64_console.exe` (`W5` fresh-eyes reviewed, committed atomically on `main`).
- **Stopped at:** Milestone 1 complete and verified headlessly; ready for owner "go M2" (`Arena3D.tscn` 3D perspective studio stage + rolling 3D fleet cubes + *University War* broadcast HUD).
- **Open decisions:**
  1. Owner "go M2" (and whether to `git push` M1 commits to `origin/main`).
- **Next step:** On "go M2", build the playable 3D Perspective Studio Arena (`Arena3D.tscn`, `CubeRig3D.tscn`, `BroadcastHUD.tscn`, custom SVG hand silhouettes) wired to `MatchState`.

---

## 2026-11-27 (Session 2) — Locked Title `Q.E.D. 49`, 3D Perspective Studio Redesign & Git Repo Setup
- **Model:** Gemini 4 Carbon (High)
- **Done:**
  - Locked official title **Q.E.D. 49** across `AGENTS.md`, `PLAN.md`, `DESIGN.md`, and `README.md`.
  - Upgraded UI & camera architecture (`/impeccable` + Reference Photo 1) from flat 2D/orthographic to a **true pitched 3D perspective studio stage** (`Camera3D`, `fov = 34°`, extruded beveled obsidian $7 \times 7$ slabs, physical 3D cubes rolling 90° around leading bottom edges, custom vector RPS silhouettes with zero emoji, and dashed *University War* schematic callouts + speech-bubble step ribbon).
  - Documented exact 1-to-1 Godot 4.6 node & GDScript implementation blueprint in `DESIGN.md` (`Camera3D`, `StaticBody3D` raycast slabs, `PivotHinge` tween roll, `CanvasItem.draw_dashed_line` HUD, `SubViewport` 3D net folder).
  - Built interactive 3D perspective `<canvas>` prototype (`qed49-uw-perspective-02.html`) verified with Impeccable's mechanical detector (`detect.mjs`).
  - Added `.gitignore`, initialized local Git repository, and added remote `origin` (`https://github.com/Llenoxinn/QED-49`).
  - Tightened `AGENTS.md` `G1` to enforce atomic single-concern commits even on initial `root-commit` bootstrap (with a no-`and`/comma subject litmus test), split the bootstrap into 6 atomic commits (`chore(git)`, `docs(agents)`, `docs(plan)`, `docs(design)`, `docs(readme)`, `docs(devlog)`), and force-pushed cleanly to `origin/main` per user instruction.
- **Stopped at:** Clean 6-commit atomic history live on `origin/main`; awaiting owner "go M1" (`PLAN.md` §5 M1).
- **Open decisions:**
  1. Owner "go M1" to scaffold `project.godot`, pure simulation core (`DiceState`, `BoardState`, `PathValidator`, `MatchState`), and headless `run_tests.gd`.
- **Next step:** On owner's "go", push if requested and scaffold Milestone 1 in Godot 4.6.

---

## 2026-11-27 (Session 1) — Initial Solo Redesign, `AGENTS.md` & `PLAN.md` Setup
- **Model:** Gemini 4 Carbon (High)
- **Done:**
  - Reviewed original proposal (`G-H-Proposal-03.pdf`), stripped legacy group/course/SFML boilerplate, and set **Dexter Juevesano** as sole creator and developer.
  - Tailored `ResumeISK/AGENTS.md` (+ `CLAUDE.md`) and drafted initial `PLAN.md` + `docs/devlog.md`.
- **Stopped at:** Awaiting title selection (`Q.E.D. 49` chosen in Session 2).
