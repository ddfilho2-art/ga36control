# Changelog

## 0.3.0 - Experimental GPU benchmark and diagnostics
- Adds a separate OpenGL ES 2.0 benchmark process so the monitor renderer is not part of the measured workload.
- Records average FPS, 1% low FPS, frame-time percentiles, renderer/vendor/version strings, CPU sample, available memory and temperature in JSONL.
- Adds the GPU Lab page and a read-only CMA/Lima snapshot script for investigating allocator and driver behavior.
- Adds bounded application log rotation and build provenance.
- Bundles a private ImGui runtime with the HOME installer so it does not replace the system library.
- Keeps the application diagnostic-only: it does not switch drivers, change CPU/GPU clocks, governors or power settings.
- Successful cross-compilation does not constitute validation on the GA36-MB hardware.

## 0.2.1 - First Buildroot integration
- Reuses goodluckOS' existing SDL2 + Dear ImGui SDLRenderer2 stack.
- Adds read-only graphical pages for CPU, RAM/ZRAM, GPU/DRM, thermal sensors, battery, ALSA, kernel and storage.
- Registers as a modular Puppy application in the HOME partition.
- Adds a manually triggered GitHub Actions build against the selected GoodLuckOS Buildroot tree.
- Builds only this application and its dependencies; no full firmware image is produced or flashed.
