# Contributing

Fork Ramble, change what you like, and send a pull request if you think others would want it.

1. Fork the repository and make a branch.
2. Edit `Ramble.cs` (the app) or `Ramble.xaml` (the window).
3. Double-click `build.bat`. There is nothing to install.
4. Run `.\Ramble.exe --test | more`. Add a check if you changed how something decides.
5. Open a pull request against `main`. GitHub builds and tests it for you.

For anything large, open an issue first so we can agree on it.

## Languages

The app's words are in `Languages.json`, with the English as the key: correct a translation there. To add a language, add its section there and its code, name and culture to `L` in `Ramble.cs`. `--test` lists any words that are missing.

## Keep in mind

- No dependencies. It has to build with the C# 5 compiler that ships with Windows.
- Never commit a Groq key, a recording or your storage folder.
- Changes to the editing instructions need `.\Ramble.exe --test --live | more`, which uses your own key.

## Releasing

1. Raise `AssemblyVersion` in `Ramble.cs` and add a section to `CHANGELOG.md`.
2. Merge to `main`, then tag it: `git tag v1.2.3` and `git push origin v1.2.3`.
3. GitHub builds, tests and publishes the release with `Ramble.exe` attached.
