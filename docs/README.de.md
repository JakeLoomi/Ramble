<h1 align="center"><img src="../assets/logo.svg" height="72" alt="Ramble"></h1>

<p align="center">
  <a href="../LICENSE"><img src="https://img.shields.io/github/license/JakeLoomi/Ramble?style=flat" alt="Lizenz"></a>
  <img src="https://img.shields.io/badge/platform-Windows%20%7C%20Mac-lightgrey?style=flat" alt="Plattformen: Windows und Mac">
  <a href="https://github.com/JakeLoomi/Ramble/releases/latest"><img src="https://img.shields.io/github/v/release/JakeLoomi/Ramble?style=flat&sort=semver" alt="Neueste Version"></a>
  <a href="https://github.com/JakeLoomi/Ramble/releases"><img src="https://img.shields.io/github/downloads/JakeLoomi/Ramble/total?style=flat" alt="Downloads"></a>
</p>

<p align="center">
  <a href="../README.md">English</a> &middot;
  <a href="README.es.md">Español</a> &middot;
  <a href="README.fr.md">Français</a> &middot;
  <b>Deutsch</b> &middot;
  <a href="README.pt.md">Português</a>
</p>

<p align="center">
  Kostenloses Open-Source-Diktieren für Windows und Mac.<br>
  Aus wirren Gedanken wird sauberer Text, in jeder App.
</p>

<p align="center">
  <a href="https://github.com/JakeLoomi/Ramble/releases/latest/download/Ramble.exe">Herunterladen</a> &middot;
  <a href="../CHANGELOG.md">Änderungen</a> &middot;
  <a href="https://github.com/JakeLoomi/Ramble/issues">Fehler melden</a>
</p>

---

Ramble macht aus deiner Stimme sauberen Text in jeder App. Drück ein Tastenkürzel, sprich, und deine Worte erscheinen am Cursor, ohne „Ähs“ und ohne verworfene Gedanken. Du wählst zwischen aufgeräumtem Text und wortwörtlich. Ramble läuft mit deinem eigenen kostenlosen Groq-Schlüssel, ohne Konto bei uns, ohne Abo, ohne Telemetrie, und ist komplett Open Source.

## Herunterladen

Füge das in **PowerShell** ein, um Ramble zu installieren oder zu aktualisieren:

```powershell
irm https://raw.githubusercontent.com/JakeLoomi/Ramble/main/install.ps1 | iex
```

