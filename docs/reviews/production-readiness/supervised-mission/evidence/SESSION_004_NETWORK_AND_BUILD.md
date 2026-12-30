# SESSION_004 network and build observations

Timestamp: 2026-12-29 07:33 Asia/Ho_Chi_Minh. These are workstation/local-QA observations; they do not establish production availability.

| Check | Result | Meaning |
| --- | --- | --- |
| `http://127.0.0.1:5174/health/ready` | HTTP 200 | Local QA Web proxy readiness responded. |
| `http://127.0.0.1:8002/health/ready` | HTTP 200 | Isolated local QA API readiness responded. |
| SSH `dev3@100.86.86.86` | Connection timed out | Remote server state could not be freshly checked from this workstation. |
| `https://metalift.s2w.click/health/live` | HTTP 000 / connection refused | Public live endpoint was unreachable from this workstation. |
| `https://metalift.s2w.click/health/ready` | HTTP 000 / connection refused | Public readiness endpoint was unreachable from this workstation. |
| `flutter analyze` | PASS | No issues found. |
| `flutter test` | PASS, 47/47 | Includes the Admin empty-template assignment regression. |
| Flutter Web debug build | PASS, 87.5 seconds | Built for local QA only. No production deployment. |

## Synthetic QA records

- Contract request: `536e54d2-ad6d-4bbd-b4d1-f72a427a5a90`
- Signing record: `b8db9e90-4d65-4163-b5ef-2d42ceb8efda`
- Created project: `aabd9844-a6e7-4429-8bb9-0c48b4ed69b4`
- Admin handover request: `0443ec4f-b7d3-4282-b6dc-de675c9ff95a`
- Technician account used for session-revocation verification: synthetic QA account, locked after the test; active session revocation count was 1. No login secret is recorded.

## Limits

The Admin browser assignment POST was not replayed against the rebuilt UI. A prior authenticated Admin tab still held an older in-memory build, while a fresh context did not have an Admin session. The widget regression covers the no-template behavior locally; technician receipt remains unverified. Android MetaLift actions were not performed. Production status is unverified and remains `NOT_READY`.
