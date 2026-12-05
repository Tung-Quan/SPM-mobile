# SPM Mobile

Flutter client for the shared SPM service. The authoritative backend and React web client live in [SPM-frontend](https://github.com/SPM-Specialized-Project/SPM-frontend). Mobile connects to that service over HTTP; PostgreSQL, grading workers, AI assessment and Gitea run on the server.

See [the mobile integration architecture](docs/architecture/mobile-api-integration.md) for endpoint configuration, session isolation, CodePulse contracts and validation boundaries.

## Project layout

- `lib/` — Flutter application.
- `backend/`, `frontend/` — historical imported snapshots for reference and existing local tests; these copies are not the deployed service or the mobile runtime.
- `docs/api/backend-routes.md` — historical snapshot contract. New CodePulse integration follows the shared SPM-frontend backend.

## Run locally

For a complete local server, start the backend from a current SPM-frontend checkout and use its database/deployment instructions. The imported server below is only useful for legacy fixtures:

```powershell
Set-Location .\backend
npm run dev
```

Start the web frontend from another terminal:

```powershell
Set-Location .\frontend
npm install
npm run dev
```

The Vite development server listens on port `3000` and proxies `/api` to `http://127.0.0.1:4000` by default. Override the target with `VITE_BACKEND_PROXY_TARGET`.

Run Flutter from the repository root:

```powershell
flutter run -d emulator-5554 --dart-define=API_BASE_URL=https://YOUR-CURRENT-SPM-HOST
```

The development default is `http://10.0.2.2:4000`. `API_BASE_URL` supplies the initial host for a build. On the login, account or session-recovery screen, open **Kết nối máy chủ**, enter the current host and select **Kiểm tra và lưu**. A saved host takes precedence on later launches. Both a host root and its `/api` form are accepted; repositories supply `/api` exactly once. Quick Tunnel addresses must be updated when the server tunnel changes; no temporary public host is compiled into source.

Existing unscoped tokens from old app versions are intentionally not reused. Log in again after upgrading; sessions are stored separately for each server origin.

## Current API scope

The imported backend serves the `/api/*` and `/api/codepulse/*` routes documented in [the route contract](docs/api/backend-routes.md). The Flutter TSSA feature currently calls `/api/v1/*`; those TSSA server routes are not part of this backend snapshot yet.
