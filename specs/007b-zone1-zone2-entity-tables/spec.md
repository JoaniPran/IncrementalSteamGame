# Feature Specification: Zone 1 (Garden - Micro) and Zone 2 (Farm - Small) Entity Tables, Biome Progression, and Active Threats

**Feature Branch**: `007b-zone1-zone2-entity-tables`  
**Created**: 2026-12-14  
**Status**: Draft  
**Input**: User description: "Define the product specification for the complete entity tables, biome progression, and ground-threat ecosystems of Zone 1 (Garden — Scale 1: Micro) and Zone 2 (Farm — Scale 2: Small)."

## Clarifications

### Session 2026-12-14

- Q: When the player unlocks Zone 2 (Scale 2), how should deployment zone selection work in the Mothership? → A: Mothership provides a zone selector that automatically pre-selects the highest unlocked zone, allowing players to deploy to Zone 2 or replay Zone 1.
- Q: How should existing 007a inorganic scrap catalog entries coexist with Zone 1 (Screw, Pebble) and Zone 2 (Shovel, Bicycle) items? → A: Keep existing 007a catalog entries and add Pebble to Zone 1 (Zone 1: Screw, Pebble, Rusty Nut, Crushed Can; Zone 2: Shovel, Bicycle, Metal Bucket).
- Q: What happens if Scale 2 (400 M.I.) is reached in Zone 1 while a Cat is mid-telegraph or mid-leap? → A: Immediately interrupt the telegraph/leap, disable damage, and reclassify the Cat as passive prey (if airborne, it falls harmlessly to the terrain under gravity).
- Q: What default values should apply for the unconsolidated round-loot hit discount and threat Hull Integrity damage? → A: Default 25% discount on unconsolidated round biomass and scrap per hit; Cat leap deals 25% Hull Integrity damage; Farmer shotgun pellet deals 15% damage per pellet (no intra-burst invulnerability so multiple pellets stack damage deterministically).
- Q: Can active hostile threats (Cats at Scale 1, Farmers at Scale 2) be abducted by the tractor beam while hostile? → A: No; threats cannot be abducted while hostile. They only reclassify into abducible passive prey once the UFO reaches a higher Scale level (Cats at Scale 2+, Farmers at Scale 3+).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Zone 1 (Garden / Micro) Complete Ecosystem (Priority: P1)

As a player starting in Scale 1 (Micro), I can deploy into Zone 1 (Garden) at 1x base framing with 2.5D parallax depth, abduct three organic prey tiers (Ants, Beetles, Worms) and two light inorganic scrap types (Screws, Pebbles), and evade leaping Cats that telegraph their parabolic jump before striking.

**Why this priority**: Zone 1 is the opening gameplay loop where players learn abduction, balance organic Pure Streak vs. inorganic scrap collection, evade their first active ground threat, and accumulate enough Inorganic Matter (M.I.) to reach Scale 2.

**Independent Test**: Can be fully tested by deploying into Zone 1 at Scale 1, verifying 1x base framing and 2.5D parallax layers, abducting Ants, Beetles, Worms, Screws, and Pebbles, observing Pure Streak reset and real-time Scale 2 evaluation upon scrap capture, and triggering a Cat crouch/hiss telegraph followed by a parabolic leap and mid-incursion reclassification if Scale 2 is reached.

**Acceptance Scenarios**:

1. **Given** the player is at Scale 1 and deploys into Zone 1 (Garden), **When** the incursion begins, **Then** the biome loads at 1x base framing with 2.5D parallax depth and populates the terrain with Zone 1 organic prey (Ant, Beetle, Worm), light inorganic scrap (Screw, Pebble), and patrolling Cats.
2. **Given** organic prey of Tiers 1–3 are present in Zone 1, **When** the player abducts an Ant (light tractor-beam resistance, baseline biomass), a Beetle (moderate tractor-beam resistance, higher biomass), or a Worm (emerges on terrain, higher resistance, high biomass), **Then** each prey responds with its tier-appropriate lift resistance and credits its scalable biomass reward upon capture.
3. **Given** a Screw or Pebble is within the tractor beam in Zone 1, **When** the player lifts and captures it using baseline Suction Power, **Then** its scalable M.I. value is credited to unconsolidated round scrap, any active organic Pure Streak resets immediately to `1.0x`, and Scale 2 evolution (`400 M.I.` threshold) is evaluated in real time.
4. **Given** a Cat is patrolling the ground in Zone 1 while the player is at Scale 1, **When** the Cat initiates an attack, **Then** it displays a clear visual crouch/alert indicator and emits an audio hiss/meow warning before executing a frame-rate-independent parabolic leap toward the UFO's altitude.
5. **Given** the player is in Zone 1 and crosses the `400 M.I.` threshold to reach Scale 2 mid-incursion, **When** the Scale 2 evolution occurs, **Then** all active Cats in the current round immediately reclassify into passive, non-hostile abducible prey for the remainder of that round, while Zone 2 biome deployment becomes available on the next incursion.

