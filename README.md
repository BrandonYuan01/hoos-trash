# HoosTrash

HoosTrash is a mobile app designed to reduce litter around the University of Virginia and the broader Charlottesville community. Users can log trash they pick up, earn XP to evolve collectible pets, and compete with friends on a leaderboard. Through GPS mapping, visual trash-log and trash-can pins, and built-in social tools, our app encourages users to clean up!

## Authors:

- Claire Kutner, kus8en
- Norah Lee, mbv7xs
- Brandon Yuan, shw3ht
- Gemma Yi Qi Zhou, gsm3cx

## Links to any builds of the app, including hosted websits, .APKs, etc...

https://github.com/uva-cs4971-f25/capstone-blue-7/actions/runs/20021590782/artifacts/4794911099

## Installation instructions

Clicking on the link above will download a .zip file with both the debug.apk (Android) and Runner.app (iOS).

### Android

Download and install the debug.apk on your Android device.

### iOS

iOS apps cannot be installed directly without proper signing. To run Runner.app, you must:

- be signed in with an Apple Certificate, or
- open the project on Xcode on macOS and run it on an iOS simulator, or
- connect an iPhone to a macOS device and run the build through Xcode.

### Running locally

Run the following instructions:
git clone https://github.com/uva-cs4971-f25/capstone-blue-7
cd flutter-app\hoostrash,
flutter pub get
flutter run

## User accounts for testing

We do not have a testing user account as we use Google Sign-In for authentication, so we tested with our personal Google accounts. However, any Google account may be used to test the app. Users can delete their profile at any time through the Profile page.

## Usage instructions

1. Sign in with your Google account.
2. Enable location access when prompted for map functionality.
3. Tap Log Trash to record trash collected (move pin if necessary).
4. Toggle between Your Logs and Friends Logs, or recenter to return to your current location.
5. Use the navigation bar to access the Leaderboard page, the Pet page and the Profile Page.
6. Tap on the Leaderboard page to see the global rankings and the friends-only rankings.
7. Tap on the Pet Page to view the pet you selected and check how many XP points are needed for the next evolution.
8. Tap on the Profile Page to view your log history, friends, and to edit your profile.
9. If you find a trash can not logged, add it using the Log Trash Can icon.

## List of sources used, including generative AI sources

Flutter Documentation, Firebase documentation, ChatGPT (used for debugging, map feature improvements, and small tweaks, after being reviewed and edited by developers).
