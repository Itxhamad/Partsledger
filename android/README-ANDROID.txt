PARTSLEDGER FOR ANDROID
=======================
This is the same app as on the PC, made for phones (bottom menu, full-width windows,
camera/gallery for scanning invoices). It installs like an app and works offline.

HOW TO INSTALL (about 5 minutes, needs internet once)
An Android app like this must be put on a web address (HTTPS) first. The app code is
public-safe: your shop data is NEVER uploaded - it stays on your phone.

1. Put this folder online with any free static host, for example:
   - Netlify Drop: open app.netlify.com/drop and drag the whole "PartsLedger-Android"
     folder onto the page. You get an address like https://something.netlify.app
   - or GitHub Pages / Cloudflare Pages (upload these files as a new site).
2. On your Android phone open that address in Chrome.
3. Tap the menu (three dots) > "Install app" (or "Add to Home screen").
4. Open "PartsLedger" from your home screen. Create your shop once - after that it
   opens straight into your data every time.

MAKING A REAL .APK  (recommended way: PWABuilder, no coding)
   1. Put the app online first (steps above) and check it installs from Chrome.
   2. Open pwabuilder.com, paste your web address and press Start. It should show that the
      manifest and service worker are fine.
   3. Press "Package for stores" > Android. Choose a package ID (for example
      com.yourname.shopmanager), the app name and version 1. Leave the signing key on
      "create new", then press Generate and download the zip.
   4. In that zip you get: a signed .apk (install this on phones), a .aab (only needed for
      Google Play), signing.keystore + signing-key-info.txt (KEEP THESE SAFE - you need them
      for every future update) and assetlinks.json.
   5. Put assetlinks.json on your site at  your-address/.well-known/assetlinks.json
      (make a folder named ".well-known" next to index.html, put the file inside, upload the
      site again; keep the ".nojekyll" file if you use GitHub Pages). Without this file the
      app shows a browser address bar at the top.
   6. Copy the .apk to your phone, open it, allow "install unknown apps" when asked, tap
      Install. If Play Protect warns about an unknown developer, choose "Install anyway".
   The .apk simply opens your web address full-screen, so web updates reach the phones
   automatically; you only need a new .apk if you change the name or icons.
   Google Play needs a one-time developer account fee and a privacy policy page.

YOUR DATA (important)
   - Data is saved automatically inside the app on your phone.
   - Clearing Chrome/app data or uninstalling the app ERASES it.
   - Back up regularly: Settings > Data & AI > Export File (saves shop_data.json to your
     phone; copy it to Google Drive, email it to yourself, etc.).
   - To restore or move to another phone: open the app, "Open your existing data file",
     choose shop_data.json.
   - Settings > Data & AI > AI scanner: paste your AI key there to read invoice photos.
     The key stays on this phone only.

UPDATING THE APP LATER
   Replace index.html online, and change the version number in sw.js
   (const V = 'partsledger-v1' -> 'v2') so phones pick up the new version.
