# Starberry Vale 0.4.0

A family learning adventure in Godot 4. Pip and five friends explore a valley where numbers and words bring back the stars. This is the editable Godot project. The original browser game remains a separate edition. There are no accounts, purchases, ads, analytics or external dependencies in the game.

## Start on your Mac

1. Extract the ZIP and keep its contents together.
2. Open the standard Godot 4 editor. The project was tested in Godot 4.7 stable with the Compatibility renderer. No C# setup is needed.
3. In Project Manager choose **Import**, select **project.godot** in the extracted folder, then open the project. Let asset importing finish.
4. Click **Run Project** in the upper right or press F5 (Fn + F5 on some Mac keyboards). The map opens directly. The map and standard screens are built at runtime. Open `ui/pebblebrook.tscn` to edit the village or `ui/explorer_actor.tscn` to inspect the explorer’s layers and pivots.
5. Click **Village** to light Pebblebrook, **Play** to rescue Clover, or **Trails** for a quick movement game.

This archive contains the project source. You can run it directly from the editor. A standalone Mac application would be a separate export.

## Bring over browser progress

Open the original game in the same browser and file location where you played. Select the gear and **Save a copy**. In Godot, run the project, click the gear, choose **Import save**, select that JSON and review the star total before confirming. Import replaces the active Godot profile. Use **Export save** first if you want to keep an existing Godot profile too.

Browser progress transfers in one direction. The importer retains friends, leader, stars, garden choices, skill counts, difficulty, completed questions and meadow pickups. It generates a fresh unfinished question on transfer. Godot saves preserve the pending question, answer order, hint and wrong choices. Version 0.4 writes schema v4 to the existing `user://vale-v2.json` slot. Browser v1, Godot v2 and Godot v3 profiles start in animal mode with their existing friend and the base outfit. Godot v2 and later also carry forward reduced motion and trails. Godot v3 and later preserve the active village tasks, jar contents, assistance, totals and lantern site. Earlier profiles get credit for already rescuing Clover or hanging the village lantern.

The companion ID, play mode and outfit are saved separately. The Leaf Badge and Lantern Pin unlock directly from rescue and village progress. Validated temporary files and backups protect the last working profile. If an outfit write fails, **Retry** keeps the draft available and **Cancel** discards it. If a village save fails, use **Retry save**. A browser never receives updates from Godot.

## For families

- Open **Friends** from the map to see your party. **Play as my friend** is the starting mode. **Play as my explorer** brings the chosen friend along in Pebblebrook and the meadow. Tap **Take [friend]** or **Play as [friend]** to choose them. Garden also lets you choose a friend while keeping your mode and outfit.
- **My Explorer** has four skin tones, three hairstyles, three coats and three scarves. Use **Done** to save or **Cancel** or Escape to put the old outfit back. **Walk preview** shows the steps with motion on. The **Leaf Badge** comes from rescuing Clover. The **Lantern Pin** comes from hanging the first Pebblebrook lantern at either post. Both are free and stay available through replays.
- **Field Guide** opens each friend’s illustrated story. Read Pip’s page right away and rescue the other friends to unlock their pages. **Listen** and **Stop** control narration. Use the separate party button to choose a friend. After a rescue, the result screen opens that friend’s page directly and still offers the garden gift.

- In **Village**, click or tap the lawn to walk. Click an object to walk up and use it, or walk with arrows or WASD and press **E** beside the object. **Map** or Escape takes you back.
- Read the sign, find the Moon or Sun basket, and gather seeds for its jar. Each visit to a seed patch adds one seed. Use **Return 1 seed** to fix the count and **Check jar** to submit it. Blue marks are fixed lights, and gold marks are seeds you added. **Listen** reads the instruction when an English voice is available. **Hint** offers help on the current clue or jar task.
- Hang the light at the Cottage or Bridge. Either works. **Move lantern** changes its location. **Play again** starts a new clue and jar task and keeps the light in the village. Parent settings reports independent and assisted completions separately for village reading and math. Hints and incorrect submissions count as assisted. Listening and adjusting seeds before Check do not.

