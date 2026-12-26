---

description: "Dependency-ordered, TDD-first task list for Feature 007a: Progresión de Chatarra (M.I.) y Evolución de Escala del OVNI"
---

# Tasks: Progresión de Chatarra (M.I.) y Evolución de Escala del OVNI en Tiempo Real (007a)

**Input**: Design documents from `specs/007a-scrap-scale-progression/`  
**Prerequisites**: [plan.md](./plan.md), [spec.md](./spec.md), [research.md](./research.md), [data-model.md](./data-model.md), [contracts/](./contracts/), [quickstart.md](./quickstart.md)

**Tests**: Strict TDD (Red → Green → Refactor) is mandatory per `.specify/memory/constitution.md` §III, with 100% unit test coverage in `src/core/` verified by `tests/tools/verify_core_coverage.gd`.

**Organization**: Tasks are grouped by User Story (`[US1]`–`[US4]`) so each increment is independently testable. Every new `.gd` or `.tres` file MUST be paired with its `.uid` in the same atomic commit.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies on incomplete tasks)
- **[Story]**: User story label (`[US1]`, `[US2]`, `[US3]`, `[US4]`) — omitted in Setup, Foundational, and Polish phases

---

## Phase 1: Setup (Shared Definitions & Catalog Resources)

**Purpose**: Establish immutable static catalog definitions and verify clean baseline before domain extensions.

- [x] T180 Verify clean headless GUT suite and `verify_core_coverage.gd` baseline on branch `007a-scrap-scale-progression` via `tests/tools/verify_core_coverage.gd`
- [x] T181 [P] Extend `src/data/entity_species_definition.gd` with immutable inorganic fields (`kind`, `mass_category`, `scale_tier`, `scrap_base`, `effective_mass`, `is_static_ground`) per `data-model.md` (`EntitySpeciesConfig.kind`, `EntitySpeciesConfig.mass_category`, `EntitySpeciesConfig.scale_tier`, `EntitySpeciesConfig.scrap_base`, `EntitySpeciesConfig.effective_mass`, `EntitySpeciesConfig.is_static_ground`)
- [x] T182 [P] Create immutable `InorganicZoneCatalog` resource script in `src/data/inorganic_zone_catalog.gd` (with paired `.uid`) and static `.tres` catalogs for Zones 1–4 per `contracts/inorganic_catalog_schema.md`

---

## Phase 2: Foundational (Blocking Core Prerequisites)

**Purpose**: Extend shared pure-core value objects and economy modifiers required by all four user stories.

**⚠️ CRITICAL**: No user story work can begin until this phase is complete.

- [x] T183 Write GUT unit tests first for inorganic `EntitySpeciesConfig` fields and `BigNumber` validation in `tests/unit/simulation/test_terrain_entity_state.gd`
- [x] T184 [P] Write GUT unit tests first for active inorganic bonus, Chassis scale cap, and Population Density modifiers in `tests/unit/economy/test_mothership_upgrade_effects.gd`
- [x] T185 Extend `src/core/simulation/entity_species_config.gd` with `EntityKind`, `MassCategory`, and constrained fields (`EntitySpeciesConfig.kind`, `EntitySpeciesConfig.mass_category`, `EntitySpeciesConfig.scale_tier`, `EntitySpeciesConfig.scrap_base`, `EntitySpeciesConfig.effective_mass`, `EntitySpeciesConfig.is_static_ground` per `data-model.md`)
- [x] T186 [P] Extend `src/core/economy/mothership_upgrade_effects.gd` to expose active inorganic scrap multiplier, Chassis enabled scale cap, and Population Density modifier

**Checkpoint**: Foundation ready — user story phases can now proceed in priority order.

---

## Phase 3: User Story 1 - Generación balanceada de objetos metálicos y rocosos por zona/escala (Priority: P1) 🎯 MVP

**Goal**: Populate 2.5D incursions with static inorganic objects in a strict `15%–25%` ratio, `1.8x–2.5x` mass, simultaneous cap, frame-rate-independent non-overlapping respawn, Pause/modal freeze, and stop on incursion end.

**Independent Test**: Run `test_inorganic_spawn_controller.gd` and verify Zone 1 spawns stay strictly within `15%–25%` (with and without Population Density), never exceed `max_simultaneous`, respawn without overlap after capture, freeze in Pause/modal, and stop when incursion ends.

### Tests for User Story 1 (TDD — Write First) ⚠️

- [x] T187 [P] [US1] Write GUT unit tests in `tests/unit/simulation/test_inorganic_spawn_controller.gd` covering `15%–25%` ratio (with/without Population Density), `max_simultaneous` cap (no spawn debt), non-overlap placement, Pause/modal timer freeze, stop on incursion end, and Zones 1–4 catalog loading

