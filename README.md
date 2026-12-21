# Starberry Vale 0.9.1

A family learning adventure in Godot 4. Pip and five friends explore a valley where numbers and words bring back the stars. This is the editable Godot project. The original browser game remains a separate edition. There are no accounts, purchases, ads, analytics or external dependencies in the game.

## Start on your Mac

1. Extract the ZIP and keep its contents together.
2. Open the standard Godot 4 editor. The project was tested in Godot 4.7 stable with the Compatibility renderer. No C# setup is needed.
3. In Project Manager choose **Import**, select **project.godot** in the extracted folder, then open the project. Let asset importing finish.
4. Click **Run Project** in the upper right or press F5 (Fn + F5 on some Mac keyboards). The map opens directly. The map and standard screens are built at runtime. Open `ui/pebblebrook.tscn` to edit the village, `ui/glowreed_marsh.tscn` to edit the marsh, `ui/garden.tscn` to edit the garden, or `ui/explorer_actor.tscn` to inspect the explorer’s layers and pivots.
5. Click **Village** and follow the little storm to the Rain Bell, **Play** to rescue Clover, **Glowreed Marsh** to visit Nori, or **Trails** for a quick movement game.

Run the project directly from the editor, or use the private Mac build procedure below.

## Pick up where you left off

The map opens with **Play**, **Resume** or **Replay** selected for the current rescue. **My Adventures → Continue** lists paused work in map order, three entries per page. Use **Listen** to hear the current page. The village and marsh tabs still show keepsakes, stamps and the next visit. **Garden** also shows **Finish picnic** when the table is halfway set. These shortcuts only open the saved activity.

**Practice with Pip** resumes a paused round when the focus matches or is Off. If a different focus is eligible, keep the current skill or explicitly start the new one. Earlier results stay in the report. A newly ineligible focus still lets you finish the saved round. A failed replacement offers Retry and Cancel.

| Where | Controller | Keyboard and pointer |
| --- | --- | --- |
| Map, journal and panels | D-pad or left stick to choose. Bottom face button to confirm. Right face button to go back. | Arrows or Tab, then Enter or Space. Escape goes back. Click or tap an action. |
| Garden, Pebblebrook, marsh | Left stick to walk. Confirm uses the nearby sign. D-pad switches to choosing a sign, then Confirm walks up to it. | Arrows or WASD to walk, E to use, or tap a sign to approach it. |
| Meadow and trails | Left stick to steer, or D-pad and Confirm to approach a star or trail marker. | Arrows or WASD to steer, or tap a star or trail marker. |
| Rescue questions | Move to a choice, star, Hint or Listen with the D-pad, then Confirm. | Tab and Enter, tap a choice, or use 1, 2 or 3 for an answer. |

Switch input methods as you play. A controller press submits once, and a held stick stops carrying movement into a new screen. The Mac’s native file picker for importing or exporting a save uses the system’s usual keyboard or pointer controls.

## Open the private Mac playtest

In the local build folder, double-click **Play Starberry Vale.command** and choose **Start sample adventure**. The next time, choose **Resume sample**. Use **Open backup folder** to find your test copies. Choose **Controller check** for a separate practice profile with all five friends home. Keep the launcher beside **Starberry Vale.app**.

The game shows **Sample adventure** or **Controller check** when one is active. Each has its own persistent slot under `~/Library/Application Support/Godot/app_userdata/Starberry Vale/Playtest/`. The default app launch still opens the normal game. **Reset sample** requires confirmation and restores the selected test profile to its starting point. The controller check and sample have separate saves and backups.

To check a backup, use **Parent settings → Export save**, then **Import save** to preview that copy. Compare the current and incoming stars, friends, paused activities and one keepsake or task. Cancel keeps your current profile. After recovery, **Save a separate copy** offers the same export to a new file. The game retains unreadable originals when all available copies fail validation.

### Build the local Mac folder

Install the macOS export templates that match the Godot 4.7 stable editor. Run this from the source project root.

```sh
output=$(mktemp -d /private/tmp/starberry-playtest.XXXXXX)
sh tools/build-macos.sh "$output"
```

