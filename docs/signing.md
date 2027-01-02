# Code Signing for Viora

Viora releases are signed with the self-signed certificate **`Viora Self-Signed`** (no Apple Developer ID / notarization).

## How In-App Updates Verify Releases

- `BundleSignature.identity` is `"Viora Self-Signed"`.
- Every release built by `.github/workflows/release.yml` produces:
  - `Viora-<version>-AppleSilicon.dmg`, `.dmg.sha256`, `.zip`
  - `Viora-<version>-Intel.dmg`, `.dmg.sha256`, `.zip`
- Before replacing the installed app, `UpdateInstaller` checks:
  1. The downloaded archive matches the SHA-256 digest (when present).
  2. The extracted `Viora.app` has a valid signature (`SecStaticCodeCheckValidity`).
  3. The candidate bundle's leaf certificate matches the running app's certificate.

## Required GitHub Actions Secrets

`.github/workflows/release.yml` fails immediately if any of these secrets are missing:

- `BUILD_CERTIFICATE_BASE64` — base64-encoded `.p12` containing the `Viora Self-Signed` certificate and private key.
- `P12_PASSWORD` — password protecting the `.p12` file.
- `KEYCHAIN_PASSWORD` — temporary keychain password created on the CI runner.

## Historical Note (`v1.3.2` → `v1.3.3`)

Earlier releases (`v1.3.1` / `v1.3.2`) were signed with `"Viora Self-Signed"` in CI while `BundleSignature.identity` still referenced `"Velvet Self-Signed"`. Upgrading to `v1.3.3` therefore opens the GitHub Releases page once; from `v1.3.3` onward, **Install and Relaunch** verifies and installs updates in place.

## Future Hardened Runtime Plan

`ENABLE_APP_SANDBOX` and `ENABLE_HARDENED_RUNTIME` remain `NO` in `project.yml` for self-signed builds. Before testing `ENABLE_HARDENED_RUNTIME: YES` with a Developer ID / notarized build, configure these minimum entitlements:

- `com.apple.security.cs.disable-library-validation`
- `com.apple.security.cs.allow-jit`
- `com.apple.security.cs.allow-unsigned-executable-memory`
- `com.apple.security.network.client`
- `com.apple.security.files.user-selected.read-write`

### Verification Commands (for Developer ID / Notarized Branch)

```sh
codesign --verify --deep --strict --options=runtime /Applications/Viora.app
spctl -a -vv --type execute /Applications/Viora.app
xcrun notarytool submit Viora-<version>-AppleSilicon.dmg --keychain-profile "notary" --wait
xcrun stapler staple Viora-<version>-AppleSilicon.dmg
```

Test matrix: smoke-test self-signed `v1.3.4` first, then validate Hardened Runtime on a separate Developer ID branch/tag.
