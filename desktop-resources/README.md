# Desktop build resources

These files are the FuturoPlayer app icon, copied byte-for-byte from the brand
book into the folder electron-builder reads. They are original FuturoPlayer
artwork, committed for the desktop build under the project's Apache-2.0 license.
The master artwork is maintained outside this repository; do not edit these
copies by hand.

## Files

- `icon.png`: the 1024 px app icon, the master raster of the brand mark.
- `icon.icns`: the macOS bundle icon.
- `icon.ico`: the Windows icon, covering 16 to 256 px.
- `icons/NxN.png`: the Linux hicolor set, 16 to 512 px, each size its own drawing
  from the brand book. `build.linux.icon` points at this folder so the deb installs
  every size instead of one 1024 px image that the desktop would have to scale.

The 16 px and 32 px app icons are separate pixel-grid drawings in the brand book.
Do not resample them from the 1024 px file; a downscaled copy loses the drawn
grid.

## How the build uses these files

`package.json` sets `build.directories.buildResources` to `desktop-resources`, so
electron-builder finds each file by name. Confirmed against electron-builder
26.18.1 (app-builder-lib 26.18.1):

- macOS resolves `icon.icns` for the app bundle.
- Windows NSIS resolves `icon.ico` for the installer and the installed app.
- The Linux deb resolves `build.linux.icon`, the `icons/` set, and installs each
  size under `usr/share/icons/hicolor/`; without that setting it installs only
  `icon.png` at 1024 px.

Each is used as committed, with no conversion step and no new dependency.
`tests/desktop/packaging.test.mjs` pins the PNG digest, the ICNS header and the
ICO header and maximum size, so a swapped or regenerated file fails the desktop
test rather than shipping.