---

### User Story 2 - Zone 2 (Farm / Small) Deployment & Biome Progression (Priority: P1)

As a player who has reached Scale 2 (`400 M.I.` irreversible scrap threshold), I can deploy into Zone 2 (Farm) with expanded rural 2.5D parallax framing, abduct three agricultural organic tiers (Chickens, Sheep, Cows), abduct inherited Cats as passive prey, collect heavier scrap (Shovels and Bicycles), and evade Farmers firing upward shotgun pellet bursts.

**Why this priority**: Zone 2 delivers the primary Scale 2 payoff, introducing a distinct rural biome, higher-value agricultural prey, weight-gated scrap that challenges Suction Power, inherited passive Cats that reinforce the player's power growth, and ranged aerial threats.

**Independent Test**: Can be fully tested by reaching Scale 2 (`400 M.I.`), deploying into Zone 2 (via Mothership zone selection or automatic selection of the highest unlocked zone), verifying rural 2.5D parallax framing, abducting Chickens, Sheep, Cows (with moo vocalization on lift), passive Cats, Shovels, and Bicycles (including overload bounce when Suction Power is insufficient), and observing a Farmer aiming, telegraphing, and firing an upward shotgun pellet burst.

**Acceptance Scenarios**:

1. **Given** the player has reached Scale 2 (`>= 400 M.I.` irreversible scrap threshold), **When** the player opens the Mothership deployment screen, **Then** the zone selector automatically pre-selects Zone 2 (highest unlocked zone) while still allowing manual selection of Zone 1, and deploying into Zone 2 loads rural 2.5D parallax layers and Scale 2 framing.
2. **Given** Zone 2 organic prey are on the terrain, **When** the player abducts a Chicken (light traction, Scale 2 baseline biomass), a Sheep (moderate ascent resistance, higher biomass), or a Cow (high biomass, moo vocalization on lift), **Then** each tier lifts according to its ascent resistance, triggers its expected audio/visual feedback, and credits its scalable biomass reward upon capture.
3. **Given** Cats are spawned or present in Zone 2, **When** the player approaches or abducts them, **Then** they behave strictly as passive organic prey with zero attack, warning, or damage capability.
4. **Given** a Shovel or Bicycle is present in Zone 2, **When** the player engages the tractor beam on a Shovel (light-to-medium mass), it lifts with moderate effort; **When** the player engages the tractor beam on a Bicycle (heavier mass) with insufficient Suction Power, **Then** the Bicycle remains grounded with visual overload feedback and magnetic bounce without crashing or crediting scrap; **When** Suction Power is sufficient, **Then** the Bicycle lifts and credits its scalable M.I. scrap reward upon capture.
5. **Given** a Farmer with Shotgun is active on the ground in Zone 2, **When** the Farmer attacks, **Then** the Farmer aims toward the UFO's aerial position, displays a clear visual alert and reload/cocking audio warning, and fires an upward burst of pellets along frame-rate-independent trajectories.

---

### User Story 3 - Threat Warning, Impact Penalty, and Emergency Abort (Priority: P1)

As a player under threat, I receive clear visual and audio warnings before an attack, suffer deterministic hull integrity damage, Pure Streak reset, and partial unconsolidated round-loot loss on impact (never breaching banked scrap or the irreversible scrap floor), and trigger Emergency Abort if hull integrity reaches zero.

**Why this priority**: Clear telegraphs and fair, deterministic hit penalties make active threats readable and consequential while protecting permanent player progression (banked scrap, Scale level, and irreversible scrap floor).

**Independent Test**: Can be fully tested by allowing a leaping Cat or Farmer shotgun pellets (including multiple pellets in a single burst) to strike the UFO with known Hull Integrity, Pure Streak, unconsolidated round loot, and banked scrap, verifying warning delivery, deterministic damage clamping at `0`, Pure Streak reset to `1.0x`, partial unconsolidated loot discount without touching banked scrap or the irreversible floor, and single-trigger Emergency Abort at `0` Hull Integrity.

