# Last Call in Lost Wages — design and scope

This project is a complete, compact Godot adventure with a beginning, a connected inventory-puzzle route, and an ending. It is an **unofficial hybrid reimagining**, not an exact preservation of Softporn Adventure or either commercial version of Leisure Suit Larry 1. Historical evidence and the original puzzle map are in [research.md](research.md); the implemented solution is in [walkthrough.md](walkthrough.md).

## Neon edition

Godot keeps the existing puzzles, manual saves, autosaves and native build in sync with the Web edition. The rooms combine widescreen painted environments with animated vector actors. The city map uses a separate real-time 3D viewport. Its selectable pins follow the camera and its destination list remains usable without dragging or zooming. A controller or keyboard can walk, choose a target and act through the same callbacks as a mouse click. Opening Pockets shows the plan alongside the inventory.

The first launch shows one adults-only content notice before setup or resume. Dismissing it is a local preference, independent of the evening and any save files. An isolated QA session starts fresh and skips the notice. The public Web game uses the offline opponents and never needs a secret. See the [art notes](neon-art.md) and [controls](../README.md#controls).

## What the adaptation keeps

The player explores a ridiculous nightlife district in a conspicuously optimistic leisure suit. A knowing narrator turns observation, failure, and improbable object combinations into comedy. The city is small enough to learn, but early discoveries become useful several locations later.

The route retains the predecessor's recognizable chain: drink for remote, bathroom password, television distraction, candy, casino pass, disco gifts and dance, telephone clue, wine for knife, rope and window access, hotel gate, seeds plus water, and an apple at the rooftop finale. These are adapted dependencies with newly written dialogue and motivation. The character, white-suit silhouette, narrator and illustrated-room presentation evoke Larry; BELLYBUTTON, channel six, 555-0987 and the grown-apple puzzle follow the supplied Softporn route.

The setting is an intentionally imagined late-1980s Lost Wages, rather than Softporn's stated year 2020 and Lost Vagueness. The economy starts at $80 and has its own prices. This continuity choice is explicit: historical details from the two games are selected for a new playable version rather than presented as one original release.

## What changes, and why

| Original structural element | This version | Design reason |
|---|---|---|
| Text parser as the principal interface | Four verbs, labeled targets, inventory and optional parser | Preserve experimentation while making available actions discoverable |
| Repeated taxi fees and travel friction | Connected named exits; city overview | Keep the compact city's relationships understandable |
| Repeated random gambling to fund progress | Optional animated slots and playable blackjack; recovery grant | The required shopping costs $32, so the route does not require grinding or lucky outcomes |
| Gifts as a seduction transaction | Didi needs stage props; a dance is a voluntary social moment | Give the NPC a purpose and a voice beyond being a reward |
| Original bedroom/chapel/honeymoon dependencies | Cabaret and stage-manager introduction | Retain the gift/phone/knife/rope chain in a shorter coherent subplot |
| Pills given at the hotel gate | Espresso voucher, machine and receptionist invitation | Preserve the multi-step favor without copying the original drug gate |
| Break-in and dangerous escape | A sticking service window and a secured access route | Preserve rope/tool callbacks and slapstick in the revised story |
| One-night seduction ambition | Get laid with Eve or Adam after the shared rooftop story, apple puzzle and accepted invitation | Preserve the adult farce while giving both characters a voice |
| Deaths, inventory friction and expiration pressure | Persistent progress with no death timer or inventory limit | Let the player explore jokes and solve puzzles without replaying large sections |

The game remains suggestive adult comedy: nightlife, romantic misreadings, inflated confidence, double meanings, and a narrator who recognizes every bad idea before Larry does. Intimacy stays offscreen. Character interactions should convey willing participation through their own dialogue; repeating explanatory content notes in every scene weakens the joke.

## Implemented content and systems

The current content model contains **13 logical locations**, **18 inventory objects**, and **25 distinct scoring milestones** worth up to **100 points**. These are data-driven locations rendered through one main interface, not thirteen separate hand-authored Godot scenes.

- Exploration with scene targets, four action verbs, movement feedback, room exits, and visible interaction labels. TAKE collects loose objects and refuses people or immovable machines; USE operates activities. Buying whiskey uses USE on Lefty or the BUY WHISKEY command.
- Item collection, purchases, safe unsuccessful combinations, multi-room prerequisites and persistent room gates.
- Optional command input with aliases, including LOOK, TALK, TAKE, USE, BUY, GIVE, GO, DANCE, CALL, inventory, journal, hints, save and load.
- A current objective and a journal that records discoveries, including ordinary conversations about favors, without repeating identical entries. Completed favors change NPC replies and relevant room/object descriptions. Objectives distinguish exposing an item, collecting it, and delivering it. After receiving the rooftop invitation, guidance introduces Eve before proposing her apple; earlier gardening remains valid.
- The **Show next step** button identifies the next outstanding prerequisite and labels its response as containing spoilers. It supplies a direct solution, not a graduated hint system.
- A manual save slot and an autosave file containing location, inventory, progress flags, money, score, action count and journal. A launch with an existing autosave offers **Continue evening**; Help also provides **Restore autosave**. Invalid save data is rejected before replacing live progress.
- Optional animated slots with an inspectable four-spin cycle, and blackjack with a shuffled deck, Hit/Stand, flexible aces and $5/$10/$20 stakes. The dealer stands on 17; a natural blackjack pays 3:2 profit, rounded down to whole dollars. A cashier recovery grant is available below $10.
- An optional Didi follow-up acknowledges the stage manager's message and the completed cabaret props without adding another required exchange or score award.
- A rooftop story with Eve or Adam, selected from the player profile. The apple, a story and listening unlock a private invitation. Accepting it completes the evening with a suggestive curtain scene and an explicit non-graphic “got laid” outcome. Friendly or deferred-party choices keep the night open; the completion screen allows further exploration or restart.
- Thirteen new illustrated backgrounds, independent animated geometric pixel actors with a dance animation, visible planted seeds and a growing apple tree, a looping original music bed and a mute control. Harvesting removes the fruit while leaving the tree.

The narrative tracks an action count but does not simulate an expiring night. The displayed clock is atmosphere, not a countdown. Walking supplies visual feedback; it is not a free-roaming physical simulation with navigation obstacles. Accepted travel now plays a 3.5–4.4 second vignette showing departure, transit and arrival. Doors, walks, taxis, elevators, secured rope crossings and terraces receive distinct staging with authored, rotating innuendo. Each scene is skippable; reduced-motion mode uses a one-second still card. The deterministic model validates the route and commits movement once, before animation; saving/reloading never requires replaying the movie, and a blocked or same-room request has no movie. Map travel follows the existing connected route while showing one montage for the chosen destination. Taxi visuals add no fees.

## Identity, attraction and optional encounters

The dressing room offers Larry (he/him), Lisa or Melisa (she/her) and Lux (they/them). All three default to bisexual. Larry and Lisa keep their original opposite, same or mixed cast rules, including the opposite-gender rooftop date for their bisexual evenings. Nonbinary Lux can choose women and Eve, men and Adam, or a mixed cast with a separate choice of rooftop date. The version 3 save stores that date in the Lux profile. Classic profiles keep their existing shape.

Lux has a hand-drawn glam wardrobe, a distinct travel script and a dance with Didi at Studio 69. The Platform Panic earns the same one-time dance milestone as the other dances. The player can leave the performance immediately, replay it or watch a still pose with reduced motion. Identity affects presentation and casting. All three leads can earn the same score and pursue every quest.

Three optional NPCs elsewhere in the city occupy existing rooms: a backstage costumier, casino magician and garden photographer. Each has a visible clue and two proposed solutions, followed by a separate flirtation and invitation. Wrong answers and declining are recoverable. Helping does not silently start an encounter. Bisexual characters meet both genders; other configurations have a compatible cast. A completed encounter adds a journal memory, never repeatable points or money. These authored surprise meetings are stable within an evening, not randomly rerolled on each visit.

The main objective is **get laid with Eve or Adam before sunrise**. Optional flings remain detours. A short skippable private-scene animation shows fully clothed characters approaching a doorway, closing curtains, a Do Not Disturb gag and non-graphic aftermath. Reduced motion uses still staging. The deterministic model resolves acceptance and saves it before the scene, so interruption or skipping cannot duplicate state. Rendering does not award encounters. The winning encounter has a distinct 12-second, four-act rooftop finale: invitation, mutual approach, comic curtain interlude, and both characters together at sunrise. Reduced motion shows the still final tableau for three seconds. Replay is available only after the earned ending, changes no game state or save, and returns to the ending panel. All participants are adults.

Five additional adult regulars sit at Lefty's, with distinct quiff, curls, cook, hat and biker silhouettes. Each has a two- or three-step favor: jukebox style/tempo, a Salon alias and privacy signal, an ordered zero-proof recipe, a three-beat audition, or an open-road and rally-badge deduction. Public clues are on a carried slip or at the hotel guestbook, shop magazines, alley busker and street newspaper. Each favor has three authored variants. A local RNG chooses the seating and variants once per new evening; revisits and saves do not reroll them. Wrong answers reset only that puzzle step, without spending inventory or money. Helping leads to a separate flirtation and explicit accept/decline choice. Roxanne/Rex is an independent escort; an agreed $20 fee is visible before acceptance, charged exactly once, and never charged for a decline or insufficient funds. All five remain optional, add no exploration points, and preserve the Eve/Adam final objective. After-party text recognizes already-completed endings.

Save version 3 includes validated identity/orientation plus the bar seed, seat order, variants and independent puzzle progress. All bar data is validated before a load can change live state. Version 2 profiles and endings are retained; their file content deterministically supplies a new bar evening during migration. Version 1 saves default to Larry/bisexual and preserve progress and points; an old completed save reopens the revised finale without awarding the existing ending milestone twice. New-game choices remain a draft until the player starts; cancel preserves the current evening.

## Every game on the Strip

Three adults occupy plausible social spaces: Max/Moxie, an off-duty cabbie beside the taxi stand; Chaz/Chloe, a party host in the hotel lounge; and Ace/Dee, a billiards regular at Studio 69. Their appearance and names follow the same orientation rules as the existing cast. In bisexual evenings, the cabbie and pool regular are men and the lounge host is a woman. They inherit face-safe labels, hover/action reactions, portraits, and matching optional encounter cutscenes.

The running joke is that every game here is a strip game. The actual play differs:

- **Strip Poker:** three hands of five-card draw from a 52-card deck. Select up to three discards, draw once, compare standard hand ranks and kickers. One outfit layer per losing hand; ties change neither score nor clothing.
- **Strip Never Have I Ever:** five unique prompts from a 24-scenario bank. Answer as the fictional protagonist, or Pass. The host has an authored confession, plus a context-selected quip from eight reviewed reactions. There is no winner and no drinking mechanic. A Pass changes no player clothing and needs no explanation.
- **Strip Pool:** three skill shots with visible cue, object ball, target pocket, angle guide and distance. Tune the angle in five-degree steps and power in ten-unit steps. Each power unit covers ten table units; enough power pockets the ball, and excessive power scratches. This is a compact aiming challenge, not a full billiards simulation.

Each match begins with a curtain introduction. Short, skippable interludes stage reactions and costume changes between rounds. Losing three layers ends in a courtesy robe; subsequent confessions cannot strip it. Reduced motion uses still poses. All games are optional and free, with rematches and an immediate exit. They never change cash, inventory or the main exploration score. Finishing any session, regardless of score, opens a separate flirtation and invitation. A match cannot manufacture consent or complete the Eve/Adam story.

Completed-session and encounter flags use the existing version-3 save format. In-progress hands and costume states are transient: leaving or reloading abandons the match without a penalty. A new match reshuffles or draws a new scenario. The main adventure is saved independently of the party panel.

`party_games.gd` owns deterministic game state and accepts only actions valid at its current revision. `party_panel.gd` handles controls, animation and a cancellable optional rival request; `party_table.gd` draws the cards, prompt stage and pool geometry. The local preview's server-only Jev service receives the rival's own cards and public discard count, or the fictional confession context. It chooses from a closed set of legal policies/reviewed quips. It sees no opposing cards, deck order, save or quest flags. All rules, scoring and execution remain in code. A short deadline, strict validation and local fallback keep the game playable without the service. Closing, rematching and changed revisions invalidate outstanding work; Pass never needs a call. Normal hosted Web exports use local decisions, and QA playtests do not activate this optional service. [Research, bounded experiments and service limits](party-jev-research.md).

## Room 69 and the morning after

Didi’s suite is a playable detour. Chaz or Chloe can take you there from the hotel lobby, Didi can invite you after the cabaret, and the rooftop conversation lets you put off the private invitation to go to the party. The return button brings you back to the room you left. A fourth entrance in the victory screen returns to the pool deck.

- In **Key Party**, a matching key only works when both invitations agree. Every three-round deal includes a match and a case where the best answer is to leave the keys in the bowl. Any miss gets an explanation and another try.
- In **Skin Flick Foley**, the player dubs three scenes in a low-budget movie. Every sound has a written equivalent. There are 17 scenarios and 11 synthesized sound effects across the two games. The prompts, feedback and rules are local.
- Each completed game leaves one wrapper clue in the journal. The saved evening seed determines the color and shape, so loading between games gives the same answer. A correct wrapper reveals the Golden Ticket. No one has agreed to sex by winning a game. Every trip past the velvet rope asks again. A dance, an opt-in encounter or an exit are all valid, with identical access to the pool party.
- Five optional version-3 save flags track the two completions, ticket, dance and private party. The load validator checks prerequisites. An individual hand starts fresh after leaving. The side trip costs no money or score and cannot complete the main romance.
- The rooftop date requires an explicit choice, even if the player keeps talking. The private scene leads to a sunrise dance with four guests who can reflect earlier favors, dates and games. Golden Ticket holders get fireworks and a hidden outtake. Poses, replay and returning to the dance leave the saved game alone. Reduced motion keeps stills and manual poses.

## Sunrise Swim Club

The victory screen leads to a walkable pool deck. Each of the four guests chosen by the finale takes a station. Didi runs limbo, two others supervise the towels and the diving board, and the fourth knows the pool phone. Their conversation draws on the evening. The rooftop date offers breakfast or a chance to ask for a kiss. Both choices leave all rewards available. A completed save can reenter through Options, even if the player skipped Room 69.

The first victory at each station earns ten extra points and reveals one digit of a phone extension derived from the saved evening seed. Four hidden jokes are worth five points apiece. Seven optional version-3 save flags determine the score. Each new discovery goes into the notebook and triggers an autosave. Replaying the games or trophy show is free. Leaving halfway through a game resets the round and keeps any discovered secrets. The original ending, inventory, moves, cash and 100 exploration points are independent.

`sunrise.gd` owns cast callbacks, hints, extension and progress. `sunrise_panel.gd` connects each game to the deck, checks page revisions and handles the phone. `sunrise_deck.gd` handles walking, guest targets and the trophy animation. Limbo offers untimed steps, the towels include a peek, and the duck's predicted range and obstacles have text equivalents. Timing, pairs, trajectories and rewards are calculated locally.

## Visual direction

The backgrounds reinterpret the original game's theatrical room staging with much richer surfaces: saturated magenta and cyan neon, burgundy upholstery, aged brass, emerald tile, violet night skies and wet reflections. The room art is detailed illustration with pixel-like texture, not an attempt to reproduce the original AGI palette or exact pixel grid. Actors are deliberately simple and rendered independently so their movement is readable over the scenery.

The interface has a dark navy frame, warm cream text, mint selected actions and pink narrator accents. The 1440 × 960 design keeps an inventory and journal rail on the left, a large scene on the right, dialogue beneath the image, and verbs/parser/exits along the bottom. The layout scales as one composition to fit the window.

Image generation supplies the setting, but the game-state data remains authoritative for puzzle objects. Small actionable objects must have readable labels or independently drawn props; decorative writing in a background is not a reliable source of a puzzle password or telephone number. Venue signage and room titles should be kept consistent as art receives further polish.

Character hotspot labels prefer a position above the drawn silhouette, with either side available near the upper edge or neighboring labels. Place names before object labels, keep every target inside the scene, and avoid all NPC silhouettes. Reflow when character transforms or label sizes change; compact `+` targets follow the same rules.

NPC pixel actors perform short gestures when their body or hotspot receives hover or an action. Hover cycles through three role-appropriate cues; an active action has priority over further hover. Look raises an eyebrow, Talk animates the mouth and hands, Take produces a hands-off recoil, and Use reaches toward the player. These are reactions to an attempted action, not evidence of success; narration and deterministic rules resolve the result. Conversation panels include the matching animated character. Same-room refreshes preserve actor instances, room changes free them, and finished gestures stop redraw processing. Reduced motion holds one still pose until the cue ends. Names remain visible without a duplicate tooltip obscuring the performing face.

## Background usage by location

Each of the thirteen locations has its own illustration in `assets/backgrounds/`. These backgrounds are newly generated production art; the historical screenshots remain separate research references.

| Location ID | Background | Role |
|---|---|---|
| `street` | `street.png` | Neon district exterior and starting hub; Lefty's and a taxi are painted into the scene |
| `bar` | `bar-social.png` | Wider frontal counter for five seated regulars, WC door, staff curtain and television; original `bar.png` retained |
| `bathroom` | `bathroom.png` | Restroom, wall clues and ring discovery |
| `backroom` | `backroom.png` | Cabaret backstage, promotional candy and safety-rope gate |
| `casino` | `casino.png` | Animated slot machine, playable blackjack table, complimentary pass and cashier |
| `disco` | `disco.png` | Dance, Didi, telephone and spare-rope chain |
| `shop` | `shop.png` | Shop interior, wine purchase and espresso-voucher redemption |
| `alley` | `alley.png` | Service alley, busker exchange, apple core and loaner mallet |
| `hotel` | `hotel.png` | Reception and elevator hub |
| `balcony` | `balcony.png` | Fire escape and sticking service window, with espresso voucher reward |
| `garden` | `garden.png` | Planter, loan stool and apple-growth puzzle |
| `penthouse` | `penthouse.png` | Penthouse lounge/kitchen, high cabinet, pitcher and sink |
| `rooftop` | `rooftop.png` | Poolside conversation and finale |

Backgrounds are wide images displayed in a shallower scene viewport. With an aspect-cover display mode, some image area is cropped; hotspot coordinates must be mapped into the same visible image rectangle. Content placement should be checked against the actual picture rather than inferred from the room name. Examples that warrant particular care are the restroom sink on the left, hotel elevator on the left, television at the upper right, taxi at the lower right and rooftop pool right of center.

## Runtime design

`game_state.gd` is a `RefCounted` model that owns the locations, items, gates, rewards, commands and serialization. It can run without the main scene, which makes full-route regression checks possible. `main.gd` owns interface construction, actors, rendering, mouse/keyboard interaction, modals, audio and persistence triggers. `bar_regulars.gd` owns the optional bar stories and their saved evening. `actor.gd` draws and animates the original small characters; `bar_actor_art.gd` supplies the five seated/standing silhouettes. `world_effects.gd` renders the garden's planted seeds, tree growth and harvested-fruit state. `casino_panel.gd` supplies the animated slot reels and blackjack table, settles bets against the adventure wallet and refunds an unsettled hand when the panel closes.

UI actions should call the same state methods as parser commands. Merely displaying an item's static description is insufficient when LOOK also records a discovery. Likewise, a map that offers nonadjacent destinations must resolve a valid route through unlocked exits; checking only the destination's lock flag is not enough. These are interface/model integration requirements, not extra puzzle rules.

Historical research material is kept separately in `reference/` and excluded from Godot imports with `.gdignore`. Its screenshot gallery records sources and provenance. Production room art, actor drawings, dialogue, music and game code are newly authored for this project.

## Deferred scope

This build does not claim parity with every mechanism, joke, location or branch from either historical game. In particular, it does not include:

- Exact original dialogue, sprites, music, score system or age-trivia gate.
- The original paid-encounter, wedding, honeymoon, inflatable-doll or mushroom-teleport scenes.
- Blackjack split, double-down or insurance options; simulated taxi service, a dynamic clock or a death system.
- Fully animated character portraits, lip sync, voice acting or long-form cinematic story sequences. Short travel and private-encounter vignettes are included.
- A physically navigable city, obstacle-aware pathfinding, localization or touch-specific interface layout.
- A fully open natural-language parser or combinatorial responses for every possible object pair.

These are development opportunities, not hidden prerequisites to reach the current ending. The current acceptance target is a polished, understandable complete adapted route with reliable inventory, room gates, saves, hints and a satisfying finale. Historical research, code-level tests and a successful launch are complementary evidence; none replaces playing the visible interface from the first room through completion.
