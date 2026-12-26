# Tasks: Zone 1 (Garden - Micro) and Zone 2 (Farm - Small) Entity Tables, Biome Progression, and Active Threats

**Input**: Design documents from `specs/007b-zone1-zone2-entity-tables/`  
**Prerequisites**: `plan.md` (required), `spec.md` (required), `research.md`, `data-model.md`, `contracts/zone-threat-interface.md`, `quickstart.md`

**Tests**: Strict TDD (Red → Green → Refactor) is REQUIRED by `.specify/memory/constitution.md` §III, with 100% GUT unit test coverage in `src/core/`. Write unit tests FIRST and verify they FAIL before implementing production code.

**Organization**: Tasks are grouped by phase and user story (`US1`–`US4`) for independent implementation, testing, and atomic 1:1 commits directly on branch `007b-zone1-zone2-entity-tables` (pairing every new `.gd`, `.tscn`, and `.tres` file with its `.uid` file).

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies on incomplete tasks)
- **[Story]**: User story label (`[US1]`, `[US2]`, `[US3]`, `[US4]`) — used ONLY in User Story phases
- Include exact repository-relative file paths in every task

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Prepare directory structure for zone definitions and verify baseline headless GUT and lint tooling.

- [x] T213 Create `src/data/zones/` directory and verify existing headless GUT baseline passes via `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -ginclude_subdirs -gexit`
- [x] T214 [P] Verify `gdlint src/ tests/` and `gdformat --check src/ tests/` pass cleanly before making changes

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Pure `RefCounted` zone/threat/projectile models and resource schemas that all user stories depend on.

**⚠️ CRITICAL**: Complete this phase before starting User Stories 1–4.

- [x] T215 [P] Create pure `ZoneConfig` (`RefCounted`) in `src/core/simulation/zone_config.gd` (+ `.uid`) representing `zone_id`, `display_name`, `required_scale`, `framing_scale`, `parallax_profile_id`, organic/threat config arrays, and inorganic catalog reference
- [x] T216 [P] Create `ZoneDefinition` (`Resource`) in `src/data/zone_definition.gd` (+ `.uid`) with `to_config()` conversion enforcing `data-model.md` constraints (`ZoneDefinition.zone_id`, `ZoneDefinition.display_name`, `ZoneDefinition.required_scale >= 1`, `ZoneDefinition.framing_scale > 0.0`, `ZoneDefinition.parallax_profile_id`, `ZoneDefinition.organic_entries`, `ZoneDefinition.inorganic_catalog`)
- [x] T217 [P] Extend `EntitySpeciesDefinition` in `src/data/entity_species_definition.gd` and `EntitySpeciesConfig` in `src/core/simulation/entity_species_config.gd` with optional `emerges_from_terrain`, `lift_vocal_id`, `is_hostile_threat`, `threat_kind`, `reclassify_at_scale`, and `attack_damage_percent` fields
- [x] T218 [P] Create pure `ThreatState` (`RefCounted`) in `src/core/simulation/threat_state.gd` (+ `.uid`) implementing `ThreatState.threat_kind`, `ThreatState.phase` (`PATROL`, `TELEGRAPH`, `ATTACKING`, `COOLDOWN`, `PASSIVE_PREY`), `ThreatState.reclassify_at_scale`, `ThreatState.is_hostile`, and `ThreatState.attack_damage_percent` per `data-model.md`
- [x] T219 [P] Create pure `ProjectileState` (`RefCounted`) and `ThreatFrameEvents` (`RefCounted`) in `src/core/simulation/projectile_state.gd` (+ `.uid`) and `src/core/simulation/threat_frame_events.gd` (+ `.uid`) enforcing `ProjectileState.damage_percent`, `ProjectileState.remaining_lifetime`, and `ProjectileState.is_active` per `data-model.md`
- [x] T220 Write failing GUT unit tests for `ThreatController` (sub-stepped motion, hostile abduction immunity flag, Scale reclassification, and Pause freeze) in `tests/unit/simulation/test_threat_simulation.gd` (+ `.uid`)
- [x] T221 Implement `ThreatController` (`RefCounted`) in `src/core/simulation/threat_controller.gd` (+ `.uid`) with `MAX_FRAME_DELTA` bounded sub-stepping (`1/120 s`) and `clear_all()`, `reclassify_for_scale()`, and `step()` per `contracts/zone-threat-interface.md` (depends on T218, T219, T220)

**Checkpoint**: Foundation ready — `ThreatController`, `ZoneConfig`, and `ZoneDefinition` pass unit tests; user stories can now proceed.

