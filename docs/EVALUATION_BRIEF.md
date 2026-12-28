# TRANSIT APEX — External AI Technical & Design Evaluation Brief

> **Purpose**: Single-fetch, zero-truncation technical dossier (~15 KB) specifically designed so external AIs (ChatGPT, Claude, Gemini, Perplexity, Grok, Codex, Claude Code, Devin) can perform a rigorous, objective, brutally honest engineering, game-design, UX, and graphics audit of **TRANSIT APEX — Global Transport Tycoon**.

---

## 1. Quick Links for External AI Inspection

- **Live Evaluation Hub (GitHub Pages)**: `https://khrias86-oss.github.io/transit-apex-godot/`
- **Public GitHub Repository (`main`)**: `https://github.com/khrias86-oss/transit-apex-godot`
- **AI Discovery Index (`llms.txt`)**: `https://khrias86-oss.github.io/transit-apex-godot/llms.txt`

### Visual Evidence (Directly Fetchable Static Images & HD Video)
- **12-Panel Visual Audit Contact Sheet (Full Scenes + 1:1 Close-Up Crops, 1992×1724 JPEG)**:
  `https://khrias86-oss.github.io/transit-apex-godot/media/ai_review_contact_sheet.jpg`
- **Individual Full-Resolution 1280×720 Captures (Godot 4.3 Forward+ Vulkan)**:
  1. Day Alpine Valley (56K terrain, spruce/oak, skyscrapers, terracotta townhouses): `https://khrias86-oss.github.io/transit-apex-godot/media/showcase_01_day_valley.png`
  2. Mobile Precision `A → WP → B` Corridor Planner UI & 3D Beacons: `https://khrias86-oss.github.io/transit-apex-godot/media/showcase_02_mobile_planner.png`
  3. Golden Sunset Mirror-Clearcoat Shinkansen, Lit Interiors, 3D Sleepers & Headlights: `https://khrias86-oss.github.io/transit-apex-godot/media/showcase_03_sunset_express.png`
  4. Moonlit Night Architectural Skyline, Warren-Truss Bridge Lamps & Express Train: `https://khrias86-oss.github.io/transit-apex-godot/media/showcase_04_night_skyline.png`
  5. 1st-Person Stitched Leather 3D Locomotive Cab, Optical Side Mirrors & Dual-Thumb HUD: `https://khrias86-oss.github.io/transit-apex-godot/media/showcase_05_3d_cab.png`
- **15-Second HD 1280×720 30fps Gameplay Video (H.264 + AAC Procedural Audio, ~19 MB)**:
  `https://raw.githubusercontent.com/khrias86-oss/transit-apex-godot/main/media/transit_apex_gameplay_hd.mp4`

### Full Verbatim Source-Code Audit Bundles (Split to Prevent Web-Fetch Truncation)
1. **Engine, Pathfinder & 20-Assertion Tests (~86 KB, 2,020 lines)**:
   `https://khrias86-oss.github.io/transit-apex-godot/review/engine_and_tests.md`
   *(Contains `game_data.gd`, `pathfinder.gd`, `tycoon_engine.gd`, `tests/run_engine_tests.gd`)*
2. **3D World, Shaders, Lighting & Next-Gen Mirror/Clearcoat Vehicles (~134 KB, 2,898 lines)**:
   `https://khrias86-oss.github.io/transit-apex-godot/review/graphics_and_vehicles.md`
   *(Contains `scenes/main.tscn`, 3 `.gdshader` files, `camera_rig_3d.gd`, `world_builder_3d.gd`, `vehicle_manager_3d.gd`)*
3. **Mobile Precision UX, 1st-Person 3D Cab Sub-Game, Procedural Audio & Controller (~111 KB, 2,797 lines)**:
   `https://khrias86-oss.github.io/transit-apex-godot/review/mobile_ux_and_cab.md`
   *(Contains `hud_controller.gd`, `minimap_control.gd`, `driving_subgame_base.gd`, `cab_driving_3d.gd`, `audio_manager.gd`, `main.gd`)*

