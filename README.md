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

## ঐচ্ছিক Firebase Auth ও Cloud Firestore (অ্যাডমিন সরাসরি টিপস প্রকাশ)

অ্যাপটি Firebase ছাড়াই **সম্পূর্ণ অফলাইনে** (GitHub `public/tips.json` + Hive ক্যাশসহ) কাজ করে। অ্যাডমিন সরাসরি অ্যাপ থেকে **"সবার টিপস"** প্রকাশ, সম্পাদনা ও মুছতে চাইলে (ফ্রি Spark প্ল্যানেই):

1. Firebase Console-এ একটি প্রজেক্ট তৈরি করে **Authentication → Email/Password** ও **Cloud Firestore** চালু করুন।
2. রিপোজিটরির [`firestore.rules`](firestore.rules) ফাইলটি **Firestore Database → Rules**-এ পেস্ট করে পাবলিশ করুন (অথবা `firebase deploy --only firestore:rules`):
   - `/public_tips/{tipId}`: সবাই পড়তে পারবে (`allow read: if true;`), কিন্তু শুধু অনুমোদিত অ্যাডমিন লিখতে/সম্পাদনা/মুছতে পারবে।
   - `/admins/{uid}`: ব্যবহারকারী শুধু নিজের এন্ট্রি দেখতে পারবে; লেখা সম্পূর্ণ বন্ধ (`allow write: if false;`) — কেবল Console/Admin SDK থেকে পরিচালনা করা যাবে।
3. **অ্যাডমিন অনুমতি দিন** (যেকোনো একটি পদ্ধতি):
   - Firestore-এ `/admins/<ADMIN_UID>` ডকুমেন্ট তৈরি করে `{ "active": true }` সেট করুন, অথবা
   - Admin SDK দিয়ে Auth custom claim `{ "admin": true }` সেট করুন।
4. **কোনো গোপন কী Git-এ কমিট করবেন না:**
   - GitHub **Settings → Secrets and variables → Actions**-এ (Repository **Secrets** অথবা **Variables** হিসেবে) ঐচ্ছিক `FIREBASE_API_KEY`, `FIREBASE_APP_ID`, `FIREBASE_MESSAGING_SENDER_ID`, `FIREBASE_PROJECT_ID`, ও (ঐচ্ছিক) `FIREBASE_STORAGE_BUCKET` যোগ করলে `.github/workflows/build_apk.yml` স্বয়ংক্রিয়ভাবে `--dart-define` হিসেবে বিল্ডে যুক্ত করবে। কোনো কী ফাঁকা থাকলে ইন-অ্যাপ **অ্যাডমিন লগইন** ডায়ালগে ঠিক কোন `FIREBASE_*` কীগুলো ফাঁকা তা পরিষ্কারভাবে দেখানো হবে।
   - লোকাল বিল্ডের জন্য `.gitignore`-কৃত `android/app/google-services.json` রাখলেও `android/app/build.gradle` শর্তসাপেক্ষে `google-services` প্লাগইন চালু করবে।

## APK বিল্ড (GitHub Actions)

`main` ব্রাঞ্চে যেকোনো push হলে `.github/workflows/build_apk.yml` স্বয়ংক্রিয়ভাবে `flutter pub get`, `flutter analyze`, এবং `flutter build apk --release` চালিয়ে `psoriasis-care-release-apk` নামে ডাউনলোডযোগ্য APK আর্টিফ্যাক্ট তৈরি করে। পাশাপাশি প্রতিটি বিল্ডের শেষে কোনো পাসওয়ার্ড বা সিক্রেট প্রকাশ না করেই `app-release.apk`-এর পাবলিক সাইনিং সার্টিফিকেটের **SHA-1** ও **SHA-256** ফিঙ্গারপ্রিন্ট লগে এবং GitHub Actions **Summary** পেজে প্রিন্ট করে।

### স্থায়ী Release Keystore সেটআপ (GitHub Secrets — একই SHA-1 ধরে রাখার জন্য)

`android/app/build.gradle` ও `.github/workflows/build_apk.yml` এখন নিচের ৪টি GitHub Secrets ব্যবহার করে APK সাইন করে। কোনো সিক্রেট না থাকলে CI নিরাপদভাবে `::error::` দেখিয়ে থেমে যায় (debug fallback নেই) এবং কোনো keystore ফাইল বা পাসওয়ার্ড রিপোজিটরিতে/লগে রাখা হয় না।

