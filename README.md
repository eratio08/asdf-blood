# asdf-blood

[Blood](https://blood-lang.org/) plugin for the [asdf version manager](https://asdf-vm.com/).
The plugin uses the [asdf plugin template](https://github.com/asdf-vm/asdf-plugin-template).

## Requirements

The plugin needs `bash`, `curl`, `jq`, `tar`, and `sha256sum` or `shasum`.
Blood publishes archives for macOS arm64, Linux x86_64, and Linux arm64.
The Linux x86_64 binary requires an x86-64-v3 CPU.
Linux binaries require glibc 2.27 or later.
A release must include an archive for your platform and `SHA256SUMS.txt`.

## Install

Add the plugin from GitHub and install Blood:

```sh
asdf plugin add blood https://github.com/eratio08/asdf-blood.git
asdf list all blood
asdf install blood latest
asdf set blood latest
blood --version
```

Run `asdf set -u blood latest` to select the version for your user account.
The plugin supports release versions, not Git refs.
It verifies the downloaded archive against the checksums in the Blood release.

Blood can select another toolchain when a project manifest or `BLOOD_TOOLCHAIN` requests one.
Set `BLOOD_TOOLCHAIN=local` to use the version selected by asdf instead.
Blood's own `blood update` and `blood toolchain` commands manage separate installations, not asdf installations.

## Development

Run `tests/plugin.bash` to check the plugin callbacks.
Install `shellcheck` and `shfmt` at the versions in `.tool-versions`, then run `scripts/lint.bash`.