### Direct Raw Links to Every Individual Core File
- `https://raw.githubusercontent.com/khrias86-oss/transit-apex-godot/main/scripts/engine/game_data.gd`
- `https://raw.githubusercontent.com/khrias86-oss/transit-apex-godot/main/scripts/engine/pathfinder.gd`
- `https://raw.githubusercontent.com/khrias86-oss/transit-apex-godot/main/scripts/engine/tycoon_engine.gd`
- `https://raw.githubusercontent.com/khrias86-oss/transit-apex-godot/main/scripts/world/world_builder_3d.gd`
- `https://raw.githubusercontent.com/khrias86-oss/transit-apex-godot/main/scripts/vehicles/vehicle_manager_3d.gd`
- `https://raw.githubusercontent.com/khrias86-oss/transit-apex-godot/main/scripts/world/camera_rig_3d.gd`
- `https://raw.githubusercontent.com/khrias86-oss/transit-apex-godot/main/scripts/subgame/driving_subgame_base.gd`
- `https://raw.githubusercontent.com/khrias86-oss/transit-apex-godot/main/scripts/subgame/cab_driving_3d.gd`
- `https://raw.githubusercontent.com/khrias86-oss/transit-apex-godot/main/scripts/ui/hud_controller.gd`
- `https://raw.githubusercontent.com/khrias86-oss/transit-apex-godot/main/scripts/ui/minimap_control.gd`
- `https://raw.githubusercontent.com/khrias86-oss/transit-apex-godot/main/scripts/audio/audio_manager.gd`
- `https://raw.githubusercontent.com/khrias86-oss/transit-apex-godot/main/scripts/main.gd`
- `https://raw.githubusercontent.com/khrias86-oss/transit-apex-godot/main/scenes/main.tscn`
- `https://raw.githubusercontent.com/khrias86-oss/transit-apex-godot/main/tests/run_engine_tests.gd`

---

## 2. Project Requirements & Target Platforms

- **Vision**: Modernize classic **Transport Tycoon (TTD / OpenTTD)** with photorealistic native 3D graphics, deeper corporate finance & vertical integration, evolving industrial eras, touch-first mobile precision controls, and a pluggable 1st-person vehicle-driving sub-game architecture.
- **Target Platforms**: **macOS Apple Silicon (Metal Forward+)** and **iOS iPhone 17 Pro (Metal Mobile / 120Hz)** built natively in **Godot Engine 4.3+** (not an HTML5 game; `export_presets.cfg` includes both macOS & iOS Xcode presets).
- **World Setting**: **100% Global** cities (`New York`, `Tokyo`, `London`, `Zurich`, `Singapore`, `Rotterdam`, `Dubai`, `Frankfurt`, `Sydney`, `San Francisco`, `Toronto`, `Stockholm`, etc.), global AI rivals, global cargo chains.
- **Multiplayer & Sub-Game Extensibility**: All state mutations pass through a single deterministic command bus `TycoonEngine.dispatch(cmd: Dictionary)` for future lockstep/server multiplayer, and driving mini-games inherit from `DrivingSubGameBase`.

---

## 3. Core Architecture & Verified Technical Metrics

