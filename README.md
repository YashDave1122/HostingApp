Hotspot Host Onboarding Questionnaire App

A Flutter application built as part of the Flutter Internship Assignment for 8Club, designed to help evaluate and onboard potential hotspot hosts through an engaging and functional questionnaire flow.

🚀 Features Implemented
1. Experience Type Selection Screen

Fetches experience data from API:
https://staging.chamberofsecrets.8club.co/v1/experiences?active=true

Displays experiences with image backgrounds.

Grayscale effect for unselected cards.

Multiple selection support.

Multi-line text field (max 250 chars).

Maintains selected experience IDs and text state.

Logs selected data on “Next” button click and navigates to the next screen.

2. Onboarding Question Screen

Multi-line text field (max 600 chars).

Audio recording with:

Live waveform visualization

Cancel while recording

Delete recorded audio

Video recording with:

Option to delete video

Hides recording buttons once audio/video is recorded.

Dynamic layout adjusts responsively (keyboard-aware).

💡 Brownie Points / Enhancements

State management using Riverpod (or BLoC / Provider).

API integration handled with Dio.

Smooth animations:

Card slide-up on selection.

Clean, modular folder structure:



🛠 Tech Stack

Flutter: 3.x

Dart: 3.x

State Management: Riverpod / Provider / BLoC

Networking: Dio

Media: Flutter Sound / Camera / Video Player

Animations: Implicit / Explicit Animations

⚙️ How to Run

Clone the repository

git clone https://github.com/YashDave1122/HotspotHostApp.git
cd HotspotHostApp


Install dependencies

flutter pub get


Run the app

flutter run
