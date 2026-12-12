# Tasks: Debug Harness Base (SPEC-005)

**Input**: Design documents from `specs/005-debug-harness-base/`  
**Prerequisites**: [plan.md](file:///home/joani/.gemini/antigravity/scratch/IncrementalSteamGame/specs/005-debug-harness-base/plan.md), [spec.md](file:///home/joani/.gemini/antigravity/scratch/IncrementalSteamGame/specs/005-debug-harness-base/spec.md), [research.md](file:///home/joani/.gemini/antigravity/scratch/IncrementalSteamGame/specs/005-debug-harness-base/research.md), [data-model.md](file:///home/joani/.gemini/antigravity/scratch/IncrementalSteamGame/specs/005-debug-harness-base/data-model.md), [debug_harness_contract.md](file:///home/joani/.gemini/antigravity/scratch/IncrementalSteamGame/specs/005-debug-harness-base/contracts/debug_harness_contract.md), [quickstart.md](file:///home/joani/.gemini/antigravity/scratch/IncrementalSteamGame/specs/005-debug-harness-base/quickstart.md), [debug-harness-review.md](file:///home/joani/.gemini/antigravity/scratch/IncrementalSteamGame/specs/005-debug-harness-base/checklists/debug-harness-review.md)

**Tests**: Strict **TDD (Red → Green → Refactor)** is **REQUIRED** per `constitution.md` (`v1.1.0`, Principle III) and `quickstart.md`, with **100% public method coverage & purity** under `src/core/` verified by `tests/tools/verify_core_coverage.gd`.

**UID Pairing**: Every new `.gd` and `.tscn` file MUST be paired with its generated `.uid` file in the same atomic commit (`constitution.md` Principle VII).

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Establish the compile/project-setting switch and shared directory scaffolding without polluting `[input]` in `project.godot`.

- [x] T148 Configure `debug/tools/enable_debug_tools=false` under `[debug]` in `project.godot` (without adding `[input]` actions)
- [ ] T149 [P] Create directory structure `src/core/debug/`, `src/ui/debug/`, and `tests/unit/debug/`

---

## Phase 2: Foundational (Domain Constraints & Pure Core Models)

**Purpose**: Establish `GameState.MAX_SCALE_LEVEL` bounds and the shared pure `RefCounted` debug domain models/contexts required by US1, US2, and US3.

**⚠️ CRITICAL**: No User Story implementation can begin until these foundational tests and pure `RefCounted` classes pass in headless GUT.

### Foundational Tests (Write FIRST — Ensure FAIL Before Implementation)

- [ ] T150 [P] Add unit tests for `GameState.MAX_SCALE_LEVEL` clamping in `sanitize_invariants()` and `duplicate_state()` in `tests/unit/simulation/test_game_state.gd`
- [ ] T151 [P] Create unit tests for `DebugContext` (`ScreenState`, `can_toggle_panel`, and full blocking matrix for `MAIN_MENU`, `PAUSED`, `MODAL_OPEN`, hidden panel, and `F5` outside active incursion) in `tests/unit/debug/test_debug_context.gd` (+ `.uid`)

### Foundational Implementation

- [ ] T152 Define `GameState.MAX_SCALE_LEVEL: int = 10` (`data-model.md`: `GameState.MAX_SCALE_LEVEL`, `GameState.scale_level`) and clamp `scale_level` to `[MIN_SCALE_LEVEL, MAX_SCALE_LEVEL]` in `sanitize_invariants()` and `duplicate_state()` in `src/core/simulation/game_state.gd`
- [ ] T153 [P] Implement pure `RefCounted` `DebugActionResult` (`data-model.md`: `DebugActionResult.executed`, `DebugActionResult.action`, `DebugActionResult.next_state`, `DebugActionResult.confirmation_text`, `DebugActionResult.blocked_reason`) in `src/core/debug/debug_action_result.gd` (+ `.uid`)
- [ ] T154 Implement pure `RefCounted` `DebugContext` (`data-model.md`: `DebugContext.ScreenState`, `DebugContext.screen`, `DebugContext.is_paused`, `DebugContext.modal_open`, `DebugContext.panel_visible`, `DebugContext.has_active_incursion`) in `src/core/debug/debug_context.gd` (+ `.uid`)
- [ ] T155 Verify foundational tests pass and `tests/tools/verify_core_coverage.gd` reports 100% coverage & purity for `src/core/debug/` and `src/core/simulation/game_state.gd`

**Checkpoint**: Foundation ready — User Story phases can now proceed in priority order.

---

## Phase 3: User Story 1 - Aislamiento por Modo de Compilación (Priority: P1) 🎯 MVP

**Goal**: Guarantee total exclusion of debug UI, input listeners, and state mutations when `ENABLE_DEBUG_TOOLS = false`, and safe post-boot availability when `ENABLE_DEBUG_TOOLS = true` without altering economy, physics, or persistence.

**Independent Test**: Run `GameSession` and `Main.tscn` headless with `ENABLE_DEBUG_TOOLS = false` (confirming zero `DebugOverlay` node, zero signal emission, zero state mutation) and with `ENABLE_DEBUG_TOOLS = true` (confirming availability after `SettingsStore` and `SaveStore` boot).

### Tests for User Story 1 (Write FIRST — Ensure FAIL Before Implementation)

- [ ] T156 [P] [US1] Create `GameSession` debug flag & modal-context contract tests (`configure_debug_tools_enabled`, `is_debug_tools_enabled`, `set_modal_active`, `is_modal_active`, `get_current_screen`, `is_incursion_paused`, `toggle_debug_panel` blocked when `false`) in `tests/unit/services/test_game_session_debug_contract.gd` (+ `.uid`)
- [ ] T157 [P] [US1] Create integration test verifying `Main.tscn` mounts zero `DebugOverlay` nodes when `ENABLE_DEBUG_TOOLS = false` and mounts after boot when `true` in `tests/integration/test_debug_harness_isolation_and_persistence.gd` (+ `.uid`)

### Implementation for User Story 1

- [ ] T158 [US1] Add `ENABLE_DEBUG_TOOLS` reading (`ProjectSettings`), `configure_debug_tools_enabled()`, `is_debug_tools_enabled()`, `get_current_screen()`, `is_incursion_paused()`, `_active_modal_count` (`set_modal_active()`, `is_modal_active()`), and `debug_panel_toggled` signal to `src/services/game_session.gd`
- [ ] T159 [P] [US1] Report modal open/close state via `GameSession.set_modal_active(true/false)` around `_overwrite_modal` in `src/ui/main_menu/main_menu.gd`
- [ ] T160 [US1] Add conditional post-boot `DebugOverlay.tscn` instantiation in `_ready()` when `GameSession.is_debug_tools_enabled()` is `true` in `scenes/main/main.gd`
- [ ] T161 [US1] Run GUT tests for `test_game_session_debug_contract.gd` and isolation cases in `test_debug_harness_isolation_and_persistence.gd` to confirm US1 passes

**Checkpoint**: US1 MVP complete — commercial builds (`ENABLE_DEBUG_TOOLS = false`) are 100% isolated.

---

## Phase 4: User Story 2 - Panel HUD Minimalista y Telemetría en Tiempo Real (Priority: P2)

**Goal**: Provide a mouse-transparent, top-layer minimalist HUD (`DebugOverlay`) toggled by `F1` or `~` in any screen (including Pause and Modals) without pausing/resuming simulation, displaying real-time 60 FPS telemetry with canonical `BigNumber` formatting.

**Independent Test**: Verify `DebugTelemetrySnapshot` formatting in pure GUT unit tests, `GameSession.toggle_debug_panel()` + `get_debug_telemetry_snapshot()` contract tests, and `DebugOverlay.tscn` headless instantiation (`visible = false` by default, `MOUSE_FILTER_IGNORE`, `PROCESS_MODE_ALWAYS`).

### Tests for User Story 2 (Write FIRST — Ensure FAIL Before Implementation)

- [ ] T162 [P] [US2] Create unit tests for `DebugTelemetrySnapshot.from_session_state()` covering in-incursion and out-of-incursion values, canonical `BigNumber.format_display()` formatting, `irreversible_scrap_floor`, UFO kinematics, and negative FPS sanitization in `tests/unit/debug/test_debug_telemetry_snapshot.gd` (+ `.uid`)
- [ ] T163 [P] [US2] Extend `tests/unit/services/test_game_session_debug_contract.gd` with `toggle_debug_panel()` state, `debug_panel_toggled` signal, and `get_debug_telemetry_snapshot(fps)` contract tests

### Implementation for User Story 2

- [ ] T164 [US2] Implement pure `RefCounted` `DebugTelemetrySnapshot` (`data-model.md`: `DebugTelemetrySnapshot.fps`, `active_entities_count`, `scale_level`, `framing_scale`, `antimatter_remaining_seconds`, `antimatter_max_seconds`, `biomass_display`, `scrap_display`, `chromosomes_display`, `irreversible_scrap_floor_display`, `ufo_position`, `ufo_velocity`, `tractor_beam_active`, `has_active_incursion`) in `src/core/debug/debug_telemetry_snapshot.gd` (+ `.uid`)
- [ ] T165 [US2] Implement `toggle_debug_panel()`, `is_debug_panel_visible()`, and `get_debug_telemetry_snapshot(fps: float)` in `src/services/game_session.gd`
- [ ] T166 [US2] Create `src/ui/debug/DebugOverlay.tscn` (`CanvasLayer` `layer = 120`, `PROCESS_MODE_ALWAYS`, panel anchored to bottom-left corner and hidden by default, `MOUSE_FILTER_IGNORE` on root `Control` and all children, unique-name `%` labels) (+ `.uid`)
- [ ] T167 [US2] Implement `src/ui/debug/debug_overlay.gd` capturing `KEY_F1` and `KEY_QUOTELEFT` (`~`) in `_input()`, reacting to `GameSession.debug_panel_toggled`, and refreshing telemetry in `_process()` only while visible (+ `.uid`)
- [ ] T168 [US2] Run GUT tests for `test_debug_telemetry_snapshot.gd` and `test_game_session_debug_contract.gd`, plus `tests/tools/verify_core_coverage.gd`

**Checkpoint**: US2 complete — HUD toggles cleanly on all screens and renders live canonical telemetry at 60 FPS.

---

## Phase 5: User Story 3 - Atajos Rápidos de Diagnóstico y Protección de Estado (Priority: P3)

**Goal**: Provide deterministic debug hotkeys (`F2`–`F6`) gated by `DebugContext`, enforcing `BigNumber` invariants, preserving `irreversible_scrap_floor` on `F3`, capping `scale_level` at `MAX_SCALE_LEVEL`, showing silent visual confirmation, and never triggering `SaveStore` or altering `user://settings.cfg`.

**Independent Test**: Run `test_debug_harness_controller.gd` for all 5 mutations + invariants + blocking matrix, and `test_debug_harness_isolation_and_persistence.gd` verifying deferred atomic save on normal milestones (`complete_incursion`, `purchase_upgrade`, `perform_prestige`) and byte-identical `user://settings.cfg`.

### Tests for User Story 3 (Write FIRST — Ensure FAIL Before Implementation)

- [ ] T169 [P] [US3] Create unit tests for `DebugHarnessController` (`Action.INJECT_BIOMASS`, `INJECT_SCRAP` preserving `irreversible_scrap_floor`, `INJECT_CHROMOSOMES`, `REFILL_ANTIMATTER` within `[0, max_seconds]`, `ADVANCE_SCALE` capped at `MAX_SCALE_LEVEL`, `BigNumber` non-negativity / no `NaN`/`INF`, and all context-blocked states) in `tests/unit/debug/test_debug_harness_controller.gd` (+ `.uid`)
- [ ] T170 [P] [US3] Extend `tests/unit/services/test_game_session_debug_contract.gd` with `execute_debug_action()` tests verifying `state_changed`, `incursion_antimatter_changed`, `debug_action_executed`, and zero `SaveStore`/`SettingsStore` calls per keypress
- [ ] T171 [P] [US3] Extend `tests/integration/test_debug_harness_isolation_and_persistence.gd` with end-to-end tests for in-memory-only debug mutations, atomic `user://saves/` persistence on `complete_incursion`/`purchase_upgrade`/`perform_prestige`, and byte-identical `user://settings.cfg`

### Implementation for User Story 3

- [ ] T172 [US3] Implement pure `RefCounted` `DebugHarnessController` (`data-model.md`: `DebugHarnessController.Action` enum and `execute()` mutations for `F2`–`F6` with `BigNumber` invariants) in `src/core/debug/debug_harness_controller.gd` (+ `.uid`)
- [ ] T173 [US3] Add `debug_action_executed` signal and `execute_debug_action(action: DebugHarnessController.Action)` in `src/services/game_session.gd` (updating `_game_state` / `_active_incursion` in memory only)
- [ ] T174 [US3] Wire `KEY_F2`–`KEY_F6` in `_input()` and discrete silent `%ConfirmationLabel` display (no audio/SFX) on `GameSession.debug_action_executed` in `src/ui/debug/debug_overlay.gd` and `src/ui/debug/DebugOverlay.tscn`
- [ ] T175 [US3] Run GUT suites for `test_debug_harness_controller.gd`, `test_game_session_debug_contract.gd`, and `test_debug_harness_isolation_and_persistence.gd`

**Checkpoint**: US3 complete — all 5 hotkeys, contextual locks, invariants, and deferred persistence verified.

---

## Phase 6: Polish & Cross-Cutting Quality Gates

**Purpose**: Verify full-repo compliance with `constitution.md` (`v1.1.0`), `quickstart.md`, and `checklists/debug-harness-review.md`.

- [ ] T176 Run full headless GUT suite: `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit`
- [ ] T177 [P] Run 100% pure-domain coverage & purity audit: `godot --headless -s tests/tools/verify_core_coverage.gd`
- [ ] T178 [P] Run static linting and formatting checks: `gdlint src/ tests/ scenes/` and `gdformat --check src/ tests/ scenes/`
- [ ] T179 Verify every new `.gd` and `.tscn` under `src/core/debug/`, `src/ui/debug/`, and `tests/` has its paired `.uid` file tracked in Git

---

## Dependencies & Execution Order

### Story Completion Order

```text
Phase 1 (Setup) ──▶ Phase 2 (Foundational) ──▶ Phase 3 (US1: P1 MVP) ──▶ Phase 4 (US2: P2) ──▶ Phase 5 (US3: P3) ──▶ Phase 6 (Polish & Gates)
```

- **Phase 1 & Phase 2** block all User Stories.
- **US1 (P1)** establishes `ENABLE_DEBUG_TOOLS`, modal tracking, and conditional mounting in `Main.tscn`; **US2** and **US3** build on this facade.
- **US2 (P2)** establishes `DebugTelemetrySnapshot` and `DebugOverlay.tscn` visibility (`F1`/`~`); **US3** requires the visible panel (`panel_visible == true`) and `DebugOverlay` input/confirmation wiring.

### Parallel Execution Examples

- **Phase 2**: `T150` and `T151` can be authored in parallel; `T152` and `T153` can be implemented in parallel once their tests fail.
- **Phase 3 (US1)**: `T156` and `T157` can be authored in parallel; `T159` (`main_menu.gd`) can be implemented in parallel with `T158` (`game_session.gd`) once `set_modal_active` signature is locked.
- **Phase 4 (US2)**: `T162` and `T163` can be authored in parallel.
- **Phase 5 (US3)**: `T169`, `T170`, and `T171` can all be authored in parallel before `T172`–`T174`.
- **Phase 6**: `T177` and `T178` can run in parallel after `T176`.

## Implementation Strategy

1. **MVP First (Phases 1–3 / US1)**: Deliver compile-time isolation (`ENABLE_DEBUG_TOOLS = false` by default) and post-boot conditional mounting first so commercial builds remain untouched.
2. **Incremental Delivery (Phase 4 / US2 → Phase 5 / US3)**: Add live 60 FPS telemetry HUD (`F1`/`~`) next, then deterministic resource/antimatter/scale hotkeys (`F2`–`F6`) with strict TDD and 100% pure-core coverage at every step.
