# xcross

Installs [xcross](https://xcross.sh), which builds, runs and debugs Flutter iOS apps from Linux, without a Mac or Xcode. It also installs what xcross needs:

- **LLVM** (`clang`, `ld64.lld`, `llvm-ar`) from [apt.llvm.org](https://apt.llvm.org), because Debian and Ubuntu's own clang is usually older than the clang 20 xcross requires.
- **[pymobiledevice3](https://github.com/doronz88/pymobiledevice3)**, which xcross uses to talk to the iPhone. Since xcross 2.2.0, xcross no longer installs it itself.
- Optionally, the **Darwin SDK**, built into the image from an Xcode `.xip` you host.

xcross also needs a Swift toolchain (6.4 or newer) and Flutter. Add them with the [`swift`](../swift/README.md) and [`flutter`](../flutter/README.md) features.

## Usage

```jsonc
{
    "image": "mcr.microsoft.com/devcontainers/base:debian",
    "features": {
        "ghcr.io/andy-todd-dev/devcontainer-features/flutter:1": {},
        "ghcr.io/andy-todd-dev/devcontainer-features/swift:1": {},
        "ghcr.io/andy-todd-dev/devcontainer-features/xcross:1": {
            "version": "latest"
        }
    }
}
```

```bash
$ xcross flutter doctor
```

## Options

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `version` | string | `latest` | xcross release to install, e.g. `2.2.0`. Resolves the newest release when set to `latest`. |
| `llvmVersion` | string | `latest` | LLVM major version from apt.llvm.org, `20` or newer. `latest` is apt.llvm.org's current stable release. Only the major version can be pinned: apt.llvm.org rebuilds its packages nightly. |
| `pymobiledevice3Version` | string | `latest` | pymobiledevice3 version to install with pipx, e.g. `11.69.0`. `none` skips it, for when you provide your own on `PATH`. |
| `xcodeXipUrl` | string | `""` | URL of an Xcode `.xip`, reachable while the image builds, to build the Darwin SDK into the image from. Needs a Swift toolchain on `PATH` while the image builds, e.g. from the `swift` feature. Empty: install the SDK by hand with `xcross sdk install <Xcode.xip>`. |
| `xcodeXipSha256` | string | `""` | Expected SHA-256 of the `.xip` at `xcodeXipUrl`. Empty: uses `<xcodeXipUrl>.sha256` if the server has one, otherwise the download isn't verified. |

## The Darwin SDK

xcross builds against a Darwin SDK it extracts from an Xcode `.xip` with `xcross sdk install`. Download the `.xip` from [xcodereleases.com](https://xcodereleases.com/) (it needs an Apple ID). Xcode is never installed or run.

With `xcodeXipUrl` set, the feature downloads the `.xip` and runs `xcross sdk install` while the image builds. The download is checked against `xcodeXipSha256`, or, when that's empty, against a `<xcodeXipUrl>.sha256` file next to the `.xip` if there is one: its first word, as `sha256sum` writes it (`sha256sum Xcode_26.2.xip > Xcode_26.2.xip.sha256`). A file on the same server catches a broken download; `xcodeXipSha256` also catches a `.xip` replaced on the server. The SDK is kept in `/usr/local/xcross/swift-sdks`. When the container is created, it's linked into `~/.config/xcross/swift-sdks` (or `$XDG_CONFIG_HOME/xcross/swift-sdks`), where xcross looks for it. This works even when `~/.config/xcross` is a volume, which is useful for keeping your Apple sign-in across rebuilds. If `swift-sdks` there already holds an SDK you installed by hand, it's left alone and the image's SDK isn't linked: remove it and run `/usr/local/xcross/share/link-sdk.sh` to switch.

The SDK only works with the Swift toolchain it was built for. Because it's built in the image, changing the `swift` feature's version and rebuilding the image rebuilds the SDK as well.

> [!WARNING]
> Xcode may not be redistributed. An image built with `xcodeXipUrl` contains Apple's SDK: keep it on your own machine and never push it to a registry. Serve the `.xip` only somewhere private, such as a server on your own network.

## PATH

`xcross` and `xcrun` are linked into `/usr/local/bin`, so they're also found under `sudo`, which `xcross tunnel` needs: `sudo` ignores the container's `PATH`.

`/usr/local/xcross/llvm/bin` is added to the **start** of `PATH`, so the `clang` that xcross needs is the one found first, for everything in the container. The Swift toolchain's own `clang`, from the `swift` feature, is at the end of `PATH` and doesn't take over.