The script builds in a disposable project copy and writes a private universal ZIP, an unpacked app, the launcher and verification logs outside the checkout. A folder with an existing archive is refused. Set `GODOT_BIN` to a different editor executable or `STARBERRY_TEMPLATES` to the folder containing its matching `version.txt` and `macos.zip`.

For a terminal launch of an already-built sample, run the app executable with `-- --sample-adventure` or `-- --controller-check`. The sample argument is checked before the save is opened. Use a disposable HOME and XDG_DATA_HOME when running the automated suites.

## Bring over browser progress

Open the original game in the same browser and file location where you played. Select the gear and **Save a copy**. In Godot, run the project, click the gear, choose **Import save**, select that JSON and review the star total before confirming. Import replaces the active Godot profile. Use **Export save** first if you want to keep an existing Godot profile too.

Browser progress transfers in one direction. The importer retains friends, leader, stars, garden choices, skill counts, difficulty, completed questions and meadow pickups. A browser transfer generates a fresh unfinished question using the legacy deck. Godot saves preserve the exact pending question, answer order, disabled choices and visible help. Version 0.9.1 writes schema v9 to the existing `user://vale-v2.json` slot. Browser v1 through Godot v8 start with an unset picnic. Godot v8 imports keep the Moonbridge, concert and miniature practice. Browser v1 through Godot v7 start with an untouched marsh. Godot v7 imports keep the entire Firefly Post adventure. Browser v1 through Godot v6 start with a letter waiting at the Village Post. Imported Godot v6 profiles carry forward the Rain Bell, crafted keepsakes and banked pairs. Browser v1 through Godot v5 start with an untouched rain bell. Godot v5 also carries forward the exact rescue, Pip practice, learning history, wardrobe and village sessions. Godot v2–v4 pending questions use their original rolls and deck indices. Older saves combined Hint with misses, so the upgrade keeps visible help and restores the Hint flag only when the old help flag had no recorded miss. Historical skill totals transfer without adding to the recent history. Browser v1, Godot v2 and Godot v3 profiles start in animal mode with their existing friend and the base outfit. Godot v2 and later also carry forward reduced motion and trails. Godot v3 and later preserve the active village tasks, jar contents, assistance, totals and lantern site. Earlier profiles get credit for already rescuing Clover or hanging the village lantern.

The companion ID, play mode and outfit are saved separately. The Leaf Badge and Lantern Pin unlock directly from rescue and village progress. Validated temporary files and backups protect the last working profile. If an outfit write fails, **Retry** keeps the draft available and **Cancel** discards it. If a progress or village write fails, use **Retry save**. A browser never receives updates from Godot.

## For families

- Open **Friends** from the map to see your party. **Play as my friend** is the starting mode. **Play as my explorer** brings the chosen friend along in Pebblebrook and the meadow. Tap **Take [friend]** or **Play as [friend]** to choose them. Garden also lets you choose a friend while keeping your mode and outfit.
- **My Explorer** has four skin tones, three hairstyles, three coats and three scarves. Use **Done** to save or **Cancel** or Escape to put the old outfit back. **Walk preview** shows the steps with motion on. The **Leaf Badge** comes from rescuing Clover. The **Lantern Pin** comes from hanging the first Pebblebrook lantern at either post. Both are free and stay available through replays.
- **Field Guide** opens each friend’s illustrated story. Read Pip’s page right away and rescue the other friends to unlock their pages. **Listen** and **Stop** control narration. Use the separate party button to choose a friend. After a rescue, the result screen opens that friend’s page directly and still offers the garden gift.

- In **Village**, click or tap the lawn to walk. Click an object to walk up and use it, or walk with arrows or WASD and press **E** beside the object. **Map** or Escape takes you back.
- Read the sign, find the Moon or Sun basket, and gather seeds for its jar. Each visit to a seed patch adds one seed. Use **Return 1 seed** to fix the count and **Check jar** to submit it. Blue marks are fixed lights, and gold marks are seeds you added. **Listen** reads the instruction when an English voice is available. **Hint** offers help on the current clue or jar task.
- Hang the light at the Cottage or Bridge. Either works. **Move lantern** changes its location. **Play again** starts a new clue and jar task and keeps the light in the village. Parent settings reports independent and assisted completions separately for village reading and math. Hints and incorrect submissions count as assisted. Listening and adjusting seeds before Check do not.

