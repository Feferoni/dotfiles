---
name: backlog
description: How to read, create and work tasks with Backlog.md (the `backlog` CLI, tasks as Markdown in a repo's backlog/ folder). Use when a repo has a backlog/ folder or backlog.config.yml, when the user mentions the backlog, the board, a TASK-NNN card, or asks to plan, queue, start or finish a task there.
---

# Backlog.md

Tasks live as Markdown files in the repo's `backlog/` folder (tasks/, completed/, archive/, docs/, decisions/,
drafts/). The `backlog` CLI reads and changes them. Read the project's CLAUDE.md first: it may add its own rules
(how to run the CLI, who commits, which cards are the user's).

## Running it
- If the repo pins it in `mise.toml` (`"npm:backlog.md"`), run it as `mise exec -- backlog ...` so the pinned
  version is used. Otherwise plain `backlog ...`.
- Run from the repo root. Output is plain text when not on a TTY; add `--plain` to be sure, or `--json` to parse.
- `backlog agent-instructions` (and its guides: `task-creation`, `task-execution`, `task-finalization`, `records`)
  is the tool's own guide for agents; `backlog <command> --help` lists every flag. Check `--help` before guessing a
  flag: the CLI changes between major versions.

## Hard rules
- Change tasks only through the CLI, never by editing files under `backlog/tasks/` by hand: the CLI keeps IDs,
  metadata, dependencies and history consistent. (Files under `backlog/docs/` may be plain project docs edited
  normally if the project says so; keep their header block.)
- Check `backlog/config.yml` before assuming git behaviour: `auto_commit` (does the CLI commit?) and
  `remote_operations` (does it fetch origin?). With `auto_commit: false`, the card's file is committed together with
  the work it describes, staged by explicit path.
- Don't touch cards that belong to the user (the project says how they are marked, e.g. a `you` label).
- Never set a task Done with unchecked criteria by adding `--force`; check what was actually met, or say what wasn't.

## Reading
```
backlog task list --plain                    # To Do / In Progress; --status "In Progress", -l <label>, --search <text>
backlog task list --ready --plain            # tasks whose dependencies are all done
backlog task list --completed --plain        # finished history
backlog task flow --plain                    # ready work, blockers, dependency steps
backlog task view TASK-12 --plain            # one task in full: description, criteria, DoD, deps, notes
backlog search "query" --plain               # tasks, docs and decisions
backlog doc list --plain / backlog doc view doc-1 --plain
```

## Creating a task
One self-contained card per unit of work, readable without the chat that produced it:
```
backlog task create "Short title" \
  -d $'Goal in 1-2 sentences.\n\n### Scope\n- In: ...\n- Out: ...' \
  --ac "Testable criterion" --ac "Another one" \
  --dod "exact verify command" \
  --dep TASK-11 -l android,server --priority Medium
```
- Multi-line text needs real newlines (`$'...\n...'`); a literal `\n` is stored as text.
- `--ac` and `--dod` are single lines, one flag per item. Write criteria someone can check, not activities.
- `--draft` puts an idea in drafts instead of on the board.
- Search first so you don't create a duplicate.

## Working a task
```
backlog task edit TASK-12 -s "In Progress"           # when starting
backlog task edit TASK-12 --append-plan "..."         # optional plan; --append-notes for findings on the way
backlog task edit TASK-12 --check-ac 1 --check-ac 3   # as criteria are met (1-based)
backlog task edit TASK-12 --check-dod 1               # as verify commands pass
backlog task edit TASK-12 --final-summary "What changed, commit abc1234, deviations"
backlog task edit TASK-12 -s Done
```
- Other useful edits: `--ac` (append), `--remove-ac N`, `--add-dep`, `--add-label`, `--add-modified-file <path>`,
  `--comment <text>`.
- Questions for the user: `backlog task ask` / `backlog task answer` (they show up as needing feedback:
  `backlog task list --needs-feedback`). In an interactive session, asking in chat is usually better.

## Boards
- `backlog board`: Kanban in the terminal. Plain `backlog`: full terminal UI.
- `backlog browser --no-open`: web board on 127.0.0.1 (default port 6420; `--port N`). It runs until stopped, so
  start it in the background, and only if the user asked for it.

## Other records
- Docs: `backlog doc create "Title" -c $'...'` for knowledge others reuse.
- Decisions: `backlog decision ...` only for a choice that guides future work, with the reason.
