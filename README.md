# Miso Music Protocol

[![License: Apache 2.0](https://img.shields.io/badge/license-Apache%202.0-blue.svg)](LICENSE)

Shared on-chain compositions, recordings, and releases for Sui, published as the
`miso_music` Move package.

**Documentation:** [docs.miso.fm/protocol](https://docs.miso.fm/protocol/overview/)

## Overview

`miso_music` models neutral, non-generic music identity objects with no shares,
registries, or economic state:

- **`composition::Composition`**: shared written-work identity with an ID-bound,
  derived `CompositionAdminCap` (`cap.composition_id()`).
- **`recording::Recording`**: shared master-side work referencing one `composition_id`,
  with an ID-bound, derived `RecordingAdminCap` (`cap.recording_id()`).
- **`release::Release`**: shared ordered list of 1 to 255 distinct recording IDs built
  from `release::new_release_track(&Recording)`, with an ID-bound, derived
  `ReleaseAdminCap` (`cap.release_id()`).

Each object exposes read-only `uid` and cap-gated `uid_mut` (which checks the cap's
stored ID and aborts `EUnauthorized` on mismatch) so external packages attach metadata,
shares, pools, and licenses without modifying core.

## Use

```toml
[dependencies]
miso_music = { git = "https://github.com/misofm/music-protocol.git", rev = "<commit>" }
```

Pin a full commit hash. Published package IDs for each network live in `Published.toml`.

## Repository

| Path | Contents |
|---|---|
| `sources/` | The `composition`, `recording`, and `release` modules |
| `tests/` | Unit and end-to-end tests |

`miso_music` has no Move dependencies beyond the implicit `std` and `sui` framework
packages. Sui framework versions are pinned in `Move.lock`.

## Integrator notes

- **No registries or `init`.** Compositions, recordings, and releases allocate fresh IDs
  with `object::new(ctx)`.
- **ID-bound caps.** `CompositionAdminCap`, `RecordingAdminCap`, and `ReleaseAdminCap`
  are derived from their object and store its ID. Every `uid_mut` checks the ID and
  aborts `EUnauthorized` on mismatch; functions that take a cap without calling `uid_mut`
  must compare `cap.<work>_id() == object::id(work)` directly.
- **No shares in core.** Shares are issued optionally through the framework
  (`composition_share` and `recording_share`), not at work creation.

## Build and test

```sh
sui move build -e testnet --lint --warnings-are-errors
sui move build -e mainnet --lint --warnings-are-errors
sui move test --coverage
```

## License

[Apache 2.0](LICENSE) © Miso Labs, Inc.
