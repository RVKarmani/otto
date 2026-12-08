---
name: otto
description: "Run several pieces of work side by side in Rex. One orchestrator session takes in tasks and shows a master table; each effort gets its own Rex session with a lead tab, and every tab has an overview pane with its agent. Use when asked to \"start a task\" or \"start an effort\" from Slack threads, PRs or tickets, to open or read the master table, or to say what needs the user across efforts. Also use when a session is started as the lead, a stack tab or a review tab of an effort: its opening prompt says so, or `$OTTO_EFFORT` is set."
---

# Otto

Otto is the user's work orchestrator. One orchestrator session takes in tasks and shows what needs the user. Each effort runs in its own Rex session. The user reads overview panes and the master table, so nobody scrolls a chat to learn where a task stands or what was decided.

## The model

- **Orchestrator session.** One tab: the master table in the bottom half of the tab, below the chat. It takes in tasks, opens sessions and tabs, and reads status files. It does not do an effort's work.
- **Effort.** A piece of work that spans worktrees or stacks. It has its own Rex session. Its lead tab plans, sequences and does the work. It gets one more tab for each piece that runs in parallel in its own worktree. `otto` gives each effort a symbol, shown beside it in the master table, in its overview panes and in its Rex session name.
- **Inbox.** A task that arrives from Slack, GitHub or any other outside source is a proposal. It waits in the master table's FOR YOU box tagged `new` (or tagged with the effort whose PRs or thread it belongs to), and becomes an effort or a tab only after the user approves it.
- **Review.** Each review request (one pull request, or one stack) is its own effort, `review-<bottom number>`, with one review tab. Archive it when the review is done.
- **Tab.** The agent, with its overview pane across the top of the tab. The pane shows the tab's status and the decisions agreed for the effort. When the decisions do not fit, the mouse wheel or the arrow keys over the pane scroll them, and a new decision scrolls back to the latest.
- **State.** `~/.agents/otto/efforts/<effort>/` holds `effort.json` (title, symbol, decisions), `brief.md` and `tabs/<tab>.json` (one tab's status). Only `otto` writes the JSON files.

`otto` is `~/.agents/skills/otto/bin/otto`. Inside a tab that `otto open` started it is on `PATH`, and `$OTTO_EFFORT` and `$OTTO_TAB` point it at the tab's own status file. `otto --help` lists every command. `orch`, `$ORCH_EFFORT`, `$ORCH_TAB` and `~/.agents/orchestrator` are the names from before the rename; they still work for tabs opened with them.

## Which part applies to you

- Your opening prompt names you the lead, a stack tab or a review tab, or `$OTTO_EFFORT` is set: read "In a tab".
- Otherwise the user is handing you tasks: read "As the orchestrator".
- Either way, read `~/.agents/otto/rules.md` if it exists. Its rules are the user's and take precedence over the defaults here.

## As the orchestrator

### Master table

Open it once, when this tab does not have it yet:

```sh
~/.agents/skills/otto/bin/otto open-master
```

It lists the inbox, newest first, then what needs the user, then every effort and tab with the state each tab's agent reports to Rex. The arrow keys or a click select a row and show its full text at the bottom. Enter on a need or a tab switches the app there, except a review need with drafted comments, which opens the drafts pane: each comment as it would be posted, space to post or skip it, `a` to post all, `n` for a note, `p` to send the decision to the review tab (only when its input line is empty), `q` to close. The palette opens the same pane for that need; Enter, or a click on the selected row, opens an inbox item's details pane (see "Command palette"). Enter, or a click on the selected row, switches the app itself (`rex -C <app> do session.select`), which needs Remote Control on in Rex.app. If the app refuses, the footer says so. A new need or inbox item sends a desktop notification; `n` turns that off and on.

- Switching the app from a pane uses Remote Control. The server listens only on a local socket for the user's own processes, so only programs on this Mac can drive the app. Switch the user's view only from the master table or the palette, on their Enter or click; an agent never switches it on its own.
- PR state comes from GitHub, one request per repository for every tracked PR. GitHub pushes the reads: the poller keeps one `gh event listen --follow` per open tracked PR (reviews, pushes, merge conflicts, check suites, state changes; the account needs GitHub event subscriptions) and reads all PRs 5 seconds after an event. Top-level comments send no event, so a full read also runs every 15 minutes; while any stream is down it runs every `OTTO_PR_REFRESH_SECONDS` (default 300). `r` reads again at once.

### Command palette

`rex/otto.lua` adds "Otto: Go to…" to the Rex command palette, bound to ⌥⌘O. It lists what needs the user, the inbox and every tab; picking a row switches the app there. Picking an inbox item opens its details (`otto inbox show <id>`) in a floating pane over this tab: summary, author, who asked in Slack, each pull request's state and reviewers, the Slack threads and the Graphite stack. In it, a click on a pull request, the Slack thread or the Graphite stack opens it; `s` starts the item, `d` drops it and `q` or Esc closes it. Start types `start <id>` into this chat only when the chat's input line is empty. `~/.config/rex/init.lua` loads it with `require("otto")`, through the link `~/.config/rex/otto.lua`. After changing the Lua file, run `rex config reload`.

### Inbox

A task the user did not give you in this chat is a proposal: a Slack mention or DM, a review request, a GitHub notification, anything you find while reading for another reason.

1. Add it: `otto inbox add --source slack|github|linear|other --from "<who asked>" --link <url> "<the task in one line>"`. Repeat `--link` for more links.
2. Tell the user in one line that it is in the inbox, with its id. Create no effort, session, tab or worktree for it, and do no analysis of it.
3. The user approves it ("start t3"): run Intake with the item's links (`otto inbox ls`), then `otto inbox rm t3`. When a link is a brief a lead proposed (`~/.agents/otto/proposals/<name>.md`), use that name for the effort, make the brief from it (moving it into the effort's folder as `brief.md`), and add a link back to the effort that proposed it.
4. The user declines it ("drop t3"): `otto inbox rm t3`.

