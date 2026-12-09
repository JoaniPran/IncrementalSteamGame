# Tasks: Abduction Loop & Base HUD

**Input**: Design documents from `/specs/003-abduction-loop-hud-base/` (`spec.md`, `plan.md`, `checklists/consistency.md`)

**Prerequisites**: plan.md (required), spec.md (required for user stories)

**Organization**: Tasks are grouped by user story to enable independent implementation and testing of each story.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to ([US1], [US2])
- Includes exact file paths in descriptions
- Explicit citations to `data-model.md` for constrained fields (`OrganicEntityDefinition.base_biomass`, `size_multiplier`, `weight_ratio`)

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Project initialization and basic file structure setup for Feature 003.

- [ ] T001 Create domain models and data definitions structure in `src/data/organic_entity_definition.gd` and `src/core/simulation/organic_entity_state.gd`
- [ ] T002 Create math and economy services placeholders in `src/core/math/magnitude_formatter.gd` and `src/core/economy/biomass_reward_calculator.gd`
- [ ] T003 [P] Create hatch capture resolver placeholder in `src/core/simulation/hatch_capture_resolver.gd`
- [ ] T004 [P] Create UI feedback controllers and emitter placeholders in `src/ui/incursion/abduction_feedback_controller.gd`, `src/ui/incursion/particle_jet_emitter.gd`, `src/ui/incursion/floating_reward_indicator.gd`, and `src/ui/incursion/blender_sfx_player.gd`

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Core infrastructure and base math/data structures that MUST be complete before user stories can be integrated.

**⚠️ CRITICAL**: No user story integration work can begin until this phase is complete.

- [ ] T005 Implement `OrganicEntityDefinition` resource in `src/data/organic_entity_definition.gd` with constrained fields (`base_biomass: BigNumber`, `size_multiplier: float`, `weight_ratio: float`, `entity_type: StringName`) per `data-model.md` `OrganicEntityDefinition.base_biomass`, `OrganicEntityDefinition.size_multiplier`, `OrganicEntityDefinition.weight_ratio`
- [ ] T006 Implement unit test `tests/unit/simulation/test_organic_entity_state.gd` testing state transitions (`GROUND`, `ABDUCTING`, `FALLING`, `PROCESSED`) and `processed` flag
- [ ] T007 Implement `OrganicEntityState` class in `src/core/simulation/organic_entity_state.gd` (pure `RefCounted`) maintaining abduction state, velocity, position, and entity properties
- [ ] T008 [P] Implement unit test `tests/unit/math/test_magnitude_formatter.gd` for K (≥1,000) and M (≥1,000,000) suffix formatting with exact 1-decimal place requirement per `spec.md` FR-017
- [ ] T009 [P] Implement `MagnitudeFormatter` in `src/core/math/magnitude_formatter.gd` for magnitude string formatting (+5.0, +120.0, +1.5K, +12.0K, +1.2M)
- [ ] T010 [P] Implement unit test `tests/unit/economy/test_biomass_reward_calculator.gd` verifying `base × size × metabolism` calculation via `BigNumber` and rejection of null/NaN/INF/negative values per `spec.md` FR-008/FR-013
- [ ] T011 [P] Implement `BiomassRewardCalculator` in `src/core/economy/biomass_reward_calculator.gd` using immutable `BigNumber` arithmetic

**Checkpoint**: Foundation ready - domain models and calculators tested with 100% GUT coverage.

---

## Phase 3: User Story 1 - Detect and Elevate Organic Entities (Priority: P1) 🎯 MVP

**Goal**: Detect organic entities inside the active beam cone, mark abduction state, suspend ground movement, apply Suction Power elevation modulated by resistance, apply horizontal centering force at moderate speed, handle capacity overload (>1.0 weight ratio), and drop entities into free fall on interruption.

**Independent Test**: Hover tractor beam over an organic entity on ground, observe detection, ascension towards hatch, horizontal centering, overload handling, and free fall on beam deactivation.

### Tests for User Story 1

> **NOTE: Write these tests FIRST, ensure they FAIL before implementation**

- [ ] T012 [P] [US1] Unit test `tests/unit/simulation/test_hatch_capture_resolver.gd` verifying circular capture radius (24 px configurable) and lateral speed threshold (<380 px/s) for centering force per FR-004/FR-015/FR-016
- [ ] T013 [P] [US1] Unit test extensions in `tests/unit/simulation/test_incursion_session.gd` for entity detection, abduction elevation vector calculation, overload rejection (weight_ratio > 1.0), and interruption free-fall releases per FR-001..FR-006

### Implementation for User Story 1

- [ ] T014 [US1] Implement `HatchCaptureResolver` in `src/core/simulation/hatch_capture_resolver.gd` for distance checking and horizontal centering force calculation
- [ ] T015 [US1] Extend `TractorBeamState` in `src/core/simulation/tractor_beam_state.gd` to manage active entity abduction tracking and overload state detection
- [ ] T016 [US1] Extend `IncursionSession` in `src/core/simulation/incursion_session.gd` to integrate entity detection, elevation step update, overload handling, and free-fall release on beam off / Antimatter depletion / boundary exit
- [ ] T017 [US1] Extend `GameSession` service facade in `src/services/game_session.gd` with typed signals: `entity_detected(id)`, `entity_abducted(id)`, `entity_released(id)`, `overload_started(id)`, `overload_cleared()`

