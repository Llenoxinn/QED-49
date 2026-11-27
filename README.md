# Q.E.D. 49

> *Blindfold spatial Rock-Paper-Scissors meets timed algebraic deathmatches on a 3D perspective $7 \times 7$ monolith.*

**Q.E.D. 49** is a solo-developed 2-player / vs-AI spatial-memory and mental-math strategy board game built in **Godot 4.6 (GDScript)** by **Dexter Juevesano**, directly inspired by *University War (Elite League / 대학전쟁)* Season 1's *Rotation! Rock, Paper, Scissors (회전! 가위바위보)* and timed math lockdowns.

## Core Premise

1. **Fold & Memorize (`전개도`):** Before each round begins, inspect your fleet's 6-face Rock-Paper-Scissors cross-net, fold and unfold it interactively in 3D, and study the match's custom binary operator (`a ⋄ b`) before lockdown masks every cube face.
2. **Queue Your Exact Route (`↑ ↓ ← →`):** Each turn rolls `3`, `4`, or `5` steps. Select one of your three 3D fleet cubes (`R1–R3` vs. `B1–B3`) and queue an exact cardinal step path (no immediate 180° reversal, no passing through occupied slabs). Because 3D cube rotation is non-commutative, *how* you reach a slab determines which face lands underneath.
3. **Score With the Hidden Bottom Face:** Hit **`출발 / ROLL`** to watch your cube pivot 90° edge-over-edge across the perspective $7 \times 7$ monolith. Only the **bottom face** touching the destination slab scores (`+1` Win, `0` Draw, `-1` Lose; first to `+5` takes the round, Best-of-5).
4. **15-Second `⋄` Challenge Lockdowns:** Landing on one of the 5 Gold Diamond (`⋄`) slabs triggers a *University War* numeric keypad problem (`a ⋄ b` operations, sequences, combinatorics, modular arithmetic). Solve it in 15 seconds to pocket a tactical Perk (`Overclock`, `Peek`, `Freeze`, `Pivot`, `Shield`) — miss it, and your opponent takes the Perk instead.

## Project Documentation

- [`PLAN.md`](PLAN.md) — Tailored v1 game rules, 5-round progression, milestones, and risk mitigations.
- [`DESIGN.md`](DESIGN.md) — *University War* 3D perspective broadcast visual system & exact Godot 4.6 node mapping.
- [`AGENTS.md`](AGENTS.md) — Engineering workflow, headless test requirements, and Git rules.
- [`docs/devlog.md`](docs/devlog.md) — Session-by-session handoff log.

## Tech Stack

- **Engine:** Godot 4.6 (`GDScript`, `gl_compatibility` renderer)
- **Targets:** Desktop (Windows / Linux / macOS) & Web (HTML5 / WASM), 100% offline, zero backend
- **Author:** Dexter Juevesano