---

## Phase 3: User Story 1 - Zone 1 (Garden / Micro) Complete Ecosystem (Priority: P1) 🎯 MVP

**Goal**: Deliver Zone 1 (Garden — Scale 1: Micro) at `1x` base framing with 2.5D parallax, 3 organic prey tiers (Ant, Beetle, Worm), light scrap (Screw, Pebble + existing 007a Rusty Nut, Crushed Can), and patrolling Cats that telegraph before parabolic leaps and reclassify into passive prey if Scale 2 (`400 M.I.`) is reached mid-incursion.

**Independent Test**: Run `tests/unit/simulation/test_threat_simulation.gd` and `tests/unit/simulation/test_zone_progression_gating.gd` headless in GUT to verify Zone 1 entity tables, `BigNumber` rewards, Cat crouch/hiss telegraph → parabolic leap, hostile abduction immunity at Scale 1, and mid-incursion Scale 2 reclassification (including cancelling active telegraphs/leaps).

### Tests for User Story 1 (Write FIRST — Red) ⚠️

- [x] T222 [P] [US1] Add failing GUT unit tests for Zone 1 organic/inorganic tables (Ant, Beetle, Worm, Screw, Pebble, Rusty Nut, Crushed Can), Pure Streak reset on scrap capture, and real-time Scale 2 evaluation in `tests/unit/simulation/test_zone_progression_gating.gd` (+ `.uid`)
- [x] T223 [P] [US1] Add failing GUT unit tests for Cat `PATROL` → `TELEGRAPH` → `LEAPING` → `COOLDOWN`, hostile abduction immunity at Scale 1, and mid-incursion Scale 2 reclassification interrupting mid-telegraph/mid-leap Cats harmlessly in `tests/unit/simulation/test_threat_simulation.gd`

### Implementation for User Story 1

- [x] T224 [P] [US1] Create Zone 1 species `.tres` assets (`beetle_garden.tres`, `worm_garden.tres`, `cat_garden.tres` + `.uid` files) in `src/data/entities/`
- [x] T225 [P] [US1] Add `scrap_pebble.tres` entry to `src/data/inorganic_catalogs/zone_1_micro_garden.tres` alongside existing 007a items (`rusty_nut`, `crushed_can`, `screw_bolt`)
- [x] T226 [US1] Create `src/data/zones/zone_1_micro_garden.tres` (+ `.uid`) referencing Zone 1 organic prey, `zone_1_micro_garden.tres` scrap catalog, and `cat_garden.tres` (`ZoneDefinition.required_scale = 1`, `ZoneDefinition.framing_scale = 1.0`) (depends on T216, T224, T225)
- [x] T227 [US1] Enforce hostile abduction immunity (`not entity.is_hostile`) in `src/core/simulation/abduction_loop_controller.gd` and implement Cat parabolic leap + Scale 2 harmless interruption/reclassification in `src/core/simulation/threat_controller.gd` (depends on T221, T222, T223)
- [x] T228 [US1] Wire `ThreatController` into `IncursionSession` (`on_scale_level_changed` reclassification hook) in `src/core/simulation/incursion_session.gd` and emit typed threat signals in `src/services/game_session.gd` per `contracts/zone-threat-interface.md`
- [x] T229 [US1] Render Zone 1 `1x` 2.5D parallax, Worm terrain emergence, and Cat crouch/hiss telegraph + leap visuals/audio in `src/ui/incursion/incursion_zone_1.gd` and `src/ui/incursion/IncursionZone1.tscn` (depends on T226, T228)

**Checkpoint**: User Story 1 is independently playable and testable in headless GUT and in-game Zone 1.

---

## Phase 4: User Story 2 - Zone 2 (Farm / Small) Deployment & Biome Progression (Priority: P1)

**Goal**: Unlock Zone 2 (Farm — Scale 2: Small) at `400 M.I.`, pre-select it in the Mothership zone selector, load rural 2.5D parallax and Scale 2 framing, populate 3 agricultural prey tiers (Chicken, Sheep, Cow with lift moo), inherited passive Cats, heavier scrap (Shovel, Metal Bucket, Bicycle with overload bounce), and Farmers firing upward shotgun pellet bursts.

**Independent Test**: Run `tests/unit/simulation/test_zone_progression_gating.gd` and `tests/unit/simulation/test_threat_simulation.gd` headless in GUT to verify Zone 2 entity tables, Bicycle overload (`weight_ratio > 1.0`), passive Cat behavior, Farmer aim/cocking telegraph → upward pellet burst, and Mothership highest-unlocked-zone pre-selection.

