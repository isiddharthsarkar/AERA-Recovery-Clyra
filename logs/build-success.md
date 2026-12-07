# Successful Builds

Log of successful GitHub Actions runs for the AERA Recovery Clyra workflows
(`.github/workflows/build.yml` and `.github/workflows/port.yml`).

> Format: oldest first (new entries appended at the bottom).

---

## Run 47899428747 - 2026-12-07 (36s)

- Workflow: `port.yml` (Port AERA Recovery to Clyra)
- Commit: `4dd21ea`
- Trigger: workflow_dispatch
- Run: https://github.com/isiddharthsarkar/AERA-Recovery-Clyra/actions/runs/47899428747
- Donor: POCO F6 (`peridot`) AERA R1.0 recovery
- Output: `AERA-R1.0-Clyra-Unified-recovery.img` (82 MiB, boot header v4,
  valid `ANDROID!` magic, within the 100 MiB recovery partition)
- Layout: ramdisk-only recovery (donor kernel=0); flash the Clyra-Flip
  AnyKernel zip to boot and the ported image to recovery
- Artifact: `AERA-R1.0-Clyra-Unified-ported-47899428747`
  (image + SHA256 + `port.log`)

---

## Run 47903655409 - 2026-12-07 (37s)

- Workflow: `port.yml` (Port AERA Recovery to Clyra)
- Commit: `55c44b9`
- Trigger: workflow_dispatch
- Run: https://github.com/isiddharthsarkar/AERA-Recovery-Clyra/actions/runs/47903655409
- Donor: POCO F6 (`peridot`) AERA R1.0 recovery
- Output: `AERA-Official-R1.0-RUAN-DIZI-v1.0.0-20261207-recovery.img`
  (82 MiB, boot header v4, within the 100 MiB recovery partition)
- Artifact: `AERA-Official-R1.0-RUAN-DIZI-v1.0.0-47903655409`
- Note: validates the AERA-Official-<build>-<device>-<version>-<date> naming.

---

See [build-failed.md](build-failed.md) for failure logs and root causes.
