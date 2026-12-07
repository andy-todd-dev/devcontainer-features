---
name: add-feature
description: Scaffold and implement a new dev container Feature in this repository (src/<id>/ + test/<id>/), following the conventions of the existing dart and flutter features, and wire it into the root README and CI test matrix. Use when the user asks to add, create, or scaffold a new feature (e.g. "add a go feature", "create a feature that installs X").
---

# Add a dev container Feature

This repo publishes Features to `ghcr.io/andy-todd-dev/devcontainer-features/<id>`. Every new
Feature is one self-contained change that touches the same set of files. Commit `0263e3e`
("Add Dart feature") is the reference example: `git show 0263e3e` shows a complete addition.

Use `src/dart/` as the model. Do **not** copy patterns from `src/android-sdk/`, which predates
the current conventions (no root check, bash-only, no tests, not in CI).

## 1. Gather requirements

Before writing files, settle the following. Ask the user only about the ones you can't infer:

- **id**: lowercase, hyphenated, and the same as the directory name (`src/<id>`, `test/<id>`).
- **What gets installed, and from where**: the official download URL pattern, plus how to resolve
  `latest` (a VERSION file, a releases JSON or a GitHub releases API). Look this up on the
  upstream project's site rather than relying on memory, and confirm the URLs resolve with
  `curl -sI`.
- **Options**: almost always `version` (default `latest`). Add others only if they're useful (a
  channel, or optional components as booleans).
- **Architectures**: amd64 and arm64 are expected. Map `dpkg --print-architecture` to the
  upstream naming.
- **Install directory**: `/usr/local/<name>` (e.g. `/usr/local/dart-sdk`, `/usr/local/flutter_sdk`).
- **VS Code integration**: extension IDs and any settings that point at the SDK path.
- **Dependencies on other Features**: if one is needed (e.g. Java), use `installsAfter`.

## 2. Create the files

Copy the templates from this skill's `templates/` directory and fill in every `<<PLACEHOLDER>>`:

| Template | Destination |
|---|---|
| `templates/devcontainer-feature.json` | `src/<id>/devcontainer-feature.json` |
| `templates/install.sh` | `src/<id>/install.sh` (then `chmod +x`) |
| `templates/README.md` | `src/<id>/README.md` |
| `templates/test.sh` | `test/<id>/test.sh` (then `chmod +x`) |

### devcontainer-feature.json rules
- New features start at `"version": "1.0.0"`.
- Every option has `type`, `default` and `description`. String options use `proposals`
  (not `enum`) so users can still enter arbitrary versions.
- Put the install dir on PATH via `containerEnv.PATH`, as `"<dir>/bin:${PATH}"`.
- Remove the `customizations` block entirely if there is no VS Code extension.
- The schema is wired into this workspace's VS Code settings. Run
  `mcp__claude-vscode__getDiagnostics` on the file (if available) to catch schema errors.

### install.sh rules
- Use `#!/bin/sh` with POSIX syntax: no `[[ ]]`, no `local`, no `echo -e`, no arrays. CI runs on
  `debian:latest`, where `/bin/sh` is dash.
- Options arrive as environment variables. The option name is **uppercased** and any
  non-alphanumeric characters become `_`, so `version` → `VERSION` and `buildToolsVersion` →
  `BUILDTOOLSVERSION`. Always give the same fallback default as the JSON: `VERSION=${VERSION:-"latest"}`.
- Keep the template's root check, `apt_get_update` / `check_packages` helpers, and the
  `rm -rf /var/lib/apt/lists/*` before and after.
- `check_packages` must list **everything** the script uses (`curl`, `ca-certificates`, `jq`,
  `unzip`, `xz-utils`, `git`, ...). `debian:latest` has none of them preinstalled.
- Resolve `latest` to a concrete version early and log it with `echo "(*) Installing ..."`.
- Download into a temp location, extract into the install dir, and delete the archive.
- Make the install usable by non-root users. The `mcr.microsoft.com/devcontainers/base:debian`
  CI image runs tests as `vscode`. Use `chmod -R a+rX <dir>`, and use `a+rwX` on any directory
  the tool writes to at runtime (as Flutter does with `bin/cache`).
- If the tool is git-based, add `git config --system --add safe.directory <dir>`.
- End with `echo "Done!"`.

### README.md rules
- Follow the template's sections: Usage (with the `ghcr.io/.../<id>:1` reference), Options
  table, and VS Code Configuration.
- The Options table and the settings JSON block **must match** `devcontainer-feature.json`
  exactly (same option names, defaults and setting keys).

### test.sh rules
- Use `check "<label>" <command>` for the main binary's `--version`, plus `which <binary>` to prove
  PATH is set. Add a check for every other binary the feature promises.
- The test runs with default options only (`--skip-scenarios`), so test the default install.

## 3. Wire it into the repo

1. **Root `README.md`**: add a `### [\`<id>\`](src/<id>/README.md)` entry under `## Features` with
   a one-sentence summary that names the configurable options and any VS Code integration.
2. **`.github/workflows/ci.yaml`**: add two rows to `jobs.test.strategy.matrix.include`:
   ```yaml
             - features: <id>
               baseImage: debian:latest
             - features: <id>
               baseImage: mcr.microsoft.com/devcontainers/base:debian
   ```
   The `validate` and `release` jobs pick up new features under `./src` automatically.

## 4. Verify locally

This devcontainer ships Docker-in-Docker and the `devcontainer` CLI, so run the same commands CI runs:

```bash
devcontainer features test --skip-scenarios -f <id> -i debian:latest .
devcontainer features test --skip-scenarios -f <id> -i mcr.microsoft.com/devcontainers/base:debian .
```

These take several minutes, so run them in the background. Both must pass. If one fails, read
the install log in the output, fix `install.sh`, and rerun. Also confirm the files are
executable (`git ls-files -s src/<id>/install.sh test/<id>/test.sh` should show mode `100755`).

If you can't run the tests (no Docker, for example), say so plainly. Don't claim the feature works.

## 5. Finish

Summarise for the user: the files created, the options exposed, and the test results for each
base image. Don't commit unless asked. If asked, put everything in one commit titled like
`Add <Name> feature with installation script and documentation`, matching the history.

## Changing an existing feature (for reference)

Bump `version` in its `devcontainer-feature.json` using semver: patch for fixes (as Flutter's
`1.0.2` did), minor for new options, major for breaking changes. The release job only publishes
versions that changed.
