<h1 align="center"><img src="assets/logo.svg" height="72" alt="Ramble"></h1>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/github/license/JakeLoomi/Ramble?style=flat" alt="Licence"></a>
  <img src="https://img.shields.io/badge/platform-Windows%20%7C%20Mac-lightgrey?style=flat" alt="Platforms: Windows and Mac">
  <a href="https://github.com/JakeLoomi/Ramble/releases/latest"><img src="https://img.shields.io/github/v/release/JakeLoomi/Ramble?style=flat&sort=semver" alt="Latest release"></a>
  <a href="https://github.com/JakeLoomi/Ramble/releases"><img src="https://img.shields.io/github/downloads/JakeLoomi/Ramble/total?style=flat" alt="Downloads"></a>
</p>

<p align="center">
  <b>English</b> &middot;
  <a href="docs/README.es.md">Español</a> &middot;
  <a href="docs/README.fr.md">Français</a> &middot;
  <a href="docs/README.de.md">Deutsch</a> &middot;
  <a href="docs/README.pt.md">Português</a>
</p>

<p align="center">
  Free, open source dictation for Windows and Mac.<br>
  Turn messy thoughts into clean text, in any app.
</p>

<p align="center">
  <a href="https://github.com/JakeLoomi/Ramble/releases/latest/download/Ramble.exe">Windows</a> &middot;
  <a href="https://github.com/JakeLoomi/Ramble/releases/latest/download/Ramble-Mac.zip">Mac</a> &middot;
  <a href="CHANGELOG.md">Changelog</a> &middot;
  <a href="https://github.com/JakeLoomi/Ramble/issues">Issues</a>
</p>

---

Ramble turns your voice into clean text in any app. Press a shortcut, speak, and your words appear at your cursor, without the ums or the changes of mind. Choose between tidied-up text and word for word. It runs on your own free Groq key, with no account with us, no subscription and no telemetry, and it's fully open source.

## Download

### Windows

Paste this into **PowerShell** to install Ramble, or to update it:

```powershell
irm https://raw.githubusercontent.com/JakeLoomi/Ramble/main/install.ps1 | iex
```

Or open [`Ramble.exe`](https://github.com/JakeLoomi/Ramble/releases/latest/download/Ramble.exe) yourself. If Windows warns that it's unsigned, choose **More info**, then **Run anyway**.

You need 64-bit Windows 10 or 11.

### Mac

Download [`Ramble-Mac.zip`](https://github.com/JakeLoomi/Ramble/releases/latest/download/Ramble-Mac.zip), open it and move Ramble to Applications. The first time, macOS says it can't check the app, because Apple hasn't notarised it. Choose **Done**, then **Open Anyway** in **System Settings > Privacy & Security**.

You need macOS 15 or later. It has its own shortcuts, and only types for you where macOS allows it. See the [Mac guide](mac/README.md).

### Both

You need a microphone and a free [Groq](https://groq.com) key. Setup shows you how to get one.

## Features

The shortcuts here are for Windows. The [Mac guide](mac/README.md) has the Mac ones.

- **Ramble mode:** turns messy thoughts into something structured (Ctrl + Win)
- **Word for word mode:** types exactly what you say, minus the ums, in English (Alt + Win)
- **Translate mode:** speak in one language and type in another, from about 30 (Ctrl + Alt + T)
- **Styles:** lay it out as spoken, or as an email, message, AI prompt or notes. Press Tab while talking to switch
- **Tones:** none, which keeps your own way of saying it, or professional, friendly or concise, in any style. Press Shift + Tab to switch
- **Long recordings:** talk for up to an hour, saved every 10 minutes
- **History:** copy anything you've dictated before
- **Dictionary:** get names and terms spelled your way
- **Custom shortcuts:** change any of them in Settings, under Shortcuts
- **Your language:** the app in English, Español, Français, Deutsch or Português
- **Quick controls:** Esc cancels, and Ctrl + Alt + R opens Ramble

## Free limits

| | Free with your own Groq key |
| --- | --- |
| Each hour | 1 hour of talking |
| Each day | 4 hours of talking, 200 recordings, 300 uses of AI tidying |

Every 10 minutes of a long recording counts as one. The **Limits** page shows what's left. [Groq sets these limits](https://console.groq.com/docs/rate-limits) and may change them.

### Compared with other free plans

| Free plan | Ramble | Wispr Flow | Typeless |
| --- | --- | --- | --- |
| Words a week | Roughly 40,000 | [5,000 on a computer](https://docs.wisprflow.ai/articles/4760791189), with a warning from 2,000 | [Not published](https://www.typeless.com/pricing), [reportedly 2,000](https://www.getvoibe.com/resources/typeless-pricing/) |
| Unlimited words | Not offered | [From $12 a month](https://wisprflow.ai/pricing) | [From $12 a month](https://www.typeless.com/pricing) |
| Works on | Windows, Mac | Computers and phones | Computers and phones |
| Open source | Yes | No | No |

Ramble's figure is our estimate: 200 recordings a day of about 30 words each. Yours will vary, and longer recordings give you more. Groq counts by the day, so unused words don't carry over. Prices are for paying yearly. Checked on 25 December 2026, and any of this may change.

## Privacy

- Ramble only listens while you dictate.
- Your audio, its text and your dictionary words go to [Groq](https://console.groq.com/docs/your-data), and nowhere else.
- Your key and history stay on your computer, encrypted. Settings, usage counts and your dictionary are plain text.
- Once a day, Ramble asks GitHub for the newest version number, with no key or identifier. Turn off **Check for updates** in Settings to stop it.
- Recordings are deleted once transcribed. If one fails, it's kept unencrypted so you can recover it from the tray or menu bar icon.

## Build

```powershell
git clone https://github.com/JakeLoomi/Ramble.git
cd Ramble
.\build.bat
```

There is nothing to install: it uses the compiler that comes with Windows. For the Mac app, see the [Mac guide](mac/README.md#build-it-yourself).

## Contributing

Fork it, make a branch and open a pull request. See [CONTRIBUTING.md](CONTRIBUTING.md).

## Licence

[MIT](LICENSE). Not connected to Groq, Wispr Flow or Typeless.

## Acknowledgements

- [OpenAI Whisper](https://github.com/openai/whisper), [Qwen](https://github.com/QwenLM) and [GPT-OSS](https://github.com/openai/gpt-oss): the models that transcribe and tidy your words
- [Groq](https://groq.com): runs them for free
- [Geom](https://github.com/ThanosPoulakidas/Geom): the font in the logo
