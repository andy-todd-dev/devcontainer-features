# Swift

Installs a [swift.org](https://www.swift.org/install/linux/) Swift toolchain into the container, verified against swift.org's signing keys, along with the packages it needs at runtime. Also configures the Swift VS Code extension with the correct toolchain path.

## Usage

```jsonc
{
    "image": "mcr.microsoft.com/devcontainers/base:debian",
    "features": {
        "ghcr.io/andy-todd-dev/devcontainer-features/swift:1": {
            "version": "latest"
        }
    }
}
```

```bash
$ swift --version

Swift version 6.4.3 (swift-6.4.3-RELEASE)
Target: x86_64-unknown-linux-gnu
```

## Options

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `version` | string | `latest` | Swift release version to install, e.g. `6.4.3`. Resolves the newest swift.org release when set to `latest`. |

## VS Code Configuration

The feature automatically applies the following — no manual configuration needed:

**Extensions installed:**
- [`swiftlang.swift-vscode`](https://marketplace.visualstudio.com/items?itemName=swiftlang.swift-vscode)

**Settings applied:**
```json
{
    "swift.path": "/usr/local/swift/usr/bin"
}
```

## Notes

- Supports the Debian and Ubuntu releases swift.org builds for (Debian 12 and 13; Ubuntu 22.04, 24.04 and 26.04) on `amd64` and `arm64`.
- The toolchain is installed in `/usr/local/swift`, and `/usr/local/swift/usr/bin` is added to the **end** of `PATH`. The toolchain ships its own `clang`, so this keeps it from shadowing a `clang` installed by another feature or by apt.
