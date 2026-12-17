# Tasks: Cámara Dinámica 2.5D y Reescalado Proporcional del OVNI, Rayo Tractor y Entorno

**Input**: Design documents from `/specs/008-dynamic-camera-ufo-scaling/`
**Prerequisites**: `plan.md` (required), `spec.md` (required for user stories), `research.md`, `data-model.md`, `contracts/core_simulation_contracts.md`, `contracts/facade_and_presentation_contracts.md`, `quickstart.md`

**Tests**: Strict TDD (`Red → Green → Refactor`) is MANDATORY per `.specify/memory/constitution.md` (§III) and feature requirements. Pure domain GUT unit tests in `tests/unit/simulation/` and contract tests in `tests/unit/services/` MUST be written and observed failing before implementing or modifying `src/core/simulation/`, `src/services/game_session.gd`, or presentation scenes.

**Organization**: Tasks are grouped by User Story (`US1`–`US5`) to enable independent implementation and testing, preceded by Setup and Foundational phases.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies on incomplete tasks)
- **[Story]**: User story label (`[US1]`–`[US5]`) for user story phases only
- Every task includes exact repository file paths

---

## Phase 1: Setup (Branch Guardrails & Baseline Verification)

**Purpose**: Verify branch isolation, `.uid` hygiene, and baseline test/lint health on `008-dynamic-camera-ufo-scaling` without modifying `project.godot` or `scenes/main/Main.tscn`.

- [x] T001 Verify active branch is `008-dynamic-camera-ufo-scaling` and confirm `project.godot` and `scenes/main/Main.tscn` have no uncommitted or unplanned edits
- [x] T002 Run baseline headless GUT suites (`tests/unit`, `tests/integration`), `tests/unit/setup/test_verify_core_coverage.gd` (`tests/tools/verify_core_coverage.gd`), `gdlint src/ tests/`, and `gdformat --check src/ tests/`

---

## Phase 2: Foundational (Pure Domain Scale Config & Transition Engine)

**Purpose**: Core `RefCounted` simulation infrastructure blocking all user stories (`US1`–`US5`): `ScaleProgressionConfig` (with `drone_scale_mult`, monotonic validation, `NaN`/`INF`/negative sanitization) and `ScaleEvolutionTransition` (`1.0 s` default `[0.8, 1.2] s`, mid-transition re-anchoring, exact Pause freeze, `30` vs `144 FPS` invariance, `MAX_FRAME_DELTA` clamping).

**⚠️ CRITICAL**: No User Story work can begin until this phase is complete and passing headless GUT + `gdlint`/`gdformat`.

### Tests for Foundational Phase (Red) ⚠️

> **NOTE: Write these tests FIRST and verify they FAIL before implementation.**

- [x] T003 [P] Write failing GUT unit tests in `tests/unit/simulation/test_scale_progression_config.gd` covering `drone_scale_mult`, strict monotonicity across `Escala 1..4`, `is_valid()`, and `NaN`/`INF`/negative sanitization
- [x] T004 [P] Write failing GUT unit tests in `tests/unit/simulation/test_scale_evolution_transition.gd` covering `1.0 s` default duration, `[0.8, 1.2] s` clamping, multi-threshold jump, smooth mid-transition re-anchoring (`reanchored == true`, continuous `current_factors`), exact Pause freeze/resume, `30` vs `144 FPS` (`< 2%` deviation), `MAX_FRAME_DELTA` spike clamping, and `snap_to_scale`

### Implementation for Foundational Phase (Green → Refactor)