### Implementation for User Story 1

- [x] T188 [US1] Implement pure `InorganicSpawnController` (`RefCounted`) in `src/core/simulation/inorganic_spawn_controller.gd` (with paired `.uid`) enforcing `InorganicSpawnController.zone_id`, `InorganicSpawnController.min_ratio`, `InorganicSpawnController.max_ratio`, `InorganicSpawnController.max_simultaneous`, `InorganicSpawnController.respawn_interval_seconds`, `InorganicSpawnController.respawn_timer`, and `InorganicSpawnController.active_inorganic_count` per `data-model.md`
- [x] T189 [US1] Integrate `InorganicSpawnController` lifecycle (init, tick, Pause/modal freeze, capture slot release, stop on finish) into `src/core/simulation/incursion_session.gd`
- [x] T190 [US1] Render Zone 1 static inorganic objects on the playable Z-layer (outside visible edge or smooth fade-in) in `src/ui/incursion/incursion_zone_1.gd`

**Checkpoint**: User Story 1 is independently functional and testable (MVP).

---

## Phase 4: User Story 2 - Elevación pesada de objetos metálicos en su capa de profundidad Z (Priority: P1)

**Goal**: Evaluate per-object weight in `BigNumber` (`<= 1.0` lifts; `> 1.0` stays anchored with overload vibration/sparks without blocking lighter entities), lift with heavy-inertia sway on playable Z-layer, cap magnetic tension SFX at `3` voices (*drop-new* above `10 px`), fall with accelerated gravity and dry impact (`0 M.I.`) on early release, and freeze cleanly in Pause.

**Independent Test**: Run `test_abduction_loop_controller.gd` and `test_abduction_polyphony_tracker.gd` verifying exact `1.0` vs `1.0001` boundary, mixed beam (light lifts while heavy overloads), `3`-voice magnetic tension cap, early release fall with `0 M.I.`, Pause freeze, and `< 2%` delta equivalence between 30 FPS and 144 FPS.

### Tests for User Story 2 (TDD — Write First) ⚠️

- [x] T191 [P] [US2] Extend `tests/unit/simulation/test_abduction_polyphony_tracker.gd` with GUT tests for independent `3`-voice magnetic tension channel (*drop-new* above `10 px`) and `3`-voice metallic impact channel
- [x] T192 [P] [US2] Extend `tests/unit/simulation/test_abduction_loop_controller.gd` with GUT tests for exact `BigNumber` weight boundary (`1.0` lifts vs `1.0001` anchored), mixed beam (light lifts + heavy overloaded), heavy-inertia sway (`visual_scale == Vector2.ONE`), early release fall (`0 M.I.`, immediate audio cut), Pause freeze, and 30 FPS vs 144 FPS equivalence

### Implementation for User Story 2

- [x] T193 [P] [US2] Extend `src/core/simulation/abduction_polyphony_tracker.gd` with independent `3`-voice magnetic tension (*drop-new*) and `3`-voice metallic impact channels
- [x] T194 [P] [US2] Extend `src/core/simulation/terrain_entity_state.gd`, `src/core/simulation/tractor_beam_state.gd`, and `src/core/simulation/abduction_frame_events.gd` for inorganic `CycleState` transitions (`data-model.md` §1.2), mixed-beam overload flag, and magnetic tension/landing events
- [x] T195 [US2] Extend `src/core/simulation/abduction_loop_controller.gd` with individual `BigNumber` weight evaluation, heavy vertical ascent, heavy-inertia angular sway, accelerated gravity fall, immediate tension audio stop, and Pause freeze
- [x] T196 [US2] Wire heavy sway (no elastic stretch), overload vibration/sparks, playable Z-layer ordering, magnetic tension SFX, and dry landing SFX in `src/ui/incursion/incursion_zone_1.gd`

**Checkpoint**: User Stories 1 and 2 work independently and together.

---

## Phase 5: User Story 3 - Procesamiento metálico en compuerta, impacto visual/sonoro y acreditación de Chatarra (Priority: P1)

**Goal**: Process inorganic objects at the lower gate, credit `base_scrap * active_inorganic_bonuses` in `BigNumber`, reset organic Pure Streak to `1.0x` without Antimatter regen, emit formatted floating Scrap popups, hull vibration, mass-scaled damped screen shake (frozen in Pause), orange/yellow incandescent sparks (independent of Satirical Gore Mode), and pitch-varied metallic crusher SFX (`<= 3` voices).

**Independent Test**: Run `test_abduction_loop_controller.gd` and `test_incursion_session.gd` verifying exact `BigNumber` Scrap crediting, Pure Streak reset to `1.0x` without Antimatter regen, `3`-voice metallic impact polyphony, mass-scaled shake freeze in Pause, and `NaN`/`INF`/negative protection.

