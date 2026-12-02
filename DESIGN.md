# DESIGN.md — Q.E.D. 49 Visual & Godot 4.6 Interface System

Visual authority and Godot 4.6 implementation mapping for **Q.E.D. 49**, anchored directly to the *University War (대학전쟁)* Season 1 *Rotation! Rock, Paper, Scissors* studio broadcast diagram.

---

## 1. Visual World & Physical Scene

- **The idea:** *Q.E.D.* is "what was to be proven". The game is a timed exam you sit against an opponent: a **slate puzzle board on a graph-paper exam desk**, drawn and marked by hand. The *University War* RPS-rotation format survives in the rules, the `출발` pedestal and the speech-bubble step ribbon; the look comes from a Korean exam (수능) answer sheet and a classroom chalkboard.
- **The scene:** pitched perspective `Camera3D` (`fov ≈ 34°`) over 49 **slate slabs** (`slate_slab.gdshader`: chalk dust, eraser wipes, worn edges) with RPS glyphs in **worn white chalk** (`worn_decal.gdshader`). The desk is **graph paper** (`paper_desk.gdshader`) whose major rules land on the slab gutters. Cubes are **plaster** with ink glyphs and a graphite body that reads as their outline (`plaster_cube_face.gdshader`).
- **The memorable thing: shade is drawn, not darkened.** Paper and plaster use a custom `light()` (`pencil_hatch.gdshaderinc`): where the key light falls off or a shadow lands, pencil cross-hatching appears in layers (45°, then −45°, then horizontal). Slate stays physically shaded; only paper-like surfaces hatch. `PENCIL_GAIN` (0.25) is calibrated so lit paper renders at its albedo under `gl_compatibility` with a Linear tonemap.
- **Board marks are chalk, one colour per meaning:** dashed **white** square = legal next step; solid square in the **mover's chalk** (red/blue) with chalked step numbers = queued path; **yellow** diamond = Challenge cell (dashed and faint when spent). Legal and path differ by shape (dashed vs solid, numbered), never by red/green alone.
- **What it refuses:** generic dark-mode neon, glassmorphism, gradients, glow, candy-coloured plastic, emoji icons, fantasy wood/parchment, and template chrome (ALL-CAPS mono eyebrows, middle-dot meta strings, identical rounded cards).

---

## 2. Color Tokens (`scripts/ui/uw_palette.gd`)

| Token | Hex | Role |
|---|---|---|
| `DESK_PAPER` | `#E9ECE6` | Graph-paper desk, window clear colour (cool recycled grey-green, deliberately not cream) |
| `GRAPH_RULE` | `#AFC0D3` | Graph-paper rules |
| `PAPER_WHITE` | `#F5F6F2` | Answer-sheet HUD cards |
| `INK_PRIMARY` | `#2E3237` | Graphite: text, rules, cube body/outline, cube glyph ink |
| `INK_TECHNICAL` | `#5E636B` | Light graphite: form labels, secondary text (5.7:1 on `PAPER_WHITE`) |
| `SLAB_TOP` / `SLAB_SIDE` | `#27332E` / `#1B2420` | Slate board |
| `ICON_CHALK` | `#E6E9E1` | White chalk: RPS glyphs, legal-step squares |
| `CHALLENGE_GOLD` | `#E8C95A` | Yellow chalk: Challenge cells only (spent cells: dashed and faint) |
| `PLASTER` | `#EEEDE6` | Cube faces |
| `PENCIL_ROCK` / `PENCIL_PAPER` / `PENCIL_SCISSORS` | `#4F6278` / `#6E95BC` / `#B8432F` | Pencil colour of each symbol's face pattern |
| `FLEET_CRIMSON` / `FLEET_COBALT` | `#C8372A` / `#2849A0` | Team inks on paper (4.9:1 / 8:1 on `PAPER_WHITE`); blind cubes are scribbled in these |
| `FLEET_*_CHALK` | `#EE8A78` / `#93B3EC` | Team chalk on slate: queued path, step numbers, selection brackets |

---

## 3. Typography & Iconography