**Checkpoint**: User Story 1 core domain logic functional and verified independently via GUT tests.

---

## Phase 4: User Story 2 - Process Entities at the Hatch and Award Biomass (Priority: P2)

**Goal**: Finalize abduction cycle upon hatch contact during active incursion, remove entity from active simulation, stop panic audio, grant scaled Biomass exactly once (base × size × metabolism via BigNumber), update streak counter, emit visual/audio feedback (hull micro-impulse, particle jet with Satirical Gore palette, blender SFX with ≤4 voice polyphony, and floating indicator).

**Independent Test**: Elevate a chicken to the hatch, verify entity removal, exact single Biomass award, streak increment, floating text "+10.0", micro-impulse, particle jet, and blender SFX.

### Tests for User Story 2

> **NOTE: Write these tests FIRST, ensure they FAIL before implementation**

- [ ] T018 [P] [US2] Unit test in `tests/unit/simulation/test_hatch_processing_invariants.gd` verifying single-grant invariant, duplicate contact rejection, incursion-end priority over contact (FR-019), and NaN/negative Biomass rejection
- [ ] T019 [P] [US2] Unit test in `tests/unit/simulation/test_incursion_session_processing.gd` verifying `IncursionSession` handling of hatch contact events, Biomass accumulation via `add_pending_loot`, and streak counter increment

### Implementation for User Story 2

- [ ] T020 [US2] Implement hatch contact processing logic in `src/core/simulation/incursion_session.gd` incorporating `HatchCaptureResolver` contact check, `BiomassRewardCalculator`, `processed` flag enforcement, and incursion-end precedence (FR-019)
- [ ] T021 [US2] Extend `GameSession` service facade in `src/services/game_session.gd` with typed signal `entity_processed(entity_id: StringName, biomass: BigNumber, size_multiplier: float)`
- [ ] T022 [US2] Implement `FloatingRewardIndicator` in `src/ui/incursion/floating_reward_indicator.gd` displaying rising floating numeric text formatted via `MagnitudeFormatter`
- [ ] T023 [US2] Implement `AbductionFeedbackController` in `src/ui/incursion/abduction_feedback_controller.gd` executing UFO hull micro-impulse (<0.12s) with scale/vibration intensity boosted when size_multiplier ≥ 2.0
- [ ] T024 [US2] Implement `ParticleJetEmitter` in `src/ui/incursion/particle_jet_emitter.gd` emitting downward jet with Satirical Gore palette (#39FF14 when disabled, caricature red when enabled) and density scaled by size
- [ ] T025 [US2] Implement `BlenderSfxPlayer` in `src/ui/incursion/blender_sfx_player.gd` managing SFX channel polyphony limit (max 4 voices) with pitch variation

**Checkpoint**: User Story 1 and 2 fully implemented, fulfilling core capture loop end-to-end.

---

## Phase 5: Polish & Cross-Cutting Concerns

**Purpose**: Final integration, edge case validation, and project hygiene.

- [ ] T026 [P] Verify and update `.uid` files for all newly created `.gd` files and scenes ensuring git pairing per Constitution VII
- [ ] T027 Run full GUT test suite (`godot --headless -s addons/gut/gut_cmdln.gd`) ensuring 100% code coverage across `src/core/`
- [ ] T028 Validate end-to-end scenarios per `quickstart.md` documentation
- [ ] T029 Re-evaluate `specs/003-abduction-loop-hud-base/checklists/consistency.md` requirements quality checklist and mark all verified criteria

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: Can start immediately.
- **Foundational (Phase 2)**: Depends on Phase 1 - BLOCKS all User Story work.
- **User Story 1 (Phase 3)**: Depends on Phase 2 - Core elevation mechanics.
- **User Story 2 (Phase 4)**: Depends on Phase 2 & Phase 3 (elevation needed for hatch reach).
- **Polish (Phase 5)**: Depends on Phase 3 and Phase 4 completion.

### Within Each User Story

- Unit tests written and failing first (TDD Red).
- Core math/domain models (`src/core/`) before services (`src/services/`).
- Core logic before UI visual/audio controllers (`src/ui/`).

### Parallel Opportunities

- T003, T004 in Phase 1 can run in parallel.
- T008/T009 (MagnitudeFormatter) and T010/T011 (BiomassRewardCalculator) in Phase 2 can run in parallel.
- T012 and T013 tests in Phase 3 can run in parallel.
- T018 and T019 tests in Phase 4 can run in parallel.
- UI controllers T022, T023, T024, T025 in Phase 4 can run in parallel once core signals are defined in T021.

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1 & 2 (Setup & Foundational core models).
2. Complete Phase 3 (US1 Detección y Elevación).
3. Validate US1 independently with GUT tests (`test_organic_entity_state.gd`, `test_incursion_session.gd`).

### Full Loop Delivery (US1 + US2)

1. Complete US1 → Entities ascend cleanly to hatch height.
2. Complete US2 → Contact triggers Biomass reward, floating numbers, micro-impulse, particles, and SFX.
3. Validate full loop end-to-end via `quickstart.md` validation.