- In **Village**, follow the little storm to the **Rain Bell**. Help Rumblebud find the clapper, read which spell mark to touch, and add enough drops to ring the bell. **Change helper** is available until the clapper is found. Each rescued friend has a different action, and Pip can help on a fresh map.
- The first two completed storms each earn a smooth reed and a sky bead. At the **Workbench**, place one reed and one bead, preview a keepsake, then choose **Build**. The Rain Chime hangs by the cottage. The Lily Raft sails on the restored pool. You can bank both pairs and build in either order. Replays keep the filled pool and built keepsakes. Tap a keepsake or walk to it and press **E**.
- **Village** or Escape closes the foreground panel and returns control to town. **Map** returns directly to the map. Tab and Enter operate panel controls. The bell, bench, pond and lantern can be visited independently.

- On the map, **My Adventures** has Continue, Pebblebrook and Glowreed Marsh tabs. Each action highlights a landmark in that region. The Pebblebrook tab shows the lantern, Rain Bell, workbench and mail. A bench entry can be ready while another storm is underway.
- Meet **Flick** at the **Village Post**. Pick up a letter, read the address and choose **Stepping Lights** or **Resting Bloom**. Walk past both light stones to wake them, or visit the bloom and wake the fireflies with your companion. Light the path and find the correct mailbox. Each mailbox keeps its raised flag after the first delivery. Visit it again to read the reply, or open **Stamp book** at the post.
- The village **Mail** button shows the letter’s next action, optional Listen and any available Hint. **Village tasks** brings back the lantern instructions. Escape or **Village** closes the mail panel. **Map** leaves the letter ready to continue later.

- A rescue has two math and two reading prompts. Click an answer or use 1, 2 or 3. **Hint** offers help. A missed choice costs nothing. **Listen** uses a system English voice when one is available. The sound control affects musical cues separately.
- In the meadow click a star or use the arrow keys. No timer. Each question and star is worth one point. At 35 stars the garden glows. Choose a gift after each rescue and visit **Garden** to change it. **Friends** lets any rescued companion lead or follow.
- Click **Map** or press Escape to leave a rescue. **Resume** continues it. Choosing a different unlocked rescue asks before replacing the unfinished one.
- **Trails** has the existing number and word trails and **Practice with Pip**. Try three short activities with your selected companion. Move berries, group ten stars, arrange letters and phrases, or choose the relevant sentence in a story. Use Tab and Enter, a pointer, or tap. Check as many times as needed. **Map** leaves the round and **Resume practice** picks it back up. A partially played number or word trail still restarts when you leave.
- **Parent settings** offers separate Auto and three fixed levels for math and reading. Fixed levels apply to new tasks and keep paused work intact. **Skill details** shows each skill’s recent sample and where it came from, alongside lifetime rescue counts. Select one **Focus** and **Start 3 activities**, or choose **Focus off**. With Off, Trails rotates through skills eligible at the current levels. If a fixed level excludes the selected focus, Skill details shows the available alternatives. Pebblebrook has its own progress and assistance summary.
- **Independent** means a correct first submission without Hint. **With a hint** means Hint preceded a correct first submission. **After a retry** means there was a wrong submission, even if Hint was also used. Listen, navigation and moving pieces before checking do not count as help. Recent results use rescue and Pip activities. Pip practice leaves rescue stars, friends, rewards and lifetime rescue counts intact.

## How Auto chooses activities

Each skill starts in its first eligible band and retains up to eight completions. With a full window at the current band, four independent results in the last five raise the skill one band. Two assisted results in the last three step it down one eligible band, or offer extra guidance at the first band. A strong window at that first band removes extra guidance before another window can raise the band. A change starts a fresh evidence window. Fixed-level and legacy tasks appear in the report and stay outside Auto decisions. Some three-item rounds already in progress will finish at the band where they started. These thresholds are game tuning for choosing the next activity.

