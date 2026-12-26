# Contributing

Fork Ramble, change what you like, and send a pull request if you think others would want it.

1. Fork the repository and make a branch.
2. Edit `Ramble.cs` (the app) or `Ramble.xaml` (the window).
3. Double-click `build.bat`. There is nothing to install.
4. Run `.\Ramble.exe --test | more`. Add a check if you changed how something decides.
5. Open a pull request against `main`. GitHub builds and tests it for you.

For anything large, open an issue first so we can agree on it.

## Two apps, one set of rules

The Windows app is `Ramble.cs` and `Ramble.xaml`. The Mac app is in [`mac`](mac/README.md). Both read these files from `shared`, so a change there reaches both:

- `prompts.json`: what the language model is told, for each layout, each tone and Translate
- `rules.json`: the clean-up rules used when the model can't be reached. They must work in both .NET and Apple's regular expressions
- `app.json`: styles, tones, languages, models, limits and colours
- `languages.json`: the app's own words (the Mac app is English only for now)
- `examples.json`: what the clean-up rules should do, tested on both

Anything else needs changing in each app. GitHub builds and tests both.

## Languages

The app's words are in `shared/languages.json`, with the English as the key: correct a translation there. To add a language, add its section there and its code, name and culture to `appLanguages` in `shared/app.json`. `--test` lists any words that are missing.

## Keep in mind

- No dependencies. It has to build with the C# 5 compiler that ships with Windows.
- Never commit a Groq key, a recording or your storage folder.
- Changes to the editing instructions need `.\Ramble.exe --test --live | more`, which uses your own key.

## Releasing

1. Raise `AssemblyVersion` in `Ramble.cs`, which sets the version of both apps, and add a section to `CHANGELOG.md`.
2. Merge to `main`, then tag it: `git tag v1.2.3` and `git push origin v1.2.3`.
3. GitHub builds and tests both apps, then publishes one release with `Ramble.exe` and `Ramble-Mac.zip`. If either app fails, nothing is published. If no Mac was free, re-run the failed jobs.

Always release both together. The Windows installer and Download button take `Ramble.exe` from the latest release, so one without it would break them.