| Subsystem | Implementation Highlights | Verified Proof |
| :--- | :--- | :--- |
| **Simulation Engine** (`tycoon_engine.gd`, `game_data.gd`) | 5 Global Eras (`1950`–`2055+`), 18 modernized cargos (coal/steel → semiconductors, EV batteries, green hydrogen, biopharma, cold-chain), 16 industries with real `input_buffer` (**2.4x output boost** when supplied), direct equity purchase (`+25%` steps), Lv.1→3 expansion, fund brand-new 100%-owned plants (`FUND_INDUSTRY`), era retrofits (coal/oil → lithium/hydrogen), vertical-integration delivery margin bonus (**+15% to +35%**), quarterly plant dividends. | **20/20** Godot 4.3 headless tests pass (`tests/run_engine_tests.gd`). |
| **Corporate Finance & AI** | Bank loans, dynamic credit ratings (`AAA`–`B`), 5-year corporate bonds, **IPO (35% float)**, secondary equity offerings, share buybacks, quarterly dividend policy (`0%–30%`), rival stock trading, **50%+ Hostile M&A takeover**, 4 AI difficulty tiers (`passive`, `balanced`, `aggressive`, `cutthroat`) with persona rivals (`Continental Rail Group`, `SkyBridge Global`, `Meridian Capital Freight`), macro cycles (`Boom`/`Stable`/`Tightening`/`Recession`), dynamic weather + storm track damage/repair, **1.85x timed subsidies**, dilemma events, JSON Save/Load. | Covered end-to-end by automated tests #1–#16 including 360-tick simulation & Save/Load roundtrip. |
| **Mobile Precision Routing** (`pathfinder.gd`, `hud_controller.gd`, `main.gd`) | Solves mobile fat-finger vs. tycoon-precision tension: 1-finger drag always pans cleanly while taps place glowing 3D **`A` / `WP 1..N` / `B` beacons**; 1-tap Hub Quick-Picker snaps to any Station/City/Industry; unlimited intermediate **Waypoints (`+WP`, `↶ Pop`, `⇄ Swap`)**; 4 instant routing strategies (**`⚡ Auto` balanced**, **`📏 Direct` high-speed/bridges**, **`⛰ Flat` low-cost valley contour**, **`🎯 Manual` exact orthogonal tile-by-tile**); live tile/bridge/tunnel/grade/cost breakdown; **Multi-Stop operational lines (2–4+ stations)**; 1-tap contextual *"Track From Here (A)"* / *"New Line From Here"* on tapped map landmarks; collapsible minimap & Dual-Thumb 3D Cab HUD. | Covered by automated tests #17–#20 (`preview_path_chain` & all 4 strategies) + captured live in `showcase_02_mobile_planner.png`. |
| **3D World & Shaders** (`world_builder_3d.gd`, `shaders/*.gdshader`) | **48 baked 1024px/512px PBR texture maps** (albedo, tangent normal, roughness, night emissive, alpha-cutout RGBA); **56,448-triangle** (`TERRAIN_SUBDIV=6`, `168×168`) `FRACTAL_RIDGED` Dolomite terrain; faceted `MeshDataTool` rock outcrops; dual tree species (10-card volumetric broadleaf oaks + tiered alpine spruce conifers); **36,000+ GPU MultiMesh bowed meadow grass tufts** with root AO; arched European glass-and-steel vaulted train sheds; GPU MultiMesh **3D raised concrete sleepers** every `0.72m`; continuous overhead copper catenary contact wire; diagonal Warren-truss steel bridges with night lamps; fBm wispy smoke billboards; **SSIL + 64-step SSR + World `ReflectionProbe` + 16x Anisotropy + ACES Filmic + VolumetricFog**. | Verified visually across 4 iterative Vulkan Forward+ QA passes (`showcase_01..05.png`). |
| **Next-Gen Vehicles & 3D Cab** (`vehicle_manager_3d.gd`, `cab_driving_3d.gd`) | All 5 modes (Rail HSR/Steam/Diesel, Hyperloop, Road Semi-Trucks, Container Ships, Jetliners): baked brushed metal panel (`veh_metal_*`), forged riveted iron (`veh_rivet_iron_*`), corrugated container PBR, dual-layer automotive **clearcoat (`1.0`)**, **anisotropic chrome (`0.78`)**, **optical mirror side-view & rear-view mirrors (`roughness=0.012, metallic=1.0`)**, transparent reflective windshields revealing **3D lit cockpit consoles & seats inside**, recessed 3-layer coach windows (`veh_coach_interior_tex.png`), direction-aware **volumetric `SpotLight3D` headlight beams**, flickering steam firebox `OmniLight3D`, pantograph 25kV arc sparks, spinning axles/turbofans/radar, reciprocating steam piston rods. 1st-person 3D Cab features stitched perforated leather cowl, 100% round alpha-cutout glass gauges (`0..320 km/h` & BAR), anti-glare ETCS Level-2 MFD, left/right optical wing mirrors, live reactive ATP/Traction/Brake/Horn LEDs casting real SSR reflections on the brushed titanium deck, dual-thumb unobstructed HUD, and procedural 16-bit PCM audio (`audio_manager.gd`). | Verified visually in `showcase_03..05.png` & 12-panel `ai_review_contact_sheet.jpg`. |

