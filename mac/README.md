# Ramble for Mac

Press Control + Option + D, talk, and press it again. Tidied text is copied, and pasted for you in apps where macOS allows it. Control + Option + W keeps it word for word, and Control + Option + T translates it. Tab changes the style or language while you talk, Shift + Tab changes the tone, and Control + Option + R opens Ramble. The window has your history, dictionary, limits and settings, and matches the Windows app. You need macOS 15 or later and a free [Groq](https://console.groq.com/keys) key.

## Install

1. Download `Ramble-Mac.zip` from [Releases](https://github.com/JakeLoomi/Ramble/releases). Every release after 1.5.1 has it.
2. Open the zip and move Ramble to Applications.
3. Open Ramble. macOS will say it can't check it, because it isn't notarised by Apple. Choose **Done**, then go to **System Settings > Privacy & Security** and choose **Open Anyway**.

To update, replace the app with the new one and do step 3 again. macOS may also ask again for the microphone and pasting.

### "Ramble wants to use your confidential information"

You may see this after an update, once or twice. Choose **Always Allow**. Ramble keeps your Groq key and the key to your history in Keychain, and macOS checks with you because it sees each new version as a different app. The password it asks for is your Mac login password, which goes to macOS and not to Ramble. If you chose Deny, nothing is lost: quit Ramble and open it again.

Only allow it for a copy you downloaded from [Releases](https://github.com/JakeLoomi/Ramble/releases) or built yourself.

## Build it yourself

You need Xcode.

```bash
./build.sh && open build/Ramble.app
```

`swift test` runs the checks. `./build.sh --universal` builds for Apple silicon and Intel.

## Good to know

- **Permissions:** only the microphone is needed. Pasting for you is optional, and macOS decides which apps allow it.
- **Your key** is in Keychain. **History** (the last 500) is one encrypted file beside the recordings, and its key is in Keychain too. **Recordings** are deleted once transcribed. If one fails it's kept, unencrypted, in `~/Library/Application Support/Ramble/Recordings`, and the menu bar icon can retry or delete it.
- **Long dictations** are sent in 10 minute parts, cut at a pause, up to an hour.
- **Free limits** are about 4 hours of talking or 200 recordings a day, set by Groq. Limits shows what is left of those and of AI tidying, by Groq's count, and how long you have talked on this Mac.
- **Different from Windows:** text is always copied, and only pasted where macOS allows it. Tab, Shift + Tab and Esc can't be changed, dropdowns open the Mac's own menu, and the storage folder can be opened but not moved.
- **Signing:** `build.sh` uses your Apple Development certificate if you have one, so permissions should survive a rebuild. It contains your name. Use `SIGN_AS=- ./build.sh` for a build to share.

## Where things are

`RambleCore` is the logic, with tests. `Ramble` is the Mac app, with a file for each page and the shared look in `Look.swift`. Prompts, rules, limits, colours and translations come from [`shared`](../shared), which the Windows app reads too.