### Tests for User Story 3 (TDD — Write First) ⚠️

- [x] T197 [P] [US3] Extend `tests/unit/simulation/test_abduction_loop_controller.gd` and `tests/unit/simulation/test_incursion_session.gd` with GUT tests for inorganic gate reward (`base_scrap * active_inorganic_bonuses`), Pure Streak reset to `1.0x` (no Antimatter regen), simultaneous burst captures, mass-scaled damped shake (Pause freeze), and `NaN`/`INF`/negative sanitization

### Implementation for User Story 3

- [x] T198 [US3] Extend gate capture processing in `src/core/simulation/abduction_loop_controller.gd` and `src/core/simulation/incursion_session.gd` to credit `pending_scrap`, reset organic Pure Streak to `1.0x` without Antimatter regen, update damped mass-scaled shake state, and emit metallic impact + floating Scrap popup events
- [x] T199 [US3] Wire formatted floating Scrap popup (`+15`, `+120`, `+2.5K`), hull vibration, damped screen shake, orange/yellow incandescent sparks (independent of Satirical Gore Mode), and pitch-varied metallic crusher SFX in `src/ui/incursion/incursion_zone_1.gd`

**Checkpoint**: Complete inorganic collection loop (spawn → lift → gate credit → streak reset → feedback) is functional.

---

## Phase 6: User Story 4 - Evolución automática de Escala del OVNI y bloqueo del piso mínimo irreversible (Priority: P1)

**Goal**: Evaluate `effective_scrap = banked_scrap + pending_scrap` in real time against configurable scale thresholds (`400`, `4.000`, `40.000` M.I.), auto-trigger `0.6 s` smooth evolution (supporting multi-scale jumps and Pause freeze), immediately reclassify lower-scale threats as abducible prey, atomically persist monotonic `scale_level` and `irreversible_scrap_floor`, enforce normal vs `ABORTO_EMERGENCIA` liquidation, and update the incursion HUD in real time.

**Independent Test**: Run `test_scale_progression_config.gd`, `test_scale_evolution_transition.gd`, `test_incursion_session.gd`, `test_game_state.gd`, and `test_game_session_contract.gd` verifying single & multi-scale jumps, `0.6 s` Pause-freezable interpolation, threat reclassification, atomic persistence, monotonic irreversibility across Mothership spending/damage/Emergency Abort, and reset on New Game / Prestige.

### Tests for User Story 4 (TDD — Write First) ⚠️

- [x] T200 [P] [US4] Write GUT unit tests in `tests/unit/simulation/test_scale_progression_config.gd` covering default thresholds (`400`, `4.000`, `40.000` M.I.), Chassis scale gating, and multi-scale target resolution
- [x] T201 [P] [US4] Write GUT unit tests in `tests/unit/simulation/test_scale_evolution_transition.gd` covering `0.6 s` interpolation, multi-scale jumps, Pause freeze/resume, and 30 FPS vs 144 FPS equivalence (`< 2%`)
- [x] T202 [P] [US4] Extend `tests/unit/simulation/test_game_state.gd` and `tests/unit/simulation/test_incursion_session.gd` with GUT tests for `FinishReason.ABORTO_EMERGENCIA` vs normal liquidation, monotonic `scale_level`/`irreversible_scrap_floor`, immediate threat reclassification (`contracts/threat_reclassification.md`), and New Game / Prestige reset
- [x] T203 [P] [US4] Extend `tests/unit/services/test_game_session_contract.gd` with contract tests for `contracts/game_session_scrap_scale.md` signals, `abort_incursion_emergency()`, and immediate atomic save on scale crossing

### Implementation for User Story 4

