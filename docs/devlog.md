# Devlog

Newest entry at the top (`AGENTS.md` M3, W8).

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
