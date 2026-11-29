# Runtime failure diagnosis and bounded startup fix

Minimal independent probes reproduced both environment failures without importing FastAPI or the app:

1. `asyncio.run()` hung during Python's `_fallback_socketpair` → `accept`, before entering a coroutine.
2. `socket.socketpair()` alone reproduced that hang.
3. A bounded local TCP probe identified **PermissionError / WinError 10013: socket access forbidden by access permissions**.
4. DNS resolution of `storage.googleapis.com` and `pub.dev` failed with **gaierror 11001**.

This establishes that local socket permission and dependency-host resolution are unavailable to the current execution environment. It does not establish a clinical issue or prove that all app code is correct. No firewall, proxy, DNS configuration, runtime security policy or global system settings were modified.

## Project changes

- `backend/preflight.py` bounds local socket operations and reports separate loopback/DNS failures as JSON. It does not attempt to bypass access controls.
- Backend startup checks loopback before uvicorn/asyncio, so it no longer enters an unexplained startup hang in this host.
- Explicit HTTP tests fail promptly during preflight with the specific permission error, rather than waiting indefinitely. These tests have **not passed**; their latest output is `verification/http-tests-after-preflight.txt`.
- Flutter setup checks dependency-host DNS before launching artifact downloads. The actual analyzer/build/widget tests still require downloadable official artifacts.
- `Complete-Local-Setup.cmd` / `scripts/Complete-Local-Setup.ps1` perform the complete local setup/test/web-build sequence in a normal authorized environment: preflight → backend dependencies → HTTP-inclusive tests → Flutter setup/analyzer/widget tests → release web build. They stop on failure and never label blocked steps successful. This full setup script was parsed but not executed successfully in the restricted host.

## Required external-state change

Use an execution environment that permits **local loopback TCP** and authorized access to the official Flutter/package hosts. The current code cannot grant those host permissions. The same prepared project can be verified from a normal PowerShell terminal with that access using `Complete-Local-Setup.cmd`. This is a user-executed setup option, not evidence of a completed run. Do not disable firewall/security settings indiscriminately.

After automated checks/build pass, launch the backend and Flutter app and perform the actual signup-to-report walkthrough. Desktop copying remains subject to the current filesystem grant. The 50% milestone must remain unsigned until the runtime and integration evidence exists.
