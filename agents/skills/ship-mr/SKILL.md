---
name: ship-mr
description: "Git delivery workflow for GitLab MRs and GitHub PRs. Use when asked to commit, push, open/update/merge an MR or PR, branch from origin/main, merge a branch into stage/develop, resolve conflicts, sync upstream, or clean up worktrees and branches (commit giúp tôi, mở/tạo/gộp MR, checkout từ origin/main, merge vào stage, resolve conflict, sync upstream, dọn worktree)."
---

# Ship a change

Repo docs (AGENTS.md, CONTRIBUTING, commitlint, MR templates) and any launch
brief override the defaults here. Deploy steps live in the repo's own docs, not
in this skill.

## Scope: do only the steps asked for

| Asked | Do | Do not |
|---|---|---|
| commit | commit | push |
| push | push the branch, committing first only if asked | open an MR |
| open MR/PR | push the branch, open the MR | merge it |
| merge into stage/develop | merge and push that branch | deploy, or open an MR |
| merge MR/PR | merge once checks are green | delete unrelated branches |

"Merge" with no target is ambiguous when both an open MR and an integration
branch are plausible: ask which one.

## 1. Preflight, in one call

```sh
git fetch origin --prune; git status -sb; git remote -v; git worktree list
git symbolic-ref --short refs/remotes/origin/HEAD   # default branch
git log --oneline -8; git diff --stat; git diff --cached --stat
```

Then read the diff itself once. Do not re-read files whose content is already in
context.

- Forge: a GitHub remote uses `gh-axi`, a GitLab remote uses `glab`. An SSH host
  alias can hide the real host. Run `glab` inside the clone: it resolves the host
  and project itself, so `glab api "projects/:id/..."` needs no `--hostname`.
- The commands below are checked. Use `--help` only when one of them fails.

## 2. Branch

Use the assigned branch and target when specified. Otherwise use the remote
default branch as the base. For new branches, use the project prefix and a
short kebab-case slug naming the affected behavior, e.g. `feature/auth-redirect`.
Avoid queue labels such as `polish-next`. Keep existing published names.

```sh
git switch -c <prefix><slug> --no-track origin/<base>
```

Never cut from `stage` or `develop`: they carry work that must not reach `main`.
If local changes block the switch, use a separate worktree. Do not stash them.

## 3. Commit

- Stage by path. Leave out unrelated edits, backups, and secrets, and list what
  was left out.
- One logical change per commit. Use an English Conventional Commit subject
  `type(scope): outcome` with an optional scope. Include a short body when
  the motivation, compatibility impact or trade-off is unclear from the diff.
- Run only the checks for the touched packages, not the full suite.
- If a hook fails, fix the cause. Never use `--no-verify`.

## 4. Open or update the MR/PR

Review `git diff origin/<target>...HEAD` and all outgoing commits. Write an
English Conventional Commit title covering the full change, e.g.
`fix(auth): redirect signed-in visitors to their destination`. Include an
actual ticket reference when the project expects it. Keep checklist numbers
distinct from forge issue IDs. Never invent a ticket or a closing keyword.

Use the repository template when available. Otherwise write Markdown in a
file with the relevant sections below. Combine short sections and omit empty
ones. Preserve unrelated reviewer or author edits on updates.

- **Context** and **Related tickets** explain the problem and link real sources.
- **Changes** and **Before and after** describe observable behavior per fix.
- **Technical decisions** and **Backward compatibility** explain important
  choices, existing data, migrations and rollout impact.
- **Test plan** describes how to verify the change. **Validation results**
  lists checks actually run and their outcomes. **Limitations** identifies
  skipped coverage, environment differences and remaining risks.

Use the actual target in the commands below. Before publishing, check the
branch, target, commit subjects, title and body together against the task.

```sh
git push -u origin HEAD

# GitLab
glab mr list --source-branch <branch>          # already open? update it instead
glab mr create --source-branch <branch> --target-branch <target> \
  --title "<title>" --description-file <file> --yes
glab mr update <iid> --title "<title>" --description-file <file>

# GitHub
gh-axi pr list --head <branch>
gh-axi pr create --base <target> --head <branch> --title "<title>" --body-file <file>
gh-axi pr edit <number> --title "<title>" --body-file <file>
```

Read back the published title, description, source, target and head SHA.
Confirm they match the intended edits and report the URL and any discrepancy.
Opening an MR can start a pipeline. Report its state once. Do not start, cancel,
or wait for it unless asked.

## 5. Merge into an integration branch (stage, develop)

Work in a detached worktree so the user's checkout stays put:

```sh
git worktree add --detach <tmp-dir> origin/stage
git -C <tmp-dir> merge --no-ff origin/<branch> -m "merge: <branch> into stage"
git -C <tmp-dir> push origin HEAD:stage
git worktree remove <tmp-dir>
```

- Push the work branch first, so what lands on stage is what the MR contains.
- Merge the branch as is, even if it brings newer `main` commits along.
- Resolve conflicts in this worktree. Never merge stage or develop back into the
  work branch to make a conflict go away.
- Push rejected: fetch, move the worktree to the new tip, merge again. No force.

## 6. Resolve conflicts on an MR/PR

1. Confirm the conflict, because forge status can be stale right after a push:
   `git merge-tree --write-tree --name-only origin/main origin/<branch>`
   (exit 0 means clean, 1 means conflicts).
2. Merge `origin/main` into the work branch. Rebase only if the repo requires
   it: rebasing a pushed branch needs a force push, which needs approval.
3. Read both sides' intent with `git log --merge -p -- <file>`. Keep both
   behaviors. If they contradict each other, ask instead of picking one.
4. Regenerate lockfiles and generated code. Do not hand-merge them.
5. Check for leftover markers with `git diff --check`, run the touched packages'
   checks, commit the merge, push.

## 7. Merge an MR/PR

Only on an explicit request that names it, and only when every required check has
passed. Pin the reviewed head so a late push cannot slip in:

```sh
glab mr merge <iid> --auto-merge=false --sha <head-sha> --yes
gh-axi pr merge <number> --match-head-commit <head-sha> --method <repo's usual>
```

`glab mr merge` turns on auto-merge by default, hence the flag.

## 8. Sync a fork with upstream

```sh
git fetch upstream && git fetch origin
git switch main && git merge --ff-only origin/main
git merge upstream/main -m "chore: merge upstream/main into main"
git push origin main
```

Merge, never reset: the fork carries its own commits.

## 9. Clean up

- Remove only worktrees, branches, and temp files that this task created or the
  user named. Check each for uncommitted or unpushed work first.
- `git worktree remove <dir>` and `git branch -d <branch>`, without `--force` or
  `-D`. After a squash merge `-d` refuses: confirm the MR is merged at that head
  commit, then ask before using `-D`.
- Worktrees under a `treehouse` pool go back with `treehouse return`, not
  `git worktree remove`.

## Report

MR/PR URL, source and target branch, commits, check state, and anything left
out or still waiting on the user. Nothing else.
