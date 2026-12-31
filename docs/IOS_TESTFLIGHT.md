# Publishing **Kin** to TestFlight Without a Mac

You don't need a MacBook to build, sign, and send **Kin** to your iPhone (and family members) through **TestFlight**. Your repository includes a ready-to-use macOS GitHub Actions workflow at [`.github/workflows/ios-build.yml`](../.github/workflows/ios-build.yml).

## Step 1: Register Kin in Apple Developer & App Store Connect

1. **Find your Team ID**
   - Sign in at https://developer.apple.com/account → **Membership details** → copy your 10-character **Team ID**.
2. **Register your App ID (Bundle ID)**
   - Go to **Certificates, Identifiers & Profiles → Identifiers → `+` → App IDs → App**.
   - Use Bundle ID: `com.asialeann20.kin` (or your own unique reverse-domain ID like `com.yourname.kin`).
3. **Create the app in App Store Connect**
   - Sign in at https://appstoreconnect.apple.com → **Apps → `+` → New App**.
   - Platform: **iOS**
   - Name: **Kin** (or e.g. *Kin — Family Recipes* if "Kin" is taken)
   - Bundle ID: select the App ID you just created.
   - SKU: `kin-family-recipes-001`

## Step 2: Create an App Store Connect API Key

1. In **App Store Connect**, go to **Users and Access → Integrations → App Store Connect API → Team Keys → `+`**.
2. Name it `GitHub Actions` and give it **App Manager** (or **Developer**) access.
3. Copy your **Issuer ID** and **Key ID**.
4. **Download the `.p8` key file** *(Apple only lets you download it once — save it safely!)*.

## Step 3: Base64-Encode the `.p8` Key

Run one of these on your computer (never paste the private key into chat):

- **Windows (PowerShell):**
  ```powershell
  [Convert]::ToBase64String([IO.File]::ReadAllBytes("AuthKey_XXXXXXXXXX.p8")) | Set-Clipboard
  ```
- **Linux / WSL / Chromebook:**
  ```bash
  base64 -w 0 AuthKey_XXXXXXXXXX.p8
  ```

## Step 4: Add Secrets in GitHub

In your repo: **Settings → Secrets and variables → Actions → New repository secret**:

| Secret Name | Value |
| :--- | :--- |
| `APPLE_TEAM_ID` | Your 10-character Apple Team ID |
| `ASC_KEY_ID` | Your App Store Connect API Key ID |
| `ASC_ISSUER_ID` | Your App Store Connect Issuer ID |
| `ASC_PRIVATE_KEY_B64` | Base64 text of your `.p8` file |
| `IOS_BUNDLE_ID` *(optional)* | Override if you didn't use `com.asialeann20.kin` |
| `IOS_DIST_CERT_P12_B64` *(optional)* | Base64 of a `.p12` Distribution Certificate (prevents hitting Apple's 3-cert cap on repeated runs) |
| `IOS_DIST_CERT_PASSWORD` *(optional)* | Password for the `.p12` file above |

> **Tip:** To avoid hitting Apple's 3-distribution-certificate limit over time, you can create a `.p12` once using OpenSSL on Windows/Linux (generate a CSR → upload in **Certificates → `+` → Apple Distribution** → download `.cer` → convert to `.p12`) and save it as `IOS_DIST_CERT_P12_B64` + `IOS_DIST_CERT_PASSWORD`.

## Step 5: Ship to TestFlight!

1. Open **GitHub → Actions → `Build & Deploy iOS (Kin)` → Run workflow**.
2. Choose mode **`testflight`** and click **Run workflow**.
3. Wait ~8–12 minutes for GitHub's `macos-latest` runner to build, sign, and upload **Kin**.
4. Open **App Store Connect → Kin → TestFlight** (processing takes ~5 minutes).
5. Add yourself (and up to 100 family members by email!) under **Internal / External Testing**, install **TestFlight** on iPhone, and enjoy **Kin** as a real native iOS app!

> **Turnkey GUI alternative:** If you ever prefer a visual dashboard over GitHub Secrets, **Codemagic** includes 500 free macOS build minutes/month and connects straight to this GitHub repo + App Store Connect API key.
