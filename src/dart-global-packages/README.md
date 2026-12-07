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

Packages go into Dart's pub cache, `$PUB_CACHE`, or `~/.pub-cache` for the remote user when `PUB_CACHE` isn't set. When they're activated depends on where `PUB_CACHE` is set:

| `PUB_CACHE` | Packages are activated | Into |
|---|---|---|
| Set in the image (base image, Dockerfile, or an earlier feature) | While the image builds, as the remote user | `$PUB_CACHE` |
| Set in `devcontainer.json` (`containerEnv` or `remoteEnv`) | When the container is created (`postCreateCommand`) | `$PUB_CACHE` |
| Not set | When the container is created (`postCreateCommand`) | `~/.pub-cache` |

When packages are activated while the image builds, the cache belongs to a `pub-cache` group that the remote user is added to, so they can still add or upgrade packages after the dev container CLI changes their UID to match the host user's (as it does on Linux).

To bake packages into a prebuilt image, set `PUB_CACHE` in the image, e.g. `ENV PUB_CACHE=/usr/local/share/pub-cache` in a Dockerfile. Otherwise each new container activates them when it's created, which needs network access.

A Dart SDK must be on `PATH` (and installed before this feature, if it comes from another feature) whenever packages are listed.

## PATH

`${PUB_CACHE:-$HOME/.pub-cache}/bin` is added to the end of `PATH` by `/etc/profile.d/dart-global-packages.sh`, which is also sourced from `/etc/bash.bashrc` and `/etc/zsh/zshrc` when they exist. Login and interactive shells (including VS Code terminals and tasks) pick it up; a process started without a shell, such as `docker exec <container> melos`, doesn't.
