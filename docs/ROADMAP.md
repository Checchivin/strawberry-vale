# Starberry Vale • development roadmap

The first long-term goal is a small, replayable world a six-year-old can navigate independently. Each expedition should change something the child can point to afterwards. Give reading and math different jobs in the same story.

## 0.2 • playable foundation

Five rescues, six companions, ten garden decorations, 60 reading prompts, generated math, three levels per subject, free play, a parent summary and local backup transfer are implemented. The map uses buttons, the meadow uses free movement, and each rescue follows the same four-question format. Pebblebrook adds a place to test whether exploration and story choices make children want to return.

## 0.3 • Pebblebrook village

Playable from a fresh map. Pip gives Clover’s request before her rescue. Afterward, Clover can give it herself. The selected companion walks from the cottage along the lawn and across the brook.

| Story moment | Child action | World response |
| --- | --- | --- |
| Find the jar | Read a clue and choose the Moon or Sun basket | The basket opens or offers a clue for another try |
| Prepare the light | Gather and return seeds, then check the jar | Fixed and added lights stay distinct, and the check says what to correct |
| Pick a home | Choose the Cottage or Bridge | One permanent lantern glows and can be moved during later visits |

Each subject uses its own difficulty setting. Schema v3 saves the active tasks and lamp in the existing Godot slot. The parent report counts village objectives independently of rescue answers. Village play preserves paused questions and meadow pickups. README lists the headless and graphical test commands.

**Family exit test** — Find the sign, recover from a wrong basket or overfilled jar, choose a lamp site and find the glow again after quitting. Aim for three to five minutes.

## 0.4 • My Explorer and Field Guide

Friends now shows the party, a wardrobe and the Field Guide. Animal mode is the default. Explorer mode uses the same layered explorer rig in Friends, the wardrobe, Pebblebrook and the meadow. The selected companion follows along the traveled path through bends and across the bridge. Garden can still change the selected friend.

Pip’s story is available on the first visit. Each rescue opens the corresponding guide page and adds a shortcut on the rescue result. Rescuing Clover earns the Leaf Badge. Hanging the first village lantern earns the Lantern Pin. Older saves receive both rewards when their recorded progress qualifies. Save schema v4 keeps the mode and outfit alongside the existing friend, rescue and village fields.

**Family exit test** — Dress an explorer, choose Pip, cross the bridge together, rescue Clover and open her story. Restart and find the same outfit, chosen friend and village lantern. Switch to animal mode from Friends.

## 0.5 • Adaptive practice and family tools

The validated catalogue covers the original math and reading types and adds number bonds to ten, teen-number composition, letter recognition, visual short-vowel blending, simple sentences and two-sentence comprehension. Rescue choices and hands-on Pip activities use the same skills. Spoken phonics awaits verified local clips. The new reading rows are marked as awaiting adult review in the README.

Auto uses eight recent completions per skill and fresh evidence after a band or guidance change. The map still offers Play or Resume directly. Trails and the paginated parent report open three-item practice with an optional saved focus. Parent settings show sample size, help categories, practice sources and lifetime rescue totals. Pebblebrook keeps its separate assistance and progression.

Schema v5 stores versioned task recipes and partial responses in the same slot. The legacy generator retains v2–v4 paused questions, and browser v1 transfer still works. Focused practice uses its own cursor and cannot spend a rescue turn or issue stars or village rewards. See the README for the adaptive rules, migration details, content checklist and isolated test commands.

**Family exit test** — Pause after a miss and Hint, then finish three subtraction activities with a companion. Read the subtraction report and turn focus off. Resume the original rescue with the same help and choices. Combat, crafting and new regions remain later milestones.

## 0.6 • The Rain Bell of Pebblebrook

Rumblebud has lost the rain bell’s clapper. Pip can find it on a fresh map. Other rescued friends bring their own actions. Read a spell clue, charge the bell with drops, and watch the pool refill. The first two storms earn pairs of local materials for a Rain Chime and a Lily Raft. Keepsakes and the wet pool survive replays.

Schema v6 keeps the encounter separate from the lantern, rescue and practice sessions. Tasks use the current subject settings when a storm begins, then keep those choices while paused. The bell and workbench award and spend whole pairs in validated save transitions. New weather clues are pending adult review. The [review sheet](rain-bell-review.md) and README describe the tasks, art credits and test commands.

