# SPM mobile integration

## Runtime architecture

```mermaid
flowchart LR
    UI[Flutter screens] --> APP[Riverpod controllers and application services]
    APP --> REPO[Feature repositories and response models]
    REPO --> HTTP[Dio client]
    CONFIG[Selected API origin] --> HTTP
    TOKENS[Platform secure store: token per origin] --> HTTP
    HTTP --> API[Shared Node.js SPM API]
    API --> PG[(PostgreSQL)]
    API --> WORKERS[Execution, grading and AI assessment workers]
    API --> GIT[Gitea]
```

The deployed SPM-frontend backend is authoritative. Mobile does not connect directly to PostgreSQL, run a second grading server, or use the copied `backend/` and `frontend/` folders at runtime. Those folders remain historical development fixtures; changes to them do not deploy the shared service. Offline encrypted drafts are device state, not server records.

The integration was implemented against SPM-frontend staging commit `a9bed5611cf9138d125ac8c6a36d44b6aab9bcf2` (including PR #92). Backend migrations, authorization and worker configuration belong to SPM-frontend.

## Endpoint and session ownership

- The selected origin comes from the saved device setting, then `API_BASE_URL`, then emulator localhost for development.
- **Kết nối máy chủ** is available before login, from the account page and after failed session restoration. It probes `/api/health` using an unauthenticated client and requires `ok: true` and `service: spm-backend` before saving.
- Input accepts the origin or `/api`; query strings, embedded credentials and other base paths are rejected. Public servers require HTTPS. HTTP is allowed for localhost and valid private IPv4 addresses.
- Token storage keys include the exact server origin. Legacy unscoped tokens are not migrated. A request to another origin is rejected before credentials are attached; automatic redirects are disabled.
- Changing the server invalidates the API client and auth state and clears local drafts. A stored session is never transferred to the candidate server. `401` and account lock handling still invalidate the affected session; ordinary scoped `403` responses do not imply logout.

## CodePulse contracts

| Action | Request | Mobile behavior |
| --- | --- | --- |
| Save | `PATCH /api/codepulse/workspaces/:id` with `sourceCode`, `baseRevision` | Adopt the returned revision after successful persistence. Preserve the local draft and require explicit synchronization after `409 REVISION_CONFLICT`; never retry a conflicting write automatically. |
| Run | `POST /api/codepulse/workspaces/:id/execute` with source, `PUBLIC_TESTS`, stdin and base revision | Treat `202` as queued work. Poll `GET /api/codepulse/executions/:id` until `state=FINISHED`, with cancellation and a four-minute bound. Run does not save the editor or clear its local draft. |
| Official submit | `POST /api/codepulse/workspaces/:id/submissions` with pinned assignment version, immutable source and request key | Only enable official submission for a LAB workspace. Persist an encrypted request key before POST so an ambiguous network failure can be retried with the same payload. |
| Grading | `GET /api/codepulse/submissions/:id` | Show `PENDING`, `JUDGING`, `COMPLETED` and `INTERNAL_ERROR` explicitly. Read scores from `judgment`; a receipt is not a completed judgment. Reload submission history when reopening a workspace. |
| Student live draft | Live draft, heartbeat and leave endpoints under the workspace | Debounced ephemeral sharing starts with editing a LIVE LAB problem, uses one publisher ID, and releases its lease on pause/disposal. It does not save code or submit work. |
| Lecturer dashboard | `GET /api/codepulse/classrooms/:id/realtime-dashboard` | Use the canonical classroom identifier, server summary and email row identity. Apply text/alert filters to returned students. Poll while visible and in the foreground. |
| Lecturer live code | LAB live workspaces + authorized `GET /api/codepulse/workspaces/:id/live-draft` | Poll the same ephemeral store exposed by PR #92. Clear source on expiry, selection change, backgrounding, access loss or LAB closure. Do not show a cached draft as current live code. |
| Notifications | Issue notification list, case/group details and read endpoint | Load real server records. Persist a receipt only after the case content has rendered. For a group, include only the member whose inspection was opened successfully. Refresh after returning; do not mark all notices read optimistically. |

Source code and public test whitespace are preserved exactly. Role permissions and practice windows remain enforced by the server.

## Mobile scope

Login, courses, schedules, registrations and supported management screens continue using the existing API repositories. Lecturers can open **Theo dõi lớp và cảnh báo** from the CodePulse classroom tab. Lecturer/admin notifications open real issue evidence and snapshots. The new inspection view is read-only; management actions still use the existing web workflows.

TSSA's `/api/v1/*` service is absent from this deployed backend. Its unavailable/offline state remains explicit. Chat and the sample library are still clearly labeled local/demo features. This change does not claim full web feature parity, live-model diagnosis accuracy, or manual verification of two-student grouping.

The shared staging backend also returned `404 NOT_FOUND` for `GET /api/session-requests` during the 2026-12-05 manual check. Student request submission/history and lecturer/manager review therefore remain unavailable against staging, even though the historical backend fixture contains those routes. The mobile client keeps unsent requests as local drafts and reports the missing endpoint; adding the shared API route belongs in SPM-frontend.

## Android validation

Use the **Medium_Phone** AVD requested for UI review; identify it with `adb -s emulator-5554 emu avd name`. Run against the current shared API host, not the copied server snapshot.

```powershell
flutter analyze
flutter test
flutter run -d emulator-5554 --dart-define=API_BASE_URL=https://YOUR-CURRENT-SPM-HOST
```

If the app's accessibility tree exists but the emulator remains blank, inspect the emulator GPU renderer separately from API errors. A cold boot of the same AVD with `emulator -avd Medium_Phone -gpu swiftshader -no-snapshot-load -no-snapshot-save` preserves user data and selects a software guest renderer. Do not disable Impeller globally or claim the design was reviewed until the actual phone display renders correctly.

Verified on 2026-12-04: `flutter analyze --no-pub` reported no issues, all 122 unit/widget tests passed, and the opt-in Android integration smoke passed on `Medium_Phone` against the shared staging API. The smoke exercised the connection screen, student/lecturer login, student course search, lecturer classroom catalog, dashboard and notification reads. The normal app's login screen was also inspected from the actual Android display with the default Impeller renderer and SwiftShader. Official Save/Run/Submit writes, graded results and two-student grouping were not verified live in this run.
