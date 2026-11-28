# DESIGN.md — Q.E.D. 49 Visual & Godot 4.6 Interface System

Visual authority and Godot 4.6 implementation mapping for **Q.E.D. 49**, anchored directly to the *University War (대학전쟁)* Season 1 *Rotation! Rock, Paper, Scissors* studio broadcast diagram.

---

## 1. Visual World & Physical Scene

- **The Scene:** A brightly lit architectural concrete broadcast studio housing a sunken/pedestal **$7 \times 7$ matte-obsidian monolith stage**, shot from an elevated **3D perspective studio camera** (`fov = 34°`, pitched `-51.5°`). Above the monolith float schematic technical callouts — dashed drafting frames, a geometric contestant glyph with a crisp speech-bubble arrow sequence, and a stark `출발 / ROLL` origin block.
- **What It Refuses:** Generic sci-fi dark-mode neon glow, glassmorphism cards, fantasy board-game wood/parchment, emoji icons (`✊✋✌️`), gradient headings, and flat 2D orthographic checkerboards.

---

## 2. Color Tokens (Godot `Color` Constants)

| Token | Hex | Role in Godot 4.6 |
|---|---|---|
| `STUDIO_PLASTER` | `#E6E8EC` | `WorldEnvironment` background / brushed concrete studio canvas (`#DCDFE5` subtle edge vignette) |
| `INK_PRIMARY` | `#111318` | Contestant glyph, solid frame borders (`2px`), primary broadcast typography |
| `INK_TECHNICAL` | `#525866` | Dashed schematic callout boxes (`1.5px` dashed), secondary labels, grid coordinates |
| `SLAB_TOP` | `#151821` | `StandardMaterial3D` albedo for the 49 $7 \times 7$ tile top faces (roughness `0.88`) |
| `SLAB_SIDE` | `#090B10` | Extruded 3D bevel/side wall of each tile slab (`height = 0.16` units) |
| `SLAB_RIM` | `#2B3142` | Subtle top-edge bevel highlight separating black slabs |
| `ICON_CHALK` | `#F8FAFC` | Crisp white custom SVG Rock / Paper / Scissors hand silhouettes on slabs |
| `FACE_ROCK` | `#7CCF35` | *University War* vivid Lime cube face (Rock — Memorize & Reveal states) |
| `FACE_PAPER` | `#F4B41A` | *University War* vivid Amber cube face (Paper — Memorize & Reveal states) |
| `FACE_SCISSORS` | `#E53935` | *University War* vivid Coral-Red cube face (Scissors — Memorize & Reveal states) |
| `FLEET_CRIMSON` | `#D91E41` | Player 1 (`R1–R3`) blind-mode trim, active step arrows (`↓ → ←`), path waypoints |
| `FLEET_COBALT` | `#2563EB` | Player 2 / AI (`B1–B3`) blind-mode trim & score bar |
| `CHALLENGE_GOLD` | `#D97706` / `#F59E0B` | `⋄` Challenge Cell diamond inlay & 15s Keypad Lockdown accent |
| `LEGAL_MINT` | `#10B981` | Legal next-step adjacent slab highlight & `출발 / ROLL` ready state |

---

## 3. Typography & Iconography

- **Display / Broadcast UI Face:** Clean geometric grotesk + Korean-compatible studio sans (e.g., **Pretendard** or **Noto Sans KR** / **Space-free geometric sans** — SIL OFL, bundled in `res://assets/fonts/`). Tight `-0.02em` headline tracking, bold `700–800` weights for `[3] STEPS` and `출발 / ROLL`.
- **Tabular Math & Timers:** Monospace (`JetBrains Mono` — SIL OFL) strictly for `15.00s` countdowns, coordinates (`A1–G7`), scores, and `a ⋄ b` algebraic expressions (`tabular-nums`).
- **Custom Vector Hand Icons (Zero Emoji Rule):**
  Authored as crisp single-weight geometric SVGs (`res://assets/icons/rps_rock.svg`, `rps_paper.svg`, `rps_scissors.svg`) matching the broadcast tiles:
  1. **Rock:** Compact vertical clenched fist silhouette with thumb tucked cleanly across curled fingers.
  2. **Paper:** Symmetrical open palm with 5 distinct splayed fingers.
  3. **Scissors:** Upright V-sign silhouette with two extended fingers and folded ring/pinky contour.

---

## 4. Exact Godot 4.6 Node Mapping ("Made for Godot")

Every element in the UI prototype maps directly to native Godot 4.6 nodes with zero web-only hacks:

1. **3D Perspective Board & Rolling Cubes (`Arena3D.tscn`):**
   - `Camera3D`: `projection = PROJECTION_PERSPECTIVE`, `fov = 34.0`, `position = Vector3(0.0, 8.6, 7.4)`, `look_at(Vector3(0.0, -0.2, 0.35))`.
   - `DirectionalLight3D` (`rotation_degrees = Vector3(-40, -50, 0)`, a low front-left key so real cast shadows rake across the slabs; `light_energy = 0.85`, warm `#FFF4E6`, `shadow_blur = 1.6`) + `Environment` (`ambient_light_color = Color("#E4E7EC")`, `ambient_light_energy = 0.22`, `TONE_MAPPER_FILMIC`, exposure `0.95`).
   - **Rugged lit materials (no `unshaded`):** honed basalt slabs (edge grime, chipped arrises, scuff scratches), chipped enamel cube faces exposing dark steel, stained poured concrete, and RPS glyphs as scuffed paint via `worn_decal.gdshader`. Wear on cubes is seeded per face (not by world position) so it never swims during a roll; highlight states (legal / path / charged) add emission so they read in shadow.
   - **Tile Slabs (`49 × StaticBody3D`):** `MeshInstance3D` (`BoxMesh` `size = Vector3(1.0, 0.16, 1.0)`, spaced at `1.07` units) + flat top `QuadMesh` decal carrying the crisp mipmapped SVG hand silhouette + `CollisionShape3D` (`BoxShape3D`) for mouse raycast clicks.
   - **Edge-Pivot Cube Roll (`CubeRig3D.tscn`):**
     ```gdscript
     # Rolling 1 step in cardinal dir (Vector3i):
     # Shift PivotHinge (Node3D) to the leading bottom edge (±0.46 on X or Z, Y = 0),
     # reparent/offset CubeMesh oppositely, tween PivotHinge.rotation by ±PI/2 in 0.16s
     # (Tween.TRANS_CUBIC, Tween.EASE_IN_OUT), then snap & reset basis from DiceState.
     ```
2. **Broadcast Technical Header (`BroadcastHUD.tscn` — `CanvasLayer`):**
   - **Dashed Technical Callouts:** Custom `Control._draw()` helper `draw_dashed_rect(rect, Color("#525866"), 1.5, 5.0)` — 8 lines of GDScript in Godot 4.6 (`draw_dashed_line` is built right into `CanvasItem` in Godot 4!).
   - **Contestant Speech Bubble:** `PanelContainer` (`StyleBoxFlat` white fill, `2px` `#111318` border, `8px` corner radius) + 3-vertex `Polygon2D` speech pointer + `HBoxContainer` of vector arrow `TextureRect`s (`↓ → ←`).
   - **Center `출발 / ROLL` Pedestal:** Square `Button` centered above Row `A`; fills `LEGAL_MINT` with ink text (white on mint fails 4.5:1) when `path_queue.size() == required_steps`. The `[N]칸 이동` callout beside it carries the turn clock (`24px` mono) and a progress bar; the clock turns `FLEET_CRIMSON` in the last 5 s.
   - **Side columns (nothing ever covers the board):** the board fills the centre, so all other HUD lives on the empty floor in two `380px` columns, `40px` from the edges. Left: RED team panel, phase card. Right: BLUE team panel, controls card.
     - *Team panel:* team name (`24px`), active turn shown by a `4px` team-colour border **plus** a filled `TO MOVE` tag (never colour alone), score figure (`44px` mono, typographic minus) over a 5-segment `+5` track, round-win pips (first to 3), and the perk slots as keys.
     - *Phase card:* overline (round · phase), title, body, then the last-event status line and the phase's actions. The primary action is the one `LEGAL_MINT` key.
     - *Controls card:* cube keys `I II III` (selected = team fill), Undo, Faces, Mode; every key states its shortcut (`1–3`, `WASD / Arrows`, `BKSP`, `TAB`, `SPACE / ENTER`).
   - **One surface language:** paper (`PAPER_WHITE`) cards with a square `2px` `INK_PRIMARY` border; elevation by border only (no shadows, no glow, no radius). Type scale at 1080p: `14` overline (mono caps), `18` body/keys, `24` titles, `44` score. Keys are `40px` tall with hover, pressed and disabled states. Only palette tokens; no stock UI-kit greys.
3. **Interactive 2D↔3D Net Fold Lab (`MemorizeLab3D.tscn`):**
   - Uses a dedicated `SubViewportContainer` (`512×420`) containing 6 `Node3D` hinge joints (`BottomFace` root $\to$ `NorthHinge`, `SouthHinge`, `WestHinge`, `EastHinge` $\to$ `TopHinge`). Dragging an `HSlider` (`0.0` to `1.0`) sets `hinge.rotation = lerp(0.0, PI / 2.0, value)` — exact real-time 3D folding in **12 lines of GDScript**!

---

## 5. Assets & Licences Log (`AGENTS.md` P7)

- **Geometry, Shaders & Icons:** 100% original procedural `BoxMesh` / `QuadMesh`, `studio_concrete.gdshader`, `obsidian_slab.gdshader`, `studio_cube_face.gdshader`, `worn_decal.gdshader`, and hand-authored anatomical RPS & broadcast Hangul SVGs (`CC0 / MIT` by Dexter Juevesano).
- **Bundled Fonts (`res://assets/fonts/`, `OFL-LICENSE.txt`):**
  - **Archivo Bold** (`Archivo-Bold.ttf`, 192 KB) — SIL Open Font License 1.1 (`Omnibus-Type`).
  - **JetBrains Mono Bold** (`JetBrainsMono-Bold.ttf`, 274 KB) — SIL Open Font License 1.1 (`JetBrains`).
