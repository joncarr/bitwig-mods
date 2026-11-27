# Scroll Track Height

Select one or more tracks in Bitwig's Arranger. Hover over the Arranger and hold **Shift** while scrolling. Scroll up to make the selected tracks taller and down to make them shorter.

Tested with Bitwig Studio 6.1.7 on Windows x64 and Patchbay 0.36.0-dev.17. Other Bitwig versions and platforms are unverified. The mod has no framework dependencies.

## Install

Download `scroll-track-height-0.1.0.zip` from the GitHub release. In Patchbay, use **Mods → Add Mod…** to add the ZIP, enable the mod, and click **Load** to launch Bitwig.

## Build

From the repository root, run:

    pwsh -NoProfile -File ./build.ps1 -ModId scroll-track-height -Check

The package is written to `dist/scroll-track-height-0.1.0.zip`. Follow the repository's build instructions for local tool paths.
