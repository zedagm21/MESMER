# MESMER Coaching App

A mobile application for business coaches to manage enterprises, conduct assessments, schedule sessions, and track progress. Built with Flutter and Firebase.

## Features

- **Coach Management**: Supervisors can invite coaches via email. Coaches set their own password through a secure link.
- **Enterprise Management**: Add, edit, and reassign enterprises. Track key performance indicators.
- **Baseline Diagnosis**: Multi‑step assessment covering finance, marketing, HR, operations, and governance.
- **Coaching Sessions**: Schedule upcoming sessions, record notes, add evidence (photos/documents), and mark as completed.
- **Progress Tracking**: Visualize enterprise improvements over time (coming soon).
- **Role‑Based Access**: Supervisors have a dedicated dashboard to manage coaches and view aggregated data.
- **Soft Delete**: Preserve data integrity while hiding deleted records.
- **File Uploads**: Evidence files are stored in Cloudinary (no credit card required).

## Tech Stack

- Flutter (web & mobile)
- Firebase Authentication
- Cloud Firestore
- Cloudinary for file storage
- rxdart for reactive programming

## Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (version 3.24.0 or later)
- [Firebase CLI](https://firebase.google.com/docs/cli) (for index deployment)
- A Cloudinary account (free tier – sign up at [cloudinary.com](https://cloudinary.com))
- Git

## Setup Instructions

### 1. Clone the Repository

```bash
git clone https://github.com/your-username/mesmer-coaching.git
cd mesmer-coaching
2. Install Dependencies
bash
flutter pub get
3. Configure Firebase
a. Create a Firebase Project
Go to the Firebase Console and create a new project (e.g., mesmer-coaching).

Enable Authentication → Sign-in method → Email/Password.

Enable Firestore Database (start in test mode for development).

Enable Storage (optional, if you later switch from Cloudinary).

b. Add Your Apps
Web: Click "Add app" → Web, register your app, and copy the Firebase configuration. You'll need this for firebase_options.dart.

Android (optional): Follow the steps in the Firebase console to add an Android app and download google-services.json. Place it in android/app/.

iOS (optional): Similar steps for iOS.

c. Generate Firebase Options
Run the FlutterFire CLI to generate firebase_options.dart:

bash
dart pub global activate flutterfire_cli
flutterfire configure --project=your-firebase-project-id
Select the platforms you want to support (web, android, etc.). This will create/update firebase_options.dart.

4. Configure Cloudinary
Create a free account at Cloudinary.

From your dashboard, copy your Cloud Name.

Go to Settings → Upload and create an unsigned upload preset named sessions. (You can name it anything, but the code expects sessions.)

In lib/screens/coaching_session_form.dart, replace the cloud name with yours:

dart
_cloudinary = CloudinaryPublic('your-cloud-name', 'sessions', cache: false);
5. Set Up Firestore Indexes
Some queries require composite indexes. The required indexes are defined in firestore.indexes.json. Deploy them with:

bash
firebase deploy --only firestore:indexes
If you see a prompt about deleting extra indexes, answer N (No) to keep existing ones.

6. Create a Supervisor Account
Manually create a user in Firebase Authentication (Console → Authentication → Add user). Use an email and a temporary password.

In Firestore, create a document in the coaches collection with the same UID, and set the fields as follows:

json
{
  "fullName": "Supervisor Name",
  "email": "supervisor@example.com",
  "phone": "+1234567890",
  "nationalId": "SUP12345",
  "educationLevel": "Master",
  "fieldOfStudy": "Management",
  "yearsOfExperience": 10,
  "hasCertification": false,
  "region": "Central",
  "zone": "HQ",
  "accountStatus": "Active",
  "assignedSupervisor": "Self",
  "role": "supervisor",
  "canCreateEnterprises": true,
  "createdAt": Timestamp.now(),
  "updatedAt": Timestamp.now()
}
7. Run the App
Web
bash
flutter run -d chrome
Android
Start an emulator or connect a device.

bash
flutter run
Important Notes
Invitation Flow: When a supervisor registers a coach, Firebase sends a password reset email. The coach must click the link to set their password – no public sign‑up.

Indexes: After deploying indexes, wait a few minutes for them to build. The app will show index errors until they are ready.

File Uploads: Evidence is uploaded to Cloudinary; URLs are stored in Firestore. Cloudinary's free tier offers 25 GB storage.

Permissions: Coaches have a canCreateEnterprises flag. Supervisors can toggle it from the coach detail dialog.

Troubleshooting
Firestore Index Errors: If you see an error with a link, click it to create the missing index.

Stream Errors: Open the browser console (F12) to see detailed error messages.

Login Issues: Ensure the coach's accountStatus is 'Active'. Deactivated coaches cannot log in.

Contributing
Pull requests are welcome. For major changes, please open an issue first to discuss what you would like to change.

License
MIT

```
