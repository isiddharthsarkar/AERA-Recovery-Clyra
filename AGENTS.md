# AGENTS.md

Instructions for AI agents working in this repository.

## Building

- Do **not** dispatch the port workflow (`.github/workflows/port.yml`) unless the
  user explicitly asks to build the recovery. Many requests are only repo fixes:
  fix, commit and push those without starting a build.
- When a build is requested, dispatch it with the release version input and
  watch it to completion:
  ```bash
  gh workflow run port.yml \
    -f donor_zip_url="https://aera-recovery.com/downloads/042762c9-5e8f-4ee8-bde0-99b836e94155" \
    -f release_version="vX.Y.Z"
  gh run watch <run-id> --exit-status
  ```

## Repo conventions

- Work on `main`: commit and push every change there.
- Bump the release version for each new build; never reuse an existing release
  tag (v1.0.0 and v1.0.1 already exist).
- Never commit prebuilt binaries (`prebuilt/kernel`, modules, firmware) - they
  are staged by `scripts/fetch-prebuilts.sh` and ignored by `.gitignore`.
- Keep `logs.md` updated with the root cause whenever a build or workflow fails.
- Validate before pushing: `scripts/check-tree.sh` must pass.