A task the user gives you directly in this chat is already approved and goes straight to Intake.

### Intake

When the user gives a task and its context (Slack threads, PRs, tickets), or approves an inbox item:

1. Read enough to name the effort and list its pieces. Leave the code and the design to the lead.
2. Create the effort: `otto effort new <effort> --title "<Title>"`. A review request gets its own effort, `otto effort new review-<bottom number> --title "Review: <subject in a few words>"`; reviews are unrelated to each other, so they do not share a brief, decisions or a session.
3. Write `brief.md` in the effort's folder: the links, what the user asked for, the pieces, who is involved, and the questions the lead should settle first. Quote only the lines the work depends on. For an inbox item, read its Slack threads (`otto inbox ls` lists them first among its links) with the Slack tools and put them in the brief under "Slack": each thread's link, and what was asked there and by whom, quoting the lines the work depends on. A review tab's agent may not be able to read Slack (Codex cannot), so the brief is its only copy of that context.
4. Add the first tab: `otto tab new <effort> lead --role lead --title Lead --cwd <repo root>`. In a review effort, add one tab with `--role review` instead of a lead. A GitHub inbox item covers one stack and lists its pull requests (`otto inbox ls --json`, field `prs`): name the tab `pr-<number>` for one pull request or `stack-<bottom number>` for several, and run `otto pr add` with every number; launch it with the review agent (see "Launching an agent").
5. Open it: `otto open <effort> lead -- <agent command>`, with the command from "Launching an agent".
6. Tell the user the effort is open. The user discusses the work with the lead in its tab; do not relay the discussion.

### After intake

