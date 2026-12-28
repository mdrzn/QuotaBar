# <a href="https://github.com/mdrzn/QuotaBar/releases"><img align="right" height="20" src="https://img.shields.io/github/downloads/mdrzn/QuotaBar/total?color=2ea44f" alt="Release downloads"></a> <a href="README.it.md" title="Italiano"><img align="right" width="22" height="22" src="https://github.githubassets.com/images/icons/emoji/unicode/1f1ee-1f1f9.png?v8" alt="IT"></a><a href="README.md" title="English"><img align="right" width="22" height="22" src="https://github.githubassets.com/images/icons/emoji/unicode/1f1ec-1f1e7.png?v8" alt="EN"></a>&nbsp; QuotaBar

How much of your weekly quota have you used? QuotaBar shows **Claude Code** and **Codex** usage in the macOS menu bar. Click to see session and weekly usage, time until reset, and remaining Codex credits.

**[Download QuotaBar 1.2.0 for Mac](https://github.com/mdrzn/QuotaBar/releases/download/v1.2.0/QuotaBar-1.2.0-macOS-universal.pkg)** · macOS 14 or later · Apple Silicon and Intel

![Menu bar with the two percentages](docs/menu.png)

![QuotaBar panel with example data](docs/panel.png)

*The preview uses sample data. The interface is in Italian.*

## Installation

1. Download the **.pkg** file above. If QuotaBar is running, choose **Esci** (Quit) from its menu.
2. Double-click the file and follow the installation procedure. macOS may ask for an administrator password.
3. Open **Applications → QuotaBar**. The app appears in the menu bar next to the clock. Enable **Apri al login** (Open at login) to start it automatically.

### If macOS blocks the installation

The package is not signed with a Developer ID nor notarized by Apple. If macOS indicates it cannot verify the developer or the package's security, proceed only if you downloaded the file from the [official QuotaBar release](https://github.com/mdrzn/QuotaBar/releases/latest) and trust its source.

1. After double-clicking the file `.pkg`, close the warning without moving the file to Trash.
2. Open the **Apple () → System Settings → Privacy & Security** menu.
3. Scroll to the **Security** section. Look for the message about QuotaBar and click **Open Anyway**.
4. If prompted, use Touch ID or enter your Mac password. Confirm with **Open** or **Open Anyway**.
5. Follow the installer instructions. At the end, open **Applications → QuotaBar**.

**Don't see “Open Anyway”?** Double-click the file `.pkg` again and return immediately to **Privacy & Security**. On a Mac in a business environment, this option might be disabled. In that case, contact your IT department.

If macOS reports that the file is damaged or contains malicious software, stop the installation. [Apple guide on app security](https://support.apple.com/it-it/102445)

<a id="servizi-necessari"></a>

### Required services

The installer includes QuotaBar. You don’t need Python, Xcode or a manual build. Set up the command-line tools for the services you want to monitor. Using the web apps alone won’t provide usage data.

Configure the services you want to use. If one is missing, the other continues to update.

- **Codex** requires the [Codex CLI](https://github.com/openai/codex). Sign in with an account that reports usage limits.
- **Claude Code** requires [Claude Code](https://code.claude.com/docs/en/overview), Node.js and [ccstatusline](https://github.com/sirmalloc/ccstatusline). Sign in to Claude Code and install the tested version of ccstatusline with `npm install -g ccstatusline@2.2.34`. QuotaBar also recognizes that version in the local npx cache.

### Building from source (optional)

To compile from source, you need Apple development tools with Swift. The build creates a universal app with an ad hoc local signature.

```sh
git clone https://github.com/mdrzn/QuotaBar.git
cd QuotaBar
./build.sh
open build/QuotaBar.app
```

To keep QuotaBar in your personal Applications folder, quit the app and move `build/QuotaBar.app` to `~/Applications`. Open it from the new location and enable **Apri al login** (Open at login) if desired. The build uses a local ad hoc signature.

## Updates

QuotaBar 1.2.0 can restart to apply a verified update after 30 seconds of inactivity, once the panel is closed and the quota check has finished. Under **Aggiornamenti** (Updates), turn off automatic restarts to install on quit, or turn off automatic downloads to choose when to download. Sparkle verifies the signatures of the feed and ZIP archive.

The first build downloads Sparkle and verifies its checksum. To publish a release, commit the updated `VERSION` and run `./prepare-release.sh` with the original signing key in Keychain (`io.github.mdrzn.QuotaBar`). Attach all four files from `dist/vX.Y.Z` to the same stable `vX.Y.Z` release on GitHub. Keep a private backup of the key outside the repository.

## Reading the menu bar

- Claude Code appears on the left and Codex on the right. The numbers show the **percentage used**. The icons change color at 75% and 90%.
- QuotaBar checks every three minutes, when your Mac wakes up and when you click the circular arrow. Reset times use your Mac’s time zone.
- A dot after the percentage signals a failed read or data older than 15 minutes. The dash indicates a missing quota or an expired window.
- Available windows depend on your plan. If multiple files in Claude's cache correspond to the same percentage, only the weekly data is shown.
- The arrows next to services open their respective usage pages.

## Data and dependencies

The quota reader and interface are written in Swift. Codex exposes limits via `account/rateLimits/read` on stdio. For Claude, the reader runs ccstatusline with a separate configuration, reads its local cache, and queries `claude auth status --json` for the plan.

CLIs can contact their respective services using permissions already present on Mac. QuotaBar does not require an additional API key, Accessibility permissions, or screen recording registration. It includes no proprietary telemetry. CLI interfaces and cache structure may change.

If a service remains empty, check that its commands are available in `~/.local/bin`, `/opt/homebrew/bin`, or `/usr/local/bin`. Applications launched from Finder do not necessarily load the shell configuration.

## Development

Tests use synthetic data and do not require accounts. After build, preview mode regenerates images in `docs/` with example numbers.

```sh
./release.sh  # compila, esegue i test e verifica il pacchetto
build/QuotaBar.app/Contents/MacOS/QuotaBar --preview
```

To report an issue, indicate the macOS and CLI versions involved. Avoid attaching credentials, cache, or personal account screenshots.

## License

[GNU Affero General Public License v3.0 only](LICENSE) · SPDX `AGPL-3.0-only`

Independent project, no affiliation with OpenAI or Anthropic.