### Tests for User Story 2 (Write FIRST — Red) ⚠️

- [x] T230 [P] [US2] Add failing GUT unit tests for Zone 2 organic/inorganic tables (Chicken, Sheep, Cow, passive Cat, Shovel, Metal Bucket, Bicycle overload bounce) and `BigNumber` formatting (`K`, `M`, `B`, `T`) in `tests/unit/simulation/test_zone_progression_gating.gd`
- [x] T231 [P] [US2] Add failing GUT unit tests for Farmer `PATROL` → `AIM_TELEGRAPH` → `FIRING` → `RELOAD_COOLDOWN`, upward pellet burst trajectories, hostile immunity below Scale 3, and Scale 3+ passive reclassification in `tests/unit/simulation/test_threat_simulation.gd`

### Implementation for User Story 2

- [x] T232 [P] [US2] Create Zone 2 species `.tres` assets (`chicken_farm.tres`, `sheep_farm.tres`, `cat_passive.tres`, `farmer_shotgun.tres` + `.uid` files) and verify `cow_large.tres` `lift_vocal_id` in `src/data/entities/`
- [x] T233 [US2] Create `src/data/zones/zone_2_farm.tres` (+ `.uid`) referencing Zone 2 organic prey, passive Cat, `src/data/inorganic_catalogs/zone_2_farm.tres` (Shovel, Metal Bucket, Bicycle), and `farmer_shotgun.tres` (`ZoneDefinition.required_scale = 2`) (depends on T216, T232)
- [x] T234 [US2] Implement Farmer aim/telegraph, upward multi-pellet burst spawning, and bounded projectile lifetime/cleanup in `src/core/simulation/threat_controller.gd` (depends on T230, T231)
- [x] T235 [US2] Add Zone 2 selection/unlock helpers (`GameState.is_zone_unlocked()`, `GameState.get_highest_unlocked_zone()`, `GameState.select_zone()` updating `GameState.active_zone` per `data-model.md`) in `src/core/simulation/game_state.gd` and expose `select_incursion_zone()` / `zone_selection_changed` in `src/services/game_session.gd` per `contracts/zone-threat-interface.md`
- [x] T236 [US2] Add Mothership zone selector UI widget in `src/ui/mothership/mothership.gd` and `src/ui/mothership/Mothership.tscn` locking Zone 2 below Scale 2 and pre-selecting highest unlocked zone at Scale 2+ (depends on T235)
- [x] T237 [US2] Add Zone 2 rural 2.5D parallax profile, Scale 2 framing, Cow lift moo SFX, Bicycle overload sparks/bounce, and Farmer aim/cocking/burst visuals & audio in the shared 2.5D incursion scene `src/ui/incursion/incursion_zone_1.gd` and `src/ui/incursion/IncursionZone1.tscn` (reused for Zones 1 and 2) (depends on T233, T234, T235)

**Checkpoint**: User Stories 1 and 2 both work independently; players can progress from Zone 1 (Scale 1) into Zone 2 (Scale 2).

---

## Phase 5: User Story 3 - Threat Warning, Impact Penalty, and Emergency Abort (Priority: P1)

**Goal**: Deliver deterministic hit penalties (`25%` Cat damage / `15%` pellet damage, `25%` default `BigNumber` discount on `pending_biomass` and `pending_scrap`, `1.0x` Pure Streak reset, banked scrap & `irreversible_scrap_floor` protection), multi-pellet clamping at `0` with single-trigger `ABORTO_EMERGENCIA`, and atomic persistence preserving `settings.cfg`.

**Independent Test**: Run `tests/unit/simulation/test_threat_hit_penalties.gd` headless in GUT to verify hit damage clamping, `25%` unconsolidated loot discount, Pure Streak reset, floor/banked scrap preservation, multi-pellet single-abort guard, and `settings.cfg` preservation.

### Tests for User Story 3 (Write FIRST — Red) ⚠️

- [x] T238 [P] [US3] Write failing GUT unit tests for `apply_threat_hit()`, `25%` unconsolidated `BigNumber` discount, `1.0x` Pure Streak reset, banked scrap & `irreversible_scrap_floor` preservation, multi-pellet burst clamping at `0`, single-trigger `ABORTO_EMERGENCIA`, and `settings.cfg` preservation in `tests/unit/simulation/test_threat_hit_penalties.gd` (+ `.uid`)

