# Quickstart & Validation Guide: Loop de Abducción Orgánica (`003-loop-abduction`)

**Branch**: `003-loop-abduction` | **Date**: 2026-12-09 | **Spec**: [spec.md](spec.md)

## Prerequisites

- Godot `4.4.1-stable` available in `PATH` (`godot --version`).
- GUT installed at `res://addons/gut/`.
- Python tooling (`gdlint`, `gdformat`) installed for static checks.

## Automated Headless Validation

Run the full GUT unit suite, core purity & 100% coverage gate, and GDScript lint/format checks from the repository root:

```powershell
# 1. Run GUT headless test suite (all core + service contract tests)
godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -gexit

# 2. Verify 100% public method coverage & pure-domain boundary in src/core/
godot --headless -s tests/tools/verify_core_coverage.gd

# 3. Lint and format check
gdlint src tests
gdformat --check src tests
```

## End-to-End Validation Scenarios

1. **Suction Floor, Weight Boundary (`1.0` vs `1.001`), & Inorganic Immunity**
   - Verify `TractorBeamState.get_suction_effectiveness_at` returns `>= 0.20` inside the beam at max UFO altitude.
   - Verify `weight_ratio == 1.0` abducts normally while `weight_ratio == 1.001` vibrates on ground and sets `beam_state.is_overloaded = true` without blocking valid entities in the same beam.
   - Verify `is_organic == false` (Scrap) remains in `GROUND_PATROL` with zero lift, zero overload, and zero Biomass.
2. **Panic Polyphony (`8+` Burst) & Pause Freeze**
   - Trigger `8+` entities crossing `10 px` liftoff within `< 0.25 s`; verify `AbductionPolyphonyTracker` caps active voices at `<= 3` (*drop-new*) and blender bursts respect polyphony cap.
   - Trigger `set_paused(true)`; verify motion, oscillation, and all active panic voices stop immediately.
3. **Free-Fall, Streak Reset, & Ground Clamp**
   - Release abducted entities via beam off, antimatter `0`, integrity `0`, or lateral exit; verify `manual_streak` resets to `0`, entities fall under gravity, land at `ground_y` with `0` penetration, reset scale/rotation, and award `0` Biomass.
4. **Hatch Capture, `BigNumber` Formatting, Gore Palette, & `30` vs `144 FPS`**
   - Capture standard (`< 2.0`), large (`>= 2.0`), and `>= 10^6` Biomass entities; verify `BigNumber` exactness, `+X` / `+1.25e6` formatting, `< 0.12 s` hull impulse, gore palette (`red` vs `#39FF14`), and `IncursionHud` (`Biomasa` + `Racha` hidden at `0`).
   - Run identical abduction & free-fall scenarios at `30 FPS` (`dt = 1/30`), `144 FPS` (`dt = 1/144`), and `MAX_FRAME_DELTA` (`0.25 s`); verify `0` ground penetrations and `0` skipped captures.
