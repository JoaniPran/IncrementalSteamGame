# Quickstart Validation Guide: Zone 1 & Zone 2 Progression and Threats

**Feature Branch**: `007b-zone1-zone2-entity-tables`  
**Date**: 2026-12-14  
**Spec**: [spec.md](file:///home/joani/.gemini/antigravity/scratch/IncrementalSteamGame/specs/007b-zone1-zone2-entity-tables/spec.md)

## Prerequisites
- Godot `4.4.1-stable` available in `PATH` (`godot --headless`).
- GUT addon installed in `addons/gut/`.
- `gdlint` and `gdformat` installed for static quality checks.

## Automated Verification Commands

### 1. Run Pure Domain & Service Unit Tests (Headless GUT)
```bash
godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -ginclude_subdirs -gexit
```
**Expected**: 100% of unit tests pass, including:
- Zone 1 & Zone 2 entity catalogs (`Ant`, `Beetle`, `Worm`, `Screw`, `Pebble`, `Chicken`, `Sheep`, `Cow`, `Cat`, `Shovel`, `Bicycle`) and `BigNumber` (`K`, `M`, `B`, `T`) formatting.
- Parabolic Cat leap and Farmer pellet trajectory determinism (30 FPS vs. 144 FPS equivalence).
- Pause freeze/resume with zero position, velocity, timer, or audio drift.
- Scale 2 mid-incursion Cat reclassification (including mid-leap/mid-telegraph cancellation).
- Threat hit penalties (25% unconsolidated loot discount, `1.0x` Pure Streak reset, banked scrap & irreversible floor preservation, multi-pellet clamping at `0` with single-trigger `ABORTO_EMERGENCIA`).
- Zone 2 deployment gating at Scale 1 and Mothership zone selector pre-selection at Scale 2+.

### 2. Run Static Analysis & Formatting Checks
```bash
gdlint src/ tests/
gdformat --check src/ tests/
```
**Expected**: Zero lint warnings/errors and zero formatting diffs.

## Manual Playtest Smoke Scenarios
1. **Zone 1 (Scale 1)**: Deploy from Mothership (Zone 2 locked). Abduct Ants, Beetles, Worms, Screws, and Pebbles; verify Pure Streak resets on scrap capture and Cats telegraph (crouch + hiss) before leaping.
2. **Mid-Incursion Scale 2 Evolution**: Cross `400 M.I.` in Zone 1; verify active Cats immediately turn passive and abducible, then return to Mothership and verify Zone 2 is pre-selected.
3. **Zone 2 (Scale 2)**: Deploy into Farm; verify rural 2.5D parallax, abduct Chickens, Sheep, Cows (moo on lift), passive Cats, Shovels, and test Bicycle overload bounce when Suction Power is below threshold.
4. **Farmer Burst & Emergency Abort**: Trigger Farmer aim/cocking warning and upward pellet burst; verify hit penalty preserves banked scrap and `400 M.I.` floor, and reaching `0%` Hull Integrity triggers a single clean Emergency Abort.
