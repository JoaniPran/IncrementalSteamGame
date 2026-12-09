# Feature Specification: Abduction Loop & Base HUD

**Feature Branch**: `sprint-1/develop`

**Created**: 2025-01-01

**Status**: Draft

**Input**: User description: "Feature: Abduction Loop & Base HUD (Organic Entity Capture and Processing)"

## Clarifications

### Session 2025-01-01

- Q: ¿Qué define que una entidad "alcanza la zona de captura del hatch inferior"? → A: Radio circular fijo alrededor del centro del hatch (distancia euclidiana ≤ umbral configurable, p. ej. 24 px).
- Q: ¿Cuál es el umbral de "velocidad lateral moderada" para la fuerza de centrado horizontal? → A: Fracción de la velocidad máxima del UFO (< 50% de BASE_KEYBOARD_MAX_SPEED = 380 px/s); por encima no se aplica centrado.
- Q: ¿Cuáles son las reglas exactas del formato de sufijos de magnitud? → A: Sufijos K (≥1000) y M (≥1.000.000), siempre con un decimal (ej. +5.0, +120.0, +1.5K, +12.0K, +1.2M).
- Q: ¿Cuántas voces simultáneas máximo para el SFX "blender" en ráfagas? → A: 4 voces simultáneas.
- Q: Si el contacto con el hatch y el fin de incursión ocurren en el mismo paso de simulación, ¿se procesa o cae? → A: El fin tiene prioridad: si la incursión ya está finalizada al evaluar el contacto en ese paso, la entidad cae sin procesar.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Detect and Elevate Organic Entities (Priority: P1)

As a Steam bio-harvest player, I want the tractor beam to detect in real time all organic entities that enter its active cone and lift them toward the UFO hatch at a speed determined by my Suction Power, so that I can capture moving fauna from the scene and collect Biomass fluidly and predictably.

**Why this priority**: This is the core capture mechanic — without detection and elevation there is no loop. Every other capture feature (processing, rewards, feedback) depends on entities first being lifted.

**Independent Test**: Can be fully tested by hovering the tractor beam over a single chicken on a flat surface, observing that it enters abduction state, suspends ground movement, and ascends toward the hatch at the expected suction-power speed.

**Acceptance Scenarios**:

1. **Given** the tractor beam is active and projected toward the ground, **When** an abductable organic entity enters the effective area of the beam (totally or partially), **Then** the system marks it in abduction state, suspends its autonomous ground movement, and begins its elevation toward the UFO's lower hatch.
2. **Given** an organic entity is in abduction state inside the beam's range, **When** the physical simulation advances in real time, **Then** the system applies a vertical ascent vector toward the center of the lower hatch at a base speed equal to the UFO's current Suction Power (in pixels per second), modulated by the entity's size/weight resistance.
3. **Given** the UFO moves laterally at moderate speed while one or more organic entities ascend inside the beam, **When** the simulation advances, **Then** the system applies a gentle horizontal centering force toward the beam axis to keep entities grouped and prevent them from leaving through the edges.
4. **Given** an organic entity contacts the beam but its size or weight exceeds the maximum capacity (weight ratio > 1.0), **When** the player keeps the beam over it, **Then** the system does not lift it off the ground, plays a resistance vibration on the entity, and switches the beam color to overload state.
5. **Given** an organic entity is ascending inside the beam, **When** the beam is turned off, Antimatter is depleted, or the UFO moves completely out of range before reaching the hatch, **Then** the entity enters free fall under gravity until it touches the ground and resumes normal ground behavior, granting no resources.

### User Story 2 - Process Entities at the Hatch and Award Biomass (Priority: P2)

As a Steam bio-harvest player, I want every living being that reaches the UFO's lower hatch to be processed instantly, triggering a light ship vibration, a blender sound, a particle burst, and granting Biomass (DNA) proportional to the prey's size, so that I feel physical impact on every capture and earn greater rewards for abducting larger creatures.

**Why this priority**: Processing at the hatch closes the capture loop and grants the reward. It depends on elevation (US 3.1.1) but is the moment the player receives value, making it the second-highest priority.

