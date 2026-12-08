# VOIN local font extractor

Small Windows x64 helper for the Turkish patch installer. It opens the installed package read-only, requires the exact supported package SHA-256, decodes four font records with `lztans`, and verifies every output SHA-256 before writing. Existing output fonts are never replaced. It does not inspect saves, start the game, access the network, or download a decoder.

## Build

Requires Rust 1.88 or newer and the Windows x64 MSVC toolchain:

```powershell
cargo build --release --locked
```

The resulting `target/release/voin-font-extract.exe` is distributed as `ExtractFonts.exe`. Dependency versions are fixed by `Cargo.lock`. The release uses path remapping and strips debug information; no local build directory is included in the shipped binary.

## Command line

```text
ExtractFonts.exe <VOIN-Windows.pak> <output-folder>
```

Output is limited to four files under `VOIN/Content/Interface/Fonts` in the specified output folder. Exit status 0 indicates successful extraction and verification; nonzero indicates a failure. This version supports VOIN 0.5.0.61 only.

The MIT license applies to this helper's source code, not the extracted game fonts. See `THIRD_PARTY.md` and `licenses/` for dependency notices. Original fonts remain the property of their respective owners and are not included here.