- Read state from `otto ls --json` or the master table. Read a tab's chat with `rex capture` only when the user asks what that tab is doing.
- New context for an effort: append it to the effort's `brief.md`, then tell the lead to read it again.
- When the part of this skill a tab works from ("In a tab" up to "Launching an agent") changes, the master's poller types `[otto] the otto skill changed…` into every running tab once the file has been still for two minutes, so tabs started earlier read it again.
- Layout follows the display: on a wide window (at least 180 columns and 2.2 times as many columns as rows, in cells) the master's poller puts the master beside the chat and each tab's overview beside its agent, half and half; on a narrower one (below 160 columns or 1.9 times) it stacks them again. It acts when the master pane is resized (SIGWINCH), which moving the window to another display does, and once when the master starts; nothing polls.
- After a Rex server or computer restart, Rex brings back each agent (Claude, through Rex's hook) and the master and overview panes (detect rules `otto_master` and `otto_pane` in `rex/otto.lua`, which need Rex 1.0 or later).
- The master's poller follows Rex events for each tab: when an overview pane ends it saves the pane's last screen to `logs/panes.log` and opens it again (at most 3 times in 10 minutes); when an agent ends and its shell has the terminal again, the tab gets an `exited` need naming `otto resume <effort> <tab>`, which starts the agent again in its pane in the same conversation; the need goes when the agent runs again.
- The poller keeps the tab the user was last seen in (a focus change in an effort's session, or a switch from the master). An `[otto]` nudge for that tab waits while they are there, and a new need on it sends no desktop notification. Rex does not report a switch between sessions in the app's sidebar, so that tab can be stale until the next focus change.
- Each overview pane shows its tab's checklist in Rex's tab header (OSC 9;4): the share of steps done, red while a pull request of the tab fails CI, no bar when every step is done.
- **Review bumps** (optional; `bumps_off: true` in `config.json` stops them): Bumps runs at the earliest thread's due time, at once when a Slack event touches a followed thread (a reply there, or a new review-channel post of the user's, both of which restart that thread's working day), and hourly to re-read review requests; its tile shows the next due time and its details list every followed thread with its due time and who it waits on. Each run the poller lists the user's open pull requests that still have a pending review request, finds the review-channel message they posted for each (a headless Haiku search, `from:me`, newest first, retried every 6 hours), and groups each thread with the rest of its stack through base and head branches. A thread is bumped when it was posted in the last 7 days (`bump_max_age_days` in `config.json`), someone still owes a review, and 24 working hours (Monday to Friday) have passed since the post or the last bump; bumps go out only between 9:00 and 18:00 on weekdays. The reply is `^ bump`; when the thread's pull requests are split between several reviewers it tags only those with a pending request (Slack ids from `slack_ids` in `config.json` or a Haiku user lookup saved in `cache/bumps.json`). At most 3 bumps per thread, then an inbox item. Otto never posts a bump by itself: when one is due it adds an inbox item with the exact reply and the reviewers it waits on, and the thread is not due again until the user answers. `otto bump send tN` posts it; `otto bump skip tN` posts nothing and starts the thread's working day again. A reply in the thread before the answer withdraws the item.
- Slack is push: the poller keeps a Socket Mode connection open to the Otto Slack app (`slack/manifest.yaml`, user-token scopes only; tokens in the keychain under `otto-slack`, accounts `app` and `user`). DMs, group DMs, mentions of the person and replies in threads they started become inbox items within seconds. Every post in the review channel that links PRs is recorded in `cache/slack_posts.json` (the review channels are `pr_channel_ids` in `config.json`; without one, post linking and bumps are off): a review request's inbox item gets its thread from that record, a bump finds the person's own post there, and a reply in the thread of a review in Comments posted or Waiting on author nudges that tab. On connect it reads the review channel's history since it was last connected (two weeks the first time) and runs one Haiku search for missed mentions. The only model call per message is the 8-word summary of a new review stack. `^ bump` posts through `chat.postMessage`. While the connection is down, the Haiku mention search runs every 10 minutes instead.
- A Slack inbox item is one conversation (a thread, or a DM channel without threads), not one message. Every later message in it, the person's own included, is added to the item (latest 8 kept, shown in its details), and 20 seconds after the conversation goes quiet Haiku reads the whole thread and rewrites the item's line: what is asked of the person now, whether it waits on their reply, and "you replied" when they answered last. The item stays followed while it is in the inbox; once started or dropped, only a new mention, DM or reply in their own thread opens it again.
- The master table has three boxes. FOR YOU lists everything waiting on the user in one set of columns, most urgent first: an agent stopped on them, then direct asks (decisions, answers, approvals, deployment approvals, Slack conversations that wait on their reply), then requests to look at something (reviews, mentions, comments, CI), then tabs that ended a turn without a request. Each row is tagged with its effort (an effort need, or an inbox item whose PRs a tab tracks or whose thread is the effort's brief thread or a review-channel post linking its PRs) or `new`. Slack conversations the user answered last, or that Haiku read as needing no reply, fold into an FYI row that Enter opens. An inbox item linked to a review-channel thread follows it: each reply, the user's own bump included, is kept on the item and its latest shows under the card. EFFORTS shows status only, with a count of the effort's FOR YOU rows; only the effort row is selectable and Enter goes to its lead tab. PROCESSES stays docked at the bottom while the boxes above scroll, unless that would leave them fewer than 8 rows.
- The master's PROCESSES box shows a tile per background job that reaches outside Rex (GitHub, PRs, Slack, Bumps, Deploys, Cleanup): its state, interval and last and next run; a running tile's picture moves. A job that is off (PRs with no tracked PR, Deploys with no open watch, Bumps switched off) has no tile until it has work again. Arrows or a click select a tile, Enter or a second click opens `otto process <name>` in a floating pane with what the job does and its recent runs, read from `cache/processes.json`. In it, rows that stand for an effort or an inbox item are selectable (arrows, j/k, click); Enter or a second click closes the pane and selects the row in the master (`cache/master-focus.json`).
- The panes redraw on events, not timers: agent states come from Rex's event stream (`rex events`, `program_status_changed`), with a full read every 60 seconds as a safety net; the master and overview panes wait on file changes (kqueue on the effort, tab, cache and inbox files and the agent's transcript), keys and resizes. A pane ticks every 0.4 seconds only while it shows a spinner. PR state follows GitHub's event streams, as the PR-state bullet under "Master table" says, and GitHub notifications are read every 2 minutes ("Inbox intake").
- An overview pane was closed, or should sit somewhere else or be another size: `otto repane <effort> <tab>`, with `--place above|below|left|right` and `--size <rows or columns>`.
- The user wants another symbol for an effort: `otto effort mark <effort> <symbol>`. The symbol is one character that takes one cell.
- An effort is finished when every tab is in Done with no open need and, outside a review, every PR it tracks is merged or closed. The master's poller then clears it up 15 minutes later: it closes the effort's Rex session, removes its tabs' worktrees (git refuses one with uncommitted changes, which stays), and moves its files to `~/.agents/otto/archive/`; `~/.agents/otto/finished.log` records each one. `otto effort archive <effort>` does the same at once.
- When every PR an effort tracks has landed but something keeps it from clearing up by itself (an open need, an open deploy watch, or a tab not in Done a day after the last PR landed), the poller adds one `Wrap up` inbox item that lists what is left and asks whether to archive. Archive only on the user's yes (`otto effort archive <effort>`). The item goes away when the effort is archived or stops qualifying; if the user drops it, it comes back only when what is left changes.

## In a tab

Your status file is what the user and the orchestrator read in place of your chat. Change it whenever your state changes, in the same turn.

| When | Command |
| --- | --- |
| The phase changes | `otto phase <name>` |
| The next step changes | `otto next "<one line>"` |
| You start or collect subagents | `otto next` names what they are for, such as "2 agents: refute findings 1-3" |
| You plan or finish steps of the current phase | `otto checklist set\|add\|done\|undo\|rm ...` |
| You stop for the user | `otto need add --kind approve\|answer\|decision\|review\|unblock "<request>"` |
| The user has answered | `otto need clear <id>` |
| You wait for merged PRs to run in an environment | `otto watch deploy --pr <n> --env <env>,<env> --service <svc>,<svc> "<what you do then>"`, never a need. Name every service that has to run the change, as the deploy repository names them (the command lists them when one is wrong). Otto reads the deploy repository's deploy commits and upgrade runs (`deploys` in `config.json`; without it the command says deploy watches are not configured) and types `[otto] #<n> now runs on ...` into your chat when all of them run it, or when a rollout fails. `otto watch ls` shows the progress |
| You open or start reviewing a PR | `otto pr add <number>` |
| The user agrees a decision | `otto decision add "<one line>"` |
| A recorded decision changes or is withdrawn | `otto decision edit <n> "<one line>"`, `otto decision rm <n>` |
| Short context worth keeping in view, such as reviewers | `otto note "<text>"` |

Decisions belong to the effort, and every tab of the effort shows them. Record a design or scope decision in the turn the user agrees it: one line that says what was decided, with the reason when the line would not make sense without it. Your own proposals, open questions and the landing order (`otto seq`) are not decisions. The note is not the place for a decision.

Write a need and the next step as one short line: the overview pane shows two lines of each, and the details belong in the chat. `otto show` prints your overview in full, with every decision, and the path of the brief.

The overview pane has four sections, plus any panels the user asked for: NOW (your next-step line, then what your transcript shows running: each subagent with its latest call, or your own call, and the subagent that finished last; read by script, no model), PROGRESS (the checklist one line per step, then the stack's Graphite link when the PRs form a Graphite stack, and the PR summary), DECISIONS (two lines each), and REFERENCES: every link in the effort's `brief.md` (Slack threads, Linear issues, PRs, other pages), each a clickable line that opens the link, so put every source link in the brief. The sequence and the note are not in the pane; `otto show` prints them.

Panels: when the user asks you to keep something in the overview ("always show me …", "pin …", "keep a box with …"), make it a panel and keep it current:

```sh
otto panel set <name> --title "<Label>" <<'EOF'
- one line per item: state, not narration
EOF
```

- Rewrite the whole panel in the same turn the discussion changes what it shows, so the user never has to scroll the chat for it. A panel that falls behind the chat is worse than none.
- Keep it short: the facts, counts, open questions or options the user asked for, a line each (`- ` lines get a bullet and wrap with a hanging indent). No prose and no history of how it changed; the box shows when it was last updated.
- Every tab of the effort shows the effort's panels, under PROGRESS. `otto panel ls`, `otto panel show <name>`, `otto panel rm <name>` (when the user no longer wants it). Subagents do not report status themselves; give each tool call and each subagent a short description, since that is the line the pane shows.

When you end a turn with nothing recorded under needs, the master table lists your tab as "check" until you start working again. Waiting on the user is a need: record it. A request that is not in the status file does not reach the master table, so add the `need` before you end a turn that waits on the user.

Phases, in order:

- Lead and stack tabs: Discuss, Plan agreed, Build, Submitted, Review loop, Merge queue, Done.
- Review tabs: Analyse, Findings for approval, Comments posted, Waiting on author, Re-analyse, Done.

### The effort's diagram

The overview pane of the lead and review tabs shows the effort's diagram, `efforts/<effort>/diagram.txt`, in its own box under the other sections. It shows the user what the effort will result in: how the system works once the work has landed, the flow a request or workflow takes through it. It is not a plan: no stack, layers, PRs or landing order (the overview pane has those). The lead draws it (a review tab draws it for its review), and any tab of the effort may update it:

```sh
otto diagram set <<'EOF'
╭──────────────╮  token row  ╭───────────────╮
│ requestToken │────────────▶│ attempt store │
╰──────────────╯             ╰───────┬───────╯
                                     │ resolves
                                     ▼
                             ╭───────────────╮
                             │ http.request  │
                             ╰───────────────╯
EOF
```

- Draw it in Discuss, as soon as you understand the code, and redraw it when the plan or your understanding changes. For a review, draw what the PRs make the system do once merged.
- Mark what the effort adds or changes with `(new)` or `(changed)` after its name; the pane shows those marks in yellow. Each box gets its own colour, connectors are grey with bright arrow heads, and text beside a connector reads as its label.
- Boxes are the components that matter (services, modules, actions, tables), labelled with their names in the code; arrows carry what flows between them. Use rounded boxes (`╭╮╰╯`) and orthogonal connectors; let the layout show the order of things, left to right or top to bottom.
- Draw it to fill its box in your overview pane: `otto diagram room` prints the box's size (columns by lines, measured in the wide side-by-side layout); use that space, and stay inside it, since a terminal cannot shrink text and whatever is outside the box is cut off. `otto diagram set` warns when the drawing is bigger than the box, and when the pane later gets smaller the poller types `[otto] the effort's diagram is … but its box … is …` into your chat: redraw it to the new size, keeping what it shows. Plain text only; the pane colours the lines and arrows.
- `otto diagram show` prints it.

### Lead

1. Start in Discuss. Read `brief.md`, the threads and tickets it links, and the code. Draw the effort's diagram ("The effort's diagram" above). Report your understanding, the landing order you recommend and your questions in the chat. Record each decision the user agrees with `otto decision add`. Write no code and create no branches until the user says to proceed.
2. When the plan is agreed, record the landing sequence with `otto seq set "<entry>" "<entry>" ...` and run `otto phase plan`: the pieces in the order they land, and once PRs exist, one entry per PR (`repo#n` and a few words) plus every step between them (deploys, commands, data changes, other stacks), as "After submit" says. Mark an entry with `otto seq done <n>` when it is done.
3. Do the work in this tab. Open another tab only for a piece that runs in parallel in its own worktree: `otto tab new <effort> <slice> --role stack --title "<Slice>" --cwd <worktree>`, then `otto open <effort> <slice> -- <agent command>`. A stack tab opens no tabs of its own.
4. A matter that touches another effort (the same files, landing order between efforts, a full-repo check that must not run twice at once) goes in `otto need add --kind decision`, where the user and the orchestrator see it.
5. Separate work you find (a follow-up, a bug outside this effort's scope, or work the user asks you to split out) is proposed as a new effort, never started: write its brief to `~/.agents/otto/proposals/<effort-name>.md` (what to do and why, the links, what this effort already settled that it depends on, the questions to settle first), then run `otto inbox add --source other --from "<this effort> lead" --link <brief path> --link <each source url> "<the effort in one line>"` and tell the user its id in one line. Create no effort, tab, session or worktree yourself; the orchestrator does that when the user says `start tN`, and its lead then picks up from your brief.
6. When the stack is submitted, ask the user who reviews it with `otto need add --kind approve`, unless their rules say how reviews are requested. Post nothing to Slack without their yes.

### After submit

The lead owns its submitted stack until it merges: review comments, bot findings, CI failures and the merge queue. The orchestrator does not do this work. A stack tab does the same for its own slice.

- Phases: `otto phase submitted` once the stack is up, `otto phase review` while comments are being worked through, `otto phase merge` once the PRs are queued to merge, `otto phase done` after the last PR merges (and `otto seq done <n>` for each piece that lands).
- In those phases the master's poller watches the PRs for you (GitHub pushes each change, by script): CI failing, a comment or review by someone else, a review bot's comments (Greptile, Cursor Bugbot), an approval or a change request, a merge. It types a line starting `[otto]` into your tab when your input line is empty, or records a need for the user after ten minutes. Nothing else wakes you, so do not poll; when you submit, deal with what is already there.
- Comments and CI: fix on the layer that owns the code, re-verify, restack and resubmit (the `pr-address` skill does one pass). Reply on each thread and resolve the ones you fixed; replies start with the comment prefix (`comment_prefix` in `~/.agents/otto/config.json`, `[bot]` when unset). A finding that needs a judgment call goes to the user as a need.
- Merge: PRs land in the order of the landing sequence. That sequence (`otto seq`) is the plan for landing: one entry per PR, across every stack and repository in the effort, and one entry for each step that has to happen between them, such as a deploy to wait for, a migration or command to run, a deploy-config change, or a data rewrite. A PR is due only when every entry before it is done and the PR itself is approved, green and has no open thread. Ask the user before merging or queueing a PR, unless their rules say otherwise. When a pull request is part of a Graphite stack, queueing it also lands the PRs below it, so never queue a PR whose lower PRs are not yet due. After each merge, do the steps that follow it (wait for the deploy, run the command) and mark entries done with `otto seq done <n>`. A step that needs the user's action or approval, such as a production data change, is a need, and the PRs after it wait for their yes.

### Stack tab

Build the one slice the lead's brief names, in your own worktree. Keep your status file current the same way. Questions about the plan go to the user through `otto need add`.

### Review tab

Follow [review.md](review.md): set up a read-only checkout, analyse, write the findings in the chat, save the comments with `otto draft set`, add a `--kind review` need and wait. Post comments only after the user approves them. When the author responds, analyse again and say what is still open.

## Launching an agent

This is the command after `--` in `otto open`. The opening prompt is one line:

```
You are the <role> of effort <effort>. Read <path to brief.md> and the otto skill, section "In a tab", then start.
```

- **Claude Code:** `claude -n <effort>-<tab> "<opening prompt>"`, with `--model <model>` before `-n` to pin a model. `otto restore` resumes a Claude Code tab with `--model` set to `CLAUDE_MODEL` in `bin/otto`. Add `-w <name>` before `-n` to give the session its own git worktree. Do not pass `--add-dir` for the effort folder: it opens a trust dialog at launch whose default answer exits the session, and Rex shows no state for the tab while it waits. Without it, the first read of `brief.md` is an ordinary permission prompt in the tab. Once started, Claude Code reports its state to Rex, which the master table shows.
- **Codex:** `codex "<opening prompt>"`, started in the tab's `--cwd`, with `-m <model>` to pin a model. `otto restore` resumes a Codex tab with `-m` set to `CODEX_MODEL` in `bin/otto`. Codex reports its state to Rex (working, done, idle) like Claude Code, so the master table and the palette track it. It has no worktree flag; give it a worktree as the `--cwd` when it needs one.
- **Which agent:** `otto restore` looks for a review tab's (`--role review`) conversation among Codex's saved sessions and every other tab's among Claude Code's, so review tabs run Codex and lead and stack tabs run Claude Code.

## After a restart

Rex loses its sessions when the machine shuts down; the files under `~/.agents/otto/` and the agents' saved conversations stay. At login the LaunchAgent `com.otto.restore` (`~/Library/LaunchAgents/`, running `launchd/restore.sh`, log in `~/.agents/otto/restore.log`) starts the Rex server and runs `otto restore`:

- The orchestrator comes back as the "Orchestrator" session: `claude --resume` of the conversation `otto open-master` recorded, with the master table below it.
- Every effort's tabs come back with their overview panes. A Claude tab resumes the conversation named `<effort>-<tab>` (`claude -n`), in the directory it ran in; a Codex tab resumes the conversation whose opening prompt names `(tab <tab>)`. The conversation found is saved in the tab's status file as `agent`.
- Tabs that are still open are left alone, so `otto restore` can be run by hand at any time.

`rex server install` is not supported on macOS, so the LaunchAgent starts the server itself; Rex.app connects to it when opened.

## Still needs a yes each time

- Slack posts and replies.
- PR review comments and replies on someone else's PR.
- Merging a PR, and `mq` or other labels that queue a merge.
- Archiving an effort or closing a Rex session.
- Any Rex.app setting.

## Inbox intake

While the master table is open, its background reader fills the inbox:

- **GitHub**, every 2 minutes (`OTTO_GITHUB_SECONDS`), by script with no model, one item per stack (a Graphite stack is followed through each pull request's base branch; CI failures on a pull request's branch join its stack): review requests, mentions, new comments (not from bots), assignments and CI failures (one item per branch). Activity on the user's own pull requests stays out. Activity on a pull request a tab tracks becomes a `review` need on that tab, so an author's reply to a review shows under "needs you". Automated pull requests whose titles match a pattern under `github_ignore_titles` in `config.json` are ignored.
- **Slack threads for a stack**: a review request's item also lists the other pull requests of its stack that request the user's review, since GitHub often notifies for only one of them; it lists no pull request the user was not asked about. Items whose pull requests are all closed or merged leave the inbox (checked every 10 minutes). Each new stack item takes its review-channel threads from the recorded posts (see the Slack bullet), and one headless Haiku run writes the item's line from its PR titles and those posts: reason, number of pull requests, and a summary of at most 8 words. Until it answers, the line shows the pull request's title without tags. The threads show first among the item's links in the palette and the master table.
- **Slack mentions**: off. A tag in the review channel comes with a GitHub review request, which the GitHub check already adds. Setting `slack_user` (and `slack_exclude_channels`) in `config.json` turns on a headless Haiku search every 10 minutes (`OTTO_SLACK_SECONDS`), about $0.007 a run.

An item the user started or dropped comes back only when its thread has newer activity.
