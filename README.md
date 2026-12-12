# Leisure Suit Larry: Last Call in Lost Wages

A Godot 4.7.2 comedy adventure for adults. Explore thirteen illustrated rooms, solve puzzles with alternate routes, stage a cabaret and meet Eve or Adam on the roof. It's an unofficial reimagining of *Softporn Adventure* and *Leisure Suit Larry 1*, with original dialogue, scenery, articulated cartoon characters and lounge music.

![Opening scene on the Neon Strip](docs/neon-strip.png)

**18+** The first launch shows one advisory about sexual humor, suggestive scenes and simulated gambling. Dismissal is stored per browser site or native user profile. Clearing that storage or switching devices brings the notice back. There is no account or identity check.

## Play

[Play the 18+ Neon Edition at leisuresuit.life](https://leisuresuit.life/). If you started on the [original Replit address](https://similar-potable-plot.replit.app/), return there to continue that save. Each address keeps its own browser saves and one-time adult notice.

For static hosting, run `./tools/package.sh web` followed by `node tools/package-static.mjs`. Serve the nine files in `exports/lost-wages-static.zip` directly at the site root. This replaces the 39.5 MB engine transfer with a 10.2 MB gzip payload that a current browser decompresses locally. Serve the binary as-is without a Content-Encoding header. The game pack, engine bytes after decompression and save format are unchanged.

- **Native Mac:** open `exports/macos/Last Call in Lost Wages.app`, or double-click `Play.command` to play from source.
- **Browser:** while the preview server runs, visit **http://127.0.0.1:8766**. Start it again with `node tools/serve-web.mjs`. Browser saves belong to that browser/site; native saves are separate.
- **Editor:** open `project.godot` in Godot, or run `./tools/godot --editor --path .`.
- **Portable builds:** `exports/Last Call in Lost Wages-macOS.zip` and `exports/Last Call in Lost Wages-Web.zip`. The Mac build is locally ad-hoc signed, not notarized. Serve the extracted Web files over HTTP; opening index.html directly is unsupported.

The game runs locally and needs no account, API key, Jev, or network after loading. The local preview can optionally use Jev for party-game rival decisions, with automatic offline play if unavailable. Turn off **Live rival** at any table. Static Web exports work offline after loading; they never contain an API key. All game currency is imaginary.

## Choose your evening

Pick **Leisure Suit Larry** (he/him), **Leisure Suit Lisa** (she/her, short for Melisa) or **Leisure Suit Lux** (they/them). Click a portrait or use the buttons beneath the suits. Everyone starts with **bisexual** selected.

Lux wears a lavender leisure suit, turquoise ruffles and platforms that need their own parking space. Choose **Women** for Eve, **Men** for Adam, or keep **Bisexual** to meet both and choose either rooftop date. At Studio 69, ask Didi to try the **Platform Panic** before you settle on a dance. Replays are free.

Larry and Lisa keep their original three orientation choices. Heterosexual and bisexual Larry meet Eve on the roof, and homosexual Larry meets Adam. Heterosexual and bisexual Lisa meet Adam on the roof, and homosexual Lisa meets Eve.

Your goal is explicit: **get laid with your dream date before sunrise**. Eight optional encounter puzzles offer willing detours: five new seated regulars at Lefty's, plus three around the city. Each bar regular has a separate story, with three possible clue variants and shuffled seats when you start a new evening. Saves preserve that evening's clues and unfinished puzzles. Each has a clue, a recoverable wrong answer, a flirtation, and an invitation you can accept or decline. These encounters do not complete the main story or change the 100-point exploration score. Campy curtain cutscenes keep the intimate action offscreen and state the outcome clearly. The winning invitation gets a dedicated 12-second rooftop-to-sunrise finale starring both characters, with a three-second still version for reduced motion. Completed evenings offer **Replay finale** in the room and ending screen without changing progress or saves. All partners are adults.

Three more optional hosts offer playable party-game detours: an off-duty cabbie at the taxi stand, a hotel-lounge host, and a Studio 69 pool regular. Finish a game to open a separate flirtation; accepting or declining it is independent of your score. All eleven optional encounters leave the main Eve/Adam goal intact.

**Room 69 is open.** Talk to Chaz or Chloe in the Come-On Inn lobby, or type `room 69` there. Didi’s Key Party and Skin Flick Foley each have three rounds. Win both wrapper clues and inspect the chocolate tin. Your ticket is an invitation. The upstairs party, a conga and leaving are separate choices, and you can change your mind on a return trip.

After the rooftop finale, your date and four familiar faces take over the pool deck. Pose for photos, read the morning gossip or revisit Room 69. Scroll with the wheel, the right stick or Page Up and Page Down. Keep an eye on that photo button if you found something shiny.

**Sunrise Swim Club** opens with **Play the pool party** at the finale. On a completed save, use **Options → Play the pool party** or type `pool party`. Walk with WASD or the left stick, click a guest or choose a name. Didi has a fruit hat to lose, Pinky is wearing six other people's accessories and the high dive has a strict rubber-ducks-only policy. Win three games, call the pool phone and see if you can earn all 50 extra-credit points. **Souvenirs & hints** keeps track. Your original score stays out of it.

Profile, encounter history and the bar evening travel with your save. Version 2 saves keep their identity and progress and gain a stable bar evening. Version 1 saves default to bisexual Larry and reopen the revised rooftop invitation without losing points.

## Controls

You can walk up to a character and use a contextual action or pick a verb explicitly. The action line under the scene shows what will happen. **Pockets** holds both your items and your current plan. **Options** includes Save, Load, New evening and Help.

| Action | Keyboard | Controller |
|---|---|---|
| Walk | W A S D | Left stick |
| Select target or exit | Left/right or up/down | D-pad |
| Interact or confirm | E | A |
| Cycle verbs | Q / R | Left / right shoulder |
| Pockets | I | X |
| City map | M | Y |
| Notebook / Options | J / O | Back / Start |
| Cancel or skip | Escape | B |
| Scroll dialogue | Mouse wheel | Right stick |

Drag the 3D city map to orbit and scroll to zoom. Select a landmark or a destination in the list to travel. The map obeys the same route and puzzle rules as the room exits.

Click a scene target after choosing **Look, Talk, Take, or Use**. Select an inventory item, then click a target to use it. Selecting or right-clicking a pocket item also examines it; double-clicking uses it on itself. Click the scenery to move your character. **Take** collects loose objects; **Use** operates machines and activities. Talking to people opens labeled conversation topics. To buy whiskey, talk to Lefty and choose the explicit **Buy a whiskey miniature · $10** offer, or type `buy whiskey`. **Use** on Lefty opens the same offer. The action line shows your selected item; **×** or Escape cancels it. New items receive a pocket-arrival cue; **Tidy** tucks away used souvenirs without deleting them.

Talk to **Max/Moxie** on the Strip for three hands of **Strip Poker**; **Chaz/Chloe** in the hotel for five rounds of **Strip Never Have I Ever**; or **Ace/Dee** at Studio 69 for three **Strip Pool** skill shots. These free games have instructions, rematches, animated wardrobe interludes, and a no-penalty exit. Pool uses angle and power controls; confessions are your character's invented history, with a freely available Pass. Costumes finish at a courtesy robe. Completed sessions are saved; an unfinished match starts fresh when reopened. [Party games and verification](docs/audits/party-games.md).

Meet [the five bar regulars](docs/audits/bar-regulars.md) for the new stories, screenshots and testing results. New evenings shuffle their seats and puzzle clues; revisiting the bar does not.

Hover over a character or their name to see rotating personality gestures. Click either the character or its label to perform the selected action: Talk gestures, Take gets a comic hands-off response, and Use gets a reaching gesture. Conversations show the same animated character beside the reply. Reduced motion holds a still pose. See [NPC animation checks and browser captures](docs/audits/npc-animations.md).

| Input | Action |
|---|---|
| 1 / 2 / 3 / 4 | Look / Talk / Take / Use |
| Right-click target | Examine |
| M / J / H | City map / notebook / hotspot labels |
| O / T | Options / conversation transcript |
| Tab / Enter | Focus the next control / activate the focused button |
| F5 / F9 | Manual save / load |
| F11 | Toggle full screen |
| Enter or command field | Type a parser command |
| Escape | Skip a cinematic, close overlay or clear selection |
| Space / Enter during a cinematic | Skip to arrival or encounter aftermath |

Moving through exits, scenery doors, the map, or parser commands plays a short animated travel vignette: doorway entrances, walks, taxi rides, hotel elevators, rope crossings, or terrace arrivals. Use **Skip travel**, Space, Enter, or Escape to arrive immediately. Reduced motion shows a one-second departure/arrival card. The accepted destination autosaves before the scene; skipping costs no extra moves or money.

Use the map to follow connected routes automatically. Locked rooms open through puzzles. **Need a nudge?** starts with a clue reminder, then offers a narrower suggestion, then an explicitly requested exact solution. The notebook records discovered item locations, character requests, and completed favors. Use slots or blackjack at the casino to open the optional games; `play slots` and `play blackjack` work there too. Unfinished blackjack bets are refunded when closing the table.

On the Web build, **Text & keyboard controls** opens a readable HTML drawer with the current narration, goal, transcript, and the same visible controls. It supports standard keyboard buttons and larger browser text; screen-reader compatibility has not been certified. **Options** includes reduced motion and separate music/effects levels.

Manual Save and Load use one slot. Progress also autosaves after actions. When an autosave exists, the next launch offers **Continue evening**; **Options → Help → Restore autosave** restores the same separate slot. New evening does not overwrite the manual save. Scroll within Help to read its complete instructions. Native data is in Godot's user-data folder for this project (`~/Library/Application Support/Godot/app_userdata/Leisure Suit Larry — Last Call in Lost Wages/` on this Mac).

## Included

- 13 illustrated rooms, with [new neon scenery](docs/neon-art.md), interactive props and a working service window. Collected stool, pitcher, core, candy, and voucher disappear; the growing tree keeps its trunk after the apple is picked.
- Three binary route choices: backstage by password/TV or Lefty's bowling promotion; Didi's elaborate prop routine or a volunteer rehearsal; hotel access by espresso favor or a stage-manager introduction. These form eight principal route combinations.
- A player-paced Didi performance with callbacks to your actual choices, a curtain-call skip, and three comic dance styles: confident, careful, or copying Didi.
- Authored Eve/Adam conversations and a clear winning encounter. Friendship or a trip to Room 69 keeps the night open. Only the explicit invitation ends the story. A short epilogue remembers the evening's choices.
- Eight optional flings: five bar regulars, a backstage costumier, casino magician, and garden photographer, with names and presentation matched to your profile. The bar stories cover a jukebox dedication, discreet appointment, zero-proof recipe, rhythm audition and rally route. The independent escort quotes an optional $20 appointment, charged once only after acceptance. Lisa and Adam have distinct pixel artwork; new signs and private-scene curtains add camp to the existing illustrations.
- Three additional party-game hosts with original vector sprites, profile-matched identities, hover/action reactions and optional nightcaps. Poker uses a real shuffled 52-card deck; Never draws five unique prompts from 24 authored scenarios; pool resolves aiming and power deterministically. Jev can choose a legal rival draw strategy or one of eight reviewed comic reactions; it cannot change the rules, deal, score or romance outcome.
- 18 inventory items, optional discoveries, a 100-point exploration score, and a complete evening that does not require every optional point.
- Point-and-click and parser input, labeled dialogue choices, contextual objectives, three hint levels, discovered notebook leads, a conversation transcript, and manual/autosaves.
- Responsive desktop and narrower-window layouts, visible keyboard focus, a readable production-Web HTML companion, reduced motion, and separate music/effects controls.
- Animated slots and blackjack, with a casino recovery mechanic that prevents money from blocking the adventure. Gambling remains optional.
- Original lounge music, short offline sound cues, independent vector actors, and visible character reactions.
- Animated travel and entrance scenes with route-specific movement, rotating adult comedy captions, a skip control and reduced-motion stills. See [travel scene validation](docs/audits/travel-cutscenes.md).
- **46 historical reference images**: 44 screenshots and two manual scans, with provenance. Open [the searchable reference gallery](reference/index.html).
- Godot, macOS/Web export templates, local Godot MCP configuration, and installed GDScript and TypeSafe skills.

The adaptation keeps the bar/remote/password, disco gifts, phone/rope, hotel favor and grown-apple chain. It changes motivations and condenses the route. It is **not a scene-for-scene reproduction** of either original: original commercial art/dialogue/music, several bedroom/chapel branches, death timer, taxi simulation, voice acting and full NPC animation are not included. Romance remains suggestive and non-explicit. [Design and scope](docs/design.md) explains the choices.

## Playtest and verification

Character hotspot labels now sit above or beside their characters and reflow around other labels and scene edges. See the [before/after screenshots and placement checks](docs/audits/hotspot-labels.md).

The [four-act finale update](docs/audits/finale-cutscene.md) adds the extended ending and saved-evening replay, with pairing, accessibility, lifecycle, and live browser checks.

The [Larry/Lisa camp update](docs/audits/camp-update.md) covers all six profile configurations, optional encounters, the revised winning goal, save migration, final code checks, live Jev runs, and an assistant-operated full Lisa browser playthrough. [Historical visual references](docs/camp-reference.md) explain the new parody staging.

The earlier [animated-travel update](docs/audits/travel-cutscenes.md) passed 4,245 Godot assertions and 34 Node tests. Live Browser checks covered entrances, walking, taxis, elevators, rope travel, skipping, reduced motion and interrupted-travel restoration. Two additional Jev runs completed with 48 real animated transitions; the report distinguishes their build from the final visual correction.

The upgrade includes deterministic route, ending, save, interface, visual-state, companion, and QA-isolation checks. The [previous upgrade validation report](docs/audits/gameplay-upgrade-validation.md) records the final tested build, live Jev batches, actual browser playthroughs, defects, and remaining limits. That version passed 3,893 Godot assertions and 34 Node tests. Jev completed 86/100 evenings in the main campaign and 8/12 on the final corrected build; failures remain documented. Human enjoyment and the full performance gates remain open.

The earlier build was played from beginning to end twice through the actual browser UI without hints, finishing at 100/100 in 97 and 85 moves. Those are **historical baseline results**, not results for this upgraded build. The tester knew the implementation; they were informed playtests, not blind newcomer sessions. See the [original browser audit](docs/audits/browser-playthrough.md) and [verification history](docs/verification.md).

Fresh-player enjoyment studies, screen-reader certification, and the plan's performance targets remain separate validation work. No model score or automated test establishes that the game is fun or award-worthy.

## Jev development playtesting

TypeSafe is installed for Codex at `.agents/skills/typesafe-ai/`; `AGENTS.md` records the project workflow. A separate local lab supports 2, 4, or 8 isolated Godot Web workers and bounded batches of up to 100 fresh runs, with Jev choosing actions from player-visible text. Capacity is not a claim that those runs have finished; actual sample sizes and outcomes belong in the validation report. The lab records confidence, candidate sets, observed outcomes, build hashes, timing, failures, and deterministic loop stops. The API key stays in the ignored `.env` and the server; the normal game still needs no network or account.

- [Run the playtest lab](tools/jev-qa/README.md)
- [Measured experiments and limitations](docs/jev-experiments.md)
- [Prioritized gameplay upgrade plan](docs/gameplay-upgrade-plan.md)
- [Applicable TypeSafe cookbooks](docs/typesafe-research.md)

Generated exports and installed dependencies are excluded from Git; the source, art, music, tests, research and experiment evidence are included. Rebuild with `./tools/package.sh all`.

## Research and development

- [Cited research and version differences](docs/research.md)
- [Source/image manifest](docs/references.json)
- [Complete walkthrough — spoilers](docs/walkthrough.md)
- [Godot, MCP and skill setup](docs/tooling.md)
- [Art prompts, asset origins and credits](docs/art.md)
- [Upgrade prop art and exact edit prompts](docs/art-upgrade.md)
- [Original music and reproduction](docs/audio.md)
- [Verification results](docs/verification.md)

```sh
./tools/godot --headless --path . --script tests/test_game.gd
./tools/godot --headless --path . --script tests/test_casino.gd
./tools/godot --headless --path . --script tests/test_interface.gd
./tools/godot --headless --path . --script tests/test_narrative.gd
./tools/godot --headless --path . --script tests/test_modal_layout.gd
./tools/godot --headless --path . --script tests/test_action_intent.gd
./tools/godot --headless --path . --script tests/test_upgrade_routes.gd
./tools/godot --headless --path . --script tests/test_upgrade_interface.gd
./tools/godot --headless --path . --script tests/test_upgrade_visuals.gd
./tools/godot --headless --path . --script tests/test_web_companion.gd
./tools/godot --headless --path . --script tests/test_window_responsive.gd
./tools/godot --headless --path . --script tests/test_travel_cutscenes.gd
./tools/godot --headless --path . --script tests/test_identity_romance.gd
./tools/godot --headless --path . --script tests/test_profile_interface.gd
./tools/godot --headless --path . --script tests/test_lux.gd
./tools/godot --path . --audio-driver Dummy --script tests/test_dressing_room.gd -- --lux-shots
./tools/godot --headless --path . --script tests/test_encounter_visuals.gd
./tools/godot --headless --path . --script tests/test_qa_bridge.gd
./tools/godot --headless --path . --script tests/test_console_input.gd
./tools/godot --headless --path . --script tests/test_neon_city.gd
./tools/godot --path . --audio-driver Dummy --resolution 360x240 --script tests/test_cast_art.gd
./tools/godot --headless --path . --script tests/test_memory_lifecycle.gd
./tools/godot --headless --path . --script tests/test_midnight_games.gd
./tools/godot --headless --path . --script tests/test_midnight_interface.gd
./tools/godot --headless --path . --script tests/test_wrap_party.gd
./tools/godot --path . --audio-driver Dummy --script tests/test_midnight_interface.gd -- --midnight-shots
./tools/godot --headless --path . --script tests/test_party_games.gd
./tools/godot --headless --path . --script tests/test_party_interface.gd
./tools/godot --headless --path . --script tests/test_party_ai_interface.gd
node --test tests/test_jev_client.mjs tests/test_party_jev.mjs
./tools/godot --headless --path . -- --smoke-ui
node tools/mcp-smoke.mjs
./tools/package.sh all
```

`game_state.gd` owns the independent model; `main.gd` renders it; `actor.gd` draws the actors; `world_effects.gd` selects state-aware backgrounds and draws puzzle props; `travel_cutscene.gd` presents route-aware travel vignettes; `encounter_cutscene.gd` stages private invitations and comic aftermath; `sound_effects.gd` supplies offline cues; `web_companion.gd` mirrors visible controls into readable HTML; `casino_panel.gd` owns the casino tables; `party_games.gd` owns deterministic party rules; `party_panel.gd` and `party_table.gd` present the games; `party_hosts.gd` and `party_actor_art.gd` supply the hosts. `tools/party-jev.mjs` is the optional server-only local rival service. See [the TypeSafe research and operating limits](docs/party-jev-research.md). `docs/`, `reference/`, development tools and tests are excluded from released game packs. No historical game binaries or original game assets are shipped in the builds.

The supplied walkthrough is retained untouched at the project root. This is an unofficial fan project; the original game names and characters belong to their respective owners.
