<img src="assets/logo.svg" width="72" alt="Ramble logo">

# Ramble

Free, open source dictation for Windows. Press **Ctrl + Win**, talk, press it again. Clean text appears in whatever box you are typing in.

> You say: "um let's have a meeting Thursday, actually no way, I'm busy Thursday, let's have a meeting Friday"
>
> You get: "Let's have a meeting Friday."

<img src="assets/screenshot.png" width="760" alt="Ramble's Home page: the shortcut, words dictated, time saved, a box to try it in, and a bar showing free use">

One small exe, no installer, no subscription. It uses your own free [Groq](https://groq.com) key. Whisper turns your speech into text, then a second model edits it into what you meant to say.

## Set up

1. Download `Ramble.exe` from [Releases](https://github.com/JakeLoomi/Ramble/releases/latest), or build it yourself (below).
2. Run it. Windows may warn you that the app is unsigned: choose **More info**, then **Run anyway**.
3. Follow the setup: see how it works, add your free Groq key, then pick your keys and try it once.
4. Click into any text box, press **Ctrl + Win** and talk. Press it again to finish.

You need 64-bit Windows 10 or 11 and a microphone. Ramble uses your default Windows microphone.

## Shortcuts

| Do this | What happens |
| --- | --- |
| Press Ctrl + Win | Starts **Ramble**: turns messy thoughts into something structured |
| Press Alt + Win | Starts **Word for word**: types exactly what you say, minus the ums |
| Press either again, or click the tick | Finishes and inserts your text |
| Esc, or click the cross | Cancels |
| Ctrl + Alt + R | Opens the Ramble window |

In **Word for word**, nothing is reworded and changes of mind stay in. It skips the editing model, so ums are only removed in English.

To change any of them, click its keys in **Settings** and press the ones you want, such as Right Alt or F9. Ramble refuses shortcuts that clash with each other, stop you typing, or are common in other apps, like Ctrl + C.

Closing the window keeps Ramble running next to the clock. Right-click the icon to copy your last text, recover a failed recording, or quit.

## History

<img src="assets/history.png" width="760" alt="The History page: past dictations grouped by day, each with a Copy button">

Every dictation is listed by day with a **Copy** button, so nothing is lost if it lands in the wrong place.

## Dictionary

Add names and terms, such as people, products or acronyms, and Ramble spells them your way.

## What free gets you

<img src="assets/limits.png" width="760" alt="The Limits page: talking time left this hour and today, recordings left, and tips">

You can talk for up to **4 hours a day**, and up to **1 hour in any hour**, across **200 recordings a day**. To get the most from it:

- **Say it in one go.** A 5 second recording and a 5 minute one each use 1 of your 200. Aim for a minute or so and you can use all 4 hours.
- **Keep each recording under 10 minutes.** Ramble stops there and inserts your words.
- **Running low? Take a short break.** Your allowance comes back bit by bit all day.

The **Limits** page shows what you have left. It counts Ramble's own use on this PC, so anything else using your key won't show.

<details>
<summary>The exact numbers</summary>

Groq's published free limits, checked on 24 December 2026:

| Per model | Speech to text (Whisper) | Editing (GPT-OSS) |
| --- | --- | --- |
| Each minute | 10 requests | 10 requests, 8,000 tokens |
| Each hour | 30 minutes of audio | - |
| Each day | 100 requests, 2 hours of audio | 100 requests, 200,000 tokens |

Ramble uses two Whisper models and two editing models, switching to the second when the first hits its limit. That makes about 200 dictations a day. Groq counts every clip as at least 10 seconds. Requests come back gradually, about one every 14 minutes per model.

Limits change: see [Groq's current list](https://console.groq.com/docs/rate-limits).

</details>

## What it tidies up

- Ums, uhs, stutters and false starts.
- Changes of mind: it keeps what you settled on and drops what you took back.
- Punctuation and capitals.
- Structure: new paragraphs for new topics, and lists for separate points or steps.

It keeps your wording and your language, and never answers what you dictate. The edit is done by GPT-OSS 120B on Groq. If its limit is reached or it can't be reached, simple rules on your PC tidy the text instead. Those handle English only, and catch "scrap that" and swapped days, times and numbers, but not every change of mind.

## Privacy

- Ramble never opens the microphone until you allow it, and only listens while you dictate. You can turn it off in Settings at any time.
- Your audio is sent to Groq to be transcribed, then the text and your dictionary words are sent to Groq to be edited. Word for word skips the edit. Nothing goes anywhere else. See [Groq's data policy](https://console.groq.com/docs/your-data).
- Recordings are deleted once transcribed. If a request fails, the last recording stays in your storage folder, unencrypted, until you recover it, or a later failure replaces it.
- Your last 500 dictations are kept on the **History** page so you can copy them again. They are stored only on this PC, encrypted by Windows for your user account. Press **Clear** to delete them all.
- Your Groq key is never part of the app or this code. It is saved on your PC, encrypted by Windows for your user account, and only sent to Groq.
- Everything Ramble saves is in one folder, `%APPDATA%\Ramble`. To move it, use **Settings > Storage folder > Change**. Your dictionary, settings and usage counts are plain text files.
- Ramble listens for key presses to detect its shortcut. It never stores or sends them.

## Good to know

- Ramble can't paste into apps running as administrator unless it is running as administrator too.
- Recordings stop and get transcribed after 10 minutes.
- If another dictation app uses the same shortcut, change one of them.

## Change it

Fork it and make it yours: see [CONTRIBUTING.md](CONTRIBUTING.md). Each version is listed in [CHANGELOG.md](CHANGELOG.md).

## Build it

Double-click `build.bat`. It uses the C# compiler that ships with Windows, so there is nothing to install. The app is `Ramble.cs` and the window is `Ramble.xaml`.

Run the tests with `.\Ramble.exe --test | more`. Add `--live` to also check the editing model with your saved key, or `--live speech.wav` to transcribe a 16 kHz mono recording. Both use some of your free allowance.

## Licence

[MIT](LICENSE). Ramble is an independent project, not connected to Groq, Wispr Flow or Typeless.
