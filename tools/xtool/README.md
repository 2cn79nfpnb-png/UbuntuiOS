# xtool local IPA build (WSL / Linux)

This folder lets WSL build `Kernarium-unsigned.ipa` locally with
[xtool](https://xtool.sh) instead of waiting for a macOS GitHub Actions runner.

```bash
# one time: xtool + Darwin SDK must already be installed (xtool sdk status)
cd /path/to/UbuntuiOS
bash tools/xtool/build-ipa.sh
# -> dist/Kernarium-unsigned.ipa (+ .sha256)
```

What it does:

- `Package.swift` + `xtool.yml` are the SwiftPM/xtool entry points; the Xcode
  project stays untouched and remains the source of truth.
- `build-ipa.sh` stages `Kernarium/Kernarium/*.swift` and
  `GuestHost/Sources/*.swift` into one Swift target, compiles
  `KernariumRuntimeLoader.mm` as a C++ target, precompiles `Localizable.xcstrings`
  into `.lproj/Localizable.strings` (the Linux Darwin SDK has no
  `xcstringstool`), and runs `xtool dev build`.
- Precompiled kernels/Mesa/KosmicKrisp and the Ubuntu rootfs are reused from the
  existing v12 IPA (`BASE_IPA` / cached once under `~/.cache/ubuntui-xtool`),
  then copied into the built `.app` and zipped as a standard unsigned IPA.
- `BASE_IPA=/path/to/Kernarium-unsigned.ipa` overrides the cached base.
- `CONFIG=debug` gives a faster iteration build.

Only the Swift app is rebuilt locally; C/C++ runtime sources are not rebuilt.
