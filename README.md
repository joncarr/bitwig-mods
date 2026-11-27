# Bitwig Mods

A Java workspace for Patchbay mods. Each top-level mod folder contains its manifest, build settings, Java sources, documentation and packaged resources. Patchbay loads the ZIP, and Patchbay Launcher can discover matching GitHub release assets.

## Available mods

[Scroll Track Height](scroll-track-height/) resizes selected Arranger tracks with Shift + scroll.

## Build on Windows

This checkout uses PowerShell 7, the portable JDK 25 under .tools, Bitwig Studio 6.1.7 x64, and the mod kit and frameworks from the active Patchbay Launcher installation. The script also accepts -JdkRoot, -BitwigRoot and -PatchbayRoot for other locations.

    pwsh -NoProfile -File ./build.ps1 -Check

The build writes ZIP packages to dist/. Use -ModId scroll-track-height to build only Scroll Track Height. The optional -Check runs Patchbay preparation on copies in the ignored build directory without starting Bitwig or touching the installed mods. Build artifacts and local toolchains are excluded from Git.

To try the starter, open Patchbay, make sure **Framework: Actions and Menus** is enabled, then use **Mods → Add Mod…** to select the ZIP. Enable the mod and load Bitwig from Patchbay. Search the Commander for **Starter Hello**, run it, and check the mod log.

## Make another mod

Copy starter-command to a new top-level folder. Give it a unique matching ID in mod.json and update its version, author, category-prefixed name, provider package/class, action ID, descriptor and logging ID. Declare dependencies in mod.json and pin compile-time framework versions in build.json. Run the builder with -ModId followed by the new folder name. For mods that use direct hooks or require access to non-public Bitwig members, follow the Patchbay SDK manifest generation workflow.

For GitHub distribution, keep the same manifest at the repository's top-level mod folder and inside the corresponding ZIP. Attach the ZIP to a published release. The patchbay-mod repository topic lets Patchbay Launcher discover it.

[Patchbay SDK](https://github.com/shaboogen-dev/Patchbay/tree/main/docs/sdk) · [Launcher publishing format](https://github.com/arius77R/patchbay-launcher/blob/main/docs/PUBLISHING.md) · [Polarity's example repository](https://github.com/polarity/bitwig-mods)
