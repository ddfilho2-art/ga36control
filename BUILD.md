# Build and compatibility notes

- Target architecture comes from the selected `ddfilho2-art/goodluckOS` `goodluck_defconfig` by default (repository and ref are configurable). The integration configuration selects ARM Cortex-A7, hard-float, NEON and VFPv4.
- Dear ImGui and SDL2 are existing GoodLuckOS custom packages. This application links against their staging headers and libraries and uses the same SDL2 + SDLRenderer2 ImGui backend as the official System Settings application.
- GitHub Actions builds the selected GoodLuckOS rootfs Docker image, registers/updates this package idempotently in the external Buildroot tree, and requests the `ga36-control-center` package target. It does not compile the kernel or final SD-card image.
- The HOME installer contains both ARM executables, the modular `.puppy` launcher entry, an application-private `libimgui.so`, and the CMA/Lima read-only diagnostic. The private library avoids replacing the system ImGui runtime.
- The build artifact records the exact GoodLuckOS repository, ref and commit SHA. Re-run against the same ref to reproduce the build, or select another ref when the base system changes.

## First on-device test

Back up the HOME partition first. Copy the artifact's `.local` folder into HOME while merging it with any existing `.local` directory; never replace the entire existing directory. If Puppy does not show the entry, verify that `/home/player/.local/share/applications/ga36-control-center.puppy` exists and inspect the application log before changing system files.
