# Otto

Otto is an orchestrator for AI agents, built on [Rex](https://www.superlogical.com/rex): it runs many tasks side by side, one agent each, and keeps track of where each task stands and what it needs from you.

![Otto in use](docs/otto.gif)

You hand Otto a task, from a chat message, a pull request, a ticket or a Slack thread. It starts an agent for that task and keeps a running record of its progress and decisions. You come in only for what needs a person: a decision, an approval, a review.

- Run many tasks at once, each with its own agent in its own Rex session
- Each agent keeps a live overview beside it: its plan as a diagram, its progress, and the decisions made so far
- See everything waiting on you, across all tasks, in one place
- Agents agree a plan with you before they act
- New review requests, CI failures and messages reach the task they belong to
- Reacts to GitHub and Slack as things happen, through an event stream per tracked pull request and Slack Socket Mode, and polls only where GitHub sends no event
- Sessions keep running when you close the app, and everything resumes after a restart

Selecting an inbox item opens its details in a floating pane: a summary, the pull requests, linked issues and the Slack thread, with keys to start or drop it.

![An inbox item's details](docs/inbox.png)

Each background process (GitHub, Slack, pull requests and the rest) has its own pane with what it does, what it produced and its recent runs.

![The GitHub process](docs/process.png)

## Requirements

- macOS
- Rex and its `rex` CLI
- Claude Code
- `gh`, signed in
- `python3`
- For Slack: an app created from `slack/manifest.yaml`, with its tokens in the keychain:

  ```sh
  security add-generic-password -s otto-slack -a app  -w 'xapp-...'
  security add-generic-password -s otto-slack -a user -w 'xoxp-...'
  ```

## Install

```sh
git clone https://github.com/RVKarmani/otto ~/code/otto
~/code/otto/install.sh
```

The script links the repository to `~/.agents/skills/otto`, creates `~/.agents/otto/config.json` from the example if you don't have one, and adds the login item that runs `otto restore`. If something else is already at `~/.agents/skills/otto`, add `--force` to move it aside.

Then, in a Claude Code session inside Rex, ask it to open the master table.

## Configuration

Settings live in `~/.agents/otto/config.json`, outside the repository. Every key is optional, and a feature whose keys are missing stays off. Start with:

- `user_name`: your name, in messages sent to agents
- `default_repo`: the repository a bare `#123` refers to
- `comment_prefix`: the prefix on GitHub comments agents post as you (default `[bot]`)

Optional integrations:

- Slack: DMs, mentions and review-channel threads reach the inbox; tokens in the keychain (see Requirements)
- Linear: links to issues
- Deploy tracking: tells a task when its merged pull requests run in each environment
- Reviewer nudges: reminds reviewers of pull requests you posted for review, after you approve each reminder

`config.example.json` lists every key.

Your own working rules for agents, such as which model a lead runs, how reviews are requested or when a lead may merge, go in `~/.agents/otto/rules.md`. Agents read it when it exists, and its rules take precedence over the defaults in `SKILL.md`.

## License

MIT
