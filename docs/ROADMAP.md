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

## 0.5 • learning and family tools

Give each skill a stable ID, prerequisites, eligible levels, distractor rules, guided feedback and at least two different styles of interaction. Start with early reading and number sense. Separate letter recognition from spoken phonics. Add short-vowel blending, number bonds to ten, composing teen numbers, listening comprehension and simple sentences. Preserve manual levels.

Replace subject-wide streaks with recent attempts for each skill. Track unaided, prompted and retry outcomes locally. Try a mix of familiar tasks, directed practice and occasional review. Provide a parent-selected practice goal with an off switch. Keep reports descriptive and avoid inferring mastery from a handful of questions.

**Exit test** — A child can struggle with subtraction while continuing to enjoy addition. Reading difficulty remains independent. A parent can see which skill needs help and choose a short practice activity. Review every new item with an adult for ambiguity and age suitability.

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