একবারের জন্য নিচের ধাপগুলো অনুসরণ করুন:

1. **নিজের কম্পিউটারে একটি স্থায়ী Release Keystore তৈরি করুন:**
   ```bash
   keytool -genkeypair -v -storetype PKCS12 \
     -keystore psoriasis-care-release.jks \
     -alias psoriasis_care \
     -keyalg RSA -keysize 2048 -validity 10000
   ```
   > **সতর্কতা:** `.jks`/`.keystore` ফাইল ও পাসওয়ার্ড নিরাপদ জায়গায় ব্যাকআপ রাখুন — কখনো Git-এ commit করবেন না (এগুলো `.gitignore`-এ আগে থেকেই বাদ দেওয়া আছে)। Keystore হারালে ভবিষ্যতে একই অ্যাপে আপডেট ইনস্টল বা একই SHA-1 পাওয়া যাবে না।

2. **Keystore-কে Base64 টেক্সটে রূপান্তর করুন:**
   - Linux:
     ```bash
     base64 -w 0 psoriasis-care-release.jks
     ```
   - macOS:
     ```bash
     base64 -i psoriasis-care-release.jks | tr -d '\n'
     ```
   - Windows (PowerShell):
     ```powershell
     [Convert]::ToBase64String([IO.File]::ReadAllBytes("psoriasis-care-release.jks"))
     ```

3. **GitHub Repository Secrets যুক্ত করুন** (`Settings → Secrets and variables → Actions → New repository secret`):
   | Secret Name | মান |
   | --- | --- |
   | `RELEASE_KEYSTORE_BASE64` | ধাপ ২-এর এক-লাইনের Base64 স্ট্রিং |
   | `RELEASE_STORE_PASSWORD` | Keystore-এর store password |
   | `RELEASE_KEY_ALIAS` | Key alias (যেমন: `psoriasis_care`) |
   | `RELEASE_KEY_PASSWORD` | Key-এর password (PKCS12-এ সাধারণত store password-এর সমান) |

4. **কীভাবে CI কাজ করে:**
   - `Build release APK` ধাপটি রান চলাকালীন `RELEASE_KEYSTORE_BASE64` ডিকোড করে `$RUNNER_TEMP`-এ `chmod 600` পারমিশনসহ টেম্পোরারি `.jks` ফাইল তৈরি করে এবং `trap` দিয়ে ধাপ শেষে (সফল বা ব্যর্থ যাই হোক) স্বয়ংক্রিয়ভাবে মুছে ফেলে।
   - `android/app/build.gradle` সরাসরি `RELEASE_KEYSTORE_PATH`, `RELEASE_STORE_PASSWORD`, `RELEASE_KEY_ALIAS`, ও `RELEASE_KEY_PASSWORD` এনভায়রনমেন্ট ভেরিয়েবল পড়ে সাইন করে (`applicationId`: `com.wahabbiswas.psoriasiscare`)।
   - লোকাল বিল্ডের জন্য চাইলে `.gitignore`-কৃত `android/key.properties` ফাইলেও `storeFile`, `storePassword`, `keyAlias`, `keyPassword` রেখে সাইন করা যাবে।

5. **স্থায়ী SHA-1 ও SHA-256 Google Cloud Console-এ যুক্ত করুন:**
   সিক্রেটগুলো যোগ করে workflow রি-রান করলে **Summary → APK Signing Certificate** থেকে নতুন release সার্টিফিকেটের ২০-বাইট `SHA-1` (ও `SHA-256`) কপি করে Google Cloud Console → **Credentials → OAuth client ID (Android)**-এ Package name `com.wahabbiswas.psoriasiscare`-এর সাথে বসিয়ে দিন।

> **সতর্কতা:** এই অ্যাপটি শুধুমাত্র ব্যক্তিগত পর্যবেক্ষণ ও তথ্য সংরক্ষণের জন্য তৈরি; এটি পেশাদার চিকিৎসকের রোগ নির্ণয় বা প্রেসক্রিপশনের বিকল্প নয়।