**Independent Test**: Can be fully tested by lifting a single chicken to the hatch and verifying it is removed from simulation, grants 5 × 1.0 × active Metabolism multiplier Biomass, increments the streak counter, and triggers all feedback effects.

**Acceptance Scenarios**:

1. **Given** an organic entity in abduction state reaches the capture zone of the UFO's lower hatch during an active incursion and contacts the hatch, **When** contact occurs, **Then** the system finalizes the abduction cycle, removes the entity from the active simulation, and immediately stops its panic vocal audio.
2. **Given** an organic entity is processed at the hatch, **When** processing completes, **Then** the system multiplies the creature's base Biomass value by its size multiplier and the active Metabolism multiplier using scalable arithmetic (BigNumber), adds the result to the incursion's Biomass accumulator, updates the manual abduction streak counter, and displays an ascending floating numeric indicator formatted at the capture point.
3. **Given** an organic entity is processed at the hatch, **When** the processing event fires, **Then** the UFO executes a brief micro-impulse of scale and vibration (less than 0.12 seconds), with perceptibly stronger intensity when the entity's size multiplier is >= 2.0.
4. **Given** the processing particle effect fires, **When** it executes, **Then** the system emits a downward jet from the lower hatch using the color palette configured by the active Satirical Gore Mode state (caricature red if enabled, fluorescent alien green #39FF14 if disabled), scaling particle density according to the creature's size.
5. **Given** multiple organic entities reach the hatch in rapid bursts, **When** processing events fire in quick succession, **Then** the blender sound effect on the SFX channel chains or modulates its shots with slight pitch variation and simultaneous polyphony limit.

### Edge Cases

- Entity partially inside the beam cone (total or partial entry triggers detection).
- Entity exceeding capacity (weight ratio > 1.0): no lift, resistance vibration, overload color.
- Beam turned off, Antimatter depleted, or UFO out of range mid-ascent: free fall, no reward.
- Multiple entities in rapid bursts (ants, Swarm Pooling): polyphony-limited audio, independent rewards.
- Large entity (size multiplier >= 2.0): stronger micro-impulse.
- Entity reaching hatch exactly at incursion end: entities fall and grant no Biomass.
- Duplicate contact processing: only the first processing grants Biomass.
- Biomass computation producing non-finite or negative value: reward rejected, no Biomass added.
- Ground entities spawn outside the beam cone and wander into range (Zone 1 ant spawns).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: System MUST detect in real time all abductable organic entities (ants, chickens, cows, pedestrians, scaled to the current zone) that enter the effective area of the active tractor beam, totally or partially.
- **FR-002**: System MUST mark a detected entity in abduction state, suspending its autonomous ground movement, and begin elevation toward the UFO's lower hatch.
- **FR-003**: System MUST apply a vertical ascent vector whose base speed equals the UFO's current Suction Power (in pixels per second), modulated by the entity's size/weight resistance.
- **FR-004**: System MUST apply a gentle horizontal centering force toward the beam axis when the UFO moves laterally at moderate speed while entities ascend inside the beam.
- **FR-005**: System MUST NOT lift an entity whose size or weight exceeds current capacity (weight ratio > 1.0), and MUST play a resistance vibration on the entity and switch the beam color to overload state while the player keeps the beam over it.
- **FR-006**: System MUST release an ascending entity into free fall under gravity when the beam is turned off, Antimatter is depleted, or the UFO moves out of range before the entity reaches the hatch, granting no resources.
- **FR-007**: System MUST finalize the abduction cycle, remove the entity from the active simulation, and stop its panic vocal audio when it contacts the UFO's lower hatch during an active incursion.
- **FR-008**: System MUST compute granted Biomass as (entity base Biomass value) × (entity size multiplier) × (active Metabolism multiplier) using scalable arithmetic (BigNumber), add it to the incursion's Biomass accumulator, update the manual abduction streak counter, and display an ascending floating numeric indicator formatted at the capture point.
- **FR-009**: System MUST execute a brief UFO hull micro-impulse (scale and vibration, under 0.12 seconds) on each processed entity, with perceptibly stronger intensity (1.5× vibration amplitude and 1.5× scale overshoot) for large entities (size multiplier >= 2.0).
- **FR-010**: System MUST emit a downward particle jet from the lower hatch colored by the active Satirical Gore Mode palette (caricature red if enabled, fluorescent alien green #39FF14 if disabled), scaling particle density by the creature's size.
- **FR-011**: System MUST chain or modulate blender sound effect shots on the SFX channel with slight pitch variation and simultaneous polyphony limit during rapid bursts.
- **FR-012**: System MUST grant Biomass exactly once per processing event; duplicate contact MUST result in only the first processing granting Biomass.
- **FR-013**: System MUST reject the reward and add no Biomass if the Biomass computation would produce a non-finite or negative value.
- **FR-014**: System MUST release ascending entities into free fall with no Biomass granted if the incursion ends while they are ascending.
- **FR-015**: System MUST process an entity when it is within a configurable circular radius (e.g., 24 px) of the center of the UFO's lower hatch.
- **FR-016**: System MUST apply the horizontal centering force only when the UFO's lateral speed is below 50% of its maximum speed (380 px/s); above this threshold, no centering force is applied.
- **FR-017**: System MUST format the floating numeric indicator with K (≥1,000) and M (≥1,000,000) suffixes, always displaying exactly one decimal place (e.g., +5.0, +120.0, +1.5K).
- **FR-018**: System MUST limit the blender SFX to a maximum of 4 simultaneous voices during rapid bursts, chaining or modulating shots with slight pitch variation.
- **FR-019**: If an incursion ends and an entity contacts the hatch in the same simulation step, the system MUST prioritize the incursion end, releasing the entity into free fall with no Biomass granted.
- **FR-020**: System MUST provide a minimal ground entity spawner for Zone 1 that spawns ants at configurable intervals near the beam cone boundary, with configurable spawn rate, max active count, and initial velocity variance, so that entities exist to be abducted without manual placement.

### Key Entities *(include if feature involves data)*

- **Organic Entity**: An abductable creature (ant, chicken, cow, pedestrian) scaled to the current zone, with base Biomass value, size multiplier, and weight ratio.
- **Incursion**: An active capture session accumulating Biomass, with an active Metabolism multiplier and manual abduction streak counter.
- **UFO**: The player's craft with Suction Power, Chassis capacity, hull visual state, and Satirical Gore Mode palette.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A player can capture a single chicken end-to-end (detection → elevation → hatch processing → reward) in under 5 seconds under normal play conditions.
- **SC-002**: 100% of processed entities grant Biomass exactly once; zero duplicate or missing rewards across 1000 simulated capture events.
- **SC-003**: Granted Biomass equals base value × size multiplier × active Metabolism multiplier within floating-point tolerance for all entity types and zone scales.
- **SC-004**: 95% of users observing a capture can identify the floating numeric reward indicator and associate it with the processed entity.
- **SC-005**: No entity exceeding capacity (weight ratio > 1.0) is ever lifted or grants Biomass during 1000 simulated overload scenarios.
- **SC-006**: Entities released mid-ascent (beam off, Antimatter depleted, out of range) grant zero Biomass in 100% of 500 simulated interruption scenarios.

## Assumptions

- The tractor beam flight and entity-weight systems (US 2.2.2, US 2.2.4) already define overload color and resistance modulation and are available as dependencies.
- The active Metabolism multiplier (US 6.1.3) is available and consumable as a scalar value.
- The manual abduction streak counter (US 4.1.4) is available and incrementable.
- Antimatter depletion (US 4.1.2) is available as an event signal.
- Satirical Gore Mode state (US 1.2.1) is available and queryable for palette selection.
- Panic vocal audio (US 3.1.2) is a referenced dependency; this spec only requires stopping it on processing.
- Entity pool management ("releasing or returning to pool") is handled by existing entity lifecycle systems.
- BigNumber arithmetic is available for scaled reward computation.