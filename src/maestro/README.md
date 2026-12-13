# Maestro

Installs the [Maestro](https://maestro.dev) CLI into the container, for end-to-end tests of mobile apps on a connected device or emulator. The download is checked against the release's published SHA-256 checksum.

Maestro runs on Java 17 or newer, which this feature doesn't install. Add the [`java`](https://github.com/devcontainers/features/tree/main/src/java) feature (this feature installs after it), or set Java up some other way, e.g. in your image. If no `java` is on `PATH` at install time, the feature still installs Maestro and prints a warning.

## Usage

```jsonc
{
    "image": "mcr.microsoft.com/devcontainers/base:ubuntu",
    "features": {
        "ghcr.io/devcontainers/features/java:1": {
            "version": "17"
        },
        "ghcr.io/andy-todd-dev/devcontainer-features/maestro:1": {
            "version": "latest"
        }
    }
}
```

```bash
$ maestro --version

2.13.0
```

To test Android apps on a USB device, add the [`android-sdk`](../android-sdk/README.md) feature for `adb`, and pass the device through to the container:

```jsonc
{
    "features": {
        "ghcr.io/devcontainers/features/java:1": { "version": "17" },
        "ghcr.io/andy-todd-dev/devcontainer-features/android-sdk:1": {},
        "ghcr.io/andy-todd-dev/devcontainer-features/maestro:1": {}
    },
    "runArgs": ["--device-cgroup-rule=c 189:* rmw", "-v", "/dev/bus/usb:/dev/bus/usb"]
}
```

## Options

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `version` | string | `latest` | Maestro CLI release to install, e.g. `2.13.0`. Resolves the newest release when set to `latest`. |

## Environment

The feature puts `/usr/local/maestro/bin` on `PATH`, and links `maestro` into `/usr/local/bin` so it also works under `sudo`. It sets no other environment variables. Maestro reads these, which you can set in your `devcontainer.json`:

| Variable | Effect |
|----------|--------|
| `MAESTRO_CLI_NO_ANALYTICS` | Set to any value to turn off Maestro's anonymous analytics. |
| `MAESTRO_CLI_ANALYSIS_NOTIFICATION_DISABLED` | Set to `true` to hide the notice about `maestro test --analyze`. |
| `MAESTRO_DISABLE_UPDATE_CHECK` | Set to `true` to stop Maestro checking for, and suggesting, newer releases. |

```jsonc
{
    "containerEnv": {
        "MAESTRO_CLI_NO_ANALYTICS": "1",
        "MAESTRO_CLI_ANALYSIS_NOTIFICATION_DISABLED": "true"
    }
}
```