- [x] T204 [P] [US4] Implement `ScaleProgressionConfig` (`RefCounted`) in `src/core/simulation/scale_progression_config.gd` (with paired `.uid`) defining per-scale thresholds (`400`, `4.000`, `40.000` M.I.) and interpolated parameters (`ScaleProgressionConfig.ufo_visual_scale`, `ScaleProgressionConfig.beam_width_mult`, `ScaleProgressionConfig.suction_capacity_mult`, `ScaleProgressionConfig.framing_scale`) per `data-model.md` §1.4
- [x] T205 [P] [US4] Implement `ScaleEvolutionTransition` (`RefCounted`) in `src/core/simulation/scale_evolution_transition.gd` (with paired `.uid`) enforcing `ScaleEvolutionTransition.DURATION_SECONDS`, `ScaleEvolutionTransition.is_active`, `ScaleEvolutionTransition.from_scale`, `ScaleEvolutionTransition.to_scale`, `ScaleEvolutionTransition.elapsed_seconds`, and `ScaleEvolutionTransition.progress` per `data-model.md` §1.5
- [x] T206 [US4] Extend `src/core/simulation/game_state.gd` and `src/core/simulation/incursion_session.gd` with `FinishReason.ABORTO_EMERGENCIA`, real-time `effective_scrap` threshold evaluation, `ScaleEvolutionTransition` stepping, immediate threat reclassification (`contracts/threat_reclassification.md`), and monotonic `GameState.scale_level` / `GameState.irreversible_scrap_floor` / `GameState.scrap` updates per `data-model.md` §1.6
- [x] T207 [US4] Extend `src/services/game_session.gd` with typed signals (`scrap_collected`, `scale_evolution_started`, `scale_evolution_progressed`, `scale_evolution_completed`, `incursion_hud_scrap_updated`), `abort_incursion_emergency()`, and immediate atomic `SaveStore` persistence on scale crossing per `contracts/game_session_scrap_scale.md`
- [x] T208 [P] [US4] Extend `src/ui/incursion/incursion_hud.gd` to display pending round Scrap (M.I.), current Scale level, and compact progress bar/indicator toward the next enabled threshold using `effective_scrap`
- [x] T209 [US4] Extend `src/ui/incursion/incursion_zone_1.gd` to apply `0.6 s` interpolated UFO visual scale, tractor beam width, and proportional 2.5D camera/parallax zoom-out with energy flash and metallic expansion SFX

**Checkpoint**: All 4 P1 User Stories are complete and independently testable.

---

## Phase 7: Integration Tests, Coverage Gate & Polish

**Purpose**: Verify end-to-end persistence/liquidation cycles and enforce all constitutional quality gates.

- [x] T210 Create end-to-end headless integration test in `tests/integration/test_scrap_scale_progression_cycle.gd` verifying: (a) Scrap collection → real-time Scale evolution → atomic save → Mothership spend below threshold → next incursion preserves Scale/floor; and (b) Emergency Abort discards pending Scrap while preserving Scale/floor
- [x] T211 Run full GUT headless suite (`godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit,res://tests/integration -ginclude_subdirs -gexit`) and `tests/tools/verify_core_coverage.gd` (100% `src/core/` coverage)
- [x] T212 Run `gdlint src/ tests/` and `gdformat --check src/ tests/`, and verify all new `.gd`/`.tres` files have paired `.uid` files per `quickstart.md`
- [x] T213 Wire dynamic inorganic spawner (`configure_inorganic_spawner(catalog)`, `consume_pending_inorganic_spawns()` with non-overlapping placement & smooth fade-in, Pause freeze, and `incursion_ended` cleanup) in `src/ui/incursion/incursion_zone_1.gd` and add `test_session_inorganic_respawn_lifecycle_cap_pause_and_finish` in `tests/unit/simulation/test_inorganic_spawn_controller.gd` (FR-004, FR-005, FR-006)

---

## Dependencies & Execution Order

### Phase Dependencies
- **Phase 1 (Setup)** → **Phase 2 (Foundational)** → **Phases 3–6 (US1 → US2 → US3 → US4)** → **Phase 7 (Integration & Polish)**.
- **US1 (Phase 3)** has no dependencies on US2–US4 and serves as the standalone MVP.
- **US2 (Phase 4)** builds on US1's inorganic entities in `TerrainEntityState`.
- **US3 (Phase 5)** builds on US2's gate-arrival flow in `AbductionLoopController`.
- **US4 (Phase 6)** builds on US3's `pending_scrap` crediting to trigger real-time Scale Evolution and atomic persistence.

### Parallel Opportunities
- **Phase 1**: `T181` and `T182` run in parallel.
- **Phase 2**: `T183` + `T184` (tests) in parallel, then `T185` + `T186` (impl) in parallel.
- **Phase 4 (US2)**: `T191` + `T192` (tests) in parallel; `T193` + `T194` (core) in parallel.
- **Phase 6 (US4)**: `T200` + `T201` + `T202` + `T203` (tests) in parallel; `T204` + `T205` (new core classes) in parallel; `T208` (HUD) can run in parallel with `T209` (Zone 1).

## Implementation Strategy
- **MVP First**: Complete Phases 1–3 (`T180`–`T190`) to deliver balanced inorganic spawning in Zone 1 with 100% core test coverage.
- **Incremental Delivery**: Deliver US2 (heavy lifting & overload), US3 (gate crediting & Pure Streak reset), and US4 (real-time 0.6 s Scale Evolution & irreversible floor) as atomic, test-first increments on branch `007a-scrap-scale-progression`.
