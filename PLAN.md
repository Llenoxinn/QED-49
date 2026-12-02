# PLAN.md — Q.E.D. 49

Solo-developer Godot 4.6 design & milestone plan by **Dexter Juevesano** (`https://github.com/Llenoxinn/QED-49`).
Rules for agents: `AGENTS.md`. Visual & Godot 4.6 3D/UI spec: `DESIGN.md`. Session log: `docs/devlog.md`.

---

## 1. Why Last Semester's Proposal Stalled — and How *Q.E.D. 49* Solves It

| Old Proposal Bottleneck | Why It Was Hard | *Q.E.D. 49* Godot 4.6 Solution |
|---|---|---|
| **1. "Click endpoint, BFS picks the path"** | 3D cube rotation is **non-commutative**: two 4-step paths to the same tile produce *different* bottom faces. Auto-routing breaks player control. | **Interactive *University War* Step Ribbon:** Player queues exact `↑ ↓ ← →` steps (`WASD`, Arrows, or 3D tile raycast click + `Backspace` undo) into the speech-bubble command ribbon above the `출발 / ROLL` pedestal. |
| **2. Memorizing 3 separate nets (18 faces) + `a ⋄ b` on Round 1** | Even *University War* contestants memorized **1 net** using finger-anchoring. 18 faces at once turns Round 1 into blind guessing. | **Progressive Fleet Net Ramp + 3D Net Fold Lab:** Rounds 1–2 share **1 Master Net** across your 3 fleet dice (each cube still diverges in 3D orientation as it rolls). Rounds 3–4 use **2 nets**; Round 5 uses **3 nets**. Memorize Phase includes an interactive **2D↔3D folding rig**. |
| **3. Faking 3D rolls with 2D sprite swaps** | Flat 2D sprites lose the tactile spatial feel of the *University War* broadcast reference and require 24-state sprite juggling. | **True Pitched 3D Perspective Stage (`Camera3D`, `fov = 34°`):** Physical `BoxMesh` slate slabs + real `Node3D` 3D cubes pivoting 90° around their leading bottom edge (`Marker3D` hinge tween, ~40 lines of GDScript). |
| **4. 8 perks + free-text math answers (`"no integer solution"`, `"3/10"`)** | Bluff perks do nothing vs. AI, and string-parsing math answers under a 15s timer causes unfair losses. | **5 Crisp Tactical Perks + Numeric Keypad Terminal:** Every `⋄` Skill Challenge resolves to an **exact integer** typed on a tactile *University War* keypad (`0–9`, `-`, `CLR`, `ENTER`). |

---

## 2. Core Experience & Godot 4.6 Scene Architecture

- **Title:** **Q.E.D. 49** (*Quod Erat Demonstrandum* — every roll and `a ⋄ b` lock is a cold proof across 49 slabs)
- **Creator / Developer:** Dexter Juevesano
- **Engine & Renderer:** Godot 4.6 (`GDScript`, `gl_compatibility` renderer for identical Desktop + Web WASM fidelity), 1920×1080 landscape.
- **Modes:** **Solo vs. AI** (*Cadet*, *Scholar*, *Elite*) and **Local 2P Duel** (with privacy curtain between Memorize turns).
- **Godot 4.6 Hybrid 3D-Stage + 2D-Broadcast-HUD Layout (`DESIGN.md`):**
  - **`Arena3D` (`Node3D`):**
    - `Camera3D` (`projection = PERSPECTIVE`, `fov = 34°`, `position = Vector3(0, 8.6, 7.4)`, pitched `-51.5°` looking across the $7 \times 7$ monolith stage — matching the exact pitched foreshortening of the *University War* broadcast graphic).
    - `StudioFloor` (graph-paper exam desk) + `BoardGrid` (`49` slate `MeshInstance3D` slabs with worn white-chalk Rock/Paper/Scissors shader decals and `StaticBody3D` click raycasting).
    - `FleetCubes` (`6` `Node3D` rigs: `PivotHinge -> CubeMesh`, rolling edge-over-edge with `Tween` eased `rotation.x` / `rotation.z` by `±PI/2`).
  - **`BroadcastHUD` (`CanvasLayer` / `Control`):**
    - **Left Dashed Callout Frame:** Minimalist geometric contestant silhouette + speech-callout arrow ribbon (`↓ → ←`).
    - **Center Pedestal (`출발 / ROLL`):** Anchored at the top center edge of the perspective board.
    - **Right Dashed Callout Frame:** `[ N ]칸 이동 · N STEPS` indicator, active fleet selector (`R1 · R2 · R3`), scores, and turn timer.
    - **Slide-in Overlays:** Interactive 2D↔3D Net Fold Lab (Memorize Phase) and 15.0s `⋄` Challenge Keypad Terminal.

---

## 3. Game Rules Specification (v1)

