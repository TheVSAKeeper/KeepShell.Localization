[Русский](CONTRIBUTING.ru.md)

# Contributing translations

1. Fork the repository and create a branch. For a new language, use one culture tag across the projects you translate.
2. Keep the keys, event IDs and placeholders from the references. Leave unfinished entries out to use the English fallback. The [catalog guide](docs/catalogs.md) explains the formats.
3. Run `pwsh -NoProfile -File ./scripts/check-catalogs.ps1 -UpdateReadme` from the repository root. Fix validation errors, review warnings for incomplete coverage and commit the updated translation status in both README files.
4. Open a pull request against `master`. Include the culture tag, affected projects and context for any wording that needs review.

Submitted translations are published under the [MIT License](LICENSE).
