
# Task: Standalone Celestial Black-Hole & Reality-Shatter VFX Test (Sandbox Only)

Build an **absolutely insane, showcase-quality standalone celestial VFX test sequence** inspired by the reference video ("1 shot prompt" comparison featuring **Opus 5.6** on top and **Astra 6.3** on bottom).

## 1. Strict Sandbox & Isolation Rules
- **Test-only — DO NOT touch the core game.** Put everything inside a completely isolated test folder, sandbox script, or standalone test scene/place. Do **not** modify, hook into, overwrite, or pollute any core gameplay scripts, production assets, default UI, lighting settings, or character controllers.
- Match the project's actual engine and conventions (if this workspace is Roblox Studio / Luau, as shown in the reference baseplate scene, target Roblox Studio with clean modular Luau scripts; otherwise adapt to the workspace engine).
- Provide a single clean trigger (e.g., one minimal top-right test button or hotkey) that plays the full ~18-second sequence on the player's avatar and **cleanly resets everything** (skybox, lighting, atmosphere, post-processing, parts, debris, camera, and audio) back to the exact original state when finished.

## 2. Research First (Before Writing Any Code)
Before implementing, actively research real techniques and open-source **GitHub repositories**, dev forum resources, and technical breakdowns for this exact style of stylized anime/cosmic VFX. Search specifically for:
- Real-time / stylized **black hole accretion disk & gravitational lensing** setups (e.g., Gargantua-style curved photon arcs using layered beams, trails, custom curved meshes, flipbooks, or shaders).
- Procedural **spiral galaxy / orbital particle vortex** math (logarithmic spirals, orbital velocity easing, inward suction/implosion curves).
- **Voronoi sky/screen shatter & 3D polygon glass-break fracture** algorithms (procedurally generating jagged cells/shards and animating outward burst + gravity/fade reveals).
- **Anime B&W impact frames** (1–2 frame inverted contrast flashes, radial speed-line overlays, silhouette masking, and hitstop timing).
- **Double-layered VFX pipelines, camera shake/FOV tweening, and Roblox/engine-specific VFX open-source libraries** (if Roblox: modern Luau spring/camera shake modules, Bezier/curve beam helpers, emitter scaling/cleanup modules, and procedural part-fracture helpers).

In your response before/after coding, briefly list the exact GitHub repos, techniques, and references you found (with real links—only cite verified ones you actually inspected) and explain which ideas you adapted.

## 3. Double-Layered VFX Architecture (Required on Every Phase)
Do **not** rely on flat single-layer emitters. Every major visual beat must use **at least two distinct, synchronized layers** for depth and cinematic punch:
- **Layer A (Crisp Primary Structure):** Sharp geometry, curved meshes, vector ribbons, Voronoi fracture borders, crisp star-streak filaments, and silhouetted rock/glass debris.
- **Layer B (Secondary Atmospheric/Glow Depth):** Soft additive nebula clouds, volumetric glow halos, secondary micro-spark emitters, subtle chromatic/bloom pulses, and ground-bounce lighting reflections.
- Pair this with **double-layered post-processing & lighting** (ColorCorrection/contrast curve + Bloom + DepthOfField/subtle camera FOV push-pull + layered camera shake).

## 4. Sequence Breakdown (Best-of-Both-Worlds Fusion of Reference Video)
Total runtime: **~18 seconds**, followed by a clean reset to the sunlit grey gridded baseplate. Keep the character framed in a dramatic lower-foreground third looking up at the sky.

1. **Phase 1 — Daylight Sky Override & Ignition (`0.0s – 2.0s`)**
   - Begin on the bright blue sunlit sky over the flat grey gridded baseplate.
   - Rapidly darken the sky into a deep indigo-cobalt nebula skybox filled with swirling blue cosmic clouds and dense multi-depth starfields.
   - The character raises one hand toward the sky; ignite a glowing blue energy orb/sigil in their hand while a blinding pinpoint blue-white core star sparks dead center in the sky.
   - *(From Astra 6.3)* Fire curving, luminous energy tether arcs from the raised hand up into the forming core.

2. **Phase 2 — Spiral Galaxy Formation (`2.0s – 6.3s`)**
   - Whip dense streaks of white and ice-blue star particles inward to form a massive tilted rotating spiral galaxy.
   - **Double-layer it:** Combine **thousands of crisp curved star/streak filaments** spiraling around a vibrant violet-blue core *(Opus 5.6)* with **smooth, glowing cyan/blue spiral ribbon arms and shimmering ring dust** orbiting a blinding white-gold center *(Astra 6.3)*.

3. **Phase 3 — Orbital Tilt & Floor Energy Cracks (`6.3s – 8.5s`)**
   - Tilt and flatten the galaxy into a dramatic, wide edge-on accretion plane.
   - Hollow out the center as outer star bands peel into swirling orbital debris.
   - *(From Opus 5.6)* Race glowing electric-blue geometric fracture/energy lines across the dark baseplate beneath the character, syncing intensity with the vortex.

4. **Phase 4 — Black Hole Awakening & Gravitational Lensing (`8.5s – 13.3s`)**
   - Collapse the core into a **pitch-black spherical event horizon void** framed by a razor-bright white-magenta inner photon ring.
   - Build a massive **Interstellar/Gargantua-style gravitational lensing silhouette**: sweeping horizontal accretion disk **plus** curved upper and lower photon arcs wrapping tightly over the top and bottom of the black sphere.
   - **Double-layer it:** Pair bold, thick violet-magenta-cyan swirling plasma streams and intense bloom *(Opus 5.6)* with clean, razor-sharp luminous double-ring contours and **orbiting dark rock/debris chunks** drifting across the front of the event horizon *(Astra 6.3)*.
   - Keep the glowing purple/blue cracks pulsing across the baseplate underneath.

