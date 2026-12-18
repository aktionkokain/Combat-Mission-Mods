# Combat Mission Mods

Mod sources, build profiles and per-title descriptors for the Windows Coke manager. The Rust host and desktop application live in [coke](https://github.com/aktionkokain/coke). Clone the developer repo as CokeRepo alongside this checkout for builds.

- Each game directory contains one mod.json per package. Shared native entries live under CMx2.
- mods contains Rust projects. Coke LOS is retained for history and excluded from distribution.
- profiles contains the executable build profiles. scripts/package.ps1 rebuilds native and profile archives after testing them. Use a Windows x86 Rust toolchain.
- Run python index.py with Python 3.11+ to rebuild core/catalog.json and core/SHA256SUMS.txt.
- Keep large ZIPs out of Git. Release assets use the exact names and SHA-256 values in each descriptor. The manager reads the newest published release. For offline use open this directory as a local library with core and assets side by side.

## Release

Place the authorized CMBS 2022 All in One packages in assets/. Run scripts/publish.ps1 -Tag v1.0.0 from the repository root with GitHub CLI authenticated as the repository owner. It validates hashes, stages pinned companion and REDUX downloads, uploads to a draft and publishes only after all assets are present. Retry with the same tag to resume an interrupted draft. Review redistribution terms before adding any new package.

## Contributions

Submit a descriptor, license, author, source link, supported titles, version, category, entry and digest. Source-only projects get a source link. Never bundle the commercial games. Use only one seasonal overlay and one sound trail option at a time. Campaigns referring to Snowscape also require that terrain set.

The CMBS collection retains the original package and directory names. Credits and documentation are included with the relevant packages. REDUX is by trainJapan. Roguelike is by acssoftware. Combat Mission AIO is by Yuimi062 and provided as a link to the source under PolyForm Noncommercial. No license for the repository as a whole supersedes individual authors' terms.
