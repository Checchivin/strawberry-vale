# Starberry Vale 0.2.0

A family learning adventure in Godot 4. Pip and five friends explore a valley where numbers and words bring back the stars. This is the editable Godot project. The original browser game remains a separate edition. There are no accounts, purchases, ads, analytics or external dependencies in the game.

## Start on your Mac

1. Extract the ZIP and keep its contents together.
2. Open the standard Godot 4 editor. The project was tested in Godot 4.8 stable with the Compatibility renderer. No C# setup is needed.
3. In Project Manager choose **Import**, select **project.godot** in the extracted folder, then open the project. Let asset importing finish.
4. Click **Run Project** in the upper right or press F5 (Fn + F5 on some Mac keyboards). The map opens directly. The editor scene itself has an empty root because the screens are built at runtime.
5. Click **Play** to rescue Clover, or **Trails** for a quick movement game.

This archive contains the project source. You can run it directly from the editor. A standalone Mac application would be a separate export.

## Bring over browser progress

Open the original game in the same browser and file location where you played. Select the gear and **Save a copy**. In Godot, run the project, click the gear, choose **Import save**, select that JSON and review the star total before confirming. Import replaces the active Godot profile. Use **Export save** first if you want to keep an existing Godot profile too.

Browser progress transfers in one direction. The importer retains friends, leader, stars, garden choices, skill counts, difficulty, completed questions and meadow pickups. It generates a fresh unfinished question on transfer. Subsequent Godot saves also preserve the pending question, hint and wrong choices. The game writes to user://vale-v2.json, keeps the previous valid save and checks a temporary file and backup if the main save cannot be read. A browser never receives updates from Godot.

## For families

- A rescue has two math and two reading prompts. Click an answer or use 1, 2 or 3. **Hint** offers help. A missed choice costs nothing. **Listen** uses a system English voice when one is available. The sound control affects musical cues separately.
- In the meadow click a star or use the arrow keys. No timer. Each question and star is worth one point. At 35 stars the garden glows. Choose a gift after each rescue and visit **Garden** to change it. **Friends** lets any rescued companion lead.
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
| core/save_store.gd | Schema validation, browser transfer, recovery and backup |
| ui/page.gd | Shared Godot controls, pet atlas, typography and motion |
| ui/map.gd, quest.gd, meadow.gd, home.gd, parents.gd | Playable screens |
| tests/ | Godot regression tests and sample browser save |
| docs/ | Roadmap and next Codex task |

## Development checks

Run from the extracted project root using the Godot executable on your PATH. On macOS you can substitute /Applications/Godot.app/Contents/MacOS/Godot for godot if the app is installed there.

```sh
godot --headless --import
godot --headless --quit-after 3
godot --headless --script tests/smoke.gd
godot --headless --script tests/controls.gd
```

The smoke suite covers 6,000 generated question instances, all five rescues, state transfer, failed loads, autosave recovery, settings, controls' minimum sizes, replay, gifts and the two practice modes. The second test dispatches mouse input to Godot and waits for real transitions. Both tests use separate temporary saves.

Headless checks cannot establish how the art looks, how voices sound, or how a native file picker behaves on your Mac. For a first family playtest, verify speech, movement, resizing and export/import on the actual device. Play one quest, stop after a missed answer, relaunch and resume. Check the same after collecting one meadow star. Add a gift and confirm it persists across restarts.

## Open-source use

Code, documentation, authored questions and original SVGs are under the MIT license in LICENSE. The three illustrated WebP assets were generated for Starberry Vale using OpenAI image generation and may be reused under the same terms to the extent rights apply. Nunito Bold is bundled with its SIL Open Font License in assets/OFL.txt. Preserve these notices. Keep personal save files and the generated .godot folder out of source control. The included test save is synthetic.