Rescues alternate math and reading and ordinarily pick the eligible skill that has waited longest. One in six selection slots can prioritize a skill with recent help and another can review a recently independent skill. Under Auto, a prerequisite gets an introduction before its dependent skill enters rotation. An introduction or recorded activity is enough to count, and fixed settings can introduce a skill whose prerequisite is from another band. Rescues and village progression have no accuracy gates. Pebblebrook retains its original Auto band until it has evidence on at least three skills in that subject and a tuning change occurs. It then uses the lower median of the observed bands for new village tasks. The village band never writes back to individual skills.

## Rain Bell tasks and saves

The rain bell freezes its own tasks at the start of a storm. Its replay number selects the clue, mark order, helper layout and drop count. With a fixed level, the respective subject uses that band. In Auto, reading uses evidence from Story comprehension at Exploring, Missing words at Growing, or Initial-letter matching at Getting started, in that order. Math looks up Missing addends, Addition, then Counting, using the selected skill’s existing band and extra guidance. A fresh profile matches a printed initial and counts a few drops. The bell reads skill state without recording learning outcomes.

Schema v6 stores the helper, action position or step, clue ID and order, drop task, decisions and assistance. It derives the wet pool from the number of awarded pairs and derives spendable materials from awards minus distinct built recipes. A failed ring or build write leaves the last committed progress in place. **Retry save** attempts the same transition. The workbench preview stays open until you build or go back. Authored weather clues and their answered review sheet are in [docs/rain-bell-review.md](docs/rain-bell-review.md).

## Firefly Post authoring and saves

The post holds one letter at a time. The saved turn rotates Acorn, Feather and Moon, and alternates their clue variants on later visits. Reading and math use the same read-only difficulty lookup as the Rain Bell and freeze independently when a letter is accepted. The post has its own route, partial light array, hints, wrong mailbox and receipt. Stamps and mailbox flags share the same durable record. **Retry save** commits a posting or other action after a failed write.

`content/firefly_post.json` defines locations, links, hints, allowed actions, numeric bounds and one-time rewards. For example, the `lights` step links to `deliver` with `"action": "check_lights"` and `"requires": ["travel"]`. A location ID references an authored scene marker, and the validator checks its approach along the same walkable ground as the player. A link can grant an illustrated reward with `"once": true`. The test-only `post_quest_example.json` uses the same transition code to visit the bloom before the post and award a different sketch. See the [Firefly Post review sheet](docs/firefly-post-review.md) for every clue, answer, distractor and hint. The supported review values are `pending adult review` and `reviewed`. All new clues await adult review.

## Glowreed Marsh and Moonbridge authoring

- Visit from the map, the ferry sign on Pebblebrook’s far bank, or **My Adventures → Glowreed Marsh**. Pip can travel on a fresh profile. Tap a sign to walk up to it or use arrows or WASD and press **E** nearby. Tab and Enter also operate signs and panels.
- Read the score at the workshop. The score stays on screen as you visit Bell, Drum and Shell. Each correct press adds a picture. **Listen** reads the printed words when a system voice is available. **Hint** gives the next cue. **Clear score** starts the sequence again.
- Pick planks at the workshop and check the fit. **Undo** removes the last loose piece or the overhang preview. **Clear loose pieces** keeps the fixed span. After the fit saves, walk across, touch the moon lily and choose a concert leader. The memento appears on the marsh journal tab.
- Revisit the stage to change the performance or try a **New practice** at the workshop. The miniature span uses the next score and layout for the currently selected bands. The saved bridge and canopy stay available. **Map** leaves a paused round ready to resume.

`content/moonbridge.json` uses the shared graph with kind `marsh`. Its location IDs refer to the editable approaches in `ui/glowreed_marsh.tscn`. The validator tests both versions of the ground, including the ferry and workshop before repair and the stage after repair. Stock entries are individual pieces, including when their lengths match. Middle and upper layouts require multiple distinct length combinations. The [Moonbridge review sheet](docs/moonbridge-review.md) lists the answers, hints and editorial status.

Keep the v1 score and plank recipe IDs, content order, text and stock stable for paused saves. Use a new recipe version to change a shipped recipe’s meaning. Schema v8 persists the ordered plank identities on the real span, progress on an optional miniature, the last safe landmark and the one-time memento. **Retry save** keeps a failed repair or performance draft available while the marsh remains open.

## The Living Garden and Pip’s Starlight Picnic

