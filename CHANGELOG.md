# Changelog

## 0.2.1 - First Buildroot integration
- Reuses goodluckOS' existing SDL2 + Dear ImGui SDLRenderer2 stack.
- Adds read-only graphical pages for CPU, RAM/ZRAM, GPU/DRM, thermal sensors, battery, ALSA, kernel and storage.
- Registers as a modular Puppy application in the HOME partition.
- Adds a manually triggered GitHub Actions build against the official GoodLuckOS Buildroot tree.
- Builds only this application and its dependencies; no full firmware image is produced or flashed.
