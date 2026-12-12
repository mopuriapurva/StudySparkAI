# StudySpark CI/CD & Testing Troubleshooting Guide

## 1. GitHub Pages Returns 404 During Deployment Verification
- **Cause**: GitHub Pages CDN propagation can take 15–60 seconds after `actions/deploy-pages@v4`.
- **Fix**: The workflow retries `verifyDeployment.js` up to 12 times (10s interval). Verify **Settings → Pages → Source** is set to **GitHub Actions**.

## 2. Flutter Web Blank Screen on GitHub Pages Subpath
- **Cause**: Missing `--base-href "/<repo-name>/"` during `flutter build web`.
- **Fix**: Ensure `flutter build web --release --base-href "/${{ github.event.repository.name }}/"` is used (already configured in `.github/workflows/deploy-and-test.yml`).

## 3. Flutter Web Text Input `ElementClickInterceptedError`
- **Cause**: Flutter Web renders a disabled placeholder `<input disabled="">` inside `<flt-semantics>` before focus is triggered.
- **Fix**: Page objects click the `<flt-semantics>` container via `driver.actions().move({ origin: container }).click()` and send keys to `driver.switchTo().activeElement()` (`input:not([disabled])`).

## 4. `BASE_URL` Missing Error
- **Cause**: `automation/config/config.js` forbids hardcoded URLs.
- **Fix**: Set `BASE_URL=https://mopuriapurva.github.io/StudySparkAI/` before running `node run.js`.

## 5. Android APK Build Fails With `SocketTimeoutException`
- **Cause**: Windows Firewall / AV blocking `java.exe` outbound HTTPS connections or IPv6 routing timeout.
- **Fix**: Allow `java.exe` outbound HTTPS in Windows Defender Firewall / McAfee and keep `-Djava.net.preferIPv4Stack=true` in `android/gradle.properties`.
