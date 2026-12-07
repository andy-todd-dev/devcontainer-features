# Google Cloud CLI

Installs the [Google Cloud CLI](https://cloud.google.com/sdk/docs/install) (`gcloud`, `gsutil` and `bq`) into the container from Google's apt repository. The repository is registered with a `signed-by` keyring, so it works on Debian trixie, which no longer ships `apt-key`.

## Usage

```jsonc
{
    "image": "mcr.microsoft.com/devcontainers/base:debian",
    "features": {
        "ghcr.io/andy-todd-dev/devcontainer-features/google-cloud-cli:1": {
            "version": "latest"
        }
    }
}
```

```bash
$ gcloud --version

Google Cloud SDK 594.0.1
bq 2.x.x
core 2026.x.x
gcloud-crc32c 1.0.0
gsutil 5.x
```

## Options

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `version` | string | `latest` | Google Cloud CLI version to install, e.g. `594.0.1`. Resolves the current release in Google's apt repository when set to `latest`. |

## Notes

- Supports Debian- and Ubuntu-based images on `amd64` and `arm64`.
- Credentials and configuration are stored in `~/.config/gcloud`. Mount a volume there to keep them across container rebuilds.
