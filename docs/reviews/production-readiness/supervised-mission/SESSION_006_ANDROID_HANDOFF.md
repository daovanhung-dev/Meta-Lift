# SESSION_006 — Android QA handoff for Project Owner

No APK installation was attempted in Session 006. The device previously returned `INSTALL_FAILED_USER_RESTRICTED`, and the package/data state is unverified.

## Fresh QA APK

- Local artifact: `mobile/build/app/outputs/flutter-apk/app-debug.apk`
- Build command: `flutter build apk --debug --dart-define=METALIFT_QA_API_BASE_URL=http://127.0.0.1:8002`
- Package: `com.metalift.metalift_mobile.qa` (QA suffix; separate from production package)
- Version: `1.0.2`, code `3`
- Debug signer SHA-256: `c6eebd815122428460498eb9b79bab368ec724ea283c44cecd8f4dcf49c7516f`
- APK SHA-256: `0c59cde9a538d21f921d813b61bb1b04b0e0a8a0b27b4a131f1642a9140057e1`
- Debug build config uses local QA API port 8002. The QA API readiness endpoint returned 200 when this artifact was prepared.

## Owner-controlled installation

Only after the Project Owner reviews and explicitly chooses to install, keep the phone connected by USB and establish the local QA port bridge:

```bash
adb -s 12b304f9 reverse tcp:8002 tcp:8002
curl -fsS http://127.0.0.1:8002/health/ready
adb -s 12b304f9 install -r mobile/build/app/outputs/flutter-apk/app-debug.apk
```

The last command is not authorized for Luna to run under ML-SUP-006. The Project Owner must handle any physical Android protection prompt and stop if Android rejects the operation. The package is currently absent from package queries; previous private data cannot be confirmed or promised preserved.

## Real-device E2E script after an approved install

1. Verify the QA package ID/version and that the loopback bridge reaches only the isolated local QA API.
2. Sign in through normal UI using only synthetic QA Admin, Sale, Technician and Customer accounts; do not use a different role to impersonate another.
3. Verify Admin assignment and Technician receipt, including an independent unassigned account deny case.
4. Continue a synthetic project through only supported business UI gates. Record the payment prerequisite as blocked until an approved synthetic Sale/Accounting flow satisfies it.
5. Exercise GLASS and MASONRY steps and applicable BM forms with synthetic information. Do not claim a real defect, measurement, inspection, signature, commissioning or construction observation.
6. Exercise chat send/receive and resource isolation, AI retry/timeout/fallback under QA endpoints, schedule/reminder cases through the approved QA clock mechanism, and notification tap/deep-link behavior if an isolated FCM setup exists.
7. Check offline/retry behavior and role/project isolation. Capture no real-person information or tokens.
8. Remove the temporary `adb reverse` port mapping after the test and verify normal device time/network settings were not changed.