- A rescue has two math and two reading prompts. Click an answer or use 1, 2 or 3. **Hint** offers help. A missed choice costs nothing. **Listen** uses a system English voice when one is available. The sound control affects musical cues separately.
- In the meadow click a star or use the arrow keys. No timer. Each question and star is worth one point. At 35 stars the garden glows. Choose a gift after each rescue and visit **Garden** to change it. **Friends** lets any rescued companion lead or follow.
- Click **Map** or press Escape to leave a rescue. **Resume** continues it. Choosing a different unlocked rescue asks before replacing the unfinished one.
- **Trails** lets your child walk through three numbers or spell a short word. Completed trails have their own counts and leave any paused rescue in place. A partially played practice trail restarts when you leave.
- On the parent screen, click a subject's level to cycle through Auto and three fixed options. Getting started uses numbers through 5, initial letters and rhymes. Growing covers numbers through 10, missing words and short passages. Exploring uses numbers through 20, missing addends, and inference. For an early reader try fixed Getting started for reading and Auto for math.
- Auto raises a subject after five consecutive unaided answers and lowers it after two different misses on one question. The report counts questions solved without hints or retries over all completed questions. Listening is allowed. Scores are practice observations. The parent screen has no PIN.

## Project layout

| Location | Responsibility |
| --- | --- |
| main.tscn and main.gd | Startup, routes, audio, speech and save actions |
| core/adventure.gd | Rescue progression, rewards, adaptive rules, practice sequences |
| core/lessons.gd and content/reading.json | Math generators and 60 authored reading prompts |
| core/explorer.gd and core/field_guide.gd | Allowed outfits, milestone unlocks and guide content checks |
| content/field_guide.json | Six friend stories and rescue-location clues |
| ui/party.gd and ui/explorer_actor.tscn | Friends, wardrobe, guide pages and shared explorer rig |
| core/walk_history.gd | Follower positions sampled along the leader’s path |
| core/village.gd | Frozen village tasks, quest transitions and independent progress |
| ui/pebblebrook.tscn and ui/village.gd | Editable village scene, walking, interaction and HUD |
| core/save_store.gd | Schema validation, browser transfer, recovery and backup |
| ui/page.gd | Shared Godot controls, pet atlas, typography and motion |
| ui/map.gd, quest.gd, meadow.gd, home.gd, parents.gd | Playable screens |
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
  godot --headless --import
  godot --headless --quit-after 3
  godot --headless --script tests/smoke.gd
  godot --headless --script tests/controls.gd
  godot --headless --script tests/village.gd
  godot --headless --script tests/village_controls.gd
  godot --headless --script tests/explorer.gd
  godot --headless --script tests/explorer_controls.gd
)
```

The rescue and village suites cover existing quests, saves and input. `tests/explorer.gd` covers every outfit combination, migration, guide entries, follower history and save continuity. `tests/explorer_controls.gd` drives Friends, Escape and keyboard focus, an outfit retry, Pebblebrook, a complete Clover rescue and both trails. In the isolated project, run `godot --script tests/explorer_controls.gd -- /absolute/path/to/existing/output-folder` to capture both window sizes during the graphical input test. The village-only suite also supports a screenshot folder.

## Five-minute family playtest

1. Open **Friends**, choose **My Explorer**, change one feature, and press **Done**. Choose **Play as my explorer** with Pip. Ask your child to point to who they control and who follows.
2. Visit **Village** and walk across the bridge. Look for Pip following along the bridge. If you have a lantern, have your child find its glow. You can start with a test profile that has a lamp and a rescue ready to resume.
3. Finish Clover’s rescue and choose **Field Guide** on the result. Your child should find Clover’s story and still be able to return for her gift. Look for the Leaf Badge in My Explorer.
4. Restart. Check that the outfit, chosen friend and village lantern are recognizable. Ask your child to switch to **Play as my friend** and return to the village.

## Open-source use

Code, documentation, authored questions and original SVGs are under the MIT license in LICENSE. The three illustrated WebP assets were generated for Starberry Vale using OpenAI image generation and may be reused under the same terms to the extent rights apply. Nunito Bold is bundled with its SIL Open Font License in assets/OFL.txt. Preserve these notices. Keep personal save files and the generated .godot folder out of source control. The included test save is synthetic.
