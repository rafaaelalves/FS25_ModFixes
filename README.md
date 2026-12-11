# FS25 ModFixes (MF)

Independent corrections for third-party Farming Simulator 25 mods. No dependency on Realism Compatibility (RC) or Realism Extensions (RE). No vendor source or assets are included.

**Status:** 0.1.0.0 experimental foundation; no FS25 runtime validation yet. Single-player only. Use a copied save. Do not install with the previous standalone ReifenDiagnostics addon or a locally patched Reifen unless explicitly audited together.

## First supported family

| ID | Target | Default | Scope |
|---|---|---|---|
| RV_RETIRED_CORE | Reifen 1.2.2.70 | on | Reject explicitly deleted/deleting vehicles at public core entrypoints; clear retired current selection |
| RV_RETIRED_VISUAL | Reifen 1.2.2.70 | on | Reject explicitly retired vehicles at public immediate visual entrypoints |

Private manifests, live wheel rebuilds, EWFS and owner wear transfer are **not fixed** by this release. No claims of FPS gains.

Edit scripts/Config.lua before packing to disable each fix. In game: `mfStatus`, `mfDisable RV_RETIRED_CORE`, `mfDisable RV_RETIRED_VISUAL`. Disabling takes effect for this session; reload to apply config again. No live re-enable or forced hook repair.

See [project rules](docs/PROJECT.md), [Reifen audit](docs/fixes/REIFEN.md), [changelog](CHANGELOG.md). Build via Actions or `python3 tools/build.py`; run `lua5.4 tests/harness.lua` from repository root. Copy only the generated ZIP to the mods folder.

No open-source license has been selected yet; public visibility is not permission to reuse third-party code. 