### Implementation for User Story 3

- [x] T239 [US3] Add configurable `IncursionAbductionParams.hit_loot_discount_fraction` (`0.25`, `[0.0, 1.0]`), `IncursionAbductionParams.cat_leap_damage_percent` (`25.0`), and `IncursionAbductionParams.farmer_pellet_damage_percent` (`15.0`) per `data-model.md` in `src/core/simulation/incursion_abduction_params.gd`
- [x] T240 [US3] Implement `IncursionSession.apply_threat_hit()` (clamping `ufo_integrity_percent` to `[0.0, 100.0]`, resetting `manual_streak = 0`, discounting `pending_biomass` & `pending_scrap` by `IncursionAbductionParams.hit_loot_discount_fraction` in `BigNumber` per `data-model.md`, and guarding single-trigger `ABORTO_EMERGENCIA`) in `src/core/simulation/incursion_session.gd` (depends on T238, T239)
- [x] T241 [US3] Wire UFO–Cat and UFO–pellet collision resolution to `apply_threat_hit()`, emit `ufo_threat_hit` in `src/services/game_session.gd`, and update Hull Integrity / hit feedback in `src/ui/incursion/incursion_hud.gd` and `src/ui/incursion/IncursionHud.tscn` (depends on T240)

**Checkpoint**: All threat impacts, loot penalties, and Emergency Aborts enforce mathematical and persistence invariants.

---

## Phase 6: User Story 4 - Pause & Gating Invariants (Priority: P2)

**Goal**: Block premature Zone 2 deployment when `scale_level < 2`, guarantee 30 FPS vs. 144 FPS trajectory determinism, freeze all threat/projectile trajectories, timers, animations, and audio during Pause with zero drift on resume, and clean up all active threats/projectiles on round exit.

**Independent Test**: Run `tests/unit/simulation/test_zone_progression_gating.gd` and `tests/unit/simulation/test_threat_simulation.gd` headless in GUT to verify Scale 1 Zone 2 deployment rejection, 30 FPS vs. 144 FPS trajectory equivalence, Pause freeze/resume zero drift, and full cleanup on Antimatter depletion or Emergency Abort.

### Tests for User Story 4 (Write FIRST — Red) ⚠️

- [x] T242 [P] [US4] Add failing GUT unit tests for premature Zone 2 deployment rejection (`scale_level < 2`) in `tests/unit/simulation/test_zone_progression_gating.gd`
- [x] T243 [P] [US4] Add failing GUT unit tests for 30 FPS vs. 144 FPS Cat leap & Farmer pellet trajectory equivalence, Pause mid-jump/mid-burst freeze with zero drift on resume, and full threat/projectile cleanup on `finish()` in `tests/unit/simulation/test_threat_simulation.gd`

### Implementation for User Story 4

- [x] T244 [US4] Enforce `GameState.is_zone_unlocked()` gating in `GameSession.start_incursion()` (`src/services/game_session.gd`) and `ThreatController.clear_all()` cleanup on `IncursionSession.finish()` (`src/core/simulation/incursion_session.gd`) (depends on T242, T243)
- [x] T245 [US4] Ensure `IncursionZone1` (`src/ui/incursion/incursion_zone_1.gd`) freezes/resumes all threat animations, timers, projectile visuals, and warning/combat audio on `incursion_pause_changed` and clears all spawned threat/projectile nodes on `incursion_ended` (depends on T244)

**Checkpoint**: All 4 user stories are complete, gated, deterministic, and independently verified.

---

## Phase 7: Polish & Cross-Cutting Concerns

**Purpose**: Final static analysis, formatting, full headless GUT suite verification, and quickstart validation.