### 3.1 Board & Fleet Setup
- **$7 \times 7$ Monolith Grid (49 slabs):** Balanced pseudo-random Rock, Paper, Scissors slabs + **5 Gold Diamond (`⋄`) Challenge Cells** (`B2, C3, D4, E5, F6`) with a **3-turn recharge cooldown** after firing.
- **Fleets:** Crimson (`R1, R2, R3` at `A1, A2, A3`) vs. Cobalt (`B1, B2, B3` at `G7, G6, G5`) — aligned along opposite home ranks so all 3 fleet cubes have open lanes on Turn 1.
- **Cube Faces:** Every cube carries **2 Rock, 2 Paper, 2 Scissors** faces in Memorize/Reveal view, each with its glyph and its own pencil pattern (Rock stipple, Paper ruled lines, Scissors dashed cut line; `DESIGN.md` §3). Once `LOCKDOWN` starts, faces switch to a **team-ink ballpoint scribble** so orientation must be tracked in your head (with an optional *Cadet Practice* toggle to leave faces visible while learning).

### 3.2 Exact 3D Cube Rotation Cycles
Tracked in pure `DiceState` (`top, bottom, north, south, east, west`):
- **Roll North (`↑`, `-Z`):** `top → north → bottom → south → top` (`east`/`west` invariant)
- **Roll South (`↓`, `+Z`):** `top → south → bottom → north → top` (`east`/`west` invariant)
- **Roll East (`→`, `+X`):** `top → east → bottom → west → top` (`north`/`south` invariant)
- **Roll West (`←`, `-X`):** `top → west → bottom → east → top` (`north`/`south` invariant)

### 3.3 Turn Loop
1. **Movement Roll:** Auto-rolls `3`, `4`, or `5` steps (`[N] STEPS`).
2. **Select Fleet Cube & Pre-Move Perk:** Pick `R1`, `R2`, or `R3`; optionally trigger **Overclock** (`+1` step), **Peek** (`4s` net hologram), or **Freeze** (`50%` opponent timer).
3. **Interactive Step Queue:** Input cardinal moves via `WASD`/Arrows or clicking highlighted 3D adjacent slabs.
   - Must match exact step count $N$ to unlock `출발 / ROLL`.
   - Stay inside $7 \times 7$ bounds.
   - **No immediate 180° backtrack** (cannot step directly back onto step $k-1$; 4-step loops remain legal).
   - **No occupied-cell traversal or stacking:** Cannot step onto or through any slab occupied by another stationary cube (`[BLOCKED]` fallback if a cube has 0 valid $N$-step routes).
4. **3D Edge-Pivot Roll:** Cube tips 90° around its leading bottom edge per step (`0.16s` cubic ease) with tactile clack SFX.
5. **Challenge Lockdown (`⋄`):** Landing on a charged `⋄` slab opens the **15.0s Keypad Terminal**:
   - **Correct integer:** Active player earns 1 unheld Perk (max 2 held).
   - **Wrong / Timeout:** Opponent receives the Perk instead.
6. **Landing Reveal & Reaction Perk:** Cube briefly lifts/flashes its hidden **bottom face** against the slab's symbol; player has `2.5s` to trigger **Pivot** (tip 90°) or **Shield** (nullify loss) if held.
7. **RPS Scoring:** **Win `+1`**, **Draw `0`**, **Lose `-1`**. First to **`+5` points** (or lead at Turn 20) wins the round; first to **3 round wins** (Best-of-5) wins the match.

### 3.4 Tactical Perks (5 Deterministic Abilities)

| Code | Perk | Window | Effect |
|---|---|---|---|
| `[OC]` | **Overclock** | Pre-move | Add `+1` step to rolled step count this turn. |
| `[PK]` | **Peek** | Pre-move | Reveal selected cube's current unfolded net for `4.0s`. |
| `[FZ]` | **Freeze** | Pre-move | Halve opponent's next turn timer. |
| `[PV]` | **Pivot** | On landing | Tip landed cube 90° once in any legal direction before scoring. |
| `[SH]` | **Shield** | On landing | Turn a `-1` Lose outcome into `0` Draw. |

### 3.5 5-Round *University War* Progression

| Round | Stage | Memorize | Turn | Fleet Net Complexity | `a ⋄ b` Operator |
|---|---|---|---|---|---|
| **1** | *Axiom I* | `90s` (skippable) | `25s` | **1 Shared Net** across all 3 cubes | Shown on HUD |
| **2** | *Blind Proof* | `75s` (skippable) | `20s` | **1 Shared Net** (new shuffle) | Hidden after Memorize |
| **3** | *Split Thesis* | `75s` (skippable) | `18s` | **2 Nets** (`D1` + `D2/D3`) | New `a ⋄ b`, hidden |
| **4** | *Lemma IV* | `60s` (skippable) | `15s` | **2 Nets** + faster `⋄` recharge | Hidden after Memorize |
| **5** | *Q.E.D.* | `60s` (skippable) | `12s` | **3 Distinct Nets** (`D1, D2, D3`) | New `a ⋄ b`, hidden |