---

## 4. Transparent Known Tradeoffs & Current Limitations (For Honest Auditing)

To ensure an authentic, grounded evaluation, reviewers should explicitly consider these current engineering tradeoffs:
1. **Procedural 3D Geometry vs. External DCC/glTF Assets**: All vehicles, stations, factories, and skyscrapers are procedurally assembled from Godot meshes (`BoxMesh`, `CylinderMesh`, `PrismMesh`, `SurfaceTool`, `MeshDataTool`) + 48 studio PBR textures rather than imported Blender/CAD `.glb` models. Close-up silhouette curvature (e.g., Shinkansen nose lofting, bridge trusses, bogie details) has room for further sculptural refinement via bespoke `.glb` meshes.
2. **Grid-Based 28×28 Underlying Simulation Map**: While rendering uses smooth `Curve3D` splines and 56K-triangle terrain, the underlying tile graph is currently `28×28` orthogonal 4-direction A* (which produces sharp 90° grid corners that splines smooth over, and limits mega-map scale until chunked streaming + 8-directional/diagonal tracks + railway block signals are added).
3. **Railway Signaling & Multi-Train Collision**: Currently trains on shared corridors smoothly follow `Curve3D` splines without OpenTTD-style path/block signaling deadlocks or realistic passing-loop scheduling.
4. **Hardware Profiling**: Automated video capture was rendered on Linux CPU Mesa Lavapipe Vulkan (`~3.1s/frame` software GPU); real Apple Silicon Metal (`M-series` / `A19 Pro` on iPhone 17 Pro) 120Hz frame-time profiling, thermal testing, and Xcode on-device touch ergonomics testing have not yet been executed on physical Apple hardware.
5. **Procedural Audio**: `AudioManager` synthesizes 16-bit PCM waveforms zero-dependency in GDScript; upgrading to FMOD/layered recorded locomotive & ambient soundscapes would elevate immersion further.

---

## 5. Recommended External AI Evaluation Rubric (100 Points — Strictly Critical)

When evaluating this project, please act as a panel of **Senior Game Director + Principal Graphics Engineer + Mobile UX Lead** and score ruthlessly (do **not** flatter; cite exact files, line numbers, or visual panel numbers `01`–`12` from `ai_review_contact_sheet.jpg`):

1. **Core Tycoon Game Design & Economic Depth (25 pts)**: Supply chain loops, era progression, corporate finance/IPO/M&A balance, AI competitiveness, replayability, missing TTD pillars (e.g., signals, junctions, depots, map size).
2. **Mobile UX & Precision Control Ergonomics (20 pts)**: Thumb reachability, clarity of `A → WP → B` + `Auto/Direct/Flat/Manual` routing, readability on 6.3" iPhone screen, touch conflict prevention, cognitive load.
3. **3D Graphics, Lighting, Vehicles & Interior Fidelity (25 pts)**: Terrain/foliage realism, shader quality, vehicle exterior/interior polish, mirror/clearcoat/lighting realism, visual artifacts spotted in panels `01`–`12`.
4. **Software Architecture, Performance & Extensibility (15 pts)**: Decoupling of `TycoonEngine`, multiplayer command-bus readiness, `DrivingSubGameBase` extensibility, mobile GPU draw-call/memory budget, test coverage quality.
5. **Commercial Readiness & Top 5 Highest-ROI Next Steps (15 pts)**: Brutally prioritized roadmap to bridge the gap from impressive indie prototype to top-grossing App Store / Steam release.
