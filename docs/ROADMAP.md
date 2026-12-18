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

## 0.6 • cooperative encounters and world building

Give companions distinct actions. Ripple can fill a dry pool. Luna can reveal words at night. Each encounter offers a short decision and a visible outcome. Introduce turn-based challenges against original mischievous weather spirits. Use math for spell strength and reading to select a helpful action. Retrying costs nothing. Add a small crafting bench where the player combines earned materials for permanent village upgrades.

**Exit test** — Two different companions can resolve the same encounter in different ways. A child can switch between exploring, crafting and learning without paid gates or waiting timers.

## 0.7 • a second region and content tools

Only after the first village passes the playtest, add a new region with its own characters, art, traversal and stories. Author quest steps outside the UI. Validate missing IDs, impossible goals, ambiguous answers, save migrations and reward duplication before release. Expand toward later elementary skills in reviewed units. Track which units actually exist.

## 1.0 • family release

Target the Mac used at home first. Validate an exported app on a second device, offline operation, controller and keyboard navigation, text size, speech fallback and save restoration. Test web and tablet exports separately before promising parity. Keep save migration fixtures with every release. Document art sources and licenses before publishing. A future cooperative mode can start with two people sharing one screen. Online play would require its own privacy and safety design.

## What to watch in the next family playtest

Let your child lead for five to ten minutes. Write down where he pauses or asks for help. Ask which friend he wants to visit next and what he thinks the stars do. If he can answer a question but cannot find the next action, fix navigation first. If the reading prompt is the obstacle, try Listen or the lower reading level before changing math. Keep these observations on your device.

## Working rhythm

Keep one playable version per milestone. Retain 0.1 as the browser fallback and 0.2 as the Godot migration baseline. Use small commits, include save migration tests with schema changes and package a clean project after every milestone. The version numbers describe a proposed sequence, with no scheduled release dates.
