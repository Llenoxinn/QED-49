# AGENTS.md

Read this whole file before doing anything. It applies to every agent and tool (Claude Code, Codex, Cursor, Copilot, Antigravity, subagents). `CLAUDE.md` just points here.

## Project in one paragraph

**Q.E.D. 49** is a solo-developed 2-player / vs-AI spatial-memory and mental-math strategy board game built in **Godot 4.6 (GDScript)** by **Dexter Juevesano** (`https://github.com/Llenoxinn/QED-49`), inspired by *University War (Elite League / 대학전쟁)* Season 1's *Rotation! Rock, Paper, Scissors (회전! 가위바위보)* and timed math deathmatches. Viewed from a pitched **3D perspective studio camera** over a $7 \times 7$ slate board of chalked Rock, Paper, and Scissors slabs on a graph-paper exam desk plus 5 Gold Diamond (`⋄`) Challenge Cells, each player commands a **fleet of three 3D RPS cubes** (`R1–R3` vs. `B1–B3`). Before each round, players inspect and interactively fold/unfold their dice cross-nets (`전개도`) and the match's custom binary operation (`a ⋄ b`) under a countdown before faces are masked for blind play. Each turn rolls a step count (`3`, `4`, or `5`); the active player picks one fleet die and queues an exact cardinal step sequence (`↑ ↓ ← →`) in a *University War* speech-callout ribbon above the `출발 / ROLL` pedestal, physically rolling the 3D cube edge-over-edge across the slabs so its hidden bottom face beats the landing tile (`+1` Win, `0` Draw, `-1` Lose; first to `+5` wins the round, Best-of-5). Landing on a charged Challenge Cell triggers a 15-second *University War* keypad lockdown problem awarding tactical Perks (or gifting one to the opponent on failure). Plan: `PLAN.md`. Visual & Godot UI spec: `DESIGN.md`. Session log: `docs/devlog.md`. Stack: Godot 4.6 (`GDScript`, `gl_compatibility`, perspective `Camera3D` + edge-pivot `Node3D` cubes + `CanvasLayer` answer-sheet HUD), Desktop + Web (HTML5/WASM) export, zero backend.

## 0. Models, tokens and handoff

- **M1. Pick the cheapest model that can do the task.**
  - Simple, fast tasks (renames, typo fixes, small doc edits, running headless checks, fresh-eyes review): **Haiku / Flash-Lite**.
  - Normal tasks (features, scene wiring, shaders, AI heuristics, debugging): **Sonnet / Flash-or-Standard**.
  - If the normal model fails the same task **twice**, escalate to **Opus / Pro (High)**. Say in the devlog that it was escalated and why.
- **M2. Always use the `/ponytail` skill** (smallest change that fully solves the task, short replies) to keep tokens down.
- **M3. Handoff summary every session.** At the end of every conversation, add an entry at the **top** of `docs/devlog.md` (see W8). The next model reads only the latest entry plus this file to resume. Keep each entry short enough to read in under a minute.

## 1. Workflow rules (always)

**W1. Work is a FIFO queue.**
- Keep every request as a todo in a queue, in arrival order.
- New requests, tweaks and corrections from the user go to the back of the queue. Do not drop the current item to jump to the new one.
- Exception: the user explicitly says "stop", "now", or "first", or the new message makes the current item wrong (e.g. "don't touch that file"). Then reorder and say so.
- Stop only when every item is in a final state: done, skipped (with why), or blocked (with what it waits on). Before ending, list the queue with each item's final state.

**W2. Read everything first, then edit, then test once.**
- List every file/scene/script you need for the task. Read them all in one pass (parallel reads).
- Make all edits. Run the headless Godot tests/checks once at the end. Re-run only what you fix.
- Why: interleaving read→edit→test burns context and leaves `.tscn` scenes and `.gd` scripts out of sync.