- [x] T005 Update `ScaleProgressionConfig` in `src/core/simulation/scale_progression_config.gd` citing `data-model.md` (`ScaleProgressionConfig.MIN_SCALE`, `ScaleProgressionConfig.MAX_SCALE`, `ScaleProgressionConfig.thresholds`, `ScaleProgressionConfig.framing_scale`, `ScaleProgressionConfig.ufo_visual_scale`, `ScaleProgressionConfig.beam_width_mult`, `ScaleProgressionConfig.suction_capacity_mult`, `ScaleProgressionConfig.drone_scale_mult`) with `is_valid()` and finite positive sanitization
- [x] T006 Update `ScaleEvolutionTransition` and `ScaleFactors` (`RefCounted`) in `src/core/simulation/scale_evolution_transition.gd` citing `data-model.md` (`ScaleEvolutionTransition.DEFAULT_DURATION_SECONDS`, `ScaleEvolutionTransition.MIN_DURATION_SECONDS`, `ScaleEvolutionTransition.MAX_DURATION_SECONDS`, `ScaleEvolutionTransition.duration_seconds`, `ScaleEvolutionTransition.is_active`, `ScaleEvolutionTransition.from_scale`, `ScaleEvolutionTransition.to_scale`, `ScaleEvolutionTransition.elapsed_seconds`, `ScaleEvolutionTransition.progress`, `ScaleEvolutionTransition.start_factors`, `ScaleEvolutionTransition.target_factors`, `ScaleEvolutionTransition.current_factors`) with zero `Node`/`SceneTree`/Autoload dependencies
- [x] T007 Run foundational GUT tests (`test_scale_progression_config.gd`, `test_scale_evolution_transition.gd`), `gdlint`, and `gdformat --check`, then commit atomically on `008-dynamic-camera-ufo-scaling` using Conventional Commits

**Checkpoint**: Foundation ready — `ScaleProgressionConfig` and `ScaleEvolutionTransition` pass 100% headless GUT; User Story phases `US1`–`US5` can now proceed.

---

## Phase 3: User Story 1 - Transición fluida de alejamiento de encuadre 2.5D y capas paralaje (Priority: P1) 🎯 MVP

**Goal**: Deliver automatic, frame-rate-independent `1.0 s` 2.5D camera zoom-out anchored to the ground horizon, seamless parallax tiling across `Escala 1..4`, `GameSession` typed transition signals (`start`, `reanchor`, `progress`, `complete`), and reactive hull flash + ascending SFX (cleanly restarted on re-anchoring without overlapping voices).

**Independent Test**: Cross an enabled scale threshold in `Escala 1`, `2`, or `3` during an active incursion; verify immediate scale & irreversible floor update, `CameraFramingPolicy` ground-anchored zoom `1.0 / framing_scale`, `HorizontalTiler` coverage, `GameSession` signals, and clean flash/SFX playback without overlapping voices.

### Tests for User Story 1 (Red) ⚠️

- [x] T008 [P] [US1] Write failing GUT unit tests in `tests/unit/simulation/test_camera_framing_policy.gd` (create paired `tests/unit/simulation/test_camera_framing_policy.gd.uid`) covering `zoom = 1.0 / framing_scale`, ground-horizon vertical anchor invariance, horizontal deadzone follow, `world_bounded` clamping, and `NaN`/`INF` sanitization
- [x] T009 [P] [US1] Expand failing GUT unit tests in `tests/unit/simulation/test_horizontal_tiler.gd` for dynamic `half_view = (viewport_size.x * 0.5) * framing_scale` across `Escala 1..4`
- [x] T010 [P] [US1] Write failing facade contract tests in `tests/unit/services/test_game_session_contract.gd` for typed signals `scale_evolution_started`, `scale_evolution_reanchored`, `scale_evolution_progressed`, and `scale_evolution_completed`

### Implementation for User Story 1 (Green → Refactor)

- [x] T011 [US1] Create `CameraFramingPolicy` and `FramingResult` (`RefCounted`) in `src/core/simulation/camera_framing_policy.gd` (create paired `src/core/simulation/camera_framing_policy.gd.uid`) citing `data-model.md` (`CameraFramingPolicy.viewport_size`, `CameraFramingPolicy.ground_y`, `CameraFramingPolicy.world_min_x`, `CameraFramingPolicy.world_max_x`, `CameraFramingPolicy.world_min_y`, `CameraFramingPolicy.world_max_y`, `CameraFramingPolicy.world_bounded`)
- [x] T012 [US1] Update `src/core/simulation/horizontal_tiler.gd` to support seamless horizontal tiling with scaled `half_view` across `Escala 1..4`
- [x] T013 [US1] Update `src/services/game_session.gd` to emit typed signals `scale_evolution_started`, `scale_evolution_reanchored`, `scale_evolution_progressed`, and `scale_evolution_completed` from `IncursionSession` scale transition events
- [x] T014 [US1] Wire `CameraFramingPolicy`, `HorizontalTiler` (`half_view` scaled by `framing_scale`), clean 2.5D parallax `z_index` ordering, delta-driven `modulate` hull energy flash on `_ufo_hull_sprite`, and dedicated `AudioStreamPlayer` procedural ascending `AudioStreamWAV` on `GameSession.BUS_SFX` (cleanly restarted on `scale_evolution_reanchored` without overlapping voices or colliding with `_tractor_beam_sfx`) in `src/ui/incursion/incursion_zone_1.gd`
- [ ] T015 [US1] Verify US1 GUT tests, `gdlint`, and `gdformat --check`, and commit all new/modified `.gd` and paired `.uid` files atomically on `008-dynamic-camera-ufo-scaling`

