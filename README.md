# Dolevi Konsult / TimeTracker

**WP-06 undeployed release candidate.** Use synthetic records only. Run `node tools/build-pwa.cjs` from the repository root to create both packages under the printed temporary directory. See the [operator runbook](docs/HANDOVER.md#wp-06-operator-runbook) and [release gates](docs/TEST_PLAN.md#wp-06-release-gates). Earlier prototype notes below describe the baseline.

Mobile-first time tracking and invoicing prototype for Dolevi AB.

Current application baseline: 1.9.7. Target: 1.10.0. Test data only.

[Open the PWA](https://noeht-code.github.io/dolevi-konsult/)

## Documentation

- [ARCHITECTURE.md](docs/ARCHITECTURE.md)
- [CHANGELOG.md](docs/CHANGELOG.md)
- [DECISIONS.md](docs/DECISIONS.md)
- [PROJECT_CONTEXT.md](docs/PROJECT_CONTEXT.md)
- [REQUIREMENTS.md](docs/REQUIREMENTS.md)
- [STATUS.md](docs/STATUS.md)
- [TEST_PLAN.md](docs/TEST_PLAN.md)
- [Historical specifications](docs/history/)
- [Approved icon artwork](assets/approved-icon.webp)

The application shell remains at the repository root; runtime icons are in `icons/`. Never commit real customer data, invoices or backups.