**W3. YAGNI: build only what the current milestone needs.**
- Build the smallest thing that meets the current milestone in `PLAN.md` §Milestones.
- No new autoload, resource class, addon, shader, or config option unless the current task needs it now.
- Anything in `PLAN.md` §Out of scope (e.g. online multiplayer netcode, accounts, backend leaderboards, 3D character models, deckbuilding) needs an explicit user request.

**W4. Suggest scope improvements, briefly and with a reason.**
At the end of a task, propose up to 3 scope improvements (additions or cuts). Each must say why, with evidence (a risk from `PLAN.md`, a playtest friction point, a GDScript/Web export quirk, a frame-time or readability issue), and roughly how big it is. Do not build them unless asked.

**W5. Fresh-eyes review by a cheap subagent.**
The user authorises this standing rule. After any change that touches game rules, 3D dice orientation/path logic, `.tscn` UI layout, AI evaluation, or more than one doc, start a subagent with the cheapest available model and minimal context: give it only the diff (`git diff` or the changed files), this `AGENTS.md`, and one line of intent. Ask it to list concrete problems (bugs, wrong cube face cycles, broken signal wiring, rule violations, missing headless tests, free-text answer edge cases, non-deterministic state mutation) and not to edit files. Then fix or explicitly reject each finding, with a reason. The reviewer does not apply W5 to itself (no recursive reviews). Skip for typo-level edits.

