# Admin Guide: Security & Access Control

This app uses a whitelist system to ensure only authorized users can view or edit transaction data.

## 1. How to Whitelist a User
Since the app is private, new users must be added manually to the database.

### Firebase Console (Recommended)
1. Open the [Firebase Console](https://console.firebase.google.com/).
2. Locate your project: **`transaction-tracker-pooja`** (or your custom Firebase project ID).
3. Navigate to **Build** → **Firestore Database** → **Data**.
4. Locate (or create) the `authorized_users` collection.
5. Click **Add Document**.
6. Set the **Document ID** to the user's exact email (e.g., `partner@example.com`).
7. (Optional) Add a field `name` or `addedAt` for your reference.

## 2. Firestore Security Rules (Mandatory for Privacy)
To ensure **only** your whitelisted users can see the data, keep these rules active in **Firestore → Rules**.

> [!NOTE]
> These rules are the "lock on the door" that prevents the public from accessing your database. Without them, your data would be open to the internet.

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Checks the 'authorized_users' collection to verify the caller is whitelisted
    function isAuthorized() {
      return request.auth != null && 
             exists(/databases/$(database)/documents/authorized_users/$(request.auth.token.email));
    }
    // Only authorized users can read or write any data
    match /{collection}/{document} {
      allow read, write: if isAuthorized();
    }
  }
}
```

---

## 3. Google Sign-In Configuration & App Registration

To authenticate users via their Google Accounts, you must register the Android app in Firebase, enable the Google provider, and configure your debug signing fingerprint.

### A. Add Android App in Firebase Console
1. Open the [Firebase Console](https://console.firebase.google.com/).
2. Select your project: **`transaction-tracker-pooja`** (or your custom Firebase project ID).
3. In the project dashboard, click **Add App** (select **Android** icon).
4. Enter the registration details:
   - **Android Package Name**: `com.pooja.transaction_tracker`
   - **App Nickname**: `Transaction Tracker`
   - **Debug signing certificate SHA-1**: *Paste the debug SHA-1 signature generated from your local machine (see Section C below).*
5. Click **Register App**.
6. Download the `google-services.json` config file and place it in the project directory at:
   `android/app/google-services.json`
7. **Skip the SDK steps**: In the console UI, click **Next** on "Add Firebase SDK", click **Next** on "Run your app", and click **Continue to console**. *(The SDK is already fully configured in the source code).*

### B. Enable Google Sign-In Provider
1. In the Firebase Console left panel, navigate to **Build** → **Authentication** → **Sign-in method**.
2. Click **Add new provider** and select **Google**.
3. Toggle the **Enable** switch, select a **Project support email**, and click **Save**.

### C. How to Generate Fingerprints Locally
To generate your signing fingerprints:
1. From the project root, navigate to the `android` directory and run:
   ```bash
   ./gradlew signingReport
   ```
   *Note: If you get a "Unable to locate a Java Runtime" error, point the terminal to Android Studio's bundled JDK first:*
   ```bash
   export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
   ```
2. Locate the **`debug`** config variant block in the command output.
3. Copy the **`SHA1`** (and/or **`SHA256`**) signature values displayed there.
4. Save the SHA-1 fingerprint in the App settings under **Project Settings** → **General** → **Your apps** → **Android app** in the Firebase Console.



