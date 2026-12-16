# Driving a stagecraft work item

How to take a work item from start to done with the two stagecraft model types.
Every command here is checked by `integration/extension/skill_test.ts`: each
names a real method with inputs its schema accepts. The worked example,
[examples/build-swamp-extension.md](examples/build-swamp-extension.md), runs a
whole work item as written.

Placeholders are in angle brackets: `<key>`, `<factory>`, `<stage>`, `<cycle>`,
`<era>` and so on. Replace them, and nothing else.

## Contents

1. [The two model types](#the-two-model-types)
2. [Set up a factory](#set-up-a-factory)
3. [Start a work item](#start-a-work-item)
4. [Start from a ticket](#start-from-a-ticket)
5. [Read status](#read-status)
6. [Read what the stage expects](#read-what-the-stage-expects)
7. [The loop](#the-loop)
8. [Do the stage's work](#do-the-stages-work)
9. [Record products](#record-products)
10. [Advance: the propulsion rule](#advance-the-propulsion-rule)
11. [Human stops](#human-stops)
12. [What is waiting on a person](#what-is-waiting-on-a-person)
13. [Keep the ticket in step](#keep-the-ticket-in-step)
14. [Move work to another tracker](#move-work-to-another-tracker)
15. [Respect a ticket's dependencies](#respect-a-tickets-dependencies)
16. [When a work item finishes](#when-a-work-item-finishes)
17. [Duplicates](#duplicates)
18. [When something fails](#when-something-fails)
19. [When the factory definition changes](#when-the-factory-definition-changes)
20. [Included files on workers](#included-files-on-workers)
21. [Unattended drivers](#unattended-drivers)
22. [Resuming](#resuming)

## The two model types

- **`@swamp/stagecraft/factory`**, the factory: one instance whose
  `globalArguments` hold its factory definition (stages, work, products,
  transitions, gates), the tracker instance it publishes to, and its saved
  scenarios: `{ definition: {...}, tracker: <instance>, scenarios: [...] }`.
  Method: `validate`.
- **`@swamp/stagecraft/work-item`**: one instance per piece of work, named by a
  key, its ticket's id (`docs-12`), that the tracker's claim gives. `start`
  reads the factory's definition and pins a copy, so editing the factory never
  changes a running item; `repin` adopts the edited definition where the item
  stands, and `reset` with `repin=true` from the initial stage
  ([When the factory definition changes](#when-the-factory-definition-changes)).
  Every other method works on that copy.

Work-item methods are run by type, with the key as the instance name:

```sh
swamp behavior run @swamp/stagecraft/work-item status <key>
```

Run methods without `--log`: swamp prints a method's output without it, and
twice with it. Read the output whole, never through `grep`, `sed`, `head` or
`tail`. A write prints a short status; for every reason, run `status` or pass
`--input detail=full` to the write, never a filter.

## Set up a factory

Once per factory, in the swamp repo. A new factory is authored with the person
([authoring.md](authoring.md)); for their first,
[getting-started.md](getting-started.md) walks them through it. A factory's
model definition, `models/@swamp/stagecraft/factory/<factory>.yaml`, holds its
factory definition under `globalArguments.definition`. That is the one copy of
the definition: edit it there.

A factory also names the tracker instance its work items publish to, and the
instance must exist first. Its type is the one the definition's `tracker.kind`
needs: the built-in tracker (`@swamp/stagecraft/tracker`) when the definition
names no kind, or Linear (`@swamp/stagecraft/linear`, with its token wired from
a vault) for `kind: linear`. The instance keeps the tracker's settings, such as
the built-in tracker's `prefix`, `statuses` and `types`. With no external
tracker, create the built-in one once per project:

```sh
swamp behavior create @swamp/stagecraft/tracker board \
  --global-arg prefix=<prefix> --json
swamp behavior create @swamp/stagecraft/factory <factory> \
  --global-arg tracker=board --json
# agent: write starter into <factory>
```

Then write an example into the factory: put the `definition:` and `scenarios:`
blocks of the closest one in [examples/](examples/) (`minimal`, `starter` or
`build-swamp-extension`) under the factory's `globalArguments:`, right after its
`tracker:` line and before `methods:`, each indented two more spaces. Never
replace a definition that is already there. Then edit it: change what its
description's "Change first" paragraph names, and rewrite the description for
your process. swamp does not check the file when it is saved: it checks the
definition's schema before each factory method runs, and
`swamp behavior validate <factory>` runs that check alone. `validate` checks the
rest too, and refuses a factory whose tracker instance is missing or of another
kind than the definition's:

```sh
swamp behavior run <factory> validate
```

`validate` reports every problem with its path. Fix them all before starting
work. It also runs the factory's saved scenarios, the known paths through it,
from its `scenarios:` list; write one for each path the factory must keep
([scenarios.md](scenarios.md)).

When a person wants to watch your edits to a factory definition or its
scenarios, or to play the scenarios and step a work item through by hand, point
them at the studio: a read-only local page that reloads the factory's model
definition as you save it, plays its saved scenarios on the engine (Simulate),
and shows every work item of the factory by stage (Board), moving the cards as
you drive them, with the ones waiting on a person highlighted. Each view has its
own address, such as `/f/<factory>/board` after the logged URL. With the swamp
dashboard, they open it there (Apps, then Stagecraft studio) once the app
`@swamp/stagecraft-studio` is approved; see
[authoring.md](authoring.md#state-4-shown). Without it, they start it
themselves, since it runs until Ctrl-C:
`swamp behavior create @swamp/stagecraft/studio studio` once, then
`swamp behavior run studio serve`, which logs the URL.

A work item's page in the studio has a Ticket tab: the ticket's description,
comments and relations as the tracker last recorded them. The studio never calls
the tracker, so when the person wants it current, run the tracker's
`fetch_issue` for the ticket; they press Refresh.

A walk the person copies from Simulate (Copy as scenario) comes to you as a
scenario entry; see [scenarios.md](scenarios.md), "A walk the person copied from
the studio".

The studio's Copy reference gives the person one line to paste to you. It names
the factory's model definition file, a document path in it, and a readable name,
and for a finding its code and message:

```text
models/@swamp/stagecraft/factory/team.yaml globalArguments.definition.stages.2.transitions.0 (exit submit: plan → review)
models/@swamp/stagecraft/factory/team.yaml globalArguments.definition.stages.2.transitions.0 (exit submit: plan → review) ambiguous-exit: <message>
```

Find the path in the file: under `globalArguments.definition`,
`stages.2.transitions.0` is the first exit of the third stage, and `.gates.1`
after it would be that exit's second gate. Check that the readable name matches
what is there, since the file may have changed since the line was copied. Make
the change the person asks for, then run the factory's `validate` method. The
page re-checks the file when you save it.

### The studio on a deployed serve

When the factories and work items live on a deployed `swamp serve`, not in this
repo, the best view is the studio app on that serve's own dashboard: an operator
approves `@swamp/stagecraft-studio` there once, and it reads directly, with each
viewer's grants. Without that, the local studio can show them. Any local swamp
repo will do; `serve` takes the serve's URL as `server`:

```sh
# background: runs until Ctrl-C, and logs its URL
swamp behavior run studio serve --input server=wss://swamp.example.com
```

`server` is a ws, wss, http or https URL with no credentials in it. The studio
reads with the person's own swamp login and grants on that serve, as any
`--server` command does, and only reads: it runs no method there, writes nothing
and takes no lock. It reads only while a studio page is open, every 15 seconds,
so a change usually shows within that; a slow serve can delay it. With no page
open it reads nothing. If the first read fails (a wrong URL, no login, no
grant), `serve` stops before it listens and says why. The page shows the
definition as YAML written from the serve's data, so the file's comments and
layout are not there.

`server` cannot be combined with `publicOrigin`: the studio reads with the
person's identity, so it answers on 127.0.0.1 only.

## Start a work item

Work starts from a ticket: file one on the factory's tracker if there is none,
then run `start-from-ticket`, which claims it and starts its work item in one
run (see [Start from a ticket](#start-from-a-ticket)). The work item's key is
the ticket's id (`docs-12`, `abc-12`), and it does not change if the work does.
Since the key does not say what the work is, the work item keeps the ticket's
`title`: the run record has it, and `status`, the summary and the studio show it
beside the key.

`start` also takes any unused name, so a person may choose a key by hand for
work with no ticket. It says so
(`warning: '<key>' has no ticket on tracker
...`): nothing is published for it
until it is given a ticket with `retarget` (see
[Keep the ticket in step](#keep-the-ticket-in-step)).

```sh
swamp behavior run @swamp/stagecraft/work-item start <key> --literal-inputs \
  --input factory=<factory> --input 'title=<title>'
```

With `--literal-inputs` swamp takes the title as text, even one beginning with
`@` or holding `${{`. `claim` prints the title as JSON
(`--input 'title:json="<title>"'`), which reads the same.

The code links a work item to a ticket only through `externalRefs`, a JSON
object mapping tracker to id. A key a ticket has claimed gets its ticket's refs
from the claim when `start` is given none, however it is started: by
`start-from-ticket`, by the command `claim` prints, or by hand. `start` refuses
refs that name another ticket on the factory's tracker
(`work item '<key>' is claimed by ticket ..., but externalRefs names ...`), and
a factory other than the one the key was claimed under.

## Start from a ticket

When the work comes from a tracker ticket (a Linear issue, a built-in tracker's
ticket, or one on a tracker written as a separate extension), start it through
the shipped start-from-ticket workflow, on the instance the factory is bound to,
so the same ticket never starts twice:

```sh
swamp workflow run @swamp/stagecraft/start-from-ticket --input tracker=<tracker> \
  --input issue=<ticket> --input factory=<factory>
```

`issue` is the ticket's id or its display identifier (`ABC-12`, `docs-12`). The
run claims the ticket, as the claim workflow below does (its answer ends
`this
run starts it next` in place of a start command), then starts the key the
claim reserved, tied to the ticket, with its title. Its last step, `start`,
prints the work item's start line and status. When the ticket's work item is at
work already, that step is skipped (`"status":"skipped","reason":"guarded"`) and
the claim's line names the key and stage: drive that work item. A refused claim
(a duplicate, a reservation under another factory) fails the run at its `check`
step, saying why, and starts nothing. Running it again after a failure is safe:
it hands back the same reservation and starts it. Two runs for one ticket at
once both find the key reserved and not started; the second's start step then
fails with `has already started`, though the ticket's work item started: read
`status` for the key before retrying.

start-from-ticket runs every step where the serve or the repository is. A team
that starts work on its enrolled workers claims first (the claim workflow below,
with no placement), then runs `start` on the key it gives in its own workflow,
with the start job's `labels` naming the workers and no `externalRefs`: the
worker's start reads the claim from the tracker's index and takes the ticket.

```yaml
jobs:
  - name: start
    labels: { pool: <workers> }
    steps:
      - name: start
        task:
          type: model_method
          modelType: "@swamp/stagecraft/work-item"
          modelName: ${{ inputs.key }}
          methodName: start
          inputs: { factory: <factory> }
```

The claim workflow does only the claim, with the same inputs: for a look first
(`--input dryRun=true`), or to see the key before starting:

```sh
swamp workflow run @swamp/stagecraft/claim --input tracker=<tracker> \
  --input issue=<ticket> --input factory=<factory>
```

`claim` answers in the workflow's output, on a line from one of its rounds
(`round-2 │ ...`), in one of these ways; start-from-ticket gives the same
answers:

- **`is claimed as '<key>'. Start it: swamp behavior ...`**: the ticket had no
  work item, so `claim` reserved a key and recorded it in the adapter's ticket
  index. The key is the ticket's id, lowercased: `abc-12` for Linear's `ABC-12`,
  `docs-12` for a built-in ticket, and the tracker's prefix before a number-only
  id. A later work item on the same ticket adds a number: `abc-12-2`. If another
  work item already has the name (two trackers with one prefix), the tracker
  instance's name is added: `abc-12-linear`; so it is when another ticket here
  has reserved the key and not started it. A work item that never started does
  not count, so an empty instance left by a `status` under the key before the
  claim does not push the key to `abc-12-linear`. Run the printed `start`
  command exactly as printed; it carries the ticket's `externalRefs` and title.
- **`not started yet. Start it: ...`**: an earlier claim reserved this key but
  its `start` never ran (or failed). Run the printed command. If it fails
  because the reserved factory no longer loads, claim again with another
  `factory`.
- **`is claimed as '<key>', now under factory '<factory>'`**: the reserved
  factory no longer loads, so the reservation moved to the factory you passed,
  under the same key. Run the printed command.
- **`is claimed as '<key>' under factory '<reserved>', not '<factory>'; start it with '<reserved>'`**:
  an earlier claim reserved the key under another factory, which still loads.
  Nothing changed: run `claim` again with that factory, or with no `factory`, to
  print the start command.
- **`is already started: '<key>' at stage '<stage>'`**: drive that work item.
  The answer names its factory; a different `factory` you passed was not used.
- **`is a duplicate of <primary>; work on <primary> instead`**: the ticket was
  marked a duplicate, so it takes no work. Claim the primary instead (see
  [Duplicates](#duplicates)).

If anything fails between `claim` and `start`, run `start-from-ticket` again, or
`claim` again: it hands back the same key and command. `factory` is only needed
when a new key is reserved; once a ticket's work item has finished, or a
retarget moved it to another ticket, claiming it again reserves a new one. To
only look, add `--input dryRun=true`: `claim` then reports the ticket's work
item, or that it has none, and writes nothing. `claim` never comments on or
moves the ticket. Never choose a key by hand for a ticket's work item; `claim`
names it.

**Use the key `claim` prints, exactly, for `start` and every command after it.**
It is not always the ticket's id: a second work item on a ticket, or a name
another work item holds, gives `abc-12-2` or `abc-12-linear`. Never derive the
key from the ticket or shorten it. A command given a key with no work item is
refused, and the refusal says which case it is:

- `no work item '<key>' in this repository`: nothing has started under that key
  here. It is mistyped, or the work item is in another repository. Use a key the
  refusal lists as similar, or pass `--repo-dir`. Never `start` it.
- `work item '<key>' has not started: it is claimed as ...`: `claim` reserved
  the key and its `start` never ran. Run `start-from-ticket` for the ticket, or
  `start` the key with its factory: it takes the claim's ticket.

To file a new ticket, for new work or when the person asks for one, run the
create workflow on the tracker's instance, then start from the id it prints (the
built-in tracker numbers them: `docs-1`, `docs-2`):

```sh
swamp workflow run @swamp/stagecraft/create --input tracker=<tracker> \
  --input 'title=<title>' --input 'body=<body>' --input 'type=<type>'
```

The type must be one the tracker has (the built-in tracker: its `types`; Linear:
a type its `types` argument maps to a label). When the person wants the ticket
to carry an id from a system with no stagecraft tracker (a Jira ticket such as
`SREMON-2131`), the built-in tracker's own `create` method takes
`--input id=<id>`
(`swamp behavior run <tracker> create --literal-inputs --input id=<id> ...`,
with the same title, body and type): the ticket shows it as written and its work
item's key is it lowercased. It is a label only; say that nothing syncs with the
other system. Never re-run a `create` that may have gone through: check the
tracker first, since a retry files a second ticket.

## Read status

`status` is the only view of the work item to act on. It is a read method: it
takes no lock and writes nothing. Every write (`start`, `dispatch`, `record_*`,
`approve`, `decline`, `grant_override`, `advance`, `reset`, `retarget`,
`rebind`) ends its output with the status as it stands after the write, in its
short form (below), and that counts as reading status. A refused write prints
only its error: read `status` again.

```sh
swamp behavior run @swamp/stagecraft/work-item status <key>
```

```text
team-1 (Add a list method): active at stage 'plan-review' cycle 1
  expect: --input expectedStage=plan-review --input expectedCycle=1 --input expectedEra=88f57628-58ac-4ed2-be4c-e377568741e8
  exit approve -> implement [human: plan-approval]: not ready: human-approval: awaiting approval 'plan-approval' (0/1) for stage 'plan-review' cycle 1
  exit rework -> plan: not ready: cel: rework needs an open critical or high finding
  exit revise -> plan (manual): not ready: evidence-recorded: evidence 'plan-feedback' has not been recorded
  exit abandon -> abandoned (global) [human: abandon-confirmation]: not ready: ...
  a person records: plan-feedback
  work: dispatch; dispatches this cycle 1 of 2
```

| Line                                  | Meaning                                                                                                                                                                        |
| ------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `active at stage '<stage>' cycle <n>` | Where the item is. `terminal` means it has finished; nothing more can be written.                                                                                              |
| `expect: ...`                         | The expectation. Copy these three `--input` flags into every write except `record_usage`. A write whose expectation no longer matches is refused.                              |
| `exit <name> -> <to>`                 | One way out of the stage, including global ones such as `abandon`.                                                                                                             |
| `(manual)`                            | Only a person can send the item this way, and `advance` needs `confirm=true`.                                                                                                  |
| `(global)`                            | A global exit, open from every stage, such as `abandon`. It is the person's, like a manual exit, even with no gate on it.                                                      |
| `[human: <gate-id>, ...]`             | The exit has human-approval gates a person must decide now. A person decides them, even once they pass.                                                                        |
| `[approval not required now: <id>]`   | A conditional approval whose `when` is false right now: it passes and no one is asked. It can become `[human: ...]` when the data changes.                                     |
| `ready` / `not ready: ...`            | Whether `advance` would take it now. Each failure names the gate, what it needed and what it found; a cycle limit shows here too.                                              |
| `a person records: <name>, ...`       | Evidence of this stage that a person gives, such as their feedback. Never record it yourself: record the person's words, on their behalf.                                      |
| `work: <mode>; dispatches this cycle` | The stage's work mode, and how many dispatches this stage and cycle has had of its cap; `interruptions I of M` once any was interrupted.                                       |
| `open dispatch <id> since ...`        | A dispatch of this stage and cycle with no outcome: work in flight, or work that died. See [Outcomes, restarts and checkpoints](#outcomes-restarts-and-checkpoints).           |
| `an open dispatch nobody will finish` | Shown with two dispatches open, or one open at the cap: how to close a dead one with `record_outcome`. An option, not an instruction: close only a dispatch nobody is working. |
| `dispatch not ready: ...`             | The stage's packet cannot be built: a let value failed, a placeholder has no value, or a call's target is not a name swamp accepts. Fix the run data it names.                 |
| `rejected <kind> '<name>' (...): ...` | The latest rejection of that product, kept as retry feedback until the product is recorded.                                                                                    |

### The short status a write prints

A write prints the same status, shorter. Each exit's line keeps its tags and
`ready` or `not ready`, but a failure that only waits on something plain (a
product not recorded yet, one approval not given yet) moves to a single `needs:`
line, named once however many exits wait on it. Every other reason stays on its
exit's line as written, as do the rejections, the tracker lines, open dispatches
and the parked line. Then a `next:` line and a pointer to the full form close
it:

```text
recorded artifact 'plan-review' version 1
team-1 (Add a list method): active at stage 'plan-review' cycle 1
  expect: --input expectedStage=plan-review --input expectedCycle=1 --input expectedEra=88f57628-58ac-4ed2-be4c-e377568741e8
  exit approve -> implement [human: plan-approval]: not ready
  exit rework -> plan: not ready: cel: rework needs an open critical or high finding
  exit revise -> plan (manual): not ready
  exit abandon -> abandoned (global) [human: abandon-confirmation]: not ready
  needs: evidence plan-feedback; approval plan-approval
  a person records: plan-feedback
  work: dispatch; dispatches this cycle 1 of 2
  next: a person decides: approval plan-approval, evidence plan-feedback
  every reason: run status, or pass --input detail=full to a write
```

| Line                          | Meaning                                                                                                                                                                                                                                                                                                                                                         |
| ----------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `needs: ...`                  | What the stage's exits still wait on: `artifact` and `evidence` not recorded yet, and `approval` gates no one has decided. A global exit's (`abandon`'s) approval is left out; its exit line still shows it.                                                                                                                                                    |
| `next: <your step>`           | Your own step, first: `advance --input transition=<exit>` when exactly one ready exit is neither manual, global nor human-gated and no human-gated exit is ready; otherwise the stage's owed work: `dispatch`, `finish open dispatch <id> and record ..., or close it with record_outcome if abandoned`, or `fix what dispatch not ready names, then dispatch`. |
| `; or a person decides: ...`  | Every decision open to a person, after your step: ready exits that are theirs (human-gated, `(manual)`, `(global)`), an approval that is all that keeps its exit closed, the evidence they record, a cycle override, a dispatch override. Do your step; take none of these unasked.                                                                             |
| `next: a person decides: ...` | No step is yours: stop and ask (see [Human stops](#human-stops)).                                                                                                                                                                                                                                                                                               |
| `next: no exit is ready: ...` | Nothing is ready and no person is needed: `it waits on ...` names a product neither the stage's work nor a person records here, such as another stage's; otherwise act on the exits' reasons.                                                                                                                                                                   |
| `next: the work item is`      | It is terminal: run `summary`. While its stage's onEnter call has not succeeded, `next` names `run_on_enter` instead (see [When a work item finishes](#when-a-work-item-finishes)).                                                                                                                                                                             |

`next:` follows the propulsion rule; it never makes a decision of the person's
yours. It names your step, if you have one, then every decision open to the
person, so neither hides the other:
`dispatch; or a person decides: exit revise
(manual)` means dispatch, and the
person may take revise instead. It offers only what can open an exit: an
approval only where it is all that keeps its exit closed (a decline or one of
several approvals included), and an exit closed by its cycle limit waits on a
cycle override before any work recorded for it. When a `not ready` line or
`next:` does not say enough (a person asks why an exit is closed, or you are
about to lay out the options at a human stop), run `status`, which prints every
exit's reasons, or pass `--input detail=full` to the next write. A write's
records do not print either: read them with `swamp data query`, below.

## Read what the stage expects

`stage` says what the current stage expects, in one read: its work and prompt,
each product with who records it, its fields and whether it is recorded, and
each exit with every gate met or not. Like `status`, it takes no lock and writes
nothing. Never read the factory definition out of the data store to find a
stage's prompt, products, fields or gates: run `stage`.

```sh
swamp behavior run @swamp/stagecraft/work-item stage <key>
```

Run it after a compaction or in a new session (with `status`), before you record
evidence a person gives, and at a gate, before you lay out the options. At a
human gate, after the review was recorded:

```text
team-1 (Add a list method): active at stage 'plan-review' cycle 1
  expect: --input expectedStage=plan-review --input expectedCycle=1 --input expectedEra=88f57628-58ac-4ed2-be4c-e377568741e8
  work: dispatch, 1 subagent; dispatches this cycle 1 of 2
  prompt: 691 chars, rendered as dispatch would send it; detail=full prints it
  artifact plan-review: recorded v1 this entry; a subagent writes it; you record its file; the built-in findings contract
    fields: findings* (array of object)
  evidence plan-feedback: not recorded; a person records it, in their words; its schema
    fields: feedback* (string)
  exit approve -> implement [human: plan-approval]: not ready
    gates: artifact-fresh plan-review met; findings-clear plan-review met; human-approval plan-approval not met
  exit rework -> plan: not ready
    gates: artifact-fresh plan-review met; cel 'rework needs an open critical or high finding' not met
  exit revise -> plan (manual): not ready
    gates: evidence-recorded plan-feedback not met
  exit abandon -> abandoned (global) [human: abandon-confirmation]: not ready
    gates: human-approval abandon-confirmation not met
  next: a person decides: approval plan-approval, evidence plan-feedback
  the prompt, every field and every gate's reason: pass --input detail=full
```

| Line                                    | Meaning                                                                                                                                                                                                                                                                             |
| --------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `prompt: <n> chars, ...`                | `rendered as dispatch would send it` when no dispatch is open: the same packet `dispatch` builds. `as sent with dispatch <id>` when one is open: what that dispatch recorded. `from <file>` when the prompt is read from a file: the text pinned at start. `detail=full` prints it. |
| `<kind> <name>: <recorded>; <who>; ...` | One line per product the stage declares. `recorded v<n> this entry`, `v<n> from stage '<s>' cycle <c>, not this entry` (gates such as `evidence-recorded` want this entry's), or `not recorded`. Then who records it.                                                               |
| `a person records it, in their words`   | Evidence a person gives (`recordedBy: person`): never record it yourself; see [Evidence a person records](#evidence-a-person-records).                                                                                                                                              |
| `a subagent writes it; you record ...`  | A dispatch stage's product: the subagent writes a result file, and you record it unedited.                                                                                                                                                                                          |
| `fields: name* (type), ...`             | The payload's top-level fields from its contract (its schema, the built-in findings or outcome contract); `*` is required. `detail=full` nests them with descriptions and constraints.                                                                                              |
| `gates: <type> <subject> met`           | Every gate the exit checks, `met`, `not met`, or for a conditional approval whose `when` is false, `not required now`. `detail=full` prints each gate's config and reason.                                                                                                          |
| `next:`                                 | The same next step a write's short status prints.                                                                                                                                                                                                                                   |

`--input detail=full` prints the prompt as written, the command and constraints,
the call's inputs, let values and the reads of injected products, every field
nested with its description, and each gate's config and reason. A dispatch
stage's subagent prompts start with the prompt `stage` prints and add where to
read and write. Before a dispatch only `dispatch` prints them; once one is open,
the short form says `subagent prompts: <n>, as sent with dispatch <id>`, and the
full form lists each subagent's result paths and prints, last, each subagent's
prompt exactly as that dispatch sent it, between the same lines `dispatch`
printed it with. Copy a prompt from there when the dispatch output has scrolled
away. Read product payloads themselves with `swamp data query`, below.

To read a recorded product itself (to show a person, or to check a value), get
its record at the version the run accepted. Artifacts are `artifact-<name>`,
evidence is `evidence-<name>`. The run record names each product's version under
`products.artifacts.<name>.version` (or `products.evidence`):

```sh
swamp data query 'modelName == "<key>" && name == "run"' --select content --single --json
```

`--select content --single` prints the payload as one object, and fails when the
record is missing or not alone. Name the version:

```sh
swamp data query 'modelName == "<key>" && name == "artifact-<name>" && version == <version>' --select content --single --json
```

Never leave the version out. Without it the query prints the latest stored
version, which can be one the run never accepted: a write refused because swamp
changed the payload on save, or one written just before a crash. Gates judged
the version the run names. An earlier version, such as the plan version a ticket
entry says was approved, is read the same way, by its number (stagecraft's
answer to issue-lifecycle's `review --input version`).

## The loop

1. `status`.
2. If the item is terminal, stop and report; first run `run_on_enter` once if
   its `onEnter:` line says the call has not succeeded. If its status has a
   `HELD by` line, a person holds it: stop, report the reason, and leave it
   ([Held work items](#held-work-items)).
3. `dispatch`, then do the stage's work. When you need what the stage expects
   and the packet has scrolled away, run `stage`, never a query of the factory
   definition, and never `dispatch` again: each `dispatch` is a new attempt and
   counts against the cap. `stage --input detail=full` prints the open
   dispatch's prompt, and each subagent's, as it was sent.
4. Record each product the stage's work records (the packet's `products`), one
   write per command.
5. Read the status the last write printed, and apply the propulsion rule:
   advance, or stop and ask.
6. Repeat.

## Do the stage's work

Start every stage's work, whatever its mode, with `dispatch`:

```sh
swamp behavior run @swamp/stagecraft/work-item dispatch <key> \
  --input expectedStage=<stage> --input expectedCycle=<cycle> --input expectedEra=<era>
```

It records the resolved inputs and prompt for later replay, counts toward the
stage's dispatch cap (one refused past it parks the work item for a person; see
"When something fails"), and prints the dispatch id and the packet: the rendered
prompt, then the rest as JSON on one line (indented, with the work item's key,
`ready` and the empty fields, under `--input detail=full`) (`mode`, `subagents`,
`values`, `inject`, `notRecorded` when an optional inject has no record, `reads`
with the command that prints each injected product at the version the run
accepted, `missing` when a required inject has no record in this era,
`products`, and for workflow and behavior stages `inputs` with the `workflow` or
`behavior` to call). `products` lists every artifact and evidence the stage's
work records, each with the `schema` its payload must meet: record each one.
Evidence a person records (`recordedBy: person`, which `status` lists under
`a person records:`) is not in it; see
[Evidence a person records](#evidence-a-person-records). Dispatch once per
attempt at the work, not once per tool call, and not to read the packet again:
the output's second line says so, and `stage --input detail=full` prints what
the open dispatch sent.

For a dispatch stage, pass your scratch directory as `resultDir`. Leave it out
and the engine makes a new temporary directory:

```sh
swamp behavior run @swamp/stagecraft/work-item dispatch <key> \
  --input resultDir=<scratch-dir> \
  --input expectedStage=<stage> --input expectedCycle=<cycle> --input expectedEra=<era>
```

Instead of the rendered prompt, the output then prints one prompt per subagent,
each between these two lines:

```text
--- subagent <n> of <total> (<skill>) prompt; send it as it is ---
--- end subagent <n> prompt ---
```

The `(<skill>)` part appears only when the stage lists skills. Each prompt
starts with the rendered prompt and goes on to name the skill to follow, a
`swamp data query` read for each injected product that is required or was
recorded, naming the version the run accepted (the packet's `reads`), any
required one with no record in this era (the subagent stops on it), the optional
ones not recorded (also the packet's `notRecorded`), and a result file for each
product with its schema. The dispatch records these prompts as they were
printed. The status block comes after the last end line, so it is never part of
a prompt.

Then, by `mode`:

- **interactive**: do the work yourself, following the prompt.
- **dispatch**: start one subagent per printed prompt, from this repo's
  directory, and send each its prompt exactly as printed. Copy it from the
  dispatch output; never retype it, shorten it or add to it. Never change a
  reviewer's scope, its severity guidance or its stance. A decision the person
  made (say, that a risk is accepted) belongs in the product under review or in
  an approval note, never in a prompt. Each subagent writes its result to the
  files its prompt names. Record those files as they are (see
  [Record products](#record-products)).
- **workflow** or **behavior**: run the workflow or behavior method the packet
  names (its `workflow`, or its `behavior`'s `behaviorIdOrName` and
  `methodName`), with the packet's `inputs`. Call exactly that name: the engine
  filled any placeholders in it, so never call the definition's template or
  build the name yourself. Then record the stage's result evidence with the real
  run id and outcome: `{"status":"succeeded","runId":"<run id>"}`, or `failed`.
  Never record a run you did not see finish. (The bundled factory definition has
  no such stage.)

  The packet's rendered prompt (the stage's `systemPrompt`) is for you, the
  driver. The call never receives it: a workflow or behavior gets only the
  packet's `inputs` (its literal inputs and the let values its `passAsInputs`
  lists). Read the prompt before the run and follow it for what the call does
  not do itself: a check before it, how to judge its result, what to record.
  Never add an input to carry the prompt to the call, since swamp refuses an
  input the method does not declare. Text the call needs belongs in the
  definition, as a literal input or a let value it passes.

A factory definition is in one stage at a time, so work that runs in parallel
does so inside one stage. Such a stage names a wrapper workflow whose jobs run
at once, often each nesting another workflow. swamp-extensions' `verify` stage
is one: it runs verify-build and verify-reviews together. Its result evidence
records each part, not only the wrapper:

- The wrapper's own run id and status are `runId` and `status`. The wrapper
  fails if any part failed.
- A part that succeeded has its run id in the wrapper's run record (the `path`
  that `swamp workflow run --json` prints), as the step's `output.runId`.
- A part that failed has none there. Find it with
  `swamp workflow history search <workflow name> --json`, and check that its
  inputs name the same commit.

See DESIGN.md, "Parallel work inside one stage", for the rule and the pattern.

Record a dispatch's product as soon as the hand-back has the result, and its
usage when the harness reports it. Never end a turn, or hold a write, waiting
for usage: a late or lost report would stall the work item for as long as you
wait.

The number comes from the harness's report of each subagent, not from anything
the subagent says: a subagent cannot see its own token count, so never ask one
(a reviewer included) to report it. In Claude Code the report is the `<usage>`
block of the subagent's task notification, or of the Agent tool result when the
call was synchronous: `subagent_tokens` is `totalTokens`, and `tool_uses` and
`duration_ms` are `toolUses` and `durationMs`. That is one total, with no
input/output split and no cache figures; give `inputTokens` and `outputTokens`,
and `cacheReadTokens` and `cacheWriteTokens`, only when the harness reports
them. Take `model` from the model the Agent call resolved to.

A headless run reports the full split. `inputTokens` is always the input that
was not cached:

| Harness                                            | `inputTokens`                              | `outputTokens`  | `cacheReadTokens`         | `cacheWriteTokens`                                         |
| -------------------------------------------------- | ------------------------------------------ | --------------- | ------------------------- | ---------------------------------------------------------- |
| Claude (`claude -p --output-format json`, the SDK) | `usage.input_tokens`                       | `output_tokens` | `cache_read_input_tokens` | `cache_creation_input_tokens`                              |
| Codex (`codex exec --json`)                        | `input_tokens` minus `cached_input_tokens` | `output_tokens` | `cached_input_tokens`     | `cache_write_input_tokens`, or `0` when the event has none |

`@swamp/agent-runner` reports usage under these same four names: copy them
across. Give the cache pair together or not at all, and never estimate it: a
dispatch with no cache figures counts as not known, not as zero.

Each subagent's report is its own entry, numbered as the dispatch printed its
prompts (`subagent 1 of 2` is `"subagent": 1`). Never add them up yourself and
never estimate: the engine adds them (tokens and tool uses summed, duration the
longest, since the subagents run side by side), and a dispatch whose subagents
have not all reported is shown as partial, usage still to come, never as final.

When the result is in, record the product. If some subagents' reports are
already in, carry them on that write with `dispatchId` and `usage`; that also
names the dispatch the product belongs to:

```sh
swamp behavior run @swamp/stagecraft/work-item record_artifact <key> --literal-inputs \
  --input-file <joined-path> --input name=<name> \
  --input dispatchId=<dispatch-id> \
  --input 'usage=[{"subagent":1,"totalTokens":<tokens>,"toolUses":<tool-uses>,"durationMs":<duration-ms>,"model":"<model>"},{"subagent":2,"totalTokens":<tokens>,"toolUses":<tool-uses>,"durationMs":<duration-ms>,"model":"<model>"}]' \
  --input expectedStage=<stage> --input expectedCycle=<cycle> --input expectedEra=<era>
```

If none is in yet, leave out both `dispatchId` and `usage` (`dispatchId` alone
is refused); the write closes the stage's only open dispatch, as below. Then, as
each missing report arrives, record it with `record_usage`, naming the subagent
when the dispatch sent several. It takes no expectation, and takes usage for a
dispatch that is closed or that the work item has already left, so record it
whenever the report comes, even several stages later:

```sh
swamp behavior run @swamp/stagecraft/work-item record_usage <key> \
  --input dispatchId=<dispatch-id> --input subagent=<subagent> \
  --input totalTokens=<tokens> --input toolUses=<tool-uses> \
  --input durationMs=<duration-ms> --input model=<model>
```

When the harness gave the split and cache figures, add them:
`--input inputTokens=<n> --input outputTokens=<n> --input cacheReadTokens=<n>
--input cacheWriteTokens=<n>`
(and in a product write's `usage`, the same names).

Each subagent, and each dispatch with no subagents, takes usage once. A dispatch
that sent one prompt takes one entry, with or without `subagent`. A stage with
several products carries usage on one of them. A subagent you sent back to fix
its file gets one entry with its reports added together: record it once its
product is accepted and its last report is in. A payload its schema rejects
records no usage, and a refused usage writes no product. Each write's line says
whether the dispatch's usage is now complete or partial.

When you know a report will never come (it was lost in a compaction, or the
session that held it is gone), record nothing for that subagent. Do not
estimate, and do not record a sent-back subagent's first report alone as its
entry. The dispatch stays partial, and the summary shows it.

`record_usage` is also how a dispatch that records no product (its subagent
failed, or it was interrupted) gets its usage.

Interactive work (your own planning, implementing and checking) has no usage you
can see, so do not record any: the summary counts those dispatches as without
usage, by mode, and that is expected.

### Outcomes, restarts and checkpoints

A dispatch is open until it has an outcome, set once. The product write that
records the work closes it as `succeeded`, in the same commit: the write that
leaves every product one of the stage's exits needs from its work (its gates'
artifacts and evidence; every product the work records when no exit gates on
them) recorded since the dispatch opened, and, for a dispatch stage, every
product the subagents were told to write. That is the write naming the dispatch
by `dispatchId`, or, for a write that names none (interactive work, a call's
result evidence), the stage's only open dispatch. `record_usage` never closes a
dispatch. Work that leaves by a narrower exit stays open: failing checks meet
the `failed` exit, but `passed` needs checks and quality. Close one that ended
any other way yourself, once: `failed` when the attempt failed, `interrupted`
when it was abandoned (killed by a restart, or dispatched by mistake, such as to
read the packet again). Like usage, it takes no expectation:

```sh
swamp behavior run @swamp/stagecraft/work-item record_outcome <key> \
  --input dispatchId=<dispatch-id> --input outcome=failed
```

A driver that may be restarted (a serve, a runner, a remote worker) names itself
on every dispatch with `driverId`, since swamp gives no actor on remote workers.
At startup and on an interval it runs one scan:

```sh
swamp behavior run @swamp/stagecraft/work-item open_dispatches <key> \
  --input driverId=<your-id>
```

Any open dispatch under your id that you are not running now is dead: a restart
killed it. On a held work item, leave it: a hold refuses the superseding
dispatch, so record the dead one as `interrupted` with `record_outcome` instead,
or leave it open until the hold is released. Dispatch again at once, naming its
id in `supersedes`, which closes it as `interrupted`:

```sh
swamp behavior run @swamp/stagecraft/work-item dispatch <key> \
  --input driverId=<your-id> --input supersedes=<dispatch-id> \
  --input expectedStage=<stage> --input expectedCycle=<cycle> --input expectedEra=<era>
```

An interrupted dispatch does not count against the dispatch cap. It counts
against the stage's `maxInterruptionsPerCycle` (3 by default), so the scan
cannot loop. Never call a failure an interruption: a failed attempt is `failed`.
The scan cannot see a call that is still running while its remote run died; when
that call fails, supersede its dispatch then.

Long work saves its progress as it goes, so a retry can resume. Write a
checkpoint for the open dispatch as often as it is useful; only the latest
dispatch of the stage and cycle takes one:

```sh
swamp behavior run @swamp/stagecraft/work-item record_checkpoint <key> --literal-inputs \
  --input dispatchId=<dispatch-id> --input payload='{"session":"<id>","step":4}'
```

Keep checkpoints small. When the state is large, such as an agent session, store
it where it already lives (a branch, a session file) and checkpoint a pointer to
it. The next dispatch of the same stage and cycle prints the latest checkpoint
as `resume`, with the command that reads it; a dispatch stage's subagent prompts
include that read. Resume from it rather than starting over. A workflow or
behavior stage gets `workItem`, `dispatchId` and `resume` as its `_stagecraft`
input when its `inputsSchema` declares it, and `inject` (each injected product's
accepted version) when the declaration lists it (see authoring.md); otherwise
pass the packet's values on yourself.

## Record products

Record each artifact and each piece of evidence the stage declares (the packet's
`products`). Give the payload as JSON in single quotes:

```sh
swamp behavior run @swamp/stagecraft/work-item record_artifact <key> --literal-inputs \
  --input name=<name> --input payload='<json>' \
  --input expectedStage=<stage> --input expectedCycle=<cycle> --input expectedEra=<era>
swamp behavior run @swamp/stagecraft/work-item record_evidence <key> --literal-inputs \
  --input name=<name> --input payload='<json>' \
  --input expectedStage=<stage> --input expectedCycle=<cycle> --input expectedEra=<era>
```

Always pass `--literal-inputs` on a write that carries text: a payload, a note,
a reason or a title. A payload is data, and without the flag swamp evaluates any
`${{ }}` in it. A plan that mentions a vault expression would then reach the
work item as the secret and be stored redacted, and the write is refused.

If the payload contains a single quote, put all the inputs in a JSON file (keys
`name`, `payload` as an object, and the three expectation keys) and pass that
instead:

```sh
swamp behavior run @swamp/stagecraft/work-item record_artifact <key> --literal-inputs \
  --input-file <path>
```

A subagent's product is never typed out again. Its prompt has it write a result
file that is already a swamp input file, `{"name": "<name>", "payload": {...}}`.
Record that file as written, with the path from its prompt. Name the product and
the expectation on the command line too: an `--input` there wins over the file,
so the file supplies only the payload:

```sh
swamp behavior run @swamp/stagecraft/work-item record_artifact <key> --literal-inputs \
  --input-file <result-path> --input name=<name> \
  --input expectedStage=<stage> --input expectedCycle=<cycle> --input expectedEra=<era>
```

You may read the file to show the person. Never edit it. If it is missing, is
not JSON, names another product, or is refused by its schema, send the subagent
back to fix it (with SendMessage, or your harness's way of continuing a
subagent). Do not repair it yourself.

When several subagents review into one findings artifact, join their files
mechanically and record the joined file. Each subagent's prompt has it start its
finding ids with its own number, so the join repeats no id. The name and the
payload's other fields come from the first file:

```text
jq -s '.[0] + {payload: (.[0].payload + {findings: map(.payload.findings) | add})}' <result-path-1> <result-path-2> > <joined-path>
```

Record the joined file as soon as every subagent's file is in; do not wait for
their usage. Carry the reports already in with `dispatchId` and `usage`, and
record the rest with `record_usage` as they arrive, as above.

Recording the same name again makes a new version; gates and let values read the
latest. A `findings` artifact (a review) holds
`{"findings":[{"id":...,"severity":"critical|high|medium|low","description":...}]}`.
To resolve a finding, record the artifact again with `"resolved":true` and a
`resolutionNote` on it. That changes the product, so any approval bound to the
old version stops counting.

Evidence is a fact about the world, such as a check run or a release. Record
only what you observed, with the values you observed.

### Evidence a person records

Some evidence is a person's, not the work's: the factory definition declares it
`recordedBy: person`, and `status` lists it under `a person records:`. The
bundled definitions' `plan-feedback` is one: `revise` from plan-review needs the
person's feedback on the plan, and the next plan is handed it. Never write it
yourself, and never record it because a gate asks for it. Record it only when
the person gives it, in their words, and on their behalf. Run `stage` first: it
names the evidence's fields, so the payload holds the person's words where the
schema wants them:

```sh
swamp behavior run @swamp/stagecraft/work-item record_evidence <key> --literal-inputs \
  --input name=plan-feedback --input payload='{"feedback":"<their words>"}' \
  --input onBehalfOf=<person> \
  --input expectedStage=<stage> --input expectedCycle=<cycle> --input expectedEra=<era>
```

`<person>` is their swamp username, spelled as in [Human stops](#human-stops).
It counts for the pass it was recorded in, like any evidence a gate reads:
feedback from an earlier pass does not open `revise` again.

## Advance: the propulsion rule

After recording, read the status the write printed and sort the `ready` exits
into two kinds:

- **Yours**: ready, not `(manual)` or `(global)`, and no `[human: ...]`. An
  `[approval not required now: ...]` marker does not make an exit the person's.
- **The person's**: ready and `(manual)` or `(global)`, or ready with
  `[human: ...]`.

A manual exit with no gates, such as `recheck`, shows `ready` all the time. It
is a way back that is there for the person. Its being ready never counts as a
reason to stop, and never as a reason to take it. The same holds for a manual
exit with gates, such as `complete`, while one of your exits still waits on a
product you record in this stage.

Then:

- **Exactly one exit is yours, and no human-gated exit is ready**: advance on it
  now, without asking.
- **Several exits are yours**, or one is yours and a human-gated exit is also
  ready: stop and ask which to take.
- **None is yours, and a human-approval gate is what stands in the way**: stop
  and ask the person. See [Human stops](#human-stops).
- **None is yours, a manual exit with gates is ready, and you have recorded what
  your exits need** (their failures name products already recorded, such as a
  failed merge): stop and ask the person which way to go.
- **None is yours and no person is needed**: the stage's work is not done. Read
  the failures and do what they name.

Take a manual exit only when the person asks for it.

```sh
swamp behavior run @swamp/stagecraft/work-item advance <key> \
  --input transition=<transition> \
  --input expectedStage=<stage> --input expectedCycle=<cycle> --input expectedEra=<era>
```

`advance` checks every gate again under the lock. It refuses rather than
half-moves.

## Human stops

Locally, the agent and the person run swamp as the same user, so an approval
cannot show which of them gave it. This skill is the only guard. **Never run any
of these without the person's explicit word, given for this decision:**

- `approve` or `decline`;
- `grant_override`;
- `advance` with `confirm=true` (a manual exit);
- `reset`.

"Explicit word" means the person said it in this conversation about this item
and this decision. Earlier approvals, approvals of something similar, and your
own judgment that it is fine do not count.

A conditional approval shows as `[human: ...]` only while its condition holds,
so read the status each recording prints: recording can turn a stop on (a
classification that claims a regression) or off. A condition that cannot be
evaluated also shows as `[human: ...]`, with the CEL error among the failures;
tell the person, since the run data or the factory definition needs fixing.

When a person must decide:

1. Run `stage` for the products being decided on (each one's version, and
   whether it is this entry's) and every gate each exit checks, met or not. Then
   read each product fresh, at that version, with `swamp data query`. Never
   summarise from memory.
2. Say what the gate decides and what was produced: each product being decided
   on, with its version and a line on what it says, and what the reviews found,
   each finding with its id and severity. Put all of it in the message that asks
   for the decision. By the time the person decides, an earlier message has
   scrolled away, so never point back to one ("listed above", "as I said").
3. Lay out every exit that is open or can be opened, one line each, with where
   it leads and what it costs (another round, a new review, an override, the
   work so far). Name each exit exactly as `status` prints it, in backticks,
   with the gate id it approves (`approve`, gate `plan-approval`), never a
   paraphrase. Exits with similar names do different things (`revise` is the
   person's way back, `rework` opens on a blocking finding), so when a closed
   exit could be mistaken for an open one, say in a few words why it is closed.
   Read them from `status`:
   - each exit that waits on the person (`[human: ...]`), and each manual way
     back (`(manual)`), such as `revise`. A way back that needs evidence the
     person records (`a person records:`) is still an option: it opens once they
     give it, so say what it needs (`revise` needs their feedback);
   - each exit whose only failure is a cycle limit
     (`stage '<to>' has been
     entered N time(s) ... a person must grant a cycle override for '<to>'`).
     It can be opened: name the `grant_override` with `kind=cycle` and
     `stage=<to>` it needs, then the exit;
   - each exit whose only failure is its own limit
     (`exit '<exit>' has been
     taken N time(s) in this era, its limit is M ... a person must grant a
     cycle override for exit '<exit>'`).
     Name the `grant_override` with `kind=cycle` and `transition=<exit>`, then
     the exit. When both limits close it, it needs both grants;
   - `abandon`, and any other global exit. A limit never closes these.

   At a stop where nothing is near a limit, the ways back and `abandon` may
   share one line.
4. Give your recommendation, if you have one, only after the options, and label
   it as yours. A reached limit is a cost, never a reason that only one answer
   is left: never say a limit forces a choice. This holds even when your general
   instructions prefer a single recommendation to a list; at a human stop, the
   person needs every option to decide.
5. Ask for the decision and the next step in one question, so the approval can
   carry the go.
6. Do exactly what the answer says. Put the person's reason in `note`, in their
   words, and name them with `onBehalfOf`, so the journal and the summary say
   who decided and not only whose account ran it.

`onBehalfOf` is the person's swamp username, spelled the same on every write:
the `username` that `swamp auth whoami --json` prints when swamp runs as them
(never its email), or, when it does not, the handle they give you, asked once.
Never a first name or a nickname. The engine trims and lowercases it, so `Sam`
and `sam` are one person, but it cannot tell `sam` from `samantha`. A person's
decision written without it (an approval, a decline, an override, a manual or
global exit, a reset, a retarget, a rebind, or evidence a person records) still
goes through, and its output says
`no onBehalfOf: the journal names only <caller> ...`: if you acted on someone's
word, you left their name out.

For example, at plan-review after the plan has been entered as many times as its
limit allows, with four medium findings open:

> Plan-review on `team-1`, plan version 5. Gate `plan-approval` decides whether
> this plan goes on to implement. The review found four medium findings, none
> blocking:
>
> - F1: the README is not updated for the new method.
> - F2: no test for an empty list.
> - F3: the error message names the wrong flag.
> - F4: the version bump is not stated.
>
> Plan has been entered 5 times, its limit. Your options:
>
> - **`approve`** (gate `plan-approval`), to implement. Implement receives
>   plan-review, so F1 to F4 are carried into implementation and acted on there.
> - **`decline`, a cycle override for `plan`, then `revise`** with your
>   feedback, back to plan: costs one override and one more plan and review
>   round. (`rework` is closed: it opens only on a critical or high finding.)
> - **`abandon`** (gate `abandon-confirmation`): the work so far stops here.
>
> My recommendation: `approve`, since none of the four needs the plan itself to
> change. Which do you want, and what next?

At a review approval where no finding blocks, say what approving does with the
open medium and low findings. When the next stage injects the review (as
implement injects `plan-review` in the bundled examples), approving carries them
into that stage, where they are acted on. A manual way back such as `revise` is
for when the person wants the reviewed product itself changed, and it costs a
new version and a full new review. So when the person wants the non-blocking
findings folded in, approving is the way to do it.

```sh
swamp behavior run @swamp/stagecraft/work-item approve <key> --literal-inputs \
  --input gateId=<gate-id> --input note="<their words>" \
  --input onBehalfOf=<person> \
  --input expectedStage=<stage> --input expectedCycle=<cycle> --input expectedEra=<era>
swamp behavior run @swamp/stagecraft/work-item decline <key> --literal-inputs \
  --input gateId=<gate-id> --input note="<their words>" \
  --input onBehalfOf=<person> \
  --input expectedStage=<stage> --input expectedCycle=<cycle> --input expectedEra=<era>
```

A decline blocks the gate, and the note shows in `status`. To send the work back
after a decline, take the manual exit the person names. If it needs evidence a
person records (`revise` needs their `plan-feedback`), record their feedback
first, as in [Evidence a person records](#evidence-a-person-records):

```sh
swamp behavior run @swamp/stagecraft/work-item advance <key> \
  --input transition=<transition> --input confirm=true \
  --input onBehalfOf=<person> \
  --input expectedStage=<stage> --input expectedCycle=<cycle> --input expectedEra=<era>
```

An approval is bound to the exact versions of the products in the era. If a
product it covered is recorded again, the approval stops counting and the person
must decide again.

## What is waiting on a person

To answer "what is waiting on me" across a factory, ask the factory once:

```bash
swamp behavior run <factory> waiting --json
```

Never loop `status` over the work items, and never work out from run records
yourself which are waiting: `waiting` uses the same code as the studio's Board,
so what you report is what the Board shows. It reads with two data queries, runs
no work-item method, and takes no lock.

Read the `waiting` record under `dataArtifacts`. Each item has its `key`,
`title`, `stage`, `cycle`, and one or both of:

- `waiting`: `since` when, and the `exits` only a person can open, each with the
  approval gate ids pending (`gateIds`), or none for a manual exit that is a
  person's decision;
- `parked`: a `dispatch-cap` park (with `interruptions` when the interruption
  cap refused) needs a dispatch override; a `cycle-limit` park names the exit
  and needs a cycle override: with `on: "stage"` its target stage is at its
  limit (grant with `stage=<to>`), with `on: "exit"` the exit's own `maxCycles`
  is used up (grant with `transition=<exit>`).

An approval whose other gates still fail, one in a cooldown, one declined and
waiting on rework, and a conditional approval whose `when` is false are not
listed: none of them waits on a person yet.

Report one line per item: key, title, stage, what it waits on and for how long.
Name every item under `problems`, since it could not be read and may be waiting
too. The list is of what waits on any person, since a gate names no approver;
say so when the person asked about themselves. For each item they want to act
on, follow [Human stops](#human-stops): read its products fresh and lay out its
exits before asking for the decision.

The record is a copy at `asOf`. When `recheckBy` is set, a cooldown lifts then
and the list may change with nothing written, so run `waiting` again after it
rather than reusing the record. Against a deployed serve, add `--server <url>`.

A work item a person holds is left out and counted in `heldHidden`. Say how many
are held when it is not 0; list them with `--input includeHeld=true` when the
person asks, each with its `hold` reason, who and since when.

## Held work items

A person holds a work item when it should wait for something stagecraft does not
see: a team decision, another ticket, a local run. Only on the person's word:

```sh
swamp behavior run @swamp/stagecraft/work-item hold <key> \
  --input reason="<their words>" --input onBehalfOf=<person> \
  --literal-inputs
swamp behavior run @swamp/stagecraft/work-item release <key> \
  --input onBehalfOf=<person>
```

The reason is one line of at most 500 characters, and anyone who can read the
ticket can read it.

A held work item is settled: `dispatch`, `advance` and `reset` are refused until
someone releases it, and its status says `HELD by <who> since <when>: <reason>`
with a next step that tells you to leave it. Never release a hold on your own,
and never work around one. A person's records and decisions still go through
(`approve`, `decline`, `grant_override`, evidence they record), and a dispatch
already running can still record its products or its outcome. A claim on a held
work item leaves it held.

## Keep the ticket in step

When the work item was started with `externalRefs` for its tracker, every write
publishes its own events: after it is recorded, it runs the shipped
`publish-work-item` workflow on the tracker instance the work item is bound to,
and prints how that went beside the status, so there is no publish step to run.
The write's output says one of:

```text
published to tracker 'board'
publish to tracker 'board' failed: <reason>
publish to tracker 'board' did not finish in 30s; the next publish carries on from what it delivered
not published to tracker 'board': <reason>
```

or nothing, when there was nothing to deliver. `did not finish` says 30s for a
tracker stagecraft ships and 90s for one written as a separate extension; a
tracker that does not answer at all usually shows as `failed` after 10 s. A
publish that fails never fails the write: the write is recorded either way, and
the next write tries again.

`status` says when the ticket is behind. It reads the tracker's publish cursor,
with no network call, and while events are waiting it prints a line such as:

```text
tracker 'board' behind by 2 event(s): run publish on it
```

Once all are delivered it prints no tracker line. So before stopping for a
person, read the status the last write printed: if it still says the tracker is
behind (or `lag unknown`), run publish yourself and check again:

```sh
swamp workflow run @swamp/stagecraft/publish --input tracker=<tracker> \
  --input workItem=<key>
```

`<tracker>` is the instance the work item is bound to; publish refuses any
other. Run it yourself also when the factory's `publish` argument is `manual`
(its writes then publish nothing, and the ticket is current only after each
publish), and after a failed publish once its reason is fixed. Left without
`--input workItem`, it publishes every work item with events waiting on that
tracker, one after another; one that fails does not stop the rest, and the run
fails naming each work item still behind. If the tracker does not answer,
refuses its credentials or is rate limiting (the failure says which), the sweep
stops after the first and names the rest: fix the cause or wait, then run
publish again. A run that stopped, or did not finish in its rounds, fails with
the reason; run it again once the reason is fixed, and it carries on from what
was delivered.

On a repository whose datastore is v3, which one process writes at a time, a
write publishes inside its own process, for the trackers stagecraft ships and
for one written as a separate extension alike. The exception is a tracker
installed from the registry in another collective, which swamp will not run from
stagecraft (swamp #4997): the write says `not published` and why, and only then
do you run publish after it.

A write that runs on an enrolled worker (a workflow step placed there) has no
repository to publish in, so it publishes through the serve `SWAMP_SERVE_URL`
names in the worker host's environment. Without it, or when the serve needs a
token (a step on a worker is given no credential), the write is still recorded
and says it did not publish, or that the publish failed, and why. A workflow
that places work-item writes on workers then runs `@swamp/stagecraft/publish` in
a step after them with no placement, which runs on the serve itself.

If `status` says `tracker 'board' could not move the ticket to '<key>'`, the
events were delivered but the ticket's status was not. Its reason says what to
fix (often a key missing from the tracker's `statuses` argument, which a person
sets); tell the person, and run `publish` once it is fixed. Later writes still
deliver new events meanwhile.

`publish` posts a comment for each new event a person on the ticket needs, and
moves the ticket when the stage's status key changes. When the factory
definition declares tracker entries and the tracker keeps them (the built-in
tracker does), it writes those lifecycle entries instead of comments, and sets
the ticket type an entry names. The publish that delivers the work item's start
also assigns the ticket to the person logged in to swamp (on the built-in
tracker; on Linear, the owner of the API key), so there is no separate assign
step; if it cannot, it warns once, and you tell the person. It is the only thing
that writes the ticket's status and type: never call `set_status` or `set_type`
for a work item yourself. Running it again delivers only what is new. A failed
publish never blocks the work item, but the ticket falls behind until one
succeeds, and the ticket may be the team's audit trail: after a write says its
publish failed, fix the reason if you can and run publish before moving on. An
entry the tracker refuses outright is skipped and logged as a warning; tell the
person which one.

When the work belongs to another ticket (for example the ticket turned out to
duplicate another), a person may move the work item there, on their word:

```sh
swamp behavior run @swamp/stagecraft/work-item retarget <key> --literal-inputs \
  --input 'externalRefs={"builtin":"<id>"}' \
  --input reason="<their words>" --input onBehalfOf=<person> \
  --input expectedStage=<stage> --input expectedCycle=<cycle> --input expectedEra=<era>
```

`retarget` replaces the whole `externalRefs` map and records who moved it and
why. Nothing else changes: the stage, cycle, products and approvals stay as they
were. The retarget's own publish finishes the old ticket (what it had not been
sent yet, then a note saying where the work went) and carries on at the new one
(a note saying where it came from, the status, then every later event). The
earlier history stays on the old ticket. The reason is kept in the work item,
not posted on either ticket. That publish also moves the ticket index to the new
ticket, so `claim` there finds this work item, and `claim` on the old ticket
reserves a new one. If the retarget's publish failed or did not run (a factory
with `publish: manual`), run `publish` right away: a `claim` on the new ticket
before then reserves a second work item, and `publish` refuses to move the index
onto a ticket that already has one.

A work item started without its ticket (by hand, with no `externalRefs`) is
never published, even once finished. Give it its ticket with the same
`retarget`, on the person's word, naming the ticket on the factory's tracker and
keeping its other refs. A finished work item takes only this: its first ticket
on its tracker; it is never moved from one ticket to another. The ticket then
gets the whole journal, as if the work item had started with it: a note that it
was linked late, every event from the start, and the status of the stage it is
in (for a finished one, its final stage).

## Move work to another tracker

A work item publishes to the tracker its factory was bound to when it started.
When the team moves to another tracker (the built-in one to Linear, say, or
built-in tickets that mirrored Jira ones to a Jira tracker), new work goes to
the new tracker once the factory is bound to it, and work in flight stays where
it is until the person says to move it. Before any rebind, the factory's
definition names the new tracker's kind and its `tracker` argument names the new
instance, and `validate` passes. Then, for each work item the person names, file
or find its ticket on the new tracker, and on their word:

```sh
swamp workflow run @swamp/stagecraft/rebind --input tracker=<new-tracker> \
  --input workItem=<key> --input issue=<ticket> \
  --input reason="<their words>" --input onBehalfOf=<person> \
  --input expectedStage=<stage> --input expectedCycle=<cycle> --input expectedEra=<era>
```

It adopts the ticket (so no `claim` starts a second work item there), moves the
work item, then publishes the old ticket (a note saying where the work went) and
the new one (a note saying where it came from, the status, then every later
event). The stage, cycle, products and approvals stay as they were. From then
on, writes publish to the new tracker. When the run fails:

- at `adopt`: the ticket has another work item, is a duplicate, or the work item
  has finished or is already there. Tell the person; nothing moved.
- at `rebind`: read `status` and run the workflow again with its expectations;
  the ticket stays adopted for this work item meanwhile, and a `claim` there is
  refused, naming the rebind.
- at a publish: run the workflow again; once the move is made, its first two
  steps write nothing and both publishes run.

`status` names the old tracker too until its ticket has the note.

## Respect a ticket's dependencies

stagecraft records what a ticket is blocked by and reports its status, and
applies no rule of its own: `claim` and `publish` do the same whatever a ticket
is blocked by. Whether a blocker stops work is the factory's to decide. A
factory that cares has a first stage that checks, as
`examples/respect-dependencies.yaml` does.

Read the dependencies now, not from memory or an earlier read. On the built-in
tracker, a blocker may be in this tracker or, as `<tracker>:<id>`, in another:

```sh
swamp workflow run @swamp/stagecraft/fetch-issue --input tracker=<tracker> --input issue=<id>
swamp data query 'modelName == "<tracker>" && name == "relations-<id>"' --select content --single --json
```

The record's `relations` lists each relation with its `state`. `resolved` has
the other ticket's `status`, by that tracker's name for it; `unresolved` has a
`reason` and `detail` instead. No record means the ticket has never had a
relation. Apply the factory's rule to the outgoing `blocked_by` entries, as its
stage describes it:

- **Which statuses count as finished** is the factory's, since trackers name
  theirs differently. The example takes `shipped` and `closed`.
- **An unresolved entry** is the factory's call too. The other tracker may be
  down, or the ticket deleted, so say the `reason` when you stop. The example
  treats it as not finished, and a person can go on anyway.

Record what you found, with the record's `checkedAt`, and stop for a person when
the rule says to. Never advance past a blocker on your own because it looks
done. A person can clear a stale relation with `unrelate` (see `REFERENCE.md`,
"Relations to another tracker").

## When a work item finishes

A terminal stage may declare an `onEnter` call: a workflow or behavior method
stagecraft runs itself, once, right after the `advance` that enters the stage,
by any exit, `abandon` included. You do not run it as stage work. The advance
prints how it went (`onEnter: ran ...`, `... failed: ...`,
`... did not run:
...`), and the work item is finished either way.

While the call has not succeeded, `status` prints
`onEnter: <target> <how it
went>; run run_on_enter` and `next` names it. Run it
once:

```sh
swamp behavior run @swamp/stagecraft/work-item run_on_enter <key>
```

It runs the call again for the same entry, with the same idempotency key, and
does nothing once it has succeeded, so running it again is safe. When it fails
again, tell the person what it printed and stop: the call is the factory's (a
workflow in the repository, a tracker method), and fixing it is theirs. When the
advance said the call did not run because the datastore is v3 or the write ran
on a worker, run the workflow it names instead:

```sh
swamp workflow run @swamp/stagecraft/run-on-enter --input workItem=<key>
```

## Duplicates

A duplicate ticket's work belongs to its primary, the ticket it duplicates.
There are two ways to mark one.

**A person marks it** through the tracker workflows (or in the tracker itself):

```sh
swamp workflow run @swamp/stagecraft/mark-duplicate --input tracker=<tracker> \
  --input issue=<duplicate> --input primary=<primary>
```

`mark_duplicate` relates the ticket `duplicate_of` the primary and closes it
(Linear moves a duplicate to its own Duplicate status itself). It moves no work.
If the duplicate has a work item at work, `publish` for it is then refused with
`is a duplicate of <primary>` and both moves; make one, on the person's word:
retarget the work item onto the primary when the primary has no work item (see
[Keep the ticket in step](#keep-the-ticket-in-step)), or take the definition's
duplicate exit when it has one. A work item that has finished still publishes to
the duplicate.

**You find it while working**, in a factory definition with a duplicate mark
(both shipped examples have one, on `plan`). The stage's prompt says what to do:

1. Check whether the primary has a work item without writing anything:
   `claim --input issue=<primary> --input dryRun=true`.
2. Record `duplicate-of` with the primary's stable id, its display id and why,
   and stop for a person to approve `duplicate-confirmation`.
3. Once approved, move the work. The primary has no work item: run `retarget`
   onto the primary's `externalRefs` (it publishes at once; if it says it did
   not, run `publish`), and carry on with the primary's work in the same work
   item. The primary has one: take the `duplicate` exit. After a retarget the
   exit is closed, so the approved gate cannot end what is now the primary's
   work.

`publish` marks the ticket a duplicate when it delivers the approval: it relates
it `duplicate_of` the primary and closes it, and no later status write reopens
it. A declined approval marks nothing.

## When something fails

A failed write exits non-zero with its reason. Nothing is ever half-written.

| What you see                                                                         | What happened                                                                                                                            | What to do                                                                                                                                                                                                                                                                                                                                                                    |
| ------------------------------------------------------------------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `stale: the work item is at stage ...`                                               | Your expectation is out of date. The item moved, or you copied it wrong.                                                                 | Read `status` and use its `expect` line. Then decide again: the move may have changed what to do.                                                                                                                                                                                                                                                                             |
| `<kind> '<name>' was rejected and kept as retry feedback:`                           | The payload broke its schema. It is kept on the item and shown in `status`.                                                              | Fix the payload using the errors, then record it again. The rejection clears when a valid version is recorded.                                                                                                                                                                                                                                                                |
| `transition '<name>' is not ready: ...`                                              | A gate failed. Nothing moved.                                                                                                            | Read `status`. Do the work the failures name, or ask the person if a human gate is in the way.                                                                                                                                                                                                                                                                                |
| `transition '<name>' is manual: a person must confirm it`                            | You tried a manual exit without `confirm=true`.                                                                                          | Ask the person. Only on their word, run it again with `confirm=true`.                                                                                                                                                                                                                                                                                                         |
| `stage '<to>' has been entered N time(s) in this era, its limit is M`                | The cycle limit of the stage the exit enters.                                                                                            | Stop. Tell them why the stage keeps coming back, and lay out every exit, an override among them.                                                                                                                                                                                                                                                                              |
| `runaway loop suspected: stage ... has had N dispatch(es)`                           | The dispatch cap for this stage and cycle. The item is now parked, waiting on a dispatch override, and the journal says so.              | The refusal published the park (if it says it did not, run `publish`). If an open dispatch was never worked (dispatched only to read the packet again), close it with `record_outcome` `outcome=interrupted`: that frees its slot and lifts the park. Otherwise stop. The work keeps failing: tell the person what went wrong. Only on their word, grant a dispatch override. |
| `restart loop suspected: stage ... has had N interrupted dispatch(es)`               | The interruption cap for this stage and cycle. The dispatch you superseded is closed, and the item is parked like the dispatch cap.      | As for the dispatch cap: the park is published. Stop. Something keeps killing the work: tell the person what. Only on their word, grant a dispatch override (it lifts this cap too).                                                                                                                                                                                          |
| `stale: dispatch N was recorded after this packet was built`                         | Another dispatch of this item was recorded while yours was being built. Nothing was written, and nothing parked.                         | Read `status`, check whether that dispatch is yours to wait on, then dispatch again if the work still needs doing.                                                                                                                                                                                                                                                            |
| `stage '<stage>' is not ready to dispatch:`                                          | A let value failed, a placeholder has no value, or a call's target is not a name swamp accepts.                                          | Record the product the let value reads, then dispatch again.                                                                                                                                                                                                                                                                                                                  |
| `the work item finished at stage '<stage>'`                                          | It has finished.                                                                                                                         | Nothing to do.                                                                                                                                                                                                                                                                                                                                                                |
| `the work item is held by <who> since <when>: <reason>. Release it ...`              | A person holds it. Nothing was written.                                                                                                  | Stop, and leave it. Tell the person the reason. Only on their word, run `release`.                                                                                                                                                                                                                                                                                            |
| `no work item '<key>' in this repository (<path>)`                                   | Nothing under that key has started here: a mistyped key, or the work item is in another repository. `status` and `summary` say the same. | Use a key the message lists as similar, or run from the repository that holds it (or pass `--repo-dir <path>`). Do not `start` it: that begins a second, empty work item. The empty instance swamp made under the name is harmless; it does not take the key from `claim`.                                                                                                    |
| `work item '<key>' has not started: it is claimed as '<key>' by tracker '<tracker>'` | A ticket claimed the key and its `start` never ran (or failed).                                                                          | Run the start command `claim` printed, or run `claim` again to print it. This is the one case where starting the key is right.                                                                                                                                                                                                                                                |

Overrides, on the person's word:

```sh
swamp behavior run @swamp/stagecraft/work-item grant_override <key> --literal-inputs \
  --input kind=cycle --input stage=<stage> --input note="<their words>" \
  --input onBehalfOf=<person> \
  --input expectedStage=<stage> --input expectedCycle=<cycle> --input expectedEra=<era>
swamp behavior run @swamp/stagecraft/work-item grant_override <key> --literal-inputs \
  --input kind=cycle --input transition=<exit> --input note="<their words>" \
  --input onBehalfOf=<person> \
  --input expectedStage=<stage> --input expectedCycle=<cycle> --input expectedEra=<era>
swamp behavior run @swamp/stagecraft/work-item grant_override <key> --literal-inputs \
  --input kind=dispatch --input note="<their words>" \
  --input onBehalfOf=<person> \
  --input expectedStage=<stage> --input expectedCycle=<cycle> --input expectedEra=<era>
```

A cycle override names the stage that is being re-entered, which is the target
of the exit, not the current stage; or, with `transition`, an exit of the
current stage that has its own `maxCycles` (`next` says
`a cycle override for
exit '<exit>'`). Each grant adds exactly one entry, one
use of the exit or one dispatch, and grants add up until a reset.

### Ways back, so nothing wedges

- **Manual exits.** A well-made factory definition gives a person a way back
  wherever work can be declined or blocked, so a decline never leaves `abandon`
  as the only exit. The bundled factory definition has `revise` after either
  review, `recheck` from implement, and `rework` from release. Take one only on
  the person's word. `revise` after the plan review needs the person's feedback
  recorded first, which a person can always give.
- **Global exits** such as `abandon` are open from every stage, are never closed
  by a cycle limit, and need the person's approval.
- **`reset`** is the last resort. It starts the item over at the initial stage
  in a new era: every product, approval and count from before stops counting,
  though the history is kept. It needs `confirm=reset` and the person's word.
  `repin=true` also adopts the factory's current definition.

```sh
swamp behavior run @swamp/stagecraft/work-item reset <key> \
  --input confirm=reset --input onBehalfOf=<person> \
  --input expectedStage=<stage> --input expectedCycle=<cycle> --input expectedEra=<era>
```

Never reset to get past a refusal you do not understand. Read `status` and ask
first.

## When the factory definition changes

A work item runs on the copy of the definition it pinned at `start`, to the end.
An edit to the factory, even one made while you drive, reaches only work items
started after it: a running item's stages, gates, prompts and limits stay as
they were, and `status` and `dispatch` go on reading its copy. `status` says
when the factory's definition has changed since the item pinned it, and the
studio's Board marks such an item **stale pin**.

Two methods move a running item onto the edited definition, each only on the
person's word:

- **`repin`** adopts it where the item stands: same stage, cycle and era, with
  every product, approval, dispatch and override kept. The new gates, caps and
  exits apply from the next write, so an exit can open, or close, at once. It
  refuses when the stage is gone or now terminal, the item has finished, a
  dispatch of the stage entry is open, or a product recorded here fails the new
  schema; each refusal says what to do. A held item can be repinned and stays
  held until the person releases it.
- **`reset` with `repin=true`** starts the item over at the initial stage in a
  new era (see [Ways back, so nothing wedges](#ways-back-so-nothing-wedges)).

Always run `repin` with `dryRun=true` first and show the person its preview:
which exits open or close, which a person holds before and after, which
approvals still count, and any cap the item already meets. Repin only when they
say go, naming them in `onBehalfOf`:

```sh
swamp behavior run @swamp/stagecraft/work-item repin <key> --input dryRun=true \
  --input expectedStage=<stage> --input expectedCycle=<cycle> --input expectedEra=<era>
swamp behavior run @swamp/stagecraft/work-item repin <key> --input onBehalfOf=<person> \
  --input expectedStage=<stage> --input expectedCycle=<cycle> --input expectedEra=<era>
```

For many items, `swamp behavior run <factory> stale_pins` lists every active
item on an older definition and whether repin would refuse it, and the
`@swamp/stagecraft/repin` workflow (`factory`, `onBehalfOf`, `dryRun`) repins
each that would move; run it with `dryRun=true` first too.

So when the person edits a factory that has work items in flight, tell them the
items stay on their copy, and for each one they care about, lay out the choice:
finish on the copy it has, repin it where it stands, or reset with `repin=true`
and redo the work from the initial stage. Never repin on your own to pick up a
fix.

A factory may keep a prompt or a skill in a file (`{ file: <path> }`). The work
item pins the file's text at `start`, so editing the file is an edit like any
other. `status` on a running item says so when the file differs from what it
pinned: `included file <path> has changed since this work item pinned it`.

## Included files on workers

A work item started in a workflow step placed on an enrolled worker has no
repository to read files from: the worker's directory is an empty dispatch
directory. It reads the texts from the factory's snapshot instead, which
`validate`, the factory's `snapshot` method and every `start` in the repository
keep level with the files (they write only when something differs). So that a
worker never starts on old text:

- Set `SWAMP_SERVE_URL` on the worker host. A start on the worker first asks the
  serve to refresh the snapshot, and pins the files as they are.
- Or run `@swamp/stagecraft/snapshot` in a step with no placement before the
  start (so on the serve), and pass the snapshot's version to `start`:

  ```yaml
  jobs:
    - name: snapshot
      steps:
        - name: snapshot
          task:
            type: workflow
            workflowIdOrName: "@swamp/stagecraft/snapshot"
            inputs: { factory: "${{ inputs.factory }}" }
    - name: start
      dependsOn: [{ job: snapshot, condition: { type: completed } }]
      labels: { pool: workers }
      steps:
        - name: start
          task:
            type: model_method
            modelIdOrName: "${{ inputs.key }}"
            methodName: start
            inputs:
              factory: "${{ inputs.factory }}"
              snapshotVersion: '${{ data.latest(inputs.factory, "snapshot").version }}'
  ```

With neither (a serve that needs a token refuses the worker's call), the start
pins the latest snapshot taken for the factory's current definition, marked
unverified: its output, `status` and the studio say so, and `status` in the
repository names a file that has changed since. A snapshot taken for an older
definition, or none, is refused: run `validate` where the repository is.

## Unattended drivers

When the person wants work items to move with nobody in a session (a nightly
build, CI that finishes on its own), set up a swamp workflow on their serve
instead of driving each item yourself. The parts are shipped:

- `next` writes the work item's next step as data: the record the `next:` line
  is rendered from, with its `kind` (advance, dispatch, finish-dispatch,
  fix-dispatch, on-enter, person, wait, held, terminal), the exit, the call and
  the person's open decisions. It writes only when the answer changed. With
  `--input driverId=<id>` it writes that driver's own copy, `next-<id>`, which
  drive reads, so nothing anyone else runs changes what a driver acts on.
- `driver_turn` on the factory lists the work items whose next step is the
  driver's, since when, and whether the drive workflow run with that `driverId`
  takes it (`drivable`). A stage whose result schema refuses drive's payload
  (`status` and `runId` only) is listed not drivable, with the reason, and
  `validate` warns about it: tell the person, since drive will never move it.
- `@swamp/stagecraft/drive` wakes one work item and takes its step when it is
  the driver's: it advances, dispatches and runs a workflow or behavior stage's
  call and records its result evidence, supersedes a dispatch its own driverId
  left open, and runs a finished stage's onEnter call. Anything a person or an
  agent must do, it leaves. Woken again with nothing changed, it writes nothing.

```sh
swamp behavior run @swamp/stagecraft/work-item next <key>
swamp behavior run <factory> driver_turn --input driverId=<driver>
swamp workflow run @swamp/stagecraft/drive --input workItem=<key> \
  --input driverId=<driver>
```

To set one up, copy
[examples/workflows/sweep.yaml](examples/workflows/sweep.yaml) into the
repository's `workflows/` as `workflow-sweep-<factory>.yaml`, put the factory's
name where `team` is, choose the schedule with the person, and run it on
`swamp serve`. A webhook that wakes one work item (CI finishing) calls drive
with that work item and a driverId of its own: one driverId per trigger, since
drive takes an open dispatch under its own id for dead. A driverId names a
record, so it must not contain `..`, `/` or `\`. A webhook delivered twice can
run the call twice, closing one dispatch as interrupted, or leave an advance for
the next wake, but never takes a wrong step; if the call must not run twice,
drop repeats at the webhook.

What stays the person's: every human gate, every manual or global exit, a choice
between exits, a cap's override, a hold. Unattended driving changes who takes
the driver's steps, never whose decisions they are. An interactive or dispatch
stage still needs an agent; for agent work with no session, the factory uses a
behavior stage that calls `@swamp/agent-runner`.

## Resuming

In a new session, after a compaction, or after anything unexpected, trust
`status` and nothing else: not memory, not the conversation, not what you meant
to do. Run it, then `stage` for what the stage expects (its prompt, as sent with
an open dispatch, and each product still to record), then go on from the loop.
If a person's decision was pending, ask again; an answer given before is not a
go now unless they say so.