**W6. Let the user grill the plan.**
For design or planning work, offer to run the `grilling` skill (or ask a short set of hard questions yourself) so the user can stress-test the decision before it is built. Before offering any option, check it against the actual mechanism (Godot 4.6's real `Camera3D`/`Node3D`/`Tween`/`CanvasLayer` API, Web export compatibility, licence). Do not offer options you have not verified work in Godot 4.6.

**W7. Mistakes: no apologies, find the cause in the instructions.**
- Do not apologise. Apologies don't fix anything.
- When something goes wrong, state: (1) what happened, (2) which instruction was missing, unclear or conflicting (in this file, `PLAN.md`, `DESIGN.md`, or the prompt), (3) the exact fix to that instruction, written as a diff or a new rule.
- Then fix the work itself.
- Never claim a file, scene, test or export exists unless you created or ran it in this session and saw the output.

**W8. Explain before, walk through after.**
The owner (Dexter Juevesano) must be able to explain every system in the game cleanly (architecture, cube group rotations, 3D edge-pivot transforms, path validation, AI heuristics, UI).
- Before a milestone: a short plain-language plan (what, why, how it will be checked), and wait for a go.
- After a milestone: a short walkthrough of what was built and how to run/playtest it. Explain new Godot 4 / 3D transform / game-loop terms in one sentence each.
- End of every session: add an entry at the top of `docs/devlog.md` (date, model used, what was done, where it stopped, open decisions, next step) so work can resume after a long break.

## 2. Git rules

- **G1. Atomic commits.** Each commit does one thing and leaves the Godot project opening and passing headless checks cleanly. Split unrelated docs, repo config (`.gitignore`), refactors and features into separate commits — including on initial repo bootstrap (`root-commit`). Litmus test: if the commit subject needs commas or `and` to list unrelated artifacts, split the commit. Exception: a code change and the doc update it requires (or a rule change and its `docs/devlog.md` entry) go in the same commit.
- **G2. Conventional Commits.** `feat:`, `fix:`, `docs:`, `test:`, `refactor:`, `chore:`, with an optional scope, e.g. `feat(dice): add 6-face cyclic rotation state`, `feat(arena3d): build perspective 7x7 slab grid`, `test(path): reject 180-degree immediate backtrack`.
- **G3. No bulky files.** Never commit `.godot/`, `builds/`, `export/`, `.import/`, raw `.blend`/`.psd`/`.wav` source dumps, editor crash logs, or any single binary > 1 MB without asking. Prefer procedural 3D geometry (`BoxMesh`), `StyleBoxFlat`, shaders, crisp SVGs, and compact `.ogg` SFX. Check `git status` and `.gitignore` before every commit.
- **G4. No secrets.** No API keys, signing keystores, or `.env` files.
- **G5. Never push on your own.** `git push` (and force-push, tags, releases, itch.io/web deploys) only when the user asks in the current conversation. Committing locally is fine.
- **G6. Commit only after green checks.** Run `git commit` only in a command that stops on failure (`&&` after the headless Godot check). Never chain a commit after `;`, where it runs even if the check before it failed.

## 3. Project rules

- **P1. Local & offline-first, zero backend.** The game runs 100% offline on Desktop (Windows/Linux/macOS) and in the browser via Godot 4.6 Web export (WASM, `gl_compatibility`). Settings and match stats live locally in `user://`. No accounts, telemetry, or network calls.
- **P2. Pure GDScript core decoupled from SceneTree, verified by headless CLI tests.** `DiceState` (exact 6-face cyclic swaps), `PathValidator` (cardinal steps, exact step count, no immediate 180° reversal, unit blocking, $7 \times 7$ bounds), `ChallengeBank` (deterministic question generation), and `AIController` must be pure `RefCounted` classes with zero `Node` dependencies so `Godot_v4.6-stable_win64_console.exe --headless -s res://tests/run_tests.gd` verifies all game logic in seconds.
- **P3. One deterministic `MatchState` drives 3D Arena and AI.** 3D roll animations and `CanvasLayer` UI observe state transitions via signals and never mutate rules directly. AI search clones `MatchState` / `DiceState` before simulating candidate paths.
- **P4. Interactive step-by-step pathing, never blind endpoint auto-routing.** Because 3D cube rotation is non-commutative (two paths of equal length to the same cell yield different bottom faces), the human player always builds their exact step sequence (`↑ ↓ ← →` with undo) interactively. Graph search (DFS/BFS) is strictly for valid-step highlighting, deadlock detection, and AI move evaluation.
- **P5. Deterministic keypad Challenge answers.** Every Skill Challenge question resolves to an exact integer (or `1`/`0` boolean) entered on the in-game *University War* keypad (`0–9`, `-`, `CLR`, `ENTER`). Ambiguous free-text answers ("no solution", unreduced fractions, orientation-ambiguous strings) are banned, verified by a test over every generator/template.
- **P6. Docs follow code.** If a change alters rules, perks, round progression, or visual/node architecture described in `PLAN.md`, `DESIGN.md`, or `README.md`, update the doc in the same commit.
- **P7. Respect licences.** Check every font, icon, and SFX licence before adding it; record it in `DESIGN.md` §Assets & Licences. Prefer MIT, CC0, and SIL OFL. Never use emoji glyphs as UI icons — use custom-authored crisp vector SVGs.
- **P8. Solo authorship & clean provenance.** Original concept and sole implementation by **Dexter Juevesano**. Do not reintroduce old group/course boilerplate, co-author headers, or legacy C/SFML references.
- **P9. Q.E.D. exam-paper aesthetic (`DESIGN.md`).** A slate puzzle board on a graph-paper exam desk under a pitched perspective `Camera3D` (`fov ~34°`): slate slabs with worn white-chalk RPS glyphs, plaster cubes with ink glyphs and per-symbol pencil patterns, pencil cross-hatched shading on paper and plaster (`pencil_hatch.gdshaderinc`), and an answer-sheet HUD (명조 print + handwriting, pen tallies, tick boxes, ①② answer choices). The *University War* format stays in the `출발` pedestal, dashed callouts and speech-bubble step ribbon. Board marks are chalk with one colour per meaning, and shape always backs colour. No neon, glow, gradients, glassmorphism, candy plastic, emoji icons, or template chrome (ALL-CAPS mono eyebrows, middle-dot strings).
- **P10. Fair cognitive ramp.** Always provide the interactive 2D-to-3D net fold/unfold preview during the Memorize Phase, and ramp fleet net complexity gradually across rounds (1 shared net in Rounds 1–2 $\rightarrow$ 2 nets in Rounds 3–4 $\rightarrow$ 3 distinct nets in Round 5; Classic 3-net Round 1 remains an optional "Elite Mode" toggle).
