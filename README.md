# BrassCoach AI

Flutter practice companion for brass players.

## Run the app

Install dependencies and start the app:

```sh
flutter pub get
flutter run
```

The welcome screen leads to Firebase email and password sign-in. New users can
create an account from the same screen. The app uses the Firebase project already
configured in `lib/firebase_options.dart`.

After signing in, players enter their name, instrument, experience level, and
practice goal before using the app. They can edit all four later in Profile.
Accounts missing any of these details are prompted to complete setup. No
instrument or piece is chosen for a new player.

Before running against Firebase, enable **Email/Password** in Firebase Console →
Authentication → Sign-in method and create a **Cloud Firestore** database.
Passwords are managed by Firebase Authentication and are never written to Firestore.

To sync imported audio, enable Cloud Storage for Firebase and create the default
bucket. Cloud Storage requires the Blaze billing plan. Deploy the included
per-user Firestore and Storage rules:

```sh
npm_config_cache=/private/tmp/brass_coach_npm_cache npx --yes firebase-tools login
npm_config_cache=/private/tmp/brass_coach_npm_cache npx --yes firebase-tools deploy --only firestore:rules,storage --project brass-coach
```

Personal details, the current piece and tempo, warm-up search and choice,
cool-down steps, appearance, metronome preferences, and the selected recording
are saved in the `users/{uid}` Firestore document. Sessions and recording
details are in its `sessions` and `recordings` subcollections. The included
Firestore and Storage rules restrict access to the signed-in user's own data
once deployed.

## Practice flow

Practice has separate Warm-up, Main practice, and Cool-down pages. Warm-up has
suggested exercises and search. Main practice has range, fluency, and music
sections. Choosing a Library piece sets the metronome to that piece's listed
tempo. The speed buttons adjust the click from 50% to 150% of the original BPM.

You can import an audio recording up to 25 MB to play it at the same chosen speed.
The file is uploaded to Cloud Storage and can be reopened from Your saved
recordings on another device; its name and storage path are saved in Firestore. Enter its
original BPM from the score to match the click; BPM detection from audio is not
implemented. Library cards contain piece names and tempo metadata, but no audio
files.

The standalone metronome and the music practice metronome share an optional
higher click on beat 1. The Accent beat 1 switch is saved with the player's
practice settings.
