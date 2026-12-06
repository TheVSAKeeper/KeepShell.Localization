[Русский](README.ru.md)

# KeepShell.Localization

[![Catalogs](https://github.com/TheVSAKeeper/KeepShell.Localization/actions/workflows/catalogs.yml/badge.svg?branch=master)](https://github.com/TheVSAKeeper/KeepShell.Localization/actions/workflows/catalogs.yml)

This repository contains the translation catalogs for KeepShell. Anyone can submit translation changes through a pull request.

## Translate KeepShell

1. Open `<project>/Localization/` in `KeepShell`, `KeepShell.Agents`, `KeepShell.Updates` or `KeepShell.Updates.Wpf`.
2. Use `Strings.json` as the English reference. Edit `Strings.<culture>.json` or create one with a tag such as `de` or `pt-BR`. Keep the original keys and arguments such as `{0}`. Partial translations are welcome. Missing UI strings fall back to English.
3. Translate messages displayed in the log viewer in `Logs.<culture>.json`. Check event IDs and named fields such as `{Count}` against `LogFields.json`.
4. Run `pwsh -NoProfile -File ./scripts/check-catalogs.ps1`. The same check runs on pull requests. Translate catalog values intended for display. If a protocol token or raw exception appears in an issue, ask the maintainers which UI string is shown. Protocol and raw exception text stays in English.

See [Contributing](CONTRIBUTING.md), the [consumer API](docs/catalogs.md), and [build diagnostics](docs/diagnostics.md).

## Acknowledgements

Part of the English text in these catalogs comes from the translation by [demoded](https://github.com/demoded), contributed to SpaceSnoop in [pull request #19](https://github.com/MaxNagibator/SpaceSnoop/pull/19).

## License

The catalogs and tools are available under the [MIT License](LICENSE).