**Checkpoint**: User Story 1 (MVP) is fully functional and independently testable.

---

## Phase 4: User Story 2 - Reescalado proporcional del OVNI, rayo tractor y profundidad 2.5D del entorno (Priority: P1)

**Goal**: Synchronize UFO hull visual scaling, tractor beam hatch origin, and ground-touching vertical reach frame-by-frame with 2.5D camera framing while terrain entities retain their intrinsic world-space dimensions.

**Independent Test**: Trigger a scale transition with the tractor beam active and inactive; verify `hatch_local_offset` tracks the scaled UFO hatch, `ground_contact_point.y == ground_y` at all altitudes and tilt angles, and terrain entities keep intrinsic world scale with clean 2.5D depth ordering.

### Tests for User Story 2 (Red) ⚠️

- [x] T016 [P] [US2] Expand failing GUT unit tests in `tests/unit/simulation/test_tractor_beam_state.gd` covering scaled `hatch_local_offset`, `effective_vertical_reach` reaching `ground_y` from `Escala 4` ceiling, `ground_contact_point.y == ground_y` across tilt angles, and `NaN`/`INF`/negative sanitization

### Implementation for User Story 2 (Green → Refactor)

- [x] T017 [US2] Update `src/core/simulation/tractor_beam_state.gd` implementing `apply_scale_factors(...)` citing `data-model.md` (`TractorBeamState.hatch_local_offset`, `TractorBeamState.effective_vertical_reach`, `TractorBeamState.ground_contact_point`)
- [x] T018 [US2] Wire frame-synchronized UFO hull visual scaling (`ufo_visual_scale`), tractor beam polygon/ring geometry, and invariant world-space entity scaling + 2.5D `z_index` layering in `src/ui/incursion/incursion_zone_1.gd`
- [x] T019 [US2] Verify US2 GUT tests, `gdlint`, and `gdformat --check`, and commit atomically on `008-dynamic-camera-ufo-scaling`

**Checkpoint**: User Stories 1 and 2 work together cleanly and remain independently verifiable.

---

## Phase 5: User Story 3 - Continuidad de navegación, límites aéreos y control durante la transición (Priority: P1)

**Goal**: Keep navigable airspace bounds, UFO flight speed/acceleration, and mouse-to-world pointer projection continuously synchronized and frame-rate independent throughout `1.0 s` scale transitions.

**Independent Test**: Maneuver continuously with mouse and keyboard during the `1.0 s` transition and near stage edges; verify airspace bounds scale with `framing_scale` and `ufo_visual_scale`, UFO speed scales proportionally (`< 2%` deviation `30` vs `144 FPS`), and cursor-to-world projection stays synced without jumps.

### Tests for User Story 3 (Red) ⚠️

- [x] T020 [P] [US3] Expand failing GUT unit tests in `tests/unit/simulation/test_safe_airspace_bounds.gd` covering `visible_size = viewport * framing_scale`, scaled `min_y` ceiling, `max_y` hull clearance with `ufo_visual_scale`, and world-edge clamping
- [x] T021 [P] [US3] Expand failing GUT unit tests in `tests/unit/simulation/test_ufo_flight_state.gd` covering proportional speed/accel/decel with `framing_scale`, `MAX_FRAME_DELTA` clamping, and `30` vs `144 FPS` equivalence (`< 2%` deviation)
- [x] T022 [P] [US3] Add failing `screen_to_world(...)` unit tests during mid-transition zoom expansion in `tests/unit/simulation/test_camera_framing_policy.gd`

### Implementation for User Story 3 (Green → Refactor)

