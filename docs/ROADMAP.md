# Starberry Vale • development roadmap

The first long-term goal is a small, replayable world a six-year-old can navigate independently. Each expedition should change something the child can point to afterwards. Give reading and math different jobs in the same story.

## 0.2 • playable foundation

Five rescues, six companions, ten garden decorations, 60 reading prompts, generated math, three levels per subject, free play, a parent summary and local backup transfer are implemented. The map uses buttons, the meadow uses free movement, and each rescue follows the same four-question format. The next release should test whether exploration and story choices make children want to return.

## 0.3 • Pebblebrook village

Build one small walkable hub. Pip and the selected companion visit the cottage, brook and lantern post. Clover wants to guide the animals home before dusk. The child follows a clue, gathers materials and chooses where to hang a lantern. The finished lantern stays in the world.

| Story moment | Child action | Skill | World response |
| --- | --- | --- | --- |
| Find the parcel | Follow a sign to the red or blue basket | Initial letter or short clue | Correct basket opens |
| Prepare the light | Collect the requested number of glowing seeds | Counting or addition | Seeds visibly light up the jar |
| Pick a home | Choose the bridge or cottage | Free choice | A permanent lamp appears and Clover reacts |

Offer one-click walking and arrow keys with a clear interact prompt. Keep the camera fixed and distances short. Save after each objective. Players who prefer the original quests can use the map directly. Measure whether the child can find the task, fix a mistake, and return to the garden without adult navigation. See the accompanying Codex prompt for implementation details.

## 0.4 • player identity and collection

Introduce an original child explorer with a small choice of hairstyles, skin tones, coats and scarves. Use editable layered art with idle and walk animations. A rescued animal can follow the explorer, with a toggle for playing directly as the animal. Add a field guide with one illustrated page and a short narrated story per friend. Let play unlock accessories permanently. Keep all cosmetics independent of accuracy.

**Exit test** — Change appearance and companion, complete a quest, reload and verify the chosen outfit, leader and unlocked pages. Test readability against every background.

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

Keep one playable version per milestone. Retain 0.1 as the browser fallback and 0.2 as the Godot baseline. Use small commits, include save migration tests with schema changes and package a clean project after every milestone. The version numbers describe a proposed sequence, with no scheduled release dates.