---

## 4. Scope

### 4.1 In Scope (v1)
- Pure `RefCounted` simulation core (`DiceState`, `BoardState`, `PathValidator`, `ChallengeBank`, `AIController`, `MatchState`) verified by headless Godot 4.6 CLI tests (`tests/run_tests.gd`).
- Pitched 3D Perspective Studio Arena (`Arena3D.tscn`) + *University War* dashed technical HUD (`BroadcastHUD.tscn`) + custom crisp SVG hand silhouettes (zero emoji).
- Interactive 3D Net Fold Lab (Memorize Phase) with edge-hinged `Node3D` flaps + clickable anchor markers.
- Parameterized `ChallengeBank` (100% integer keypad answers across custom `a ⋄ b` ops, sequences, combinatorics, and modular arithmetic).
- Solo vs. AI (*Cadet*, *Scholar*, *Elite*), Practice Face-Reveal toggle, Local 2P Duel, procedural audio cues, and Desktop + Web WASM export presets.

### 4.2 Out of Scope (Needs Explicit Request)
- Online multiplayer netcode, accounts, or backend leaderboards.
- 3D human character models or story cutscenes.
- Portrait mobile layout (targets 16:9 Desktop & Web landscape).

---

## 5. Milestones

- **M1. Pure Simulation Core & Headless Test Suite.**
  - Scaffold `project.godot` (Godot 4.6, `gl_compatibility`), `DiceState`, `BoardState`, `PathValidator`, `PerkSystem`, `MatchState`, and `tests/run_tests.gd`.
  - **Done when:** `Godot_v4.6-stable_win64_console.exe --headless -s res://tests/run_tests.gd` passes 100% of rotation, path-blocking, non-commutativity, and scoring assertions.
- **M2. 3D Perspective Studio Arena & Edge-Pivot Cube Rolling.**
  - Build `Arena3D.tscn` (`Camera3D` perspective `fov = 34°`, 49 slate slabs, chalk RPS decals, raycast tile picking) + `CubeRig3D.tscn` (edge-hinge 90° roll tween) + `BroadcastHUD.tscn` (dashed contestant callout, speech-bubble arrow ribbon, `출발 / ROLL` pedestal).
  - **Done when:** A full round plays smoothly in 3D perspective with keyboard and mouse step queuing, physical cube rolling, and bottom-face reveal.
- **M3. Interactive 3D Net Fold Lab & 15s Challenge Keypad.** *(Done)*
  - Built `ChallengeBank` (250 seeded deterministic integer tests across custom `a ⋄ b`, sequences, modular arithmetic, linear proofs), `MatchState` round-operator lifecycle, `MemorizeLab3D` (`SubViewport` 6-hinge cross-net + `Peek` integration + face anchors), `ChallengeKeypad` (15s terminal + graded verdict), KR/JP tactile motion pass (`reduced_motion`), and procedural `SoundBank` WAV SFX.
  - **Done when:** Memorize → Blind Roll → `⋄` Keypad Challenge → Perk use works end-to-end, and 200+ seeded challenge rolls pass deterministic integer checks.
- **M4. AI Tiers, 5-Round Match Loop & Endings.**
  - Add *Cadet / Scholar / Elite* AI, 5-round progression, Local 2P privacy curtain, and Ending Title Cards (*Fleet Commander*, *Net Master*, *Challenger's Prize*, *The Forgotten Net*).
  - **Done when:** Full Best-of-5 matches complete cleanly in Solo vs. AI and Local 2P.
- **M5. Studio Audio, Polish & Desktop/Web Export.**
  - Add synthesized/procedural `.ogg`/AudioStreamGenerator SFX (cube clack, timer tick, lockdown chime), rules codex, and verified Windows + Web exports.

---

## 6. Risks & Mitigations

| ID | Risk | Mitigation |
|---|---|---|
| **R1** | 3D perspective camera makes mouse-clicking distant top-row tiles slightly tighter than front-row tiles. | Support *both* `PhysicsDirectSpaceState3D.intersect_ray()` on `StaticBody3D` tile colliders AND instant `WASD` / Arrow keys + `Enter` so desktop players can input 5 steps in under 1 second. |
| **R2** | `Node3D` cumulative floating-point drift after dozens of 90° pivot tweens. | On tween finish, snap cube `global_position` to exact `(col, 0, row)` grid coordinates and reset mesh basis from canonical `DiceState` (`orthonormalized()`). |
| **R3** | Fleet cube gets boxed in with zero valid $N$-step paths. | `PathValidator` pre-checks all 3 fleet cubes on turn start; trapped cubes show `[LOCKED]`, and if all 3 are trapped, turn passes safely. |
| **R4** | Web export shader/MSAA differences. | Use `gl_compatibility` renderer + `StandardMaterial3D` with crisp mipmapped SVG textures from M1 onward. |