- [x] T023 [US3] Fix and extend `SafeAirspaceBounds.from_viewport(...)` in `src/core/simulation/safe_airspace_bounds.gd` citing `data-model.md` (`SafeAirspaceBounds.min_x`, `SafeAirspaceBounds.max_x`, `SafeAirspaceBounds.min_y`, `SafeAirspaceBounds.max_y`, `SafeAirspaceBounds.ground_y`)
- [x] T024 [US3] Update `UfoFlightState` in `src/core/simulation/ufo_flight_state.gd` to scale movement physics proportionally with `framing_scale` and clamp `dt` with `SimulationEngine.MAX_FRAME_DELTA`
- [x] T025 [US3] Implement `screen_to_world(...)` in `src/core/simulation/camera_framing_policy.gd` and wire per-frame pointer projection and proportional airspace bounds into `src/ui/incursion/incursion_zone_1.gd`
- [x] T026 [US3] Verify US3 GUT tests, `gdlint`, and `gdformat --check`, and commit atomically on `008-dynamic-camera-ufo-scaling`

**Checkpoint**: User Story 3 navigation, bounds, and pointer projection are verified independently.

---

## Phase 6: User Story 4 - Contrato multiplicativo con mejoras, peso relativo y consistencia de catálogos por ronda (Priority: P1)

**Goal**: Compute beam width multiplicatively (`base * beam_width_mult * upgrade_width_mult`) without mutating Mothership `upgrade_levels`, expose read-only `drone_scale_mult` contract on `GameSession`, reduce relative weight of prior-scale entities, reclassify threats immediately, and prevent Zone 2 catalog mixing mid-round.

**Independent Test**: Evolve `Escala 1 → 2` mid-round in Zone 1 with Mothership upgrades; verify multiplicative beam width, unchanged `upgrade_levels`, `get_active_drone_scale_mult()`, threat-to-prey reclassification, zero Zone 2 entities spawned in that round, and Zone 2 unlocked for next deployment.

### Tests for User Story 4 (Red) ⚠️

- [x] T027 [P] [US4] Expand failing GUT unit tests in `tests/unit/simulation/test_tractor_beam_state.gd` for multiplicative `effective_width = base_width * beam_width_mult * upgrade_width_mult` and reduced relative weight traction (`suction_capacity_mult` / entity mass in `AbductionLoopController`) on prior-scale entities
- [x] T028 [P] [US4] Expand failing GUT unit tests in `tests/unit/simulation/test_incursion_session.gd` for mid-round evolution threat reclassification (`on_scale_level_changed`), Zone 1/Zone 2 catalog isolation, and preserving `GameState.upgrade_levels`
- [x] T029 [P] [US4] Expand failing facade contract tests in `tests/unit/services/test_game_session_contract.gd` for read-only getters `get_current_scale_level()`, `get_active_scale_factors()`, `get_active_drone_scale_mult()`, `get_effective_beam_width()`, and `get_effective_suction_capacity_mult()`

### Implementation for User Story 4 (Green → Refactor)

- [x] T030 [US4] Implement multiplicative `effective_width` calculation in `src/core/simulation/tractor_beam_state.gd` citing `data-model.md` (`TractorBeamState.effective_width`, `GameState.upgrade_levels`)
- [x] T031 [US4] Update `src/core/simulation/incursion_session.gd` to enforce mid-round Zone 1/Zone 2 catalog isolation, immediate threat-to-prey reclassification, and next-zone unlock in `GameState` without mutating `upgrade_levels`
- [x] T032 [US4] Expose read-only multiplicative contract getters in `src/services/game_session.gd` and ensure `src/ui/incursion/incursion_zone_1.gd` updates reclassified entities cleanly without spawning Zone 2 entities mid-round
- [ ] T033 [US4] Verify US4 GUT tests, `gdlint`, and `gdformat --check`, and commit atomically on `008-dynamic-camera-ufo-scaling`

**Checkpoint**: User Story 4 multiplicative contracts and Zone 1/Zone 2 catalog isolation are verified independently.

---

## Phase 7: User Story 5 - Persistencia atómica, rejugabilidad de zonas, Pausa, tope de Escala 4 y reinicio de ciclo (Priority: P1)

