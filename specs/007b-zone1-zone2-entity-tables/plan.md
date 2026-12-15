# Implementation Plan: Zone 1 (Garden - Micro) and Zone 2 (Farm - Small) Entity Tables, Biome Progression, and Active Threats

**Branch**: `007b-zone1-zone2-entity-tables` | **Date**: 2026-12-14 | **Spec**: [spec.md](file:///home/joani/.gemini/antigravity/scratch/IncrementalSteamGame/specs/007b-zone1-zone2-entity-tables/spec.md)

**Input**: Feature specification from `specs/007b-zone1-zone2-entity-tables/spec.md`

## Summary

Extend `IncrementalSteamGame` incrementally to deliver complete entity tables, 2.5D biome framing, and active ground-threat ecosystems for **Zone 1 (Garden — Scale 1: Micro)** and **Zone 2 (Farm — Scale 2: Small)**. All threat state machines (leaping Cats, Farmers with upward shotgun bursts), frame-rate-independent trajectories, hostile abduction immunity, Scale-based reclassification, hit penalties (`25%` unconsolidated loot discount, `1.0x` Pure Streak reset, Hull Integrity clamping), and Zone 2 unlock gating live in pure `RefCounted` classes under `src/core/simulation/`, configured via immutable `.tres` resources under `src/data/` (coexisting with 007a scrap catalogs) and bridged to UI/audio through typed signals on `GameSession`.

## Technical Context

**Language/Version**: Godot `4.4.1-stable` · GDScript 4.4+ (strict static typing, warnings elevated to errors)  
**Primary Dependencies**: Godot Engine 4.4.1, GUT (Godot Unit Test), GodotSteam GDExtension (isolated behind `PlatformService` / `MockPlatformBackend`)  
**Storage**: Atomic canonical JSON + SHA-256 (`user://saves/`, `GameState`) and local device preferences (`user://settings.cfg`) — no schema version bump required if `active_zone` and `scale_level` already persist (verify existing `SaveMigrator` / `SaveEnvelope`)  
**Testing**: GUT headless (`godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -ginclude_subdirs -gexit`), 100% coverage in `src/core/`, strict TDD (Red → Green → Refactor)  
**Target Platform**: Desktop (Linux / Windows / Steam)  
**Project Type**: 2.5D Incremental Desktop Game (Godot 4.4.1)  
**Performance Goals**: Deterministic 30 FPS vs. 144 FPS trajectory equivalence via `MAX_FRAME_DELTA` + fixed sub-stepping (`1/120 s`), zero-allocation/bounded projectile pools  
**Constraints**: Zero `Node`/`SceneTree`/Autoload references in `src/core/`; `gdlint` + `gdformat --check` clean; every `.gd`/`.tscn`/`.tres` paired with its `.uid` file in atomic commits on `007b-zone1-zone2-entity-tables`  
**Scale/Scope**: Zone 1 & Zone 2 entity tables, biome progression (`Scale 1 → Scale 2` at `400 M.I.`), Cat & Farmer threats, hit penalty & Emergency Abort invariants (excludes Zone 2 Tractors, Zone 3+, Higher Tier/Ratio/Filter/Shield/Drone Mothership upgrades, mutations, and Prestige)

## Constitution Check

*GATE: Evaluated before Phase 0 research and re-checked after Phase 1 design.*

- [x] **I. Pureza del núcleo (`src/core/`)**: All new simulation classes (`ZoneConfig`, `ThreatState`, `ProjectileState`, `ThreatController`, `ThreatFrameEvents`, `IncursionSession` / `GameState` extensions) inherit strictly from `RefCounted` with zero `Node`, `SceneTree`, `Time`, or Autoload references. Immutable `.tres` resources (`ZoneDefinition`, species/scrap `.tres`) convert to pure `RefCounted` configs via `to_config()`.
- [x] **II. Estándares estrictos de GDScript 4.4+**: Explicit static types everywhere (`Array[T]`, `Dictionary[K, V]`), typed signals on `GameSession`, no `get_node("../...")` across scenes, and `gdlint` + `gdformat --check` clean.
- [x] **III. Precisión matemática, `BigNumber` y TDD**: All biomass/scrap rewards and hit-penalty discounts (`25%`) use immutable `BigNumber` arithmetic with non-negativity clamping and `K`/`M`/`B`/`T` formatting; 100% GUT unit coverage in `src/core/` written Red → Green → Refactor.
- [x] **IV. Determinismo temporal**: Cat parabolic leaps and Farmer upward pellet trajectories integrate via bounded `MAX_FRAME_DELTA` and fixed substeps (`<= 1/120 s`), freezing completely on `is_paused` with zero drift on resume.
- [x] **V. Persistencia segura**: Round liquidation and `ABORTO_EMERGENCIA` continue using atomic canonical JSON + SHA-256 persistence without altering `settings.cfg` (audio or Satirical Gore Mode).
- [x] **VI. Aislamiento de plataforma**: Zero direct Steam symbols; runs 100% headless with `MockPlatformBackend`.
- [x] **VII. Higiene Git + Godot**: Direct atomic commits on `007b-zone1-zone2-entity-tables`, every new `.gd`/`.tscn`/`.tres` committed with its `.uid` file, `project.godot` / `Main.tscn` changes isolated if needed.

## Project Structure

### Documentation (this feature)

```text
specs/007b-zone1-zone2-entity-tables/
├── plan.md                                 # This file (/speckit-plan output)
├── research.md                             # Phase 0 architectural & design decisions
├── data-model.md                           # Phase 1 entity tables, state machines & schemas
├── quickstart.md                           # Phase 1 validation & smoke test guide
├── contracts/
│   └── zone-threat-interface.md            # Phase 1 GameSession, ThreatController & hit penalty contracts
└── tasks.md                                # Phase 2 output (/speckit-tasks — NOT created here)
```

### Source Code (repository root)

```text
src/
├── core/
│   └── simulation/
│       ├── zone_config.gd                  # NEW: Pure RefCounted zone/biome config
│       ├── threat_state.gd                 # NEW: Pure Cat/Farmer state machine & leap/telegraph state
│       ├── projectile_state.gd             # NEW: Pure upward pellet projectile state
│       ├── threat_frame_events.gd          # NEW: Pure per-frame threat/projectile/hit event DTO
│       ├── threat_controller.gd            # NEW: Pure fixed-substep threat & projectile simulator
│       ├── abduction_loop_controller.gd    # EXTEND: Hostile abduction immunity + Scale reclassification handoff
│       ├── incursion_abduction_params.gd   # EXTEND: Configurable hit loot discount & threat damage defaults
│       ├── incursion_session.gd            # EXTEND: ThreatController integration, _convert_reclassified_threats_to_prey() / _register_passive_threat_as_prey() (assigning FREE_FALL when position.y < ground_y) in step_frame + on_scale_level_changed, DEFAULT_UFO_HIT_RADIUS = 52.0, apply_threat_hit, abort guard, cleanup
│       └── game_state.gd                   # EXTEND: Zone 2 unlock gating & highest-unlocked-zone helper
├── data/
│   ├── zone_definition.gd                  # NEW: Immutable Resource -> ZoneConfig
│   ├── entity_species_definition.gd        # EXTEND: Optional terrain emergence, lift vocal, threat/reclassify fields
│   ├── entities/                           # NEW/EXTEND: beetle_garden.tres, worm_garden.tres, cat_garden.tres,
│   │                                       #   chicken_farm.tres, sheep_farm.tres, cat_passive.tres, farmer_shotgun.tres
│   ├── inorganic_catalogs/
│   │   └── zone_1_micro_garden.tres        # EXTEND: Add scrap_pebble alongside existing 007a items
│   └── zones/                              # NEW: zone_1_micro_garden.tres, zone_2_farm.tres
├── services/
│   └── game_session.gd                     # EXTEND: Zone selection/gating commands, typed threat/hit signals, immediate on_scale_level_changed() + _emit_threat_frame_events() in _step_scale_progression() and ADVANCE_SCALE
└── ui/
    ├── mothership/
    │   ├── mothership.gd / Mothership.tscn # EXTEND: Zone selector widget (locks Z2 < Scale 2, pre-selects highest)
    └── incursion/
        ├── incursion_zone_1.gd / .tscn     # EXTEND: ZoneConfig-driven spawner (organic/inorganic/threats: cat_garden.tres in Z1, farmer_shotgun.tres in Z2), shared _build_cat_visual()/_build_farmer_visual() across threats & abducible prey, queue_free() stale threats in _sync_threats(), threat_reclassified_passive sync, full playfield patrol bounds, pellet z_index above terrain & audio
        └── incursion_hud.gd / .tscn        # EXTEND: Hull integrity / threat warning & scrap/biomass feedback

tests/
└── unit/
    └── simulation/
        ├── test_zone_progression_gating.gd # NEW: Zone 1/2 catalogs, gating, Mothership selector defaults
        ├── test_threat_simulation.gd       # NEW: Cat leap, Farmer burst, FPS determinism, Pause freeze, Scale reclass
        └── test_threat_hit_penalties.gd    # NEW: 25% loot discount, Pure Streak reset, floor protection, single Abort
```

**Structure Decision**: Single-project Godot 4.4.1 layered architecture (`src/core/` pure `RefCounted` → `src/data/` immutable `.tres` → `src/services/` `GameSession` facade → `src/ui/` decoupled sub-scenes), mirroring Specs 001–007a with zero Constitution violations.

## Complexity Tracking

No Constitution violations. All design choices reuse existing project patterns (`RefCounted` simulation controllers, `BigNumber`, immutable `.tres` resources, and `GameSession` typed signals).
