# Reviewing a pull request in a review tab

The procedure for the review tab of a review effort (`review-<bottom number>`). The tab's agent reviews someone else's pull request, writes its findings in the chat, and posts them as inline comments on GitHub once the user approves. Keep the tab's status current with `otto` as the skill's "In a tab" section says. Read `~/.agents/otto/rules.md` if it exists: its rules are the user's and take precedence over the defaults here.

## 1. Set up

- `otto phase analyse` and `otto pr add <number>` if the tab does not track the PR yet.
- Read the brief's "Slack" section: the review-channel thread where the review was asked for, with what the author wants reviewed and anything already discussed. Weigh findings against it, and do not raise a point the thread already settled. When the brief has no Slack section, say so in the chat.
- Read the PR: `gh pr view <n> --json title,body,author,headRefName,headRefOid,baseRefName,files` and `gh pr diff <n>`. Read the description's "left out on purpose" or follow-up section before calling a gap a finding.
- Read existing review threads (`gh api repos/<owner>/<repo>/pulls/<n>/comments`) so a point someone already made is not made again.
- For code beyond the diff, use a read-only checkout of the PR head, so the user's working tree is untouched:
  - `git fetch origin "+refs/heads/<branch>:refs/remotes/origin/<branch>"`. A plain `git fetch origin <branch>` only updates `FETCH_HEAD`.
  - Check that `origin/<branch>` equals `headRefOid`.
  - `git worktree add --detach .claude/worktrees/review-<n> origin/<branch>`, and remove it when the review is posted.
- A stack: review each PR's own diff against its parent PR, not against master, from one checkout of the top branch. Post one review per PR, and say in the chat which PR each finding belongs to.
- Read CI per PR: `gh pr checks <n> --json name,state`. In a Graphite stack the optimizer skips most checks on every layer but the bottom, and the top of the stack carries the run.

## 2. Analyse

First draw what the PRs result in with `otto diagram set` (SKILL.md, "The effort's diagram"): how the system behaves once they merge, with the new or changed parts marked. No PR numbers or stack order.

Look for what a careful reviewer on this team would block on or ask about: correctness, contracts and stored shapes, error handling, tests that cannot fail, the repo's rules in `AGENTS.md`. Then try to refute each finding against the code before keeping it; drop the ones that do not survive. A finding you keep must meet "Grounded comments" below.

Write the findings in the chat, most severe first: file and line, the problem, and the change you would ask for. Then save the comments exactly as they would be posted, so the user can read and decide on them from the master table:

```sh
otto draft set <<'EOF'
{"prs": [{"number": 37922,
          "body": "[bot] 2 comments: one should-fix, one question.",
          "comments": [{"path": "packages/x/src/format.ts", "line": 143, "body": "[bot] **Should fix: ...**\n\n..."}]}]}
EOF
```

`path` and `line` are the file and the line on the PR's head side, as `gh pr diff` shows it. Then `otto phase findings` and `otto need add --kind review "Decide on the <k> drafted comments for #<n>"`, and stop.

## 3. Post, only after the user approves

The user decides in the drafts pane, or in the chat. A decision from the pane arrives in the chat as "Post c1, c3. Skip c2." with any note; `otto draft show` lists the ids. Post exactly what was approved. A note that asks for changes means redraft, `otto draft set` again, and wait for a new decision.

- One review per PR: `gh api repos/<owner>/<repo>/pulls/<n>/reviews -X POST --input <file.json>` with `event: "COMMENT"`, `commit_id` set to the current `headRefOid`, and inline comments with `path`, `line`, `side: "RIGHT"`.
- Re-read `headRefOid` right before posting. If the author pushed, check whether the PR's own commits changed (`git range-diff`) and re-anchor.
- Every finding is an inline comment on the line of code it is about, anchored by the TEXT of that line in `gh pr diff`, not by the line number alone. When the code at fault is outside the diff, anchor on the changed line that reaches it and link the code at fault. The review body is one line, such as "[bot] 2 comments: one should-fix, one question.", and holds no findings.
- Every comment body and the review body start with the comment prefix: `comment_prefix` in `~/.agents/otto/config.json`, `[bot]` when unset. The examples here write it as `[bot]`. The comments are posted under the user's login, and the prefix tells readers they are not the user's own words.
- Then `otto draft posted`, `otto need clear <id>`, `otto phase comments`, and `otto phase waiting` once the author has the comments.

## Grounded comments

Every comment is grounded in the code, so a reader can check the claim without trusting the reviewer: anchor it on the line that has the problem, link the other code it depends on at the PR's head commit (`https://github.com/<owner>/<repo>/blob/<headRefOid>/<path>#L<n>`), quote the lines the claim rests on, give the concrete input and the wrong result, and cite the rule a convention point rests on. Raise nothing you have not checked; when you could not confirm a problem, ask a question and say what is missing.

## Readable comments

One problem per comment, with a short bold headline that starts with a severity word (Blocking, Should fix, Question, Nit, Suggestion), what is wrong and why it matters, and the ask as one closing sentence.

To fix a posted comment, edit it in place so the author gets no second notification: `PATCH repos/<owner>/<repo>/pulls/comments/<id>` for an inline comment, `PUT repos/<owner>/<repo>/pulls/<n>/reviews/<review_id>` for the review body.

## 4. When the author responds

While the tab is in `comments` or `waiting`, the master's poller watches for you: new commits or replies by someone other than the user on the PRs (by script, every 5 minutes), and new messages in the brief's Slack thread (headless Haiku, every 30 minutes). On a change it types a line starting `[otto]` into this tab when its input line is empty, or records a need for the user after ten minutes. Leaving those phases stops the watching. Nothing else wakes an idle agent, so do not poll yourself.

`otto phase re-analyse`. Read the new commits and the replies on each thread, say in the chat which findings are resolved and which are still open, and repeat step 3 for anything new. Replies on a thread start with the comment prefix too, and need the user's approval like any comment. When nothing is open, `otto phase done`.
