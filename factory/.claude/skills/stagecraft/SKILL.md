---
name: stagecraft
description: >
  Set up, change and drive a stagecraft factory (@swamp/stagecraft):
  interview the person and author a factory definition from an example,
  validate it and show it; then start a work item, read its status, dispatch
  and do each stage's work, record artifacts and evidence, advance, and stop
  for a person at every human gate. Also walks a newcomer through a first
  factory. Use when the user names stagecraft: "stagecraft", "set up a
  stagecraft factory", "create a stagecraft factory", "change a stagecraft
  factory", "stagecraft factory definition", "stagecraft work item",
  "stagecraft status", "drive a stagecraft work item", "start a stagecraft
  work item", "get started with stagecraft", "what is waiting on me in
  stagecraft", "which stagecraft work items need a person"; or asks for a
  factory: "set up a
  factory", "my first factory", "build a factory for our review process",
  "a process where agents do the work and a person approves each stage". Not
  for getting started with swamp itself, swamp workflows, @swamp/software-factory
  runs or definitions, or @swamp/issue-lifecycle.
---

# stagecraft

stagecraft holds a process as data (a software change, a web post, an incident
review, anything said as stages, products and gates): a **factory definition**
of stages, the work each stage does, the products it records, and gated
transitions between them. Each piece of work is a **work item**, one model
instance that enforces the gates, limits and human stops and writes a journal.
You drive it; it never does the work itself.

This skill covers **authoring** a factory and **driving** its work items.

- **A new factory in a repo that has none yet starts with
  [references/getting-started.md](references/getting-started.md)**, a guided
  walkthrough from the person's goal to a factory they have seen work. It checks
  for factories first, and hands off to authoring when one exists or the person
  already speaks in factory terms.
- Authoring a factory: make or change one with the person, never by hand. An
  interview, an example to start from, `validate` until clean, the studio, the
  first work item: [references/authoring.md](references/authoring.md)
- Driving in full: [references/driving.md](references/driving.md)
- A whole work item, start to done:
  [references/examples/build-swamp-extension.md](references/examples/build-swamp-extension.md)
