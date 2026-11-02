# Gemini Collaboration in Godsway Sackey Portfolio

This repository uses GitHub pull requests and automated validation for each development milestone. **Read and follow `AGENTS.md` and any more-local `AGENTS.md` before making or reviewing changes.** This file supplements those instructions; it does not override them.

- Work only in the scope of an assigned issue or pull request. Prefer a single small, testable phase over a broad rewrite.
- Start by inspecting the current code, contracts, tests, and deployment boundaries.
- Make code changes on a feature branch when explicitly asked; do not directly push to `main` or deploy to production without authorization.
- Verify structure, Flutter analysis/tests, TypeScript checks, and relevant security boundaries where available.
- Never add secrets, API keys, production endpoints, or untracked credentials.
- Preserve independent application boundaries (`church`, `store`, `qualicode`, `extract`), local data privacy, and security controls.
- For review comments, use `.gemini/styleguide.md`; prioritize real defects and cite specific lines, not superficial formatting preferences.

GitHub Actions CI in `.github/workflows/soos-ci.yml` runs with read-only repository permissions and does not deploy.
