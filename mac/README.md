# Ramble for Mac (trial)

Press Control + Option + D, talk, and press it again. Tidied text is copied, and pasted for you in apps where macOS allows it. Control + Option + W keeps it word for word, and Control + Option + T translates it. Tab changes the style or language while you talk, and Control + Option + R opens Ramble. It isn't released yet, so you build it yourself.

You need macOS 15 or later, Xcode and a free [Groq](https://console.groq.com/keys) key.

```bash
./build.sh && open build/Ramble.app
```

`swift test` runs the checks. `./build.sh --universal` builds for Apple silicon and Intel.

## Good to know

- **Permissions:** only the microphone is needed. Pasting for you is optional, and macOS decides which apps allow it.
- **Your key** is in Keychain. **History** (the last 500) is one encrypted file beside the recordings, and its key is in Keychain too. **Recordings** are deleted once transcribed. If one fails it's kept, unencrypted, in `~/Library/Application Support/Ramble/Recordings`, and the menu bar icon can retry or delete it.
- **Long dictations** are sent in 10 minute parts, cut at a pause, up to an hour.
- **Not here yet:** the window for History, the dictionary and limits.
- **Signing:** `build.sh` uses your Apple Development certificate if you have one, so permissions should survive a rebuild. It contains your name. Use `SIGN_AS=- ./build.sh` for a build to share.

## Where things are

`RambleCore` is the logic, with tests. `Ramble` is the Mac app. Prompts, rules, limits, colours and translations come from [`shared`](../shared), which the Windows app reads too.
