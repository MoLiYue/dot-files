---
name: ubuntu-fonts-icons
description: Install or verify the fonts and Papirus icon themes used by this dotfiles repository on Ubuntu. Use when setting up these assets or diagnosing missing glyphs, fonts, or application icons in the repo's desktop and terminal configurations.
---

# Ubuntu fonts and icons

Run commands from this dotfiles repository root. See the [Ubuntu README](../../../ubuntu/README.md) for the asset list, app mappings, and prerequisite packages. The workflow was tested on Ubuntu 22.04 LTS.

- To explain the setup, use the README and show the commands relevant to the request.
- To check the current account or diagnose missing assets, run `./ubuntu/verify-fonts-icons.sh`. It checks Fontconfig's matched family names and the Papirus theme indexes under `${XDG_DATA_HOME:-$HOME/.local/share}/icons`.
- When asked to install the assets, run `./ubuntu/install-fonts-icons.sh` as the desktop user, then run the verifier. The installer downloads pinned archives, uses `ubuntu/SHA256SUMS` to check them, and writes to the user's XDG data directory. It skips installation when verification already passes.

For missing tools, consult the README's APT prerequisites. If fonts and theme indexes verify but an app still shows stale assets, reopen the affected app. For a Papirus-Dark lookup failure, check that the sibling Papirus directory is present because Papirus-Dark links to its icon directories.