**Goal**: Ensure atomic `SaveStore` persistence (`user://saves/`) isolated from `SettingsStore` (`user://settings.cfg`), direct start at active scale on Mothership & replayed zones without animation, exact Pause freeze/resume, `BigNumber` monotonicity across damage/spending/abort, clean `Escala 4` cap, and instant `Escala 1` / `1x` reset on New Game or Total Harvest (Prestige).

**Independent Test**: Execute integration cycles covering `1 → 4` progression, Zone 1 replay at `Escala 2+`, mid-transition Pause freeze/resume, damage/spend/abort monotonicity, `Escala 4` cap, atomic save/load round-trip, and New Game / Prestige reset.

### Tests for User Story 5 (Red) ⚠️

- [ ] T034 [P] [US5] Expand failing GUT unit tests in `tests/unit/simulation/test_game_state.gd` covering `scale_level` bounds `1..4`, `BigNumber` monotonicity of `irreversible_scrap_floor` after damage/spending/abort, `Escala 4` cap, and `create_new_game()` / `apply_prestige_reset()` restoration to `Escala 1` / `0`
- [ ] T035 [P] [US5] Expand failing GUT unit tests in `tests/unit/simulation/test_incursion_session.gd` covering direct start in `Escala 2+` (`is_active == false`, `framing_scale` snapped) and `Escala 4` cap without duplicate transitions
- [ ] T036 [P] [US5] Expand failing integration tests in `tests/integration/test_scrap_scale_progression_cycle.gd` covering full `1 → 4` progression, Zone 1 replay at `Escala 2+`, mid-transition Pause freeze/resume, atomic `SaveStore` round-trip (`user://saves/`) without modifying `SettingsStore` (`user://settings.cfg`), and `MockPlatformBackend` execution
- [ ] T037 [P] [US5] Expand failing integration tests in `tests/integration/test_prestige_reset_cycle.gd` covering instant restoration to `Escala 1`, `irreversible_scrap_floor = 0`, and `framing_scale = 1.0` on New Game and Total Harvest (Prestige)

### Implementation for User Story 5 (Green → Refactor)

- [ ] T038 [US5] Update `src/core/simulation/game_state.gd` citing `data-model.md` (`GameState.scale_level`, `GameState.irreversible_scrap_floor`, `GameState.upgrade_levels`) to lower `MAX_SCALE_LEVEL` to `4`, enforce `[1, 4]` bounds, `BigNumber` monotonicity, and clean New Game / Prestige reset
- [ ] T039 [US5] Update `src/core/simulation/incursion_session.gd` for direct `snap_to_scale` initialization when deploying at `Escala 2+`, `Escala 4` cap enforcement, and Pause propagation
- [ ] T040 [US5] Update `src/services/game_session.gd` to preserve atomic `SaveStore` persistence (`user://saves/`) of `scale_level` and `irreversible_scrap_floor` without touching `SettingsStore` (`user://settings.cfg`), and instant scale reset on New Game / Prestige
- [ ] T041 [US5] Update `src/ui/mothership/mothership.gd` (pure UI `Control` reflecting `GameSession.get_current_scale_level()` and `GameSession.get_active_scale_factors()` without transition animation) and `src/ui/incursion/incursion_zone_1.gd` so replayed Zone 1 starts directly in active 2.5D framing without transition animation, and `incursion_pause_changed` freezes/resumes transition, delta-driven hull flash, and dedicated evolution SFX (`stream_paused`) at the exact instant
- [ ] T042 [US5] Verify US5 unit and integration GUT tests, `gdlint`, and `gdformat --check`, and commit atomically on `008-dynamic-camera-ufo-scaling`

**Checkpoint**: All 5 User Stories (`US1`–`US5`) are complete, persisted atomically, and independently verified.

---

## Phase 8: Polish & Cross-Cutting Verification

**Purpose**: Final constitution compliance gate, 100% `src/core/` coverage verification, full headless GUT run, static checks, and `.uid` / Git hygiene audit.