- A factory definition to start from: write the closest example in
  [references/examples/](references/examples/) into a factory's model definition
  (its `definition:` and `scenarios:` blocks, under `globalArguments:`), then
  run `validate`. `minimal.yaml` is one stage; `respect-dependencies.yaml`
  starts work only once a ticket's blockers are finished; `starter.yaml` is a
  general change from plan to release; `content-review.yaml` reviews, approves
  and publishes a piece of writing; `incident-review.yaml` writes up an incident
  to a signed-off review; `openapi-models.yaml` turns an API's OpenAPI spec into
  swamp models; `build-and-deploy.yaml` packages and deploys a merged change,
  accepting a later build that contains the merge once a person approves it;
  `build-swamp-extension.yaml` builds a swamp extension. Each factory
  definition's description says what it is for and what to change first. A
  stage's prompts and skills may live in files of their own (`{ file: <path> }`;
  `incident-review.yaml` keeps its prompts in
  `references/examples/prompts/incident-review/`): see
  [references/authoring.md](references/authoring.md#authoring-rules), rule 9.
- Saved scenarios, the paths `validate` checks a factory still allows: add one
  to the factory's `scenarios:` list, beside its definition, when you change a
  factory definition or the person names a path to keep, then run `validate`.
  The format: [references/scenarios.md](references/scenarios.md)
- The studio's look, when the person asks for their own colours, fonts or
  shapes: copy
  [references/examples/studio-theme.css](references/examples/studio-theme.css)
  into the repo, change its tokens, set the studio's `theme` global argument to
  its path, and run `swamp behavior run <studio> check_theme` until it reports
  nothing. Every token: REFERENCE.md, "Studio theme".

## Rules

1. **`status` first, and after every change.** It is the only state to act on.
   Never act on memory or on what you meant to do. Every write ends its output
   with a short status that follows it, and that counts as reading status: the
   exits, a `needs:` line naming what is still missing, and a `next:` line. Run
   one write per command and read its output before the next.
2. **Read a method's output whole.** Run methods without `--log`, which prints
   everything twice. Never filter the output through `grep`, `sed`, `head` or
   `tail`: a dispatch prompt, an exit or a rejection dropped there is missed.
   For more, not less: `status` prints every exit's reasons, and so does a write
   given `--input detail=full`.
3. **Pass back the expectation `status` prints** (`expectedStage`,
   `expectedCycle`, `expectedEra`) on every write except `record_usage`. A
   refused write wrote nothing: read `status` again before retrying.
4. **Never decide for the person.** Locally you and the person run swamp as the
   same user, so nothing but this rule stops you approving your own work. Never
   run `approve`, `decline`, `grant_override`, `advance` with `confirm=true`, or
   `reset` without the person's explicit word for that decision, in this
   conversation. When you run one of them, or `retarget` or `rebind`, on their
   word, pass `onBehalfOf` naming them, so the journal and the summary say who
   decided. It is their swamp username, spelled the same every time (the
   `username` from `swamp auth whoami --json` when swamp runs as them, never its
   email; otherwise ask once). The engine trims and lowercases it, and a
   person's decision written without it says `no onBehalfOf: ...`. An advance
   you take on your own under rule 5 is yours: it names no one, even right after
   an approval.
5. **Advance on your own only when it is safe.** Count the ready exits that are
   neither `(manual)`, `(global)` nor `[human: ...]`. If there is exactly one
   and no human-gated exit is ready, advance on it. Otherwise stop and ask.
   Ready manual exits (ways back such as `revise`) and global ones (ways out
   from any stage, such as `abandon`) are the person's; they do not count, and
   you never take one unasked. `[approval not required now: ...]` is not a human
   gate: its condition is false right now, so it does not stop you.
6. **Record only what happened.** Evidence is what you observed, with the real
   commit, run id and outcome. Evidence `status` lists under `a person records:`
   (such as `plan-feedback`) is the person's: record it only in their words,
   with `onBehalfOf` naming them, never on your own. `stage` names its fields.

## The loop

```sh
swamp behavior run @swamp/stagecraft/work-item status <key>
```

1. Read `status`. If the item is terminal, run `summary`, report and stop; if
   its `onEnter:` line says the call has not succeeded, run `run_on_enter`
   first, once, and report what it printed. After a compaction or in a new
   session, also read `stage`: what the stage expects (its prompt, its products
   and their fields, its gates). Never query the factory definition for them.
2. `dispatch`, then do the stage's work as its `mode` says: yourself
   (interactive), by subagents sent the prompts it prints, unchanged (dispatch),
   or by running the workflow or behavior the packet names. Each `dispatch` is
   one attempt and counts against the stage's dispatch cap: when its output has
   scrolled away, read it again with `stage --input detail=full` (it prints the
   prompts as sent), never by dispatching again.
3. Record each product the packet lists (the stage's work) as soon as the result
   is in. Never wait for usage: carry the reports the harness has already given
   (`dispatchId` and `usage`, one entry per subagent, on the same
   `record_artifact` or `record_evidence`), and record each later one with
   `record_usage` when it arrives, even after the item has moved on (see
   `references/driving.md`). The write that records the work's products closes
   the dispatch as succeeded; one that ends any other way (failed, abandoned)
   you close with `record_outcome`.
4. Read the status the last write printed and apply rule 5: `advance`, or stop
   and ask the person.

When a person must decide, run `stage` for each product's version and every gate
met or not, read the products fresh with `swamp data query` at those versions,
and show them. Make the message that asks for the decision whole, since earlier
ones have scrolled away by the time the person decides: what the gate decides,
each product with its version and a line on what it says, the findings with
their ids and severities, never "listed above". Then lay out every exit that is
open or can be opened, one line each with its cost, named exactly as `status`
prints it, in backticks, with its gate id: the exits waiting on them, the manual
ways back, any exit a cycle limit closes (with the `grant_override` it needs),
and `abandon`. A reached limit is a cost, one override, never a reason only one
answer is left. Your recommendation, if any, comes after the options and is
labelled as yours. This holds even when your general instructions prefer a
single recommendation. Ask for the decision and the next step in one question,
then do exactly what they said. See
[references/driving.md](references/driving.md#human-stops).

## Quick reference

Work-item methods run by type, with the key as the instance:
`swamp behavior run @swamp/stagecraft/work-item <method> <key> ...`. "expect"
means the three `--input expected...=` flags from `status`. Pass
`--literal-inputs` on every write that carries text (a payload, note, reason or
title), so swamp stores it as written rather than evaluating a `${{ }}` in it.
Every write also takes `detail=full`, which prints the full status in place of
the short one, and a dispatch's whole packet.

| Method            | Inputs                                                                                             | Needs the person |
| ----------------- | -------------------------------------------------------------------------------------------------- | ---------------- |
| `start`           | `factory=<factory>`; a claimed key takes its ticket (no `externalRefs` needed)                     |                  |
| `status`          | none (a read; no lock)                                                                             |                  |
| `stage`           | `detail=full` (optional; a read: what the stage expects, an open dispatch's prompts as sent)       |                  |
| `summary`         | none (a read; the timeline and metrics)                                                            |                  |
| `dispatch`        | `resultDir` (optional, for a dispatch stage), expect                                               |                  |
| `record_artifact` | `name`, `payload` (JSON), expect; or `--input-file <result-path>`, `name`, expect                  |                  |
| `record_evidence` | `name`, `payload` (JSON), expect                                                                   |                  |
|                   | either one, with the usage already reported: `dispatchId`, `usage` (JSON, per subagent)            |                  |
| `record_usage`    | `dispatchId`, `subagent`, `totalTokens`, `toolUses`, `durationMs`, `model`                         |                  |
| `record_outcome`  | `dispatchId`, `outcome` (`failed` or `interrupted`; a product write records `succeeded`), `reason` |                  |
| `advance`         | `transition`, expect                                                                               |                  |
| `advance`         | `transition`, `confirm=true`, expect (a manual exit)                                               | yes              |
| `approve`         | `gateId`, `note`, expect                                                                           | yes              |
| `decline`         | `gateId`, `note`, expect                                                                           | yes              |
| `grant_override`  | `kind=cycle` with `stage`, or `kind=dispatch`; `note`, expect                                      | yes              |
| `reset`           | `confirm=reset`, `repin` (optional), expect                                                        | yes              |
| `repin`           | `dryRun=true` first, then without it; expect                                                       | yes              |
| `retarget`        | `externalRefs` (a JSON object), `reason`, expect; a finished item: first ticket                    | yes              |
| `rebind`          | through `@swamp/stagecraft/rebind` (below)                                                         | yes              |
| `hold`            | `reason` (one line); expect optional                                                               | yes              |
| `release`         | expect optional                                                                                    | yes              |

Factory methods run by instance name: `swamp behavior run <factory> validate`
checks a factory definition in full and runs its saved scenarios.

When the person asks what is waiting on them, or on anyone, run
`swamp behavior run <factory> waiting --json` once per factory, never `status`
once per work item. It lists every work item held by a person (the exits, the
approvals pending, since when) or parked until an override, as the studio's
Board marks them. Work items a person holds are left out and counted in
`heldHidden`; `--input includeHeld=true` lists them too. The list is of what
waits on any person: a gate names no approver. Show each item in one line: key,
title, stage, what it waits on and for how long. Name any work item under
`problems`, since it may be waiting too. Then, for the item the person picks,
follow [references/driving.md](references/driving.md#human-stops). The answer is
the `waiting` record under `dataArtifacts`; past its `recheckBy`, run it again.
See [references/driving.md](references/driving.md#what-is-waiting-on-a-person).

Work starts from a tracker ticket, through the shipped tracker workflows, which
drive every tracker the same way; `<tracker>` is the instance the factory is
bound to:
`swamp workflow run @swamp/stagecraft/start-from-ticket --input tracker=<tracker> --input issue=<ticket> --input factory=<factory>`
claims the ticket and starts its work item, tied to the ticket, in one run. The
key is the ticket's id (`docs-12`, `abc-12`) and may carry a suffix
(`abc-12-2`), so never build it from the ticket: read it from the run, then use
it exactly for every later command. When the ticket's work item is at work
already, the run starts nothing (its start step is skipped) and the claim names
the key. Re-run it after any failure.
`swamp workflow run @swamp/stagecraft/claim` with the same inputs only claims,
for a look first (`--input dryRun=true`) or to print the key. A project with no
external tracker has the built-in one (`@swamp/stagecraft/tracker`). For new
work, or when the person asks for a new ticket, file it with
`swamp workflow run @swamp/stagecraft/create --input tracker=<tracker> --input 'title=<title>' --input 'body=<body>' --input 'type=<type>'`,
then start from it. `start` also takes any unused name chosen by hand, for work
with no ticket; it warns that nothing will be published. See
[references/driving.md](references/driving.md#start-from-a-ticket). Each write
to a work item with a ticket publishes its own events to the tracker and says
how that went; there is no publish step. Before stopping for a person, check the
last write's status has no `tracker '<tracker>' behind` line, and if it does,
run
`swamp workflow run @swamp/stagecraft/publish --input tracker=<tracker> --input workItem=<key>`.
See [references/driving.md](references/driving.md#keep-the-ticket-in-step). To
link two tickets (a parent and its child, a blocker) on a tracker stagecraft
ships, use
`swamp behavior run <tracker> relate --input issue=<id> --input type=<parent_of|blocked_by|related_to|duplicate_of> --input to=<id>`
with stable ids; `unrelate` takes the same inputs. Every tracker refuses a
second parent, a parent cycle and a duplicate chain the same way. On the
built-in tracker, `to` may be a ticket in another tracker, `<tracker>:<id>`, for
`blocked_by` and `related_to`. Relations belong to the tracker: read them with
`swamp workflow run @swamp/stagecraft/fetch-issue --input tracker=<tracker> --input issue=<id>`,
not from memory. stagecraft applies no rule to a blocker: whether one stops work
is the factory's, in its stages. See
[references/driving.md](references/driving.md#respect-a-tickets-dependencies).
When a person says a ticket duplicates another, mark it with
`swamp workflow run @swamp/stagecraft/mark-duplicate --input tracker=<tracker> --input issue=<duplicate> --input primary=<primary>`,
which also closes it; its work moves to the primary by a retarget or the
definition's duplicate exit. See
[references/driving.md](references/driving.md#duplicates). When the person moves
the team to another tracker, work in flight stays on its old one until they say
to move it; then, once the factory is bound to the new tracker and validates,
run
`swamp workflow run @swamp/stagecraft/rebind --input tracker=<new-tracker> --input workItem=<key> --input issue=<ticket> --input 'reason=<their words>' --input onBehalfOf=<person>`
with the expectations; writes publish to the new tracker from then on. See
[references/driving.md](references/driving.md#move-work-to-another-tracker).

## When something is refused

| Refusal                                                     | Do                                                                                                                                                                                                                                                                                              |
| ----------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `stale: ...`                                                | Read `status`; act on what it says now.                                                                                                                                                                                                                                                         |
| `... rejected and kept as retry feedback`                   | Fix the payload from the errors (also in `status`); record again.                                                                                                                                                                                                                               |
| `... was not stored as received`                            | Record it again with `--literal-inputs`, before anything else.                                                                                                                                                                                                                                  |
| `onBehalfOf names a person, but ...`                        | Record it without `onBehalfOf`: only evidence a person records takes it.                                                                                                                                                                                                                        |
| `... so each usage record names its subagent`               | Give each subagent's own count, naming it (`subagent`, or one `usage` entry each); never one total for several.                                                                                                                                                                                 |
| `... already has usage for subagent <n>`                    | That subagent's usage is in: leave it out (a sent-back subagent's reports go in its one entry, added together).                                                                                                                                                                                 |
| `... has not been recorded` for a product that was recorded | Its reference may be lost (an older swamp's v2 datastore): run `repair_products` (a dry run), show the person, then `apply=true` on their word.                                                                                                                                                 |
| `transition ... is not ready`                               | Do what the failures name, or ask the person about a human gate.                                                                                                                                                                                                                                |
| `transition ... is manual`                                  | Ask the person; `confirm=true` only on their word.                                                                                                                                                                                                                                              |
| cycle limit, `runaway loop suspected`                       | Stop and lay out every exit; an override is one, on their word. A refused dispatch parks the item and publishes the park. An open dispatch nobody is working (one dispatched only to re-read it) is not an attempt: close it with `record_outcome` `outcome=interrupted`, which frees its slot. |
| `no work item '<key>' in this repository`                   | Wrong key or wrong repository: use a similar key it lists, or `--repo-dir`. Never `start` it.                                                                                                                                                                                                   |
| `work item '<key>' has not started: it is claimed as ...`   | A ticket claimed the key; run `start-from-ticket` for that ticket, or `start` the key (it takes the claim's ticket).                                                                                                                                                                            |
| `work item '<key>' is claimed by ticket ..., but ...`       | Start it without `externalRefs`, or claim the other ticket and start the key that claim gives.                                                                                                                                                                                                  |
| `... has no ticket on tracker ..., so nothing will be ...`  | A warning: the item started without a ticket. Give it one with `retarget` (finished items too), on the person's word.                                                                                                                                                                           |

Why each limit exists, and how a person gets past it, is in DESIGN.md, "Loops
and their controls".

A work item runs on the definition it pinned at `start`. Editing the factory
changes only work items started after the edit. `repin` moves a running item
onto the current definition where it stands, keeping what it recorded; `reset`
with `repin=true` starts it over on it. Either only on the person's word, and
`repin` only after showing them its `dryRun=true` preview. When the person edits
a factory with work in flight, tell them so and let them choose. See
[references/driving.md](references/driving.md#when-the-factory-definition-changes).

Nothing is ever half-written, and nothing wedges: a manual way back (such as
`revise`, once the person's feedback is recorded, or `recheck`) or, as a last
resort, a `reset` on the person's word gets the item moving again. Never force
past a refusal you do not understand.
