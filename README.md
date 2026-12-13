# Dev Container Features: andy-todd-dev

A collection of [dev container Features](https://containers.dev/implementors/features/) published to GitHub Container Registry (GHCR) and following the [dev container Feature distribution specification](https://containers.dev/implementors/features-distribution/).

## Features

### [`dart`](src/dart/README.md)

Installs the Dart SDK with configurable version and release channel, with the Dart VS Code extension pre-configured.

### [`android-sdk`](src/android-sdk/README.md)

Installs the Android SDK with configurable platform versions, build tools, NDK, and CMake support.

### [`flutter`](src/flutter/README.md)

Installs a Flutter release (and its bundled Dart SDK) into the container, with Dart and Flutter VS Code extensions pre-configured.

### [`google-cloud-cli`](src/google-cloud-cli/README.md)

Installs the Google Cloud CLI (`gcloud`, `gsutil` and `bq`) from Google's apt repository, with a configurable version.

### [`swift`](src/swift/README.md)

Installs a signature-verified swift.org Swift toolchain with a configurable version, with the Swift VS Code extension pre-configured.

### [`dart-global-packages`](src/dart-global-packages/README.md)

Activates a configurable list of Dart packages with `dart pub global activate` (into `$PUB_CACHE` or `~/.pub-cache`) and puts their executables on `PATH`. Works with the `dart` or `flutter` feature.

### [`xcross`](src/xcross/README.md)

Installs xcross for building and debugging Flutter iOS apps from Linux, with LLVM from apt.llvm.org and pymobiledevice3, with configurable versions and an optional Darwin SDK built from an Xcode `.xip`.

### [`maestro`](src/maestro/README.md)

Installs the Maestro CLI for end-to-end mobile app tests, with a configurable version. Relies on Java 17+ from the `java` feature or elsewhere.