- Use **Garden** or the painted home on the map. Tap a sign to walk there, or use arrows or WASD and press **E** nearby. Tab and Enter select any sign or control. **Party** changes who you bring. **Friends** opens the wardrobe and Field Guide. **Map** leaves the garden and its adventures ready to resume.
- Visit the five beds to meet their gifts. **Change gift** lets you try either choice on the lawn and confirm with **Plant gift**. The rescue result opens the same preview. **Cancel** restores the previous planting.
- Each star lights one bulb in the five-part garland, through 35. Replays also add lights. **Garden stories** explains the garland and where each souvenir came from. Choose a postcard to reread an earned reply, or try the frog music box after a Moonbridge concert.
- Find Pip’s basket and read the invitation. Pick Leaf, Moon or Sun, then follow the berry instruction. Add, return or transfer individual berries, or undo the last move. The colored rims distinguish fixed berries and paired moves. Choose **Sunshine** or **Starlight** after the plates are right. Both scenes are available from the start. A new picnic keeps the previous table visible until you save its replacement.

`content/starlight_picnic.json` contains 18 place cards and nine berry trays across the three bands. Keep v1 recipe IDs, artifact order, choices and counts stable for paused saves. Author new recipes using the stable fabric IDs and a concrete picture cue. Plain initials must match exactly one label. Getting started leaves a spare, Growing distributes the complete stock equally, and Exploring preserves Pip’s fixed berries while using the remaining stock. The [review sheet](docs/starlight-picnic-review.md) lists the keys, hints and pending editorial status.

The picnic reads the separate subject settings when a round starts. Schema v9 keeps the active invitation and plates separate from the published table and five gift IDs. Gift and picnic changes use validated temporary saves. **Retry save** keeps the proposed action ready while the panel is open. Moonbridge’s v8 rotation fix keeps inactive cursors intact while validating the most recent provable selection.

## Reading content and adult review

`content/reading.json` retains the original 60 entries in their shipped order. The twelve entries under the legacy key **Letter sounds** are all printed initial-letter matching. Their prompts are **sun, moon, pig, fish, cat, dog, log, hat, red, bat, top, nest**, in that order. New letter recognition matches upper and lower case. New short-vowel blending uses written words and tiles. Story comprehension can use optional offline narration or the same story on screen. Listen reads instructions or clues without reading out decoding answers. Assessed spoken phonics is outside the rotation until local clips are verified. No available system voice is required to play.

The rows in `content/practice_reading.json` are original draft material awaiting adult review. Letter rows contain the uppercase letter, its lowercase match and two distractors. Blending rows contain a clue, a short word and two distractors. Sentence rows have three ordered pieces. Story rows contain a two-sentence passage, a question, the answer, two distractors and a unique evidence phrase. The catalogue defines IDs, bands, prerequisites, sources, feedback and response styles. Keep existing source rows and recipe semantics stable for pending saves, and add a recipe version when necessary to preserve their behavior.

Adult review checklist:

- Read each item in both modes and check that the vocabulary, spelling, punctuation and prompt suit a beginning reader.
- Solve it aloud, then through the visual route. Verify that exactly one answer or arrangement fits and that the selected evidence supports it.
- Try the distractors and Hint. Look for accidental alternative words, clues that depend on local knowledge, and any narration that gives away a decoding response.
- Try it with a child and mark the item reviewed only after resolving any ambiguous wording or interactions.

## Project layout

