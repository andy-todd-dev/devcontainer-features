# <<Display Name>>

Installs <<Tool>> into the container. Also configures the <<Extension>> VS Code extension with the correct SDK path.

## Usage

```jsonc
{
    "image": "mcr.microsoft.com/devcontainers/base:ubuntu",
    "features": {
        "ghcr.io/andy-todd-dev/devcontainer-features/<<id>>:1": {
            "version": "latest"
        }
    }
}
```

```bash
$ <<binary>> --version

<<Example version output>>
```

## Options

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `version` | string | `latest` | <<Tool>> version to install, e.g. `<<x.y.z>>`. Resolves the current release when set to `latest`. |

## VS Code Configuration

The feature automatically applies the following — no manual configuration needed:

**Extensions installed:**
- [`<<Publisher.extension-id>>`](https://marketplace.visualstudio.com/items?itemName=<<Publisher.extension-id>>)

**Settings applied:**
```json
{
    "<<extension.sdkPath>>": "/usr/local/<<install-dir>>"
}
```
