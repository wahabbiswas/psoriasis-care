# সোরিয়াসিস সহায়িকা (Psoriasis Care)

একটি সম্পূর্ণ অফলাইন বাংলা ফ্লাটার (Flutter) অ্যান্ড্রয়েড অ্যাপ — যা সোরিয়াসিসে আক্রান্ত ব্যক্তিদের প্রতিদিনের লক্ষণ, ছবি, ট্রিগার, ওষুধের রিমাইন্ডার ও প্রেসক্রিপশন নিরাপদে নিজেদের ফোনেই সংরক্ষণ করতে সাহায্য করে।

## প্রধান বৈশিষ্ট্যসমূহ

- **দৈনিক লক্ষণ ট্র্যাকার (Daily Symptom Tracker):** চুলকানি, লালচে ভাব, আঁশ ওঠা, ব্যথা, ঘুমের মান ও মানসিক চাপ (০–১০ স্কেল), আক্রান্ত স্থান ও ইন্টারেক্টিভ গ্রাফ।
- **ছবি অগ্রগতি জার্নাল (Photo Progress Journal):** ক্যামেরা বা গ্যালারি থেকে শরীরের অংশ অনুযায়ী অফলাইন ছবি সংরক্ষণ এবং পাশাপাশি **আগে ও পরের তুলনা**।
- **ট্রিগার ডায়েরি (Trigger Diary):** খাবার, আবহাওয়া, মানসিক চাপ ও অন্যান্য ফ্লেয়ার-আপ কারণ নথিভুক্তি ও শীর্ষ ট্রিগার বিশ্লেষণ।
- **ওষুধের রিমাইন্ডার (Medication Reminders):** প্রতিদিন বা নির্দিষ্ট দিনগুলোতে অফলাইন লোকাল নোটিফিকেশন অ্যালার্ম।
- **প্রেসক্রিপশন ভল্ট (Prescription Vault):** চিকিৎসকের প্রেসক্রিপশন, হাসপাতাল ও পরবর্তী ভিজিটের তারিখ নিরাপদ অফলাইন স্টোরেজে সংরক্ষণ ও সার্চ।
- **পিডিএফ রিপোর্ট এক্সপোর্ট (PDF Export):** বান্ডেল করা অফলাইন `HindSiliguri` ফন্ট ও Flutter HarfBuzz টেক্সট ইঞ্জিন ব্যবহার করে সঠিক বাংলা যুক্তাক্ষরসহ চার্ট, সারণি ও ছবিসহ A4 PDF তৈরি, প্রিন্ট ও শেয়ার।
- **সোরিয়াসিস যত্ন নির্দেশিকা (Care Guide):** বাংলাদেশের আবহাওয়া ও জীবনযাপন অনুযায়ী বাংলা নির্দেশিকা, ভুল ধারণা বনাম সঠিক তথ্য ও জরুরি সতর্কতামূলক লক্ষণ।
- **চিকিৎসাগত সতর্কবার্তা (Medical Disclaimer):** প্রথমবার ব্যবহারে সম্মতি স্ক্রিন এবং অ্যাপের ভেতর সবসময় প্রবেশযোগ্য সতর্কবার্তা।

- **ঐচ্ছিক Gmail ও Google Drive ব্যাকআপ/রিস্টোর (Zero-Server-Cost):** কোনো Firebase বা পেইড সার্ভার ছাড়াই `google_sign_in` ও Google Drive API (`appDataFolder`) ব্যবহার করে লক্ষণ, ট্রিগার, ওষুধ, প্রোফাইল ও কম্প্রেসড ছবি (Photo Journal ও Prescription Vault) নিজস্ব গোপন Google Drive ফোল্ডারে ব্যাকআপ ও রিস্টোর। লগইন ছাড়াই অ্যাপ সম্পূর্ণ অফলাইনে ব্যবহার করা যায়।

## প্রযুক্তি ও অফলাইন স্টোরেজ

- **Framework:** Flutter `3.27.4` (Dart `3.6.x`)
- **Offline Storage:**
  - `sqflite` (SQLite) — লক্ষণ, ছবি মেটাডেটা, ট্রিগার, ওষুধ ও প্রেসক্রিপশন
  - `hive_flutter` (Hive) — ব্যবহারকারীর প্রোফাইল, নোটিফিকেশন সেটিংস, ব্যাকআপ মেটাডেটা ও ডিসক্লেইমার সম্মতি