Oder öffne selbst [`Ramble.exe`](https://github.com/JakeLoomi/Ramble/releases/latest/download/Ramble.exe). Wenn Windows warnt, dass die Datei nicht signiert ist, wähle **Weitere Informationen** und dann **Trotzdem ausführen**.

Du brauchst 64-Bit-Windows 10 oder 11, ein Mikrofon und einen kostenlosen [Groq](https://groq.com)-Schlüssel. Die Einrichtung zeigt dir, wie du ihn bekommst.

**Mac:** Lade [`Ramble-Mac.zip`](https://github.com/JakeLoomi/Ramble/releases/latest/download/Ramble-Mac.zip) herunter, öffne die Datei und zieh Ramble in den Ordner „Programme“. Du brauchst macOS 15 oder neuer. Das erste Öffnen und die Tastenkürzel erklärt die [Mac-Anleitung](../mac/README.md) (auf Englisch).

## Funktionen

- **Ramble-Modus:** macht aus wirren Gedanken etwas Geordnetes (Strg + Win)
- **Modus Wortwörtlich:** tippt genau, was du sagst, ohne die „Ähs“, auf Englisch (Alt + Win)
- **Modus Übersetzen:** sprich in einer Sprache und tippe in einer anderen, rund 30 zur Wahl (Strg + Alt + T)
- **Stile:** aufgebaut wie gesprochen, oder als E-Mail, Nachricht, KI-Prompt oder Notizen. Tab beim Sprechen wechselt
- **Töne:** keiner, der deine Ausdrucksweise beibehält, oder professionell, freundlich oder knapp, in jedem Stil. Umschalt + Tab wechselt
- **Lange Aufnahmen:** bis zu eine Stunde sprechen, alle 10 Minuten gespeichert
- **Verlauf:** kopiere alles, was du schon diktiert hast
- **Wörterbuch:** Namen und Begriffe so geschrieben, wie du willst
- **Eigene Kürzel:** jedes lässt sich in den Einstellungen unter „Tastenkürzel“ ändern
- **Deine Sprache:** die App auf English, Español, Français, Deutsch oder Português
- **Schnelle Befehle:** Esc bricht ab, Strg + Alt + R öffnet Ramble

## Kostenlose Limits

| | Gratis mit deinem eigenen Groq-Schlüssel |
| --- | --- |
| Pro Stunde | 1 Stunde Sprechen |
| Pro Tag | 4 Stunden Sprechen, 200 Aufnahmen, 300 KI-Korrekturen |

Je 10 Minuten einer langen Aufnahme zählen als eine. Die Seite **Limits** zeigt, was noch übrig ist. [Diese Limits legt Groq fest](https://console.groq.com/docs/rate-limits) und kann sie ändern.

### Vergleich mit anderen Gratisversionen

| Gratisversion | Ramble | Wispr Flow | Typeless |
| --- | --- | --- | --- |
| Wörter pro Woche | Ungefähr 40.000 | [5.000 am Computer](https://docs.wisprflow.ai/articles/4760791189), mit Hinweis ab 2.000 | [Nicht veröffentlicht](https://www.typeless.com/pricing), [Berichten zufolge 2.000](https://www.getvoibe.com/resources/typeless-pricing/) |
| Unbegrenzte Wörter | Nicht im Angebot | [Ab 12 $ im Monat](https://wisprflow.ai/pricing) | [Ab 12 $ im Monat](https://www.typeless.com/pricing) |
| Läuft auf | Windows, Mac | Computern und Handys | Computern und Handys |
| Open Source | Ja | Nein | Nein |

Die Zahl für Ramble ist unsere Schätzung: 200 Aufnahmen am Tag mit je etwa 30 Wörtern. Deine wird abweichen, und längere Aufnahmen bringen mehr. Groq zählt pro Tag, Ungenutztes wird also nicht übertragen. Preise bei jährlicher Zahlung. Stand: 25. Dezember 2026, alles kann sich ändern.

## Datenschutz

- Ramble hört nur zu, während du diktierst.
- Deine Aufnahme, der Text daraus und die Wörter aus deinem Wörterbuch gehen an [Groq](https://console.groq.com/docs/your-data) und sonst nirgendwohin.
- Dein Schlüssel und dein Verlauf bleiben verschlüsselt auf deinem Computer. Einstellungen, Nutzungszähler und Wörterbuch sind Klartext.
- Einmal am Tag fragt Ramble bei GitHub nach der neuesten Versionsnummer, ohne Schlüssel oder Kennung. Abschalten kannst du das in den Einstellungen unter **Nach Updates suchen**.
- Aufnahmen werden nach dem Transkribieren gelöscht. Schlägt eine fehl, bleibt sie unverschlüsselt erhalten, damit du sie über das Symbol neben der Uhr retten kannst.

## Bauen

```powershell
git clone https://github.com/JakeLoomi/Ramble.git
cd Ramble
.\build.bat
```

Du musst nichts installieren: Es wird der Compiler genutzt, der bei Windows dabei ist.

## Mitmachen

Forke das Projekt, leg einen Branch an und öffne einen Pull Request. Siehe [CONTRIBUTING.md](../CONTRIBUTING.md) (auf Englisch).

## Lizenz

[MIT](../LICENSE). Keine Verbindung zu Groq, Wispr Flow oder Typeless.

## Danksagung

- [OpenAI Whisper](https://github.com/openai/whisper), [Qwen](https://github.com/QwenLM) und [GPT-OSS](https://github.com/openai/gpt-oss): die Modelle, die deine Worte transkribieren und aufräumen
- [Groq](https://groq.com): führt sie kostenlos aus
- [Geom](https://github.com/ThanosPoulakidas/Geom): die Schrift im Logo