**Family result** — The family confirmed that the child found the storm, recovered from a mistake, restored the pool, built a keepsake and found it after restarting. This clears the condition for a second region.

## 0.6.1 • The Firefly Post and quest tools

Flick’s delivery takes place on Pebblebrook’s lawn and brook path. Read a letter, choose the stepping lights or flower route, light the path and deliver it to one of three homes. The raised flags and matching stamps survive revisits. My Adventures links the four village activities without starting them.

Schema v7 keeps delivery state alongside the earlier saves. The local quest graph, scene reachability checks and review sheet are in use for the Firefly Post. All 18 new clues are pending adult review.

**Family exit test** — Show where the letter belongs, undo one extra light and find the stamp after restarting. The family’s Firefly Post observations are pending.

## 0.7 • Glowreed Marsh and the Moonbridge

Pip can visit the marsh from a fresh map, via the Pebblebrook ferry sign or through My Adventures. Read a score, play it around the boardwalk, then fit the planks across the gap. Walk across the bridge you built and pick a leader for the frogs. The concert lights the canopy and awards one Moonbridge memento. Return to hear another performance or try new layouts on the miniature span.

Schema v8 adds marsh progress alongside earlier adventures. Reading and math freeze independently for each round. The content includes nine reed scores and nine bridge layouts across three bands, all pending adult review. The shared quest graph checks both banks and the return trip. The [Moonbridge review sheet](moonbridge-review.md) records the worked examples and leaves room for new family observations.

## 0.8 • The Living Garden and Pip’s Starlight Picnic

The garden is a walkable home for the party. Rescue stars light its garland one by one. The village lamp, keepsakes, Firefly Post postcards and Moonbridge music box reflect saved adventures. The five legacy gift pairs have preview, confirm and cancel.

Pip’s picnic has 18 place cards and nine layouts. Children choose a cloth and distribute berries between two plates, then save their table in sunshine or starlight. Schema v9 keeps the finished arrangement visible when a new invitation is paused. The Moonbridge rotation fix preserves the latest miniature and independent per-band cursors after a settings change.

The [picnic review sheet](starlight-picnic-review.md) awaits adult review. The family card asks the child to explain the lights, fix an uneven share, show a keepsake and find their table after restarting. The earlier verified family result covers the Pebblebrook storm and keepsake.

## 0.9 • Pick Up and Play

The painted map selects the current rescue when the game opens. My Adventures has a Continue view built directly from the saved rescue, Pip practice, village, mail, Moonbridge and picnic. The child can keep an unfinished Pip round after the parent changes focus. The picnic editor shows the new plate arrangement while preserving the previous table until a replacement saves.

The Mac playtest adds directional focus and controller support through gameplay, plus a reproducible private export. Schema v9 and the local save slot carry forward. The first Mac launch and the family’s independent playtest are separate checks. Physical gamepad and second-device observations belong with the family’s 1.0 decision.

## 0.9.1 • Family release candidate

The save writer keeps validated recovery copies in place until a replacement is ready to commit. Parent settings explains recovery and compares incoming backups with the active profile before import. Schema v9 and the normal slot carry forward.

The painted rescue path and Continue footer have explicit directional links. The private Mac launcher opens either the paused picnic and rescue sample or a fully rescued controller check in separate persistent slots. The family card asks the child to find both activities again and use a controller to choose two painted destinations.

The release candidate can be tried alongside the family save. Physical controller, second-device, live narration and independent family results remain separate from the software checks. The family decides when to call it 1.0.

## 1.0 • family release

Target the Mac used at home first. Validate an exported app on a second device, offline operation, controller and keyboard navigation, text size, speech fallback and save restoration. Test web and tablet exports separately before promising parity. Keep save migration fixtures with every release. Document art sources and licenses before publishing. A future cooperative mode can start with two people sharing one screen. Online play would require its own privacy and safety design.

## What to watch in the next family playtest

Let your child lead for five to ten minutes. Write down where he pauses or asks for help. Ask which friend he wants to visit next and what he thinks the stars do. If he can answer a question but cannot find the next action, fix navigation first. If the reading prompt is the obstacle, try Listen or the lower reading level before changing math. Keep these observations on your device.

## Working rhythm

Keep one playable version per milestone. Retain 0.1 as the browser fallback and 0.2 as the Godot migration baseline. Use small commits, include save migration tests with schema changes and package a clean project after every milestone. The version numbers describe a proposed sequence, with no scheduled release dates.