- [ ] T043 Run core coverage verification via `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://tests/unit/setup/test_verify_core_coverage.gd -gexit` (backed by `tests/tools/verify_core_coverage.gd`) and confirm 100% coverage of `src/core/`
- [ ] T044 Run full headless GUT unit and integration suites (`tests/unit`, `tests/integration`) under `MockPlatformBackend` and verify zero strict-typing errors or warnings
- [ ] T045 Run `gdlint src/ tests/` and `gdformat --check src/ tests/` across all modified and created files
- [ ] T046 Audit `git status` and `git diff` on `008-dynamic-camera-ufo-scaling` to verify every new `.gd`/`.tscn` is committed paired with its `.uid`, zero `get_node("../...")` or `Node`/`SceneTree` in `src/core/`, and `project.godot` / `scenes/main/Main.tscn` remain untouched; execute `specs/008-dynamic-camera-ufo-scaling/quickstart.md` validation

---

## Dependencies & Execution Order

### Phase Dependencies

- **Phase 1 (Setup)**: No dependencies — starts immediately.
- **Phase 2 (Foundational)**: Depends on Phase 1 — **BLOCKS** all User Stories (`US1`–`US5`).
- **Phase 3 (US1)**, **Phase 4 (US2)**, **Phase 5 (US3)**, **Phase 6 (US4)**, **Phase 7 (US5)**: All depend on Phase 2 completion.
  - Recommended sequential order for single-pair flow: `US1 → US2 → US3 → US4 → US5` (minimizes merge overlap on `src/ui/incursion/incursion_zone_1.gd` and `src/services/game_session.gd`).
  - Core domain & unit test tasks across stories can run in parallel where files do not overlap.
- **Phase 8 (Polish)**: Depends on completion of all User Stories (`US1`–`US5`).

### Within Each User Story

1. Write GUT unit / contract / integration tests first and observe failure (**Red**).
2. Implement pure `RefCounted` domain logic in `src/core/simulation/` (**Green**).
3. Update `GameSession` facade (`src/services/game_session.gd`).
4. Wire reactive presentation in `src/ui/incursion/incursion_zone_1.gd` / `src/ui/mothership/mothership.gd`.
5. Run GUT + `gdlint` + `gdformat --check` and commit paired `.gd`/`.uid` files atomically (**Refactor & Commit**).

---

## Parallel Examples

### Parallel Example: Foundational Phase

```bash
# Red tests in parallel (different files):
T003: tests/unit/simulation/test_scale_progression_config.gd
T004: tests/unit/simulation/test_scale_evolution_transition.gd
```

### Parallel Example: User Story 1

```bash
# Red tests in parallel (different files):
T008: tests/unit/simulation/test_camera_framing_policy.gd (+ .uid)
T009: tests/unit/simulation/test_horizontal_tiler.gd
T010: tests/unit/services/test_game_session_contract.gd
```

### Parallel Example: User Story 3

```bash
# Red tests in parallel (different files):
T020: tests/unit/simulation/test_safe_airspace_bounds.gd
T021: tests/unit/simulation/test_ufo_flight_state.gd
T022: tests/unit/simulation/test_camera_framing_policy.gd
```

### Parallel Example: User Story 5

```bash
# Red tests in parallel (different files):
T034: tests/unit/simulation/test_game_state.gd
T035: tests/unit/simulation/test_incursion_session.gd
T036: tests/integration/test_scrap_scale_progression_cycle.gd
T037: tests/integration/test_prestige_reset_cycle.gd
```

---

## Implementation Strategy

### MVP First (Phase 1 + Phase 2 + User Story 1)

1. Complete **Phase 1 (Setup)** and **Phase 2 (Foundational)**.
2. Complete **Phase 3 (US1)**: `CameraFramingPolicy`, `HorizontalTiler`, `GameSession` evolution signals, and reactive 2.5D zoom-out + flash/SFX in `incursion_zone_1.gd`.
3. **STOP and VALIDATE**: Run headless GUT + `gdlint` + `gdformat --check` for US1 independently.

### Incremental Delivery

1. Setup + Foundational → Core `1.0 s` re-anchoring transition ready.
2. **US1** → Fluid 2.5D camera zoom-out & parallax (MVP).
3. **US2** → Synchronized UFO hull & tractor beam scaling.
4. **US3** → Proportional airspace bounds, flight speed, and cursor projection.
5. **US4** → Multiplicative upgrades/drone contract & Zone 1/Zone 2 catalog isolation.
6. **US5** → Atomic persistence, zone replay, Pause freeze, `Escala 4` cap, and New Game/Prestige reset.
7. **Phase 8** → 100% `src/core/` coverage gate & full CI parity validation.
