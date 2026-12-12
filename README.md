# FS25 ModFixes (MF)

Independent corrections for third-party Farming Simulator 25 mods. No dependency on Realism Compatibility (RC) or Realism Extensions (RE). No vendor source or assets are included.

**Status:** 0.2.0.0 experimental multi-family candidate; no FS25 runtime validation yet. Single-player only. Use a copied save. Do not install with the previous standalone ReifenDiagnostics addon or an unknown locally patched Reifen. Residual patch 2026-12-11.2 with exact contract RV_OWNER_RESIDUAL_V2 is explicitly recognized: overlapping guards skip, EWFS public cleanup remains eligible. The separately marked EWFS follow-up 2026-12-11.3 is also audited; unknown EWFS patch markers refuse that group.

## Supported families

| ID | Target | Default | Scope |
|---|---|---|---|
| RV_RETIRED_CORE | Reifen 1.2.2.70 | on | Reject explicitly deleted/deleting vehicles at public core entrypoints; clear retired current selection |
| RV_RETIRED_VISUAL | Reifen 1.2.2.70 | on | Reject explicitly retired vehicles at public immediate visual entrypoints |
| RV_EWFS_RETIRED | Reifen 1.2.2.70 | on | Reject retired public registration/refresh/reset; periodically remove completed-deletion references from EWFS maps |
| CP_PM_HANDOFF | Courseplay 8.1.0.3 + Personnel Management 1.1.4.2 / 1.1.4.5 (source candidate) | on | Deferred full-screen menu handoff; skips when old standalone addon is active |

Each family is independently detected; absence or rejection of Reifen cannot prevent CP/PM admission. See [CP/PM migration](docs/fixes/COURSEPLAY_PERSONNEL.md) and [original WR policy](docs/fixes/WR_POLICY.md). The existing standalone addon remains available for unaudited pairs. No modified WR ZIP required.

Private manifests, live wheel rebuilds, the private EWFS update loop and owner wear transfer are **not fixed** by this release. No claims of FPS gains. With exact residual patch V2, the two superseded groups report SUPERSEDED, rather than an incompatibility. The independent EWFS guard may remain active. Local patch is not distributed through this repository.

Edit scripts/Config.lua before packing to disable each fix. In game: `mfStatus`, `mfDisable RV_RETIRED_CORE`, `mfDisable RV_RETIRED_VISUAL`, `mfDisable RV_EWFS_RETIRED`, `mfDisable CP_PM_HANDOFF`. Disabling takes effect for this session; reload to apply config again. No live re-enable or forced hook repair.

See [project rules](docs/PROJECT.md), [Reifen audit](docs/fixes/REIFEN.md), [changelog](CHANGELOG.md). Build via Actions or `python3 tools/build.py`; run `lua5.4 tests/harness.lua` from repository root. Copy only the generated ZIP to the mods folder.

No open-source license has been selected yet; public visibility is not permission to reuse third-party code. 
