# SafeNest — Transparent Child Safety & Parental Control App

SafeNest builds **two separate Android APKs** from one Flutter codebase so each phone gets its dedicated role:
1. **SafeNest Parent (`app-parent-release.apk`, `com.safenest.safenest_parental_control.parent`)** — Installed on the Parent's smartphone.
2. **SafeNest Child (`app-child-release.apk`, `com.safenest.safenest_parental_control.child`)** — Installed on the Child's smartphone with visible protection notification & real GPS/battery/network telemetry.

## Building & Downloading Both APKs via GitHub Actions
1. Create a GitHub repository (for example, `safenest-android`), then push this folder:
   ```powershell
   git branch -M main
   git remote add origin https://github.com/<your-username>/safenest-android.git
   git push -u origin main
   ```
2. Open the **Actions** tab on GitHub -> **Build Parent & Child Android APKs**.
3. Download both artifacts:
   - `safenest-parent-apk` -> `app-parent-release.apk` (for Parent phone)
   - `safenest-child-apk` -> `app-child-release.apk` (for Child phone)

## Connecting Both Phones Live
1. Host `backend/server.js` on any Node.js cloud host (Render, Railway, VPS) or run locally on the same Wi-Fi:
   ```powershell
   cd backend
   node server.js
   ```
2. On both Parent and Child apps, enter the **same 6-digit Family Pairing Code** and **Sync Server URL** during onboarding (or in Settings / Alerts -> Setup Sync).
3. On Child's phone, accept Location & Notification permissions so live GPS, battery %, network status, geofence alerts, SOS alarms, and remote ring work automatically.
