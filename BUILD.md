# Build and compatibility notes

- Target architecture comes from the selected GoodLuckOS `goodluck_defconfig`. The current official configuration selects ARM Cortex-A7, hard-float, NEON and VFPv4.
- Dear ImGui and SDL2 are existing GoodLuckOS custom packages. This application links against their staging headers and libraries and uses the same SDL2 + SDLRenderer2 ImGui backend as the official System Settings application.
- GitHub Actions builds the official GoodLuckOS rootfs Docker image, temporarily registers this package in the external Buildroot tree, and requests the `ga36-control-center` package target. It does not compile the kernel or final SD-card image.
- The HOME installer contains the ARM executable and a modular `.puppy` launcher entry. It assumes the device already has the SDL2 and ImGui runtime libraries supplied by GoodLuckOS.
- The build artifact records the exact GoodLuckOS commit SHA. Re-run the workflow against the desired branch, tag, or commit when GoodLuckOS changes.

## First on-device test

Back up the HOME partition first. Copy the artifact's `.local` folder into HOME while merging it with any existing `.local` directory; never replace the entire existing directory. If Puppy does not show the entry, verify that `/home/player/.local/share/applications/ga36-control-center.puppy` exists and inspect the application log before changing system files.
