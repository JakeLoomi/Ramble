<img src="assets/logo.svg" width="72" alt="Ramble logo">

# Ramble

Free, open source dictation for Windows. Press **Ctrl + Win**, talk, press it again. Clean text appears wherever you're typing.

> **You say:** "um let's have a meeting Thursday, actually no way, I'm busy Thursday, let's have a meeting Friday"
>
> **You get:** "Let's have a meeting Friday."

<img src="assets/screenshot.png" width="760" alt="Ramble's Home page">

## Install

Open **PowerShell** from the Start menu, paste this and press Enter:

```powershell
irm https://raw.githubusercontent.com/JakeLoomi/Ramble/main/install.ps1 | iex
```

Ramble opens and walks you through adding a free [Groq](https://groq.com) key. Run the same line again to update.

Prefer to download it? Get [Ramble.exe](https://github.com/JakeLoomi/Ramble/releases/latest/download/Ramble.exe) and open it. Windows may warn that it's unsigned: choose **More info**, then **Run anyway**.

Needs 64-bit Windows 10 or 11 and a microphone.

## Use

| Press | To |
| --- | --- |
| Ctrl + Win | **Ramble**: turn messy thoughts into something structured |
| Alt + Win | **Word for word**: type exactly what you say, minus the ums (English only) |
| Either again, or the tick | Finish and insert your text |
| Esc, or the cross | Cancel |
| Ctrl + Alt + R | Open Ramble |

Change any of these in **Settings**. Past dictations are in **History**, and names you want spelled your way go in **Dictionary**.

## Free limits

Up to **4 hours of talking** and **200 recordings a day**, with at most 1 hour of talking in any hour and 10 minutes per recording. The **Limits** page shows what's left. [Groq sets these limits](https://console.groq.com/docs/rate-limits) and may change them.

## Privacy

- Ramble only listens while you dictate.
- Your audio, its text and your dictionary words go to Groq, and nowhere else. See [Groq's data policy](https://console.groq.com/docs/your-data).
- Your key and history stay on your PC, encrypted by Windows. Settings, usage counts and your dictionary are plain text files.
- Recordings are deleted once transcribed. If one fails, it is kept unencrypted so you can recover it from the tray icon.
- Everything is saved in `%APPDATA%\Ramble`, or a folder you choose in **Settings**.

## Good to know

- Ramble can't type into apps running as administrator unless it is too.
- To remove it, turn off **Start with Windows** in Settings, quit from the tray icon, then delete `%LOCALAPPDATA%\Programs\Ramble`, `%APPDATA%\Ramble` and the Start menu shortcut.

## Build and contribute

Double-click `build.bat`. There is nothing to install. See [CONTRIBUTING.md](CONTRIBUTING.md) and the [changelog](CHANGELOG.md).

[MIT licence](LICENSE). Not connected to Groq, Wispr Flow or Typeless.
