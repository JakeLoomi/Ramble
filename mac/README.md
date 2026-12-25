# Ramble for Mac (trial)

Press Control + Option + D, talk, and press it again. Tidied text is copied, and pasted for you in apps where macOS allows it. It isn't released yet, so you build it yourself.

You need macOS 15 or later, Xcode and a free [Groq](https://console.groq.com/keys) key.

```bash
./build.sh && open build/Ramble.app
```

`swift test` runs the checks. `./build.sh --universal` builds for Apple silicon and Intel.

## Good to know

- **Permissions:** only the microphone is needed. Pasting for you is optional, and macOS decides which apps allow it.
- **Your key** is in Keychain. **Recordings** are deleted once transcribed. If one fails it's kept, unencrypted, in `~/Library/Application Support/Ramble/Recordings`, and the menu bar icon can retry or delete it.
- **Dictations stop at 10 minutes** and are written up.
- **Not here yet:** word for word, Translate, styles, dictionary, history, limits, other app languages.
- **Signing:** `build.sh` uses your Apple Development certificate if you have one, so permissions should survive a rebuild. It contains your name. Use `SIGN_AS=- ./build.sh` for a build to share.

## Where things are

`RambleCore` is the logic, with tests. `Ramble` is the Mac app. The prompt and clean-up rules are copies of those in `Ramble.cs`, so change both together. A test fails if the prompt's wording drifts apart.
