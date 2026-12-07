# Build Failures

Log of failed GitHub Actions runs for the AERA Recovery Clyra workflow
(`.github/workflows/build.yml`), with root causes and fixes.

> Format: oldest first (new entries appended at the bottom).

---

## Run 47886229963 — 2026-12-07 (22m 6s)

**Failed job:** `build` (single-job pipeline)

**Error:**
```
System.IO.IOException: No space left on device :
  '/home/runner/actions-runner/cached/2.338.2/_diag/Worker_20261207-180432-utc.log'
...
Unhandled exception. System.IO.IOException: No space left on device
```

**Root cause:** the full AOSP source sync (AERA manifest) exceeded the free
disk on the standard GitHub-hosted runner. The runner itself crashed writing
its diagnostic log once the filesystem was full.

**Fix:** commit after this run:
- Split the single job into three isolated jobs so a failure points at one
  stage: `kernel-image` → `build-recovery` → `verify-image`.
- `repo init --depth=1 --partial-clone --clone-filter=blob:none` to keep
  `.repo` minimal.
- Aggressive runner disk cleanup before syncing.
- `df -h` and `du -sh .repo .` logged after sync.
- `sync.log` / `build.log` uploaded even on failure, plus a failure summary
  in the job summary.

**Caveat:** standard GitHub-hosted runners have limited SSD space. If the
optimized sync still fills the disk, the build requires a larger runner or a
self-hosted runner.

---

## Run 47884476335 — 2026-12-07 (14s)

**Failed step:** `Install build dependencies`

**Error:** `apt-get install` could not locate packages that do not exist on
Ubuntu 24.04 (`libncurses5-dev`, `libwxgtk3.0-gtk3-dev`, `lib32*`).

**Fix:** install only packages that exist on the runner, with a per-package
availability check, and fetch the `repo` launcher directly when the apt
package is unavailable.
