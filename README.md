<h1 align="center"><img src="assets/logo.svg" height="72" alt="Ramble"></h1>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/github/license/JakeLoomi/Ramble?style=flat" alt="Licence"></a>
  <img src="https://img.shields.io/badge/platform-Windows-lightgrey?style=flat" alt="Platform: Windows">
  <a href="https://github.com/JakeLoomi/Ramble/releases/latest"><img src="https://img.shields.io/github/v/release/JakeLoomi/Ramble?style=flat&sort=semver" alt="Latest release"></a>
  <a href="https://github.com/JakeLoomi/Ramble/releases"><img src="https://img.shields.io/github/downloads/JakeLoomi/Ramble/total?style=flat" alt="Downloads"></a>
</p>

<p align="center">
  Free, open source dictation for Windows.<br>
  Turn messy thoughts into clean text, in any app.
</p>

<p align="center">
  <a href="https://github.com/JakeLoomi/Ramble/releases/latest/download/Ramble.exe">Download</a> &middot;
  <a href="CHANGELOG.md">Changelog</a> &middot;
  <a href="https://github.com/JakeLoomi/Ramble/issues">Issues</a>
</p>

---

Press **Ctrl + Win**, talk, press it again. Your words appear wherever you're typing, without the ums or the changes of mind.

> **You say:** "um let's have a meeting Thursday, actually no way, I'm busy Thursday, let's have a meeting Friday"
>
> **You get:** "Let's have a meeting Friday."

<p align="center"><img src="assets/screenshot.png" width="760" alt="Ramble's Home page"></p>

## Download

Paste this into **PowerShell** to install Ramble, or to update it:

```powershell
irm https://raw.githubusercontent.com/JakeLoomi/Ramble/main/install.ps1 | iex
```

Or open [`Ramble.exe`](https://github.com/JakeLoomi/Ramble/releases/latest/download/Ramble.exe) yourself. If Windows warns that it's unsigned, choose **More info**, then **Run anyway**.

You need 64-bit Windows 10 or 11, a microphone and a free [Groq](https://groq.com) key. Setup shows you how to get one.

## Features

- **Ramble** (Ctrl + Win): turns messy thoughts into something structured
- **Word for word** (Alt + Win): types exactly what you say, minus the ums (English only)
- **Long recordings**: talk for up to an hour, saved every 10 minutes
- **History**: copy anything you've dictated before
- **Dictionary**: names and terms spelled your way
- **Your shortcuts**: change any of them in Settings. Esc cancels, and Ctrl + Alt + R opens Ramble

## Free limits

| | Free with your own Groq key |
| --- | --- |
| Each hour | 1 hour of talking |
| Each day | 4 hours of talking, 200 recordings |

Every 10 minutes of a long recording counts as one. The **Limits** page shows what's left. [Groq sets these limits](https://console.groq.com/docs/rate-limits) and may change them.

## Privacy

- Ramble only listens while you dictate.
- Your audio, its text and your dictionary words go to [Groq](https://console.groq.com/docs/your-data), and nowhere else.
- Your key and history stay on your PC, encrypted by Windows. Settings, usage counts and your dictionary are plain text.
- Recordings are deleted once transcribed. If one fails, it's kept unencrypted so you can recover it from the tray icon.

## Build

```powershell
git clone https://github.com/JakeLoomi/Ramble.git
cd Ramble
.\build.bat
```

There is nothing to install: it uses the compiler that comes with Windows.

## Contributing

Fork it, make a branch and open a pull request. See [CONTRIBUTING.md](CONTRIBUTING.md).

## Licence

[MIT](LICENSE). Not connected to Groq, Wispr Flow or Typeless.

## Acknowledgements

- [OpenAI Whisper](https://github.com/openai/whisper) and [GPT-OSS](https://github.com/openai/gpt-oss): the models that transcribe and tidy your words
- [Groq](https://groq.com): runs them for free
- [Geom](https://github.com/ThanosPoulakidas/Geom): the font in the logo