**Acceptance Scenarios**:

1. **Given** a Cat in Zone 1 or a Farmer in Zone 2 is about to attack, **When** the attack telegraph phase begins, **Then** the player receives both a clear visual alert and a distinct audio warning before the leap or projectile burst is launched.
2. **Given** the UFO is struck by a leaping Cat or a Farmer shotgun pellet while Hull Integrity is above `0`, **When** the impact resolves, **Then** Hull Integrity decreases by the threat's direct damage (clamped at `0`), manual Pure Streak resets immediately to `1.0x`, and a configurable fraction of unconsolidated round biomass and unconsolidated round scrap is discounted without ever reducing banked Mothership scrap or breaching the irreversible scrap floor.
3. **Given** multiple pellets from a single shotgun burst strike the UFO in the same frame or burst window, **When** impacts are resolved, **Then** each pellet applies deterministic damage, Hull Integrity clamps cleanly at `0`, and Emergency Abort triggers at most once.
4. **Given** a threat impact reduces Hull Integrity to `0`, **When** Emergency Abort triggers, **Then** all remaining unconsolidated round loot is discarded, active threats and projectiles are cleaned up, and the player returns to the Mothership with Scale level, irreversible scrap floor, banked scrap, and global audio/Satirical Gore Mode settings preserved via atomic persistence.

---

### User Story 4 - Pause & Gating Invariants (Priority: P2)

As a player, premature deployment to Zone 2 before reaching Scale 2 is blocked, and pausing mid-jump or mid-shotgun-burst completely freezes all projectile trajectories, animations, and audio until resumed.

**Why this priority**: Enforces progression integrity (preventing sequence-breaking into Zone 2) and guarantees responsive, drift-free pausing during high-intensity threat moments.

**Independent Test**: Can be fully tested by attempting to select or deploy to Zone 2 at Scale 1 (verifying block/lock state), and by entering Pause while a Cat is mid-leap and while Farmer pellets are mid-flight, verifying zero movement, timer advancement, animation progression, or active audio during Pause, and exact resumption upon unpausing.

**Acceptance Scenarios**:

1. **Given** the player is at Scale 1 (`< 400 M.I.` irreversible scrap threshold), **When** the player attempts to select or deploy into Zone 2 (Farm), **Then** deployment to Zone 2 is blocked and the player remains restricted to Zone 1.
2. **Given** a Cat is mid-leap or Farmer shotgun pellets are mid-flight (or a threat telegraph timer is running), **When** the player activates Pause, **Then** all threat positions, velocities, trajectories, telegraph timers, animations, and warning/combat audio freeze immediately and completely.
3. **Given** the incursion is paused mid-threat-action, **When** the player resumes the game, **Then** all frozen trajectories, timers, animations, and audio continue seamlessly from their exact paused state with zero position drift or skipped collisions.
4. **Given** an incursion ends via Antimatter depletion or Emergency Abort, **When** the transition back to the Mothership executes, **Then** all active threats, projectiles, and threat audio are cleaned up cleanly without leaking into the Mothership state.

---

### Edge Cases

- **Mid-incursion Scale 2 evolution in Zone 1**: Reaching `400 M.I.` during a Zone 1 incursion immediately reclassifies active Cats into passive abducible prey for the rest of that round, while Zone 2 biome deployment begins on the next incursion.
- **Bicycle overload without sufficient Suction Power**: Attempting to lift a Bicycle in Zone 2 when its mass exceeds current lifting capacity keeps it grounded with visual overload and magnetic bounce feedback without crashing or crediting scrap.
- **Pause mid-leap or mid-shotgun-burst**: Pausing while a Cat is airborne or pellets are mid-flight freezes positions, velocities, timers, animations, and audio with zero drift upon resume.
- **Multi-pellet burst clamping at zero Hull Integrity**: Multiple pellets from a single shotgun burst hitting the UFO apply deterministic damage and clamp Hull Integrity cleanly at `0` without double-triggering Emergency Abort.
- **Round exit cleanup**: Returning to the Mothership via Antimatter depletion or Emergency Abort cleans up all active threats, projectiles, and threat audio cleanly.
- **Frame-rate spikes**: Large frame-time deltas are bounded so leaping Cats and upward pellets advance deterministically across varying frame rates without tunneling past the UFO or skipping collision checks.
- **Hit penalty floor protection**: Discounting unconsolidated round scrap on impact never reduces banked Mothership scrap and never lowers total progress below the irreversible scrap floor.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The system MUST provide Zone 1 (Garden — Scale 1: Micro) at 1x base framing with 2.5D parallax depth, populated with three organic prey tiers (Ant: light tractor-beam resistance and baseline biomass; Beetle: moderate tractor-beam resistance and higher biomass; Worm: emerges on terrain with higher resistance and high biomass) and light inorganic scrap types including Screw and Pebble alongside existing Zone 1 catalog items (Rusty Nut, Crushed Can), all abducible from baseline Suction Power.
- **FR-002**: Collecting inorganic scrap (Screw, Pebble, Shovel, or Bicycle) MUST credit unconsolidated round scrap using scalable big-number arithmetic, reset any active organic Pure Streak immediately to `1.0x`, and evaluate Scale 2 evolution (`400 M.I.` irreversible scrap threshold) in real time.
- **FR-003**: Zone 1 MUST include patrolling Cats as an active ground threat while the player is at Scale 1; while hostile, Cats MUST NOT be abducible by the tractor beam. Before attacking, each Cat MUST display a clear visual crouch/alert indicator and emit an audio hiss/meow warning before executing a frame-rate-independent parabolic leap toward the UFO's altitude, returning to ground patrol on cooldown after landing.
- **FR-004**: If the player reaches Scale 2 mid-incursion while in Zone 1, all active Cats in that round MUST immediately reclassify into passive, non-hostile abducible prey for the remainder of the round; any Cat currently mid-telegraph or mid-leap MUST immediately cancel its attack, lose all damage capability, and fall harmlessly to the terrain if airborne.
- **FR-005**: The system MUST block deployment to Zone 2 (Farm — Scale 2: Small) while the player's Scale level is below 2; once Scale 2 is reached, the Mothership MUST provide a zone selector that automatically pre-selects Zone 2 (the highest unlocked zone) while allowing the player to choose between Zone 1 and Zone 2.
- **FR-006**: Deploying into Zone 2 MUST load rural 2.5D parallax layers and Scale 2 framing, populated with three agricultural organic prey tiers (Chicken: light traction and Scale 2 baseline biomass; Sheep: moderate ascent resistance and higher biomass; Cow: high biomass with moo vocalization on lift), inherited Cats strictly as passive non-hostile organic prey with zero attack or damage capability, and Zone 2 inorganic scrap types including Shovel (light-to-medium mass abducible with moderate effort), Bicycle (heavier mass requiring sufficient Suction Power), and existing Zone 2 catalog items (Metal Bucket).
- **FR-007**: Attempting to lift a Bicycle in Zone 2 when its mass exceeds current lifting capacity MUST keep the Bicycle grounded with visual overload and magnetic bounce feedback, without crashing or crediting scrap.
- **FR-008**: Zone 2 MUST include Farmers with Shotguns as an active ground threat while the player is below Scale 3; while hostile, Farmers MUST NOT be abducible by the tractor beam (reclassifying as passive abducible prey only at Scale 3+). Each hostile Farmer MUST aim toward the UFO's aerial position, display a clear visual alert and reload/cocking audio warning, and fire an upward burst of pellets along frame-rate-independent trajectories.
- **FR-009**: Parabolic Cat leaps and upward Farmer pellet trajectories MUST advance identically across frame rates using bounded time steps and MUST freeze completely (positions, velocities, timers, animations, and audio) during Pause, resuming with zero drift.
- **FR-010**: Every threat hit (Cat leap or Farmer pellet) MUST deal direct damage to Hull Integrity (configurable defaults: `25%` per Cat leap, `15%` per Farmer pellet, with no intra-burst invulnerability so multiple pellets in a burst stack damage deterministically, clamped at `0`), reset manual Pure Streak to `1.0x`, and discount a configurable fraction (default `25%`) of unconsolidated round biomass and unconsolidated round scrap without ever reducing banked Mothership scrap or breaching the irreversible scrap floor.
- **FR-011**: When Hull Integrity reaches `0` (including from multiple pellets in a single shotgun burst), the system MUST clamp Hull Integrity cleanly at `0` and trigger Emergency Abort at most once, discarding remaining unconsolidated round loot while preserving Scale level, irreversible scrap floor, and banked scrap.
- **FR-012**: Returning to the Mothership via Antimatter depletion or Emergency Abort MUST clean up all active threats, projectiles, and threat audio, and persist round liquidation or abort outcomes atomically without altering global audio or Satirical Gore Mode settings.
- **FR-013**: All biomass and scrap rewards from Zone 1 and Zone 2 entities MUST be computed in scalable big-number arithmetic and formatted legibly (`K`, `M`, `B`, `T`).