| Location | Responsibility |
| --- | --- |
| main.tscn and main.gd | Startup, routes, audio, speech and save actions |
| core/adventure.gd | Rescue progression, rewards, interaction state and isolated practice sessions |
| core/catalogue.gd and core/learning.gd | Skill definitions, rotation, recent evidence and Auto bands |
| core/lessons.gd and content/ | Versioned task generation, original reading deck and new practice items |
| core/explorer.gd and core/field_guide.gd | Allowed outfits, milestone unlocks and guide content checks |
| content/field_guide.json | Six friend stories and rescue-location clues |
| ui/party.gd and ui/explorer_actor.tscn | Friends, wardrobe, guide pages and shared explorer rig |
| core/walk_history.gd | Follower positions sampled along the leader’s path |
| core/quest_flow.gd, core/delivery.gd and content/firefly_post.json | Quest graph validation, letter state and authored delivery |
| ui/adventures.gd, ui/post_panel.gd and assets/post/ | Village journal, mail interface and original post artwork |
| core/moonbridge.gd, core/marsh_ground.gd and content/moonbridge.json | Frozen marsh rounds, graph transitions and scene geometry |
| ui/glowreed_marsh.tscn, ui/glowreed_marsh.gd and assets/marsh/ | Editable boardwalk, workshop and concert |
| core/picnic.gd and content/starlight_picnic.json | Versioned place cards, berry layouts and save validation |
| ui/garden.tscn, ui/garden.gd, ui/garden_panel.gd and assets/garden/ | Editable garden paths, gifts, keepsakes and picnic controls |
| core/rain_bell.gd and content/rain_bell.json | Weather puzzle choices, replay, materials and validated clue content |
| ui/rain_panel.gd and assets/rain/ | Weather and workbench panels, original scenery and prop art |
| core/village.gd | Frozen village tasks, quest transitions and independent progress |
| ui/pebblebrook.tscn and ui/village.gd | Editable village scene, walking, interaction and HUD |
| core/save_store.gd | Schema validation, browser transfer, recovery and backup |
| ui/page.gd | Shared Godot controls, pet atlas, typography and motion |
| ui/map.gd, quest.gd, meadow.gd, home.gd, parents.gd, focused_practice.gd | Adventure screens, parent report and Pip practice |
| tests/ | Godot regression tests and sample browser save |
| docs/ | Roadmap and next Codex task |

## Development checks

Run from the Godot project root in an isolated copy so imports leave the repository’s tracked editor cache alone. Use a temporary home to isolate the family slot before starting the game. On macOS, substitute `/Applications/Godot.app/Contents/MacOS/Godot` for `godot` if needed.

```sh
isolated=$(mktemp -d)
mkdir -p "$isolated/project" "$isolated/profile"
rsync -a --exclude .git --exclude .godot ./ "$isolated/project/"
(
  cd "$isolated/project" || exit
  export HOME="$isolated/profile" XDG_DATA_HOME="$isolated/profile"
  set -e
  godot --headless --import
  godot --headless --quit-after 3
  for suite in smoke controls village village_controls explorer explorer_controls learning learning_controls encounter encounter_controls content_validation delivery delivery_controls moonbridge marsh_controls garden garden_controls resume resume_controls controller_controls recovery navigation_reachability sample_profile
  do
    godot --headless --script "tests/${suite}.gd"
  done
  for quest in firefly_post moonbridge starlight_picnic
  do
    godot --headless --script tests/content_validation.gd -- "res://content/${quest}.json"
  done
)
```

The rescue and village suites cover existing quests, saves and input. `tests/explorer.gd` covers every outfit combination, migration, guide entries, follower history and save continuity. `tests/explorer_controls.gd` drives Friends, Escape and keyboard focus, an outfit retry, Pebblebrook, a complete Clover rescue and both trails. In the isolated project, run `godot --script tests/explorer_controls.gd -- /absolute/path/to/existing/output-folder` to capture both window sizes during the graphical input test. The village-only suite also supports a screenshot folder. `tests/learning.gd` exercises deterministic selection, response styles, assistance windows, v4 snapshots, v5 validation and storage. Run `godot --script tests/learning_controls.gd -- /absolute/path/to/existing/output-folder` in a fresh isolated project to drive the report and practice with both input methods and capture 1280×800 and 960×600 windows.

The weather model suite checks every helper and band combination, imports v1–v5, and round-trips a populated v6 profile. In a fresh isolated copy, run `godot --script tests/encounter_controls.gd -- /absolute/path/to/existing/output-folder` to capture the rain bell, Ripple’s channel, Luna’s light, bench and restored village at 1280×800 and 960×600.

Run the quest checker with `godot --headless --script tests/content_validation.gd`. Pass `-- path/to/quest.json` to validate another local definition and get file and ID diagnostics. In an isolated project, `godot --script tests/delivery_controls.gd -- /absolute/path/to/existing/output-folder` captures graphical checks at 1280×800 and 960×600.

