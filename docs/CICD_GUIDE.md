# StudySpark CI/CD & GitHub Pages Guide

## Architecture
On every push to `main` (or manual `workflow_dispatch`), [.github/workflows/deploy-and-test.yml](file:///c:/Users/adari/OneDrive/Study%20Spark/.github/workflows/deploy-and-test.yml) executes:
1. Dart backend static analysis (`dart analyze`) & unit tests (`dart test`)
2. Flutter static analysis (`flutter analyze`), unit/widget tests (`flutter test`), and release Web build (`--base-href "/StudySparkAI/"`)
3. Deployment to **GitHub Pages** (`https://mopuriapurva.github.io/StudySparkAI/`)
4. Deployment verification (`automation/utils/verifyDeployment.js` confirming HTTP 200 and Flutter JS/manifest assets)
5. Live Selenium E2E testing (`automation/run.js` — 470+ test cases, plus `selenium-tests/tests/login-tests.js` — 315 test cases) strictly against `BASE_URL` (no hardcoded URLs, never localhost in CI)
6. Report generation under `Test Results/` (`Excel/`, `HTML/`, `Screenshots/`, `Logs/`, `JSON/`, `Summary/`)
7. Artifact upload (30-day retention) & GitHub Actions Step Summary publication

## Repository Configuration (GitHub Settings)
1. **GitHub Pages**:
   - Navigate to **Settings → Pages → Build and deployment → Source**
   - Select **GitHub Actions**
2. **Workflow Permissions**:
   - Navigate to **Settings → Actions → General → Workflow permissions**
   - Ensure **Read and write permissions** (or workflow `pages: write`, `id-token: write`) are enabled.
3. **Environment**:
   - The `github-pages` environment is created automatically on first deployment; verify `main` branch is allowed in deployment branch rules.
4. **Configurable Variables**:
   - `BASE_URL` defaults dynamically to `https://${{ github.repository_owner }}.github.io/${{ github.event.repository.name }}/` (`https://mopuriapurva.github.io/StudySparkAI/`).
   - Override `BASE_URL` via Repository Variables or `.env` for custom staging domains.

## Local Execution
```powershell
cd automation
$env:BASE_URL = "https://mopuriapurva.github.io/StudySparkAI/"
npm install
npm test
```
Or run the standalone web login suite:
```powershell
cd selenium-tests
$env:BASE_URL = "https://mopuriapurva.github.io/StudySparkAI/"
npm install
npm test
```