- [x] T246 [P] Verify every new `.gd`, `.tscn`, and `.tres` file has a paired `.uid` file tracked in git on branch `007b-zone1-zone2-entity-tables`
- [x] T247 Run `gdlint src/ tests/` and `gdformat --check src/ tests/` and resolve any warnings or formatting diffs
- [x] T248 Run full headless GUT suite (`godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -ginclude_subdirs -gexit`) and validate all scenarios in `specs/007b-zone1-zone2-entity-tables/quickstart.md`
- [x] T249 Wire `_spawn_initial_ground_entities()` in `src/ui/incursion/incursion_zone_1.gd` directly to `ZoneConfig` (`zone_1_micro_garden.tres` / `zone_2_farm.tres`) to populate organic prey, inorganic scrap catalogs, and active threats (`cat_garden.tres` in Zone 1, `farmer_shotgun.tres` in Zone 2), configure full-playfield threat patrol bounds, `DEFAULT_UFO_HIT_RADIUS = 52.0`, and projectile `z_index` above terrain
- [x] T250 Implement `_convert_reclassified_threats_to_prey()` handoff in `src/core/simulation/incursion_session.gd` (`step_frame()` + `on_scale_level_changed()`) and add GUT regression tests (`test_zone2_farmer_fires_pellets_and_damages_hovering_ufo_with_loot_discount`, `test_scale2_reclassified_cat_becomes_abducible_prey_for_biomass`, `test_zone2_farmer_hostile_at_scale2_and_abducible_at_scale3`) in `tests/unit/simulation/test_threat_simulation.gd`
- [x] T251 Preserve reclassified Cat/Farmer visuals in `src/ui/incursion/incursion_zone_1.gd` via shared `_build_cat_visual()` / `_build_farmer_visual()`, `queue_free()` stale threat nodes in `_sync_threats()`, connect `threat_reclassified_passive`, assign `CycleState.FREE_FALL` in `_register_passive_threat_as_prey()` when airborne (`position.y < ground_y`), invoke `on_scale_level_changed()` + `_emit_threat_frame_events()` immediately in `GameSession` (`_step_scale_progression()` / `ADVANCE_SCALE`), and add `test_mid_leap_reclassified_cat_preserves_pos_and_abducts` in `tests/unit/simulation/test_threat_simulation.gd` (commit `4099258`)

---

## Dependencies & Execution Order

### Phase Dependencies
- **Setup (Phase 1)**: No dependencies — start immediately.
- **Foundational (Phase 2)**: Depends on Phase 1 — **BLOCKS** all User Stories (US1–US4).
- **User Story 1 (Phase 3, P1)**: Depends on Phase 2.
- **User Story 2 (Phase 4, P1)**: Depends on Phase 2 (reuses Zone 1 scene/controller hooks cleanly; can proceed right after Phase 2 or alongside US1).
- **User Story 3 (Phase 5, P1)**: Depends on Phase 2 (`ThreatController` / `IncursionSession` hit hooks).
- **User Story 4 (Phase 6, P2)**: Depends on Phases 3–5 (verifies gating, Pause freeze, and cleanup across both zones and threats).
- **Polish (Phase 7)**: Depends on Phases 3–6.

### Parallel Opportunities
- **Phase 2**: `T215`, `T216`, `T217`, `T218`, `T219` target separate files and can run in parallel before `T220`–`T221`.
- **US1**: `T222` + `T223` (tests) and `T224` + `T225` (`.tres` assets) run in parallel.
- **US2**: `T230` + `T231` (tests) run in parallel; `T232` can run in parallel with `T235`.
- **US4**: `T242` + `T243` (tests) run in parallel.

---

## Parallel Example: User Story 1

```bash
# Write US1 GUT tests first (parallel):
Task: "T222 [P] [US1] Zone 1 entity/scrap catalog tests in tests/unit/simulation/test_zone_progression_gating.gd"
Task: "T223 [P] [US1] Cat state machine & Scale 2 reclassification tests in tests/unit/simulation/test_threat_simulation.gd"

# Create Zone 1 .tres definitions (parallel):
Task: "T224 [P] [US1] Create beetle_garden.tres, worm_garden.tres, cat_garden.tres in src/data/entities/"
Task: "T225 [P] [US1] Add scrap_pebble.tres to src/data/inorganic_catalogs/zone_1_micro_garden.tres"
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)
1. Complete Phase 1 (Setup) + Phase 2 (Foundational `ZoneConfig`, `ZoneDefinition`, `ThreatState`, `ProjectileState`, `ThreatController`).
2. Complete Phase 3 (US1 — Zone 1 complete ecosystem + leaping Cats + mid-incursion Scale 2 reclassification).
3. **STOP and VALIDATE**: Run headless GUT suite and verify Zone 1 end-to-end before proceeding to US2–US4.

### Incremental Delivery
1. Setup + Foundational → Core threat & zone foundation ready.
2. US1 → Zone 1 playable MVP with active Cat threat.
3. US2 → Zone 2 Farm unlock, rural parallax, Bicycle overload, and Farmer shotgun bursts.
4. US3 → Deterministic hit penalties, `BigNumber` floor protection, and single-trigger Emergency Abort.
5. US4 + Polish → Pause/gating invariants, `.uid` hygiene, `gdlint`/`gdformat`, and full GUT pass.