In an isolated project, run `godot --script tests/marsh_controls.gd -- /absolute/path/to/existing/output-folder` for the marsh journeys and both window sizes. Validate the production definition with `godot --headless --script tests/content_validation.gd -- res://content/moonbridge.json`.

Run `godot --headless --script tests/content_validation.gd -- res://content/starlight_picnic.json` to validate picnic content. In an isolated copy, run `godot --script tests/garden_controls.gd -- /absolute/path/to/existing/output-folder` for the graphical garden journeys. The Moonbridge suites cover all 81 changes after the first miniature and a Parent settings → workshop trip.

## Five-minute family card

1. Open the launcher and choose **Start sample adventure**. Ask the child to find Pip’s picnic, move one berry and show what changed.
2. Ask them to return to Clover’s rescue and show which help is still visible.
3. Quit. Choose **Resume sample** and let them find both activities again.
4. Separately choose **Controller check**. Ask whether they can select Mushroom Hill and Blossom Tree with the controller.
5. In the sample, export a backup and preview it with **Import save**. Check the profile label and compare the two summaries.

What was easy ___________________________________________

Where they hesitated ______________________________________

Whether an adult needed to point ___________________________

Controller choices and backup observations ___________________

Keep notes on your device. The earlier Pebblebrook storm and keepsake pass is the only confirmed family result. Adult content review is still pending.

## Five-minute garden family card

1. Ask the child to find the garden and show what stars do.
2. Ask them to fix an uneven share on the picnic plates. A Growing tray makes this easy to set up.
3. Ask them to point out a souvenir and say where it came from.
4. After restarting, ask them to find the table they made.

Stars ____________________

Uneven share ____________________

Souvenir ____________________

Saved table ____________________

## Five-minute Moonbridge family card

1. Ask the child to find **Glowreed Marsh** from the map and follow Nori’s request.
2. At the workshop, ask them to show how to fix a plank that sticks out. If needed, fill most of a Growing or Exploring layout and try a longer plank.
3. Ask them to cross with their friend and choose a leader for the frogs.
4. Restart from the map and let them find the concert again.

Finding the marsh ____________________

Fixing a plank ______________________

Crossing with a friend ________________

Finding the concert after restarting ____________________

## Firefly Post family observations

1. Open **My Adventures**, find the waiting letter and let your child lead Flick to the post.
2. Ask them to show where the letter belongs. Pick a route, then try adding one extra light. Ask them to show how to fix the count.
3. Post the letter, read the reply and restart. Ask where the stamp went and have them point to the mailbox with its flag up. Try the other route on the next letter.

**Delivery observation** ____________________

Run `godot --resolution 1280x800 --script tests/resume_controls.gd -- /absolute/path/to/screens` in the isolated project for screenshots. Repeat with `960x600` and with `tests/controller_controls.gd`. The controller suite sends synthetic events through the game window. For release-candidate screens, use the same command with `tests/navigation_reachability.gd` and `tests/sample_profile.gd` at both sizes. Both suites use synthetic profiles, and the sample isolation suite uses a nested test directory even within the disposable home.

## Open-source use

Code, documentation, authored questions and original SVGs are under the MIT license in LICENSE. The three illustrated WebP assets were generated for Starberry Vale using OpenAI image generation and may be reused under the same terms to the extent rights apply. Nunito Bold is bundled with its SIL Open Font License in assets/OFL.txt. The weather, materials and keepsake SVGs in `assets/rain/` were drawn for this milestone. The bell and chime sounds are original synthesized note sequences in `main.gd`. Flick, the envelope, the three mailbox and stamp illustrations, and the route props were drawn for this milestone in `assets/post/`. The layered marsh scenery, ferry emblem, instruments, Nori, frogs and Moonbridge memento are original SVGs in `assets/marsh/`. The three concert patterns use the project’s local sound synthesizer. The garden uses the original `assets/garden.webp` painting. The editable path, beds, fabrics, basket, music box, foreground flowers and night overlay in `assets/garden/` were drawn for 0.8.0. The bookmark illustration in `assets/bookmark.svg` was drawn for the 0.9 journal. Preserve these notices. Keep personal save files and the generated .godot folder out of source control. The included test save is synthetic.