5. **Phase 5 — Singularity Implosion & Tension Beat (`13.3s – 14.8s`)**
   - Rapidly contract the accretion disk and lensing arcs inward into concentric dashed/streaked white, blue, and purple suction trails pulling toward the center.
   - Plunge the entire scene into **near-total pitch black** for a crisp anticipation beat (`~0.5s`): show only a tiny glowing white-blue pinprick singularity with faint swirling indigo spiral arms behind the backlit silhouette of the character.

6. **Phase 6 — B&W Anime Impact Frame (`~15.0s`, 1–2 crisp frames)**
   - Cut abruptly to high-contrast **black-and-white impact frame(s)** with a brief micro-hitstop:
     - Frame 1 *(Astra 6.3 style)*: Pitch-black background with a jagged exploding white center void and streaking white horizontal/radial speed lines.
     - Frame 2 *(Opus 5.6 style)*: Blinding white inverted background, heavy black radial speed lines bursting outward, pure black character silhouette, crackling black fracture ring, and scattered ink-like debris specks.

7. **Phase 7 — Supernova Detonation & Multi-Ring Shockwave (`15.2s – 15.8s`)**
   - Detonate a colossal magenta, hot-pink, electric violet, and blinding white-core supernova across the whole sky.
   - Layer dense volumetric pink/purple nebula clouds and radial light-ray flares beneath **multiple overlapping, tilted 3D razor-thin white/lavender spherical shockwave rings** expanding rapidly past the character silhouette.
   - Transition smoothly into lingering deep violet-indigo nebula mist.

8. **Phase 8 — Voronoi Glass-Shatter Sky & Baseplate Break (`16.0s – 17.8s`)**
   - Snap a glowing white-cyan fracture web rapidly outward from the detonation center: **bold glowing Voronoi polygon cell edges** *(Opus 5.6)* layered over **fine radial spiderweb crack lines** *(Astra 6.3)*.
   - Shatter the sky panels into **3D jagged triangular and polygonal glass shards** reflecting dark space behind their glowing edges, tumbling outward/away to reveal the bright blue daytime sky behind the cracks.
   - *(From Astra 6.3)* Simultaneously crack the grey gridded baseplate underfoot into **3D square/tile debris chunks** that lift, tilt, and tumble outward as the shock clears.

9. **Phase 9 — Clean Reassembly & Reset (`17.8s – 19.0s+`)**
   - Clear all leftover shards and particles, smoothly snap/settle the baseplate tiles seamlessly back into a flat grid, and restore the exact default daylight lighting, sky, camera FOV, and UI state—ready to immediately re-trigger without leaks or leftover instances.

## 5. Character Animation & Camera Direction
- Animate the avatar smoothly (no stiff idle pose): arm raised and casting/charging through Phases 1–4, braced silhouette leaning back slightly during the Phase 5 implosion and Phase 6–7 impact/supernova, relaxing naturally as the daylight sky returns.
- Pair subtle progressive camera zoom/FOV widening (tightening slightly on the Phase 5 singularity anticipation beat, then snapping wide on the Phase 7 detonation with directional camera shake damped cleanly through Phase 8).

## 6. Phenomenal Double-Layered SFX Design (Original Audio Required)
*Note: The reference video uses an unrelated background music track rather than raw in-game SFX. Design and wire up **original, tightly synced multi-layered SFX** (low-end body/sub + mid texture + crisp crystalline/high-end transient) mapped to every beat:*
- **Phase 1 (Sky Override & Charge):** Deep atmospheric wind/vacuum drop + rising harmonic shimmer swell + crackling arc spark when hand tethers connect.
- **Phase 2 (Galaxy Spin):** Sweeping stereo whoosh/choir-pad drone + shimmering granular stardust chimes swirling in pitch as rotation speeds up.
- **Phase 3 (Tilt & Floor Cracks):** Low tectonic rumble + electric crystalline floor-fracture snaps.
- **Phase 4 (Black Hole Awakening):** Massive low-pass **sub-bass gravitational hum/growl** layered with swirling plasma distortion, faint metallic ring resonance, and orbiting rock grit.
- **Phase 5 (Implosion / Silence Beat):** Violent reverse-suction riser that suddenly **cuts almost completely dead** into a razor-thin high-frequency tinnitus/tension whine during the pitch-black singularity beat.
- **Phase 6 (Impact Frame):** Instant micro-silence clip / sharp crisp snap transient to make the drop hit twice as hard.
- **Phase 7 (Supernova Detonation):** Chest-rattling sub-bass boom + layered cosmic thunderclap + shimmering distorted brass/celestial choir shockwave tail + rushing wind blast.
- **Phase 8 (Sky & Floor Shatter):** Razor-sharp **high-end crystalline glass crack & cascading shard shatter** layered over heavy stone/tile tumbling thuds as the baseplate chunks break free.
- **Phase 9 (Reset):** Soft airy chime decay and subtle click/settle sound as the baseplate locks flat.

*(Provide placeholder/verified asset hooks or procedural Web/synth-generated SFX—never hardcode broken or copyrighted audio IDs; clearly mark where custom asset IDs can be swapped if using a locked asset platform like Roblox.)*

## 7. Code Quality & Deliverables
- Organize code cleanly with clear timing constants (easy to tweak durations, colors, scale, shake intensity, and audio volumes from one config module).
- Pool or cleanly destroy all temporary instances (`Debris`/cleanup tracker) so repeated test runs never drop FPS or leak memory.
- Keep the final test script self-contained and easy to delete in one step when done testing.
- After building, provide: (1) the research summary with links to the repos/techniques used, (2) exact instructions to install/run/re-trigger/remove the standalone test, and (3) a quick config guide for tuning colors, scale, and SFX.
make sure ponytail is on ultra
