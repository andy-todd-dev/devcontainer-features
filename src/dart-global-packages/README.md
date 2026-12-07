# Dart global packages

Activates Dart packages globally with `dart pub global activate` and puts their executables on `PATH`. Works with any Dart SDK on `PATH`, such as the [`dart`](../dart/README.md) or [`flutter`](../flutter/README.md) features.

## Usage

```jsonc
{
    "image": "mcr.microsoft.com/devcontainers/base:debian",
    "features": {
        "ghcr.io/andy-todd-dev/devcontainer-features/dart:1": {},
        "ghcr.io/andy-todd-dev/devcontainer-features/dart-global-packages:1": {
            "packages": "melos,very_good_cli:0.24.0"
        }
    }
}
```

```bash
$ dart pub global list

melos 7.x.x
very_good_cli 0.24.0
```

## Options

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `packages` | string | `""` | Comma-separated packages to activate, each as `name` or `name:version`, e.g. `melos,very_good_cli:0.24.0`. The version can be any version constraint, such as `^4.0.0`; without one, the latest release is activated. |

## Where packages are installed, and when

Packages go into Dart's pub cache: `$PUB_CACHE`, or the remote user's `~/.pub-cache` when `PUB_CACHE` isn't set. They're activated twice, and the second time only does anything if the first missed:

1. **While the image builds**, as the remote user (`remoteUser` in `devcontainer.json`, or the image's default user), into the cache the image's environment points to. The image then carries the packages, so creating a container is quick and needs no network.
2. **When the container is created** (`postCreateCommand`), with the container's final environment. If the packages are already in that cache, nothing happens. Otherwise they're activated there.

| `PUB_CACHE` | While the image builds | When the container is created |
|---|---|---|
| Not set | Activated into `~/.pub-cache` | Already there: nothing to do |
| Set in the image (base image, Dockerfile, or an earlier feature) | Activated into `$PUB_CACHE` | Already there: nothing to do |
| Set in `devcontainer.json` (`containerEnv` or `remoteEnv`) | Activated into `~/.pub-cache`: features can't see `devcontainer.json`'s environment | Activated into `$PUB_CACHE` |

The second step also covers a volume mounted over the cache that hides what the image put there.

When `PUB_CACHE` is set in the image, the cache belongs to a `pub-cache` group that the remote user is added to, so they can still add or upgrade packages after the dev container CLI changes their UID to match the host user's (as it does on Linux). `~/.pub-cache` needs no group: the CLI re-owns the home folder.

A Dart SDK must be on `PATH` (and installed before this feature, if it comes from another feature) whenever packages are listed.

## PATH

`${PUB_CACHE:-$HOME/.pub-cache}/bin` is added to the end of `PATH` by `/etc/profile.d/dart-global-packages.sh`, which is also sourced from `/etc/bash.bashrc` and `/etc/zsh/zshrc` when they exist. Login and interactive shells (including VS Code terminals and tasks) pick it up; a process started without a shell, such as `docker exec <container> melos`, doesn't.
