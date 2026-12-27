# NitroChat

A bright, fast messaging app — as a native iPhone app (SwiftUI) and as a standalone web app that runs entirely in the browser.

Everything is on-device: no servers, no accounts on external services, no API keys. Conversations, photos and voice messages are stored locally (on the iPhone in the app's Documents folder, in the browser in `localStorage`).

## iPhone app

- Open `Chat.xcodeproj` in Xcode or run it with FreeMilk's Run button.
- Features: chats with on-device replies, search, pinned chats, unread badges, reactions, editing and deleting messages, sending photos, voice messages, chat info (rename, avatar color, clear messages), onboarding with name and accent color, light and dark mode.

## Web app (`docs/`)

A zero-dependency single-page app (plain HTML/CSS/JS) with its own local accounts:

- Create an account with a username and password (hashed with SHA-256 and a salt, stored only in this browser's `localStorage`).
- Each account has its own conversations, accent color and settings.
- Text messages with on-device replies, reactions, edit/delete, photo messages (compressed in-browser), voice messages (MediaRecorder), pinned chats, search, unread badges, chat info and settings.

### Live site

The web app is live at **https://amoore180.github.io/NitroChat/** (it is published from the `amoore180.github.io` repository, in its `NitroChat/` folder).

To update it, copy the files in `docs/` into `NitroChat/` of the `amoore180.github.io` repository and push.

To serve the `docs` folder locally instead, run `python3 -m http.server -d docs` and open `http://localhost:8000`.