### Key Entities

- **Zone Definition (Zone 1 Garden / Zone 2 Farm)**: Represents a playable 2.5D biome with a required Scale unlock gate (`Scale 1` for Zone 1, `Scale 2` / `400 M.I.` for Zone 2), framing scale, parallax layer set, organic prey table, inorganic scrap table, and active/inherited threat configuration.
- **Organic Prey Entry**: Represents a biome-specific abducible creature (Ant, Beetle, Worm in Zone 1; Chicken, Sheep, Cow, and passive Cat in Zone 2) with tier, tractor-beam ascent resistance, scalable biomass reward, and optional lift audio/behavior (such as Worm terrain emergence or Cow moo vocalization).
- **Inorganic Scrap Entry**: Represents a static M.I. object (Screw, Pebble in Zone 1; Shovel, Bicycle in Zone 2) with effective mass/lifting requirement, overload/bounce behavior when capacity is exceeded, and scalable M.I. scrap reward.
- **Active Threat (Cat / Farmer with Shotgun)**: Represents a hostile ground entity with telegraph state (visual alert + audio warning), frame-rate-independent attack trajectory (parabolic leap for Cat; upward multi-pellet shotgun burst for Farmer), direct Hull Integrity damage, and Scale-based reclassification rules (Cat becomes passive prey at Scale 2+).
- **Incursion Round State**: Tracks active zone, Hull Integrity (clamped `0..max`), manual Pure Streak (`>= 1.0x`), unconsolidated round biomass and scrap, banked Mothership scrap, Scale level, and irreversible scrap floor.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Players can deploy into Zone 1 at Scale 1, abduct all 3 organic prey tiers and both light scrap types, evade or survive leaping Cats, and reach Scale 2 (`400 M.I.`) within a standard progression session without blocking or progression deadlocks.
- **SC-002**: 100% of premature Zone 2 deployment attempts at Scale 1 are blocked, and 100% of Zone 2 deployments at Scale 2+ load the rural 2.5D biome with all 3 agricultural prey tiers, passive Cats, Shovels, Bicycles, and Farmers with Shotguns.
- **SC-003**: Parabolic Cat leaps and upward Farmer pellet trajectories exhibit zero measurable trajectory drift across varying frame rates (e.g., 30 FPS vs. 144 FPS) and zero position, timer, or audio advancement while paused.
- **SC-004**: 100% of threat hits and Emergency Aborts preserve banked Mothership scrap, Scale level, irreversible scrap floor, and global audio/Satirical Gore Mode settings, with zero double-triggered aborts on multi-pellet impacts.
- **SC-005**: All Zone 1 and Zone 2 biomass and scrap rewards compute accurately in scalable big-number arithmetic and display legible formatted suffixes (`K`, `M`, `B`, `T`) without overflow or precision loss.

## Assumptions

- **A-001**: The configurable unconsolidated round-loot discount fraction on threat hit defaults to `25%` of unconsolidated round biomass and scrap, and default threat damage is `25%` Hull Integrity per Cat leap and `15%` per Farmer pellet, all configurable via game balance data without hard-coded constants.
- **A-002**: Baseline Suction Power at Scale 1 is sufficient to lift Screws and Pebbles in Zone 1, while Bicycles in Zone 2 intentionally exceed baseline/un-upgraded Scale 2 lifting capacity until Suction Power is upgraded or Scale/lifting capacity is sufficient.
- **A-003**: Existing simulation hooks for `BigNumber` arithmetic, `400 M.I.` Scale 2 evolution, atomic persistence, and Mothership liquidation/Emergency Abort from prior features are reused rather than redefined.
- **A-004**: Out-of-scope features—Zone 2 Tractors, Zone 3+ entities, Mothership upgrades for Higher Tiers / Higher Tier Ratio / Ecosystem Filter / Shield mitigation / Autonomous Mining Drones, creature mutation variants (Shiny, Large, Hybrid), and Total Harvest (Prestige) resets—are excluded from this specification.
