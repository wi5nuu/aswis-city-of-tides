# Contributing to ASWIS: City of Tides

ASWIS is Wisnu Alfian Nur Ashar's personal game project. Contributions and constructive feedback can help improve the playable Tideglass Harbor district.

## Areas to explore

- Expand conversations with named characters and dialogue that reflects mission progress.
- Create connected driving and action missions with checkpoints, failure conditions and rewards.
- Improve aiming, animation, patrol reactions and pedestrian behavior.
- Improve character and vehicle models, city detail and accessible interiors.
- Play missions end to end, including save and load during a mission, and report reproducible problems.

These are development directions. The current scope and known limitations are described in [NEXT_ACTIONS.md](NEXT_ACTIONS.md) and [KNOWN_ISSUES.md](KNOWN_ISSUES.md).

## Set up the project

1. Fork the repository on GitHub and clone your fork.
2. Open `game/project.godot` in Godot 4.4.1 to inspect and run the project.
3. For a packaged Windows build, install Python 3 and ensure `curl.exe` is available, then run `python scripts/build.py` from the repository root. The build script downloads pinned development tools as needed and runs graphical checks. It requires a graphical Windows session and a Vulkan driver.
4. Read [ARCHITECTURE.md](ARCHITECTURE.md) for subsystem ownership and [TEST_REPORT.md](TEST_REPORT.md) for existing test coverage.

## Propose a change

Open an issue to discuss a feature or report a bug. Include reproduction steps, expected and observed behavior, the game version and relevant system details for bug reports. Screenshots or short recordings can help explain visual issues.

For a code or content contribution, create a branch in your fork, make a focused change, and open a pull request against `main`. Describe the change, how you tested it and any limitations. For gameplay changes, include the steps needed to exercise the feature and whether you tested the packaged game. For visual changes, include screenshots when practical.

Keep the existing game and saved progress usable when changing gameplay systems. Use original or appropriately licensed assets, and add their source, license, attribution requirements and use location to [ASSET_LICENSES.md](ASSET_LICENSES.md). Avoid committing generated `Release`, `.tools`, `out` or Godot import-cache files.

## Collaborating

GitHub issues and pull requests are the starting point for discussion and review. A fork and pull request allow anyone to propose a contribution. Direct write access is managed separately by the repository owner.
