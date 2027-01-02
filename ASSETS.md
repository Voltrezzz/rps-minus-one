# MINUS ONE asset register

## Phase 0 inventory

Reviewed all tracked files on `main` at `4e97653` and [engine-foundation at d887211](https://github.com/Voltrezzz/rps-minus-one/tree/d887211b75e60b105b24268869b331159d79c218). The latter generates its imagery in code. Neither tree includes standalone models, rigs, animation clips, texture maps, font binaries, sound samples or music. No repository license file or per-asset grant was found. Confirm rights before distributing any derived material. No assets were added or converted in this audit.

| Asset | Source | License | Attribution requirements | Modification status | Production status |
|---|---|---|---|---|---|
| Room, boards, pendant, dust and lighting | Browser [room.js](https://github.com/Voltrezzz/rps-minus-one/blob/d887211b75e60b105b24268869b331159d79c218/web/public/room.js), buildRoom and draw | No explicit grant found | Unconfirmed | Unchanged | Browser prototype, composition reference only |
| Hooded figure, hands and withdrawal motion | Same file, figure, body, limb and hand | No explicit grant found | Unconfirmed | Unchanged | Procedural browser placeholder, no transferable skeleton or clips |
| Browser typography and wordmark | [style.css](https://github.com/Voltrezzz/rps-minus-one/blob/d887211b75e60b105b24268869b331159d79c218/web/public/style.css) and [app.js](https://github.com/Voltrezzz/rps-minus-one/blob/d887211b75e60b105b24268869b331159d79c218/web/public/app.js) | System font references only, no font files bundled | Confirm font rights separately before bundling | Unchanged | Browser UI reference only |

## Gaps before production

- **Room** — source original or licensed enclosed-room geometry, worn table, lamp, physical timer, scoreboard, weathered materials and detail maps. Verify scale, repetition, roughness and hand contact under the actual light.
- **Player and opponent** — obtain skinned forearms and hands, a distinct seated character, clothing and animation rights. Test thumb and knuckle deformation, pose clarity, sleeve continuity and withdrawal from the seated view.
- **Sound** — create or clear room tone, electrical hum, breath, movement, table contact, mechanical score, resolution cues and original tension music. Track each recording, composition and performance separately.
- **Interface** — clear any packaged typeface, icons and subtitle glyph coverage. Check legibility at the lowest supported resolution.

Log each future placeholder and replacement before import. Include creator, exact source URL or project path, license version and proof, required credit text, changes, intended use and review status. Check redistribution and modification rights for exports. Prefer original work or CC0 with verifiable provenance. Include required engine, bindings and third-party notices in release packaging.

## Phase 1 software dependencies

No new art, sounds or fonts were imported. These are software dependencies with separate notices.

| Name | Source | License | Attribution requirements | Modification status | Production status |
|---|---|---|---|---|---|
| godot-cpp 10.0.1-stable | [Pinned source](https://github.com/godotengine/godot-cpp/tree/7d69bf214ce5f4bd2a75ce9047f606bdd536e679) | MIT | Include [copyright and license](docs/licenses/godot-cpp.md) with distributed copies | Unmodified source, generated binding subset | Linked into Linux test libraries |
| Godot 4.7.2 | [Godot Engine](https://godotengine.org/license/) | MIT with third-party notices | Include applicable engine and third-party notices during packaging | Installed editor, unmodified | Development and headless tests only |

## Phases 2 and 3 · Linux playtest

The Godot scene uses new geometry and original maps. No third-party character or room models, recordings or music are included. Project originals have no separate third-party attribution requirements. The owner has not selected a general project license.

| Asset | Source | License | Attribution requirements | Modification status | Production status |
|---|---|---|---|---|---|
| Oak and concrete, six colour, normal and roughness PNGs | [Bake script](tools/bake_surfaces.py) → [art](game/art), seed 145, NumPy, SciPy and Pillow | Project original | None external | Generated locally, mipmapped by Godot | Prototype materials, check scale and seams with rigs |
| Chamber, lamp, switchgear, duct, bench, chair, cables and dust | [Chamber](game/chamber.gd) | Project original | None external | Built at runtime | Prototype environment |
| Timer, scoreboard, placards, withdrawal motion, camera and grade | [Room](game/room.gd), [shader](game/lens.gdshader) | Project original | None external | Built at runtime | Placards are temporary hand markers |
| Masked figure, tailored coat and gloves | [Occupant](game/occupant.gd) | Project original | None external | Mesh lofted from cross sections, static | Fitting model only, replace with rigged character and articulated hands |
| Anton Regular | [Google Fonts](https://github.com/google/fonts/tree/main/ofl/anton) | SIL OFL 1.1 | Bundle [Anton authors and license](docs/licenses/anton.txt) | TTF unmodified | Prototype display type |
| IBM Plex Mono Medium | [Google Fonts](https://github.com/google/fonts/tree/main/ofl/ibmplexmono) | SIL OFL 1.1 | Bundle [IBM copyright and license](docs/licenses/ibmplexmono.txt) | TTF unmodified | Prototype control and instrument type |
| Godot Linux x86-64 release template 4.7.2 and linked godot-cpp | [Official release](https://github.com/godotengine/godot-builds/releases/tag/4.7.2-stable), binding revision above | MIT and bundled third-party terms | Include [engine license](docs/licenses/godot-LICENSE.txt), [third-party notices](docs/licenses/godot-COPYRIGHT.txt) and [bindings notice](docs/licenses/godot-cpp.md) | Official unmodified runtime, custom game extension | Linux playtest only |

The distribution includes all five notices in the licenses folder. Review redistribution rights and subtitle glyph coverage again before production release.

## Phase 4 · Roulette

The current Linux archive includes all seven software, font and mesh notices in `licenses/`. The new models replace the static gloves and gesture cards. The classic modes retain the score prop. The new game rules and presentation were created for MINUS ONE. No assets or recordings were taken from the reference games.

| Asset | Source | License | Attribution requirements | Modification status | Production status |
|---|---|---|---|---|---|
| Generic left and right WebXR hands | WebXR Input Profiles assets 1.0.18, [left GLB](https://cdn.jsdelivr.net/npm/@webxr-input-profiles/assets@1.0.18/dist/profiles/generic-hand/left.glb), [right GLB](https://cdn.jsdelivr.net/npm/@webxr-input-profiles/assets@1.0.18/dist/profiles/generic-hand/right.glb), [package terms](https://github.com/immersive-web/webxr-input-profiles/blob/main/packages/assets/LICENSE.md) | MIT | Copyright (c) 2019 Amazon, [full notice](docs/licenses/webxr-hands.md) | GLBs unmodified. Runtime wrist alignment, material, finger articulation and grip animation | Skinned, 25 joints per hand, prototype poses. Review thumb contact and surface detail before final approval |
| Creepster Regular | [Google Fonts](https://github.com/google/fonts/tree/main/ofl/creepster) | SIL OFL 1.1 | Include [Font Diner notice](docs/licenses/creepster.txt) | Unmodified font | Retired defeat title |
| Forearms, mask movement, revolver props and animations | [Room](game/room.gd), [hand](game/hand.gd), [prop](game/revolver.gd), [occupant](game/occupant.gd) | Project original | None external | Built and posed at runtime | Prototype. Check wrist seams and pose alignment from side angles |
| Gesture icons, chamber bars, impact overlay | [Button](game/gesture_button.gd), [HUD](game/overlay.gd), [lens](game/lens.gdshader) | Project original | None external | Drawn in code | Prototype |
| Undertone, spin, lift, click and report | [Original composition and synthesis](tools/bake_sound.py), [WAV files](game/sound) | Project original | None external | Generated offline using NumPy, 24 kHz, 16-bit PCM sources. Godot loops the 40-second stereo score | Prototype mix, requires speaker and headphone review |

## Phase 5 · Analysis and memory

The opponent settings and match report reuse the previously registered fonts and room. This phase adds no third-party art, software, music or models. The benchmark CSV was generated locally with the repository's scripted players. It contains no player saves or human play histories.

## Phase 6 · Room sound and reactions

| Asset | Source | License | Attribution requirements | Modification status | Production status |
|---|---|---|---|---|---|
| Ballast, pipes, breath | [Offline procedural synthesis](tools/bake_foley.py) | Project original | None external | Mono PCM, 24 kHz, 16-bit, repeating 4, 13 and 9 second beds | Spatial prototype, speaker review pending |
| Chair, cloth, fingers, wood, relay, counter, draw | [Same synthesis script](tools/bake_foley.py) | Project original | None external | Mono one-shots with early reflections, positioned at runtime | Prototype, no recorded samples |
| Opening camera, lens, timing, captions and gestures | [Room](game/room.gd), [lens](game/lens.gdshader), [reactions](game/reactions.gd) | Project original | None external | Runtime animation on the Phase 4 assets | Playtest. Dialogue is text only |

The existing Undertone score and four mechanical cues are reused unchanged. No new recordings, external music or voice models were used. Run `python3 tools/bake_foley.py` with NumPy installed to regenerate only the ten new sources. Keep the WAV import files to preserve loop settings.

## Normal opening and interface

| Asset | Source | License | Attribution | Changes | Status |
|---|---|---|---|---|---|
| DejaVu Serif | [DejaVu Fonts](https://dejavu-fonts.github.io/) via Debian | Bitstream Vera with public-domain additions | [Bundled notice](docs/licenses/dejavu.txt) | Unmodified, spaced via Godot | Defeat and offer |
| Rope, syringe, painted X mask and book icon | Project geometry and vector drawing | Project terms | No external attribution | Original procedural work | Prototype |
| win.wav and lose.wav | Original English lines rendered locally with eSpeak 1.48 en-us+m3 | Project audio, eSpeak GPL tool excluded from distribution | No external recordings | Pitch, filtering and echo in FFmpeg | Synthetic placeholder pending voice performance |
| heartbeat.wav | [Local synthesis](tools/bake_heartbeat.py) | Project original | None external | Three pairs of damped pulses, 24 kHz mono | Prototype Foley |
| Reversal ring, white mask with black X, articulated sleeves, concealed prop | [UI](game/turn_button.gd), [occupant](game/occupant.gd), [room](game/room.gd) | Project original | None external | Vector rings, recolored mask and animated project geometry | Prototype, verify grip contact on player hardware |
| Four field manual plates | [Vector drawings](game/manual_plate.gd) and project gesture silhouettes | Project original | None external | Resized and arranged at runtime | In game |
| Hospital set, kidney prop, scalpel and stretcher | [Ward](game/ward.gd) | Project original | None external | Procedural meshes, original materials and existing surface maps | Prototype |
| approach (footsteps and dragging), hammer and swish WAV | [Local synthesis](tools/bake_story.py) | Project original | None external | Deterministic 24 kHz mono | In game, hammer replaces the earlier click |
| thanks.wav and dreams.wav | Original dialogue, eSpeak 1.48 en-us+m3 | Project audio, GPL tool excluded from distribution | No recordings sampled | Pitch, filtering and echo via FFmpeg | Temporary synthetic voice |

### Seat, mask and ward revision
- Chair, clothed lap, braided torso rope, mask impact, kidney, vessels and droplets — original project geometry in game/seat.gd, game/room.gd and game/detail.gd. Prototype art under project terms, no external attribution. The supplied kidney illustration informed shape and color only. No image pixels or textures were imported.
- Approach — original synthesized Foley in tools/bake_story.py, rendered to game/sound/approach.wav. Revised with heel and toe timing, cloth, grit and early reflections. Prototype under project terms, no third-party recordings or attribution.

### Multiplayer table
The mediator reuses the project's X mask, coat and prop assets. The second seated character uses an unmarked variation of the original cloth mesh. The briefcase is new procedural prototype art. The original spoken prize line in `game/sound/mediator.wav` was synthesized with local eSpeak 1.48 `en-us+m3` and filtered in FFmpeg. Only the generated voice file ships.

### Web networking
PeerJS 1.5.5 from the npm package peerjs, distributed as the original minified browser bundle under the MIT license. The copyright and permission notice are included in docs/licenses/peerjs.txt and copied into the web export.

The Shared update reuses the existing hand rigs, mask wound, droplet effects, heartbeat and clothing audio. The multiplayer opening no longer plays the spoken line or the injection animation. The standing arm rig and fall are procedural prototype animation. No new third-party assets were added.
