# swds-extensions
Game-specific extension repository for SWDS. As of 12/21/26, this project is now AI-assisted, using Gemini (via Antigravity). Might get other AIs involved if needed.

# About
These extensions extend the behavior of SWDS by organizing downloaded Workshop files before and after a download (for example, renaming and moving files). SWDS fetches [`manifest.json`](manifest.json) and updates extensions automatically on demand.

Extensions can be written in two formats:
* **Declarative** (defined directly in `manifest.json`) — safe, data-only file move/copy/rename rules. See [Declarative Extensions](docs/Declarative-Extensions.md).
* **Script** (`extensions/game-<AppID>.sh`) — full Bash hook scripts for advanced processing, verified by CI-generated SHA-256 hashes. See [`extensions/game-template.sh`](extensions/game-template.sh).

# List of extensions

* [Starbound](docs/Starbound.md)