- **Printed type: QED Myeongjo** (Regular, Bold): a subset of Nanum Myeongjo, the 명조 serif of Korean exam papers. Questions, form labels, keys, the clock. The source font covers Hangul; the subset only holds what the strings use, so re-run the subsetter when strings change.
- **Handwriting: QED Hand** (Bold): a subset of Gaegu. Everything a player or the grader *writes*: team names, scores, the "To move" stamp, the grader's margin note, chalked step numbers on the board.
- **Scale at 1080p:** 18 body/keys/labels, 26 titles, 34 handwritten names, 52 handwritten score. Nothing gameplay-relevant below 18 px.
- **Copy:** sentence case; shortcuts in parentheses (`Lock in (Space)`); no ALL-CAPS labels, no `A · B` strings.
- **RPS faces never rely on colour:** each symbol has a glyph **and** its own pencil pattern: **Rock** = stone stipple (as on a geology map), **Paper** = ruled lines, **Scissors** = dashed "cut here" border. The glyph sits on a clean plaster disc. Blind faces are a dense ballpoint scribble in the team ink.
- **Icons:** hand-authored SVGs (`rps_*.svg`, `arrow_right.svg`, `contestant_bust.svg`, Hangul `ko_*.svg`), tinted per use. No emoji glyphs (`AGENTS.md` P7).
- **Languages: English, 한국어, 日本語.** All UI text goes through `tr()` with the English source text as the key; the table is `assets/i18n/strings.csv` (`keys,en,ko,ja`). Static labels use Godot auto-translation; formatted strings call `tr()` at refresh, and the status line is stored as key + args so a switch re-renders it. **L** (or the controls-card key, labelled with each language's own name) cycles the language and saves it to `user://settings.cfg`; first launch follows the OS language. The Korean `출발` / `칸 이동` show vocabulary stays in every language. KO/JA copy has not had a native-speaker review yet; get one before release. `tests/run_tests.gd` fails if a string misses a language, changes its `%d`/`%s` placeholders, uses a character the fonts can't draw (table text plus the HUD's arrow/■ literals), or calls `tr()` with a key missing from the table.
- **Japanese fallbacks:** QED Myeongjo falls back to **QED Mincho JP** (Zen Old Mincho subset) and QED Hand to **QED Hand JP** (Yomogi subset) for kana and kanji (`UWPalette._with_fallback`).
- **Fonts are subset** by `tools/subset_fonts.py` from the OFL sources to the characters in the game's strings (≈ 30–40 KB each) and renamed, because the OFL reserves the name "Nanum" for unmodified fonts. Re-run it after adding UI strings or translations. Neither font has `①②③` or `∎`: answer-choice marks are drawn (`ChoiceMark`) and the end-of-match tombstone is `■`.

---

## 4. Exact Godot 4.6 Node Mapping ("Made for Godot")

Every element in the UI prototype maps directly to native Godot 4.6 nodes with zero web-only hacks:

1. **3D Perspective Board & Rolling Cubes (`Arena3D.tscn`):**
   - `Camera3D`: `projection = PROJECTION_PERSPECTIVE`, `fov = 34.0`, `position = Vector3(0.0, 8.6, 7.4)`, `look_at(Vector3(0.0, -0.2, 0.35))`.
   - `DirectionalLight3D` (`rotation_degrees = Vector3(-40, -50, 0)`, a low front-left key so real cast shadows rake across the slabs; `light_energy = 0.85`, warm `#FFF4E6`, `shadow_blur = 1.6`) + `Environment` (`ambient_light_color = Color("#E4E7EC")`, `ambient_light_energy = 0.22`, `TONE_MAPPER_FILMIC`, exposure `0.95`).
   - **Rugged lit materials (no `unshaded`):** honed basalt slabs (edge grime, chipped arrises, scuff scratches), chipped enamel cube faces exposing dark steel, stained poured concrete, and RPS glyphs as scuffed paint via `worn_decal.gdshader`. Wear on cubes is seeded per face (not by world position) so it never swims during a roll; highlight states (legal / path / charged) add emission so they read in shadow.
   - **Tile Slabs (`49 × StaticBody3D`):** `MeshInstance3D` (`BoxMesh` `size = Vector3(1.0, 0.16, 1.0)`, spaced at `1.07` units) + flat top `QuadMesh` decal carrying the crisp mipmapped SVG hand silhouette + `CollisionShape3D` (`BoxShape3D`) for mouse raycast clicks.
   - **Edge-Pivot Cube Roll (`CubeRig3D.tscn`):**
     Two-beat weighted edge-hinge roll (`0.095s` tip + `0.070s` gravity snap, `0.11s` ease-out in reduced motion) with plaster impact settle, slab landing recoil, `CPUParticles3D` chalk puffs, staggered `blind_mix` diagonal scribble sweep on lockdown, and `-130°` bottom-face landing reveal lift with damped camera impact.
2. **Broadcast Technical Header (`BroadcastHUD.tscn` — `CanvasLayer`):**
   - **Dashed Technical Callouts:** Custom `Control._draw()` helper (`DashedFrame`, graphite on paper) — 8 lines of GDScript in Godot 4.6 (`draw_dashed_line` is built right into `CanvasItem` in Godot 4!).
   - **Contestant Speech Bubble:** `PanelContainer` (`StyleBoxFlat` `PAPER_WHITE` fill, `2px` graphite border, `10px` radius, no shadow) + 3-vertex `Polygon2D` speech pointer + `HBoxContainer` of popping arrow `TextureRect`s (`↓ → ←`) consumed live as steps land.
   - **Center `출발 / ROLL` Pedestal:** Printed box above Row `A`; slams into an inked stamp (graphite fill, paper text, `Go (Enter)`) when `path_queue.size() == required_steps`. The `[N]칸 이동` callout beside it flips through `[3]/[4]/[5]` on turn start and carries the exam clock (`26px` Myeongjo Bold) and a progress bar; the clock turns `FLEET_CRIMSON` and pulses in the last 5 s.
   - **Side columns (nothing ever covers the board):** the board fills the centre, so all other HUD lives on the empty floor in two `380px` columns, `40px` from the edges. Left: Red team sheet, `MemorizeLab3D` (Memorize / `Peek`), `ChallengeKeypad` (15s `CHALLENGE_LOCKDOWN`), question card. Right: Blue team sheet, controls card.
     - *Team sheet* and *question card*: see **Answer-sheet surface** below. Animated pen `Tally` and `TickBox` strokes, rubber-stamp `To move` slam, centered bottom `OutcomeStamp` (`○ / — / ×`), and `CutInStrip` paper cut-in banners for round/phase beats.
     - *Controls card:* cube keys `I (1) II (2) III (3)` (selected = team-ink fill), Undo step, Faces, Opponent, Language, `Motion: full / reduced`, `Sound: on / off (M)`; every key prints its shortcut (`1–3`, `W A S D` / arrows, `Backspace`, `Tab`, `Space` / `Enter`, `F`, `L`, `M`).
   - **Answer-sheet surface:** `PAPER_WHITE` cards with a thick printed top rule (`4px`, team ink and `6px` on the active sheet) and hairline sides. Team sheet = form rows (`Name`, `Score`, `Rounds`, `Perks`): handwritten name and score in team ink, pen **tally marks** over pencil guides for the `+5`, printed **tick boxes** for round wins, a rubber-stamp `To move`. Question card = round line, `a ⋄ b` rule when visible, bold question, body, the grader's handwritten margin note, and the actions as **exam answer choices** with drawn ①②③ marks; the primary answer is an inked stamp (graphite fill, paper text). Keys are printed boxes `42px` tall with hover, pressed (`0.97` tactile scale), selected (team-ink fill) and disabled states.
3. **Interactive 2D↔3D Net Fold Lab (`MemorizeLab3D`):**
   - `PanelContainer` in the left column containing a `344×174` `SubViewportContainer` (`own_world_3d = true`, drag-to-orbit `Camera3D`) and 6 hinged plaster faces (`Top` center $\to$ `North/South/East/West` $\to$ `Bottom` off `South`). Dragging the `HSlider` (`0.0` to `1.0`) or pressing `F` folds/unfolds smoothly (`0.55s`), with cube selector (`I–III`) and clickable face anchor chips (`T/B/N/S/E/W`). Reused by the `Peek` perk.
4. **15s Keypad Terminal & Procedural Sound Bank (`ChallengeKeypad`, `SoundBank`):**
   - `ChallengeKeypad` opens in the left column on charged `⋄` Challenge landings with a `15.0s` timer, deterministic integer keypad (`0–9`, `−`, `CLR`, `Submit`), and graded verdict stamp (`○ / ×`).
   - `SoundBank` (`scripts/audio/sound_bank.gd`) synthesizes 13 in-memory 16-bit `22050 Hz` `AudioStreamWAV` clips across a 6-voice player pool (zero external audio files).

---

## 5. Assets & Licences Log (`AGENTS.md` P7)

- **Geometry, Shaders & Icons:** 100% original procedural `BoxMesh` / `QuadMesh`, `paper_desk.gdshader`, `slate_slab.gdshader`, `plaster_cube_face.gdshader`, `pencil_hatch.gdshaderinc`, `worn_decal.gdshader`, and hand-authored RPS & Hangul SVGs (`CC0 / MIT` by Dexter Juevesano).
- **Bundled Fonts (`res://assets/fonts/`)**, both SIL Open Font License 1.1, subset and renamed by `tools/subset_fonts.py` (sources: `github.com/google/fonts`, not committed):
  - **QED Myeongjo** Regular/Bold (`QEDMyeongjo-*.ttf`): modified from **Nanum Myeongjo** © 2010 NHN Corporation. "Nanum" is a Reserved Font Name, hence the new name. Licence: `OFL-QEDMyeongjo.txt`.
  - **QED Hand** Bold (`QEDHand-Bold.ttf`): modified from **Gaegu** © 2018 The Gaegu Project Authors. Licence: `OFL-QEDHand.txt`.
  - **QED Mincho JP** Regular/Bold (`QEDMinchoJP-*.ttf`): modified from **Zen Old Mincho** © 2021 The Zen Old Mincho Project Authors. Licence: `OFL-QEDMinchoJP.txt`.
  - **QED Hand JP** Regular (`QEDHandJP-Regular.ttf`): modified from **Yomogi** © 2020 The Yomogi Project Authors. Licence: `OFL-QEDHandJP.txt`.
  - All six subsets together are ≈ 600 KB (largest ≈ 115 KB).