- **Optional Cloud Backup (Free / No Backend):** `google_sign_in`, `googleapis` (`drive/v3.dart`, `appDataFolder` scope), `http`, `archive`, `image`
- **Offline Bengali Font:** `assets/fonts/HindSiliguri-{Regular,Medium,SemiBold,Bold}.ttf` (OFL লাইসেন্স)
- **Notifications:** `flutter_local_notifications` + `timezone` + `flutter_timezone`
- **Charts & PDF:** `fl_chart`, `pdf`, `printing`, `share_plus`

## বিনামূল্যে Google Drive ব্যাকআপ সেটআপ (Firebase ছাড়াই)

ব্যাকআপ/রিস্টোর চালু করতে Google Cloud Console (ফ্রি)-এ নিচের কাজগুলো এককালীন করতে হবে:
1. একটি ফ্রি প্রজেক্ট তৈরি করে **Google Drive API** চালু করুন।
2. **OAuth consent screen** সেটআপ করুন এবং স্কোপ হিসেবে `https://www.googleapis.com/auth/drive.appdata` যুক্ত করুন।
3. **Credentials → Create Credentials → OAuth client ID → Android** বেছে নিন:
   - Package name: `com.wahabbiswas.psoriasiscare`
   - SHA-1 fingerprint: আপনার debug/release keystore-এর SHA-1 দিন (`keytool -list -v -keystore <keystore> -alias <alias>`)।

## APK বিল্ড (GitHub Actions)

`main` ব্রাঞ্চে যেকোনো push হলে `.github/workflows/build_apk.yml` স্বয়ংক্রিয়ভাবে `flutter pub get`, `flutter analyze`, এবং `flutter build apk --release` চালিয়ে `psoriasis-care-release-apk` নামে ডাউনলোডযোগ্য APK আর্টিফ্যাক্ট তৈরি করে। পাশাপাশি প্রতিটি বিল্ডের শেষে কোনো পাসওয়ার্ড বা সিক্রেট প্রকাশ না করেই `app-release.apk`-এর পাবলিক সাইনিং সার্টিফিকেটের **SHA-1** ও **SHA-256** ফিঙ্গারপ্রিন্ট লগে এবং GitHub Actions **Summary** পেজে প্রিন্ট করে।

### স্থায়ী Release Keystore সেটআপ (GitHub Secrets — একই SHA-1 ধরে রাখার জন্য)

বর্তমানে `android/app/build.gradle`-এ `buildTypes.release`-এর জন্য `signingConfigs.debug` ব্যবহৃত হচ্ছে। তাই GitHub Actions-এর প্রতিটি নতুন রানারে অস্থায়ী debug keystore তৈরি হয় এবং **SHA-1 ফিঙ্গারপ্রিন্ট প্রতিবার পরিবর্তিত হয়** — ফলে Google Sign-In সঠিকভাবে কাজ করে না।

ভবিষ্যতের সব বিল্ডে একই SHA-1 ধরে রাখতে একবারের জন্য নিচের ধাপগুলো অনুসরণ করুন:

1. **নিজের কম্পিউটারে একটি স্থায়ী Release Keystore তৈরি করুন:**
   ```bash
   keytool -genkey -v -keystore upload-keystore.jks \
     -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
   > **সতর্কতা:** `.jks`/`.keystore` ফাইল ও `android/key.properties` কখনো Git-এ commit করবেন না (এগুলো `.gitignore`-এ আগে থেকেই বাদ দেওয়া আছে)।

2. **Keystore-কে Base64 টেক্সটে রূপান্তর করুন:**
   - Linux/macOS:
     ```bash
     base64 -w 0 upload-keystore.jks
     ```
     (macOS-এ `-w 0`-এর বদলে `base64 -i upload-keystore.jks | tr -d '\n'`)
   - Windows (PowerShell):
     ```powershell
     [Convert]::ToBase64String([IO.File]::ReadAllBytes("upload-keystore.jks"))
     ```

3. **GitHub Repository Secrets যুক্ত করুন** (`Settings → Secrets and variables → Actions → New repository secret`):
   | Secret Name | মান |
   | --- | --- |
   | `ANDROID_KEYSTORE_BASE64` | ধাপ ২-এর Base64 স্ট্রিং |
   | `ANDROID_KEYSTORE_PASSWORD` | Keystore-এর store password |
   | `ANDROID_KEY_ALIAS` | Key alias (যেমন: `upload`) |
   | `ANDROID_KEY_PASSWORD` | Key-এর নিজস্ব password |

4. **`android/app/build.gradle`-এ Release Signing কনফিগার করুন:**
   `android {` ব্লকের আগে `key.properties` লোড করুন এবং `signingConfigs.release` যোগ করুন (ফাইল না থাকলে লোকাল বিল্ডে নিরাপদভাবে debug signing ব্যবহার করবে):
   ```groovy
   def keystoreProperties = new Properties()
   def keystorePropertiesFile = rootProject.file("key.properties")
   if (keystorePropertiesFile.exists()) {
       keystorePropertiesFile.withInputStream { keystoreProperties.load(it) }
   }
   ```
   এবং `android { ... }` ব্লকের ভেতরে:
   ```groovy
   signingConfigs {
       release {
           if (keystorePropertiesFile.exists()) {
               keyAlias keystoreProperties['keyAlias']
               keyPassword keystoreProperties['keyPassword']
               storeFile file(keystoreProperties['storeFile'])
               storePassword keystoreProperties['storePassword']
           }
       }
   }

   buildTypes {
       release {
           signingConfig = keystorePropertiesFile.exists()
               ? signingConfigs.release
               : signingConfigs.debug
           ...
       }
   }
   ```

5. **`.github/workflows/build_apk.yml`-এ বিল্ডের আগে Secret থেকে Keystore ডিকোড করার ধাপ যোগ করুন:**
   *(নোট: GitHub Actions-এ `if:` এক্সপ্রেশনে সরাসরি `secrets` ব্যবহার করা যায় না; তাই `env`-এর মাধ্যমে শেল স্ক্রিপ্টের ভেতরে চেক করুন।)*
   ```yaml
      - name: Configure release signing keystore
        env:
          ANDROID_KEYSTORE_BASE64: ${{ secrets.ANDROID_KEYSTORE_BASE64 }}
          ANDROID_KEYSTORE_PASSWORD: ${{ secrets.ANDROID_KEYSTORE_PASSWORD }}
          ANDROID_KEY_ALIAS: ${{ secrets.ANDROID_KEY_ALIAS }}
          ANDROID_KEY_PASSWORD: ${{ secrets.ANDROID_KEY_PASSWORD }}
        run: |
          if [ -z "$ANDROID_KEYSTORE_BASE64" ]; then
            echo "No release keystore secrets set; falling back to debug signing."
            exit 0
          fi
          printf '%s' "$ANDROID_KEYSTORE_BASE64" | base64 --decode > android/app/upload-keystore.jks
          cat <<EOF > android/key.properties
          storePassword=$ANDROID_KEYSTORE_PASSWORD
          keyPassword=$ANDROID_KEY_PASSWORD
          keyAlias=$ANDROID_KEY_ALIAS
          storeFile=upload-keystore.jks
          EOF
   ```
   *(নোট: `upload-keystore.jks` ফাইলটি `android/app/`-এ থাকায় `storeFile=upload-keystore.jks` লিখলে Gradle সঠিকভাবে খুঁজে পাবে।)*

6. **স্থায়ী SHA-1 Google Cloud Console-এ যুক্ত করুন:**
   নতুন workflow run সম্পন্ন হলে **Summary → APK Signing Certificate** থেকে স্থায়ী `SHA-1` কপি করে Google Cloud Console → **Credentials → OAuth client ID (Android)**-এ Package name `com.wahabbiswas.psoriasiscare`-এর সাথে বসিয়ে দিন।

> **সতর্কতা:** এই অ্যাপটি শুধুমাত্র ব্যক্তিগত পর্যবেক্ষণ ও তথ্য সংরক্ষণের জন্য তৈরি; এটি পেশাদার চিকিৎসকের রোগ নির্ণয় বা প্রেসক্রিপশনের বিকল্প নয়।