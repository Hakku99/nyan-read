# 喵阅 Nyan Read

> A completely offline e-book reader for TXT, EPUB, and PDF — built with a paper-reading soul.  
> 完全离线的本地电子书阅读器，支持 TXT / EPUB / PDF，UI 气质取自纸本阅读。

---

## Features

- **Three formats** — TXT, EPUB, and PDF with unified reading experience
- **Offline & private** — no account, no cloud, no telemetry; all data lives in local SQLite + SharedPreferences
- **One Paper reader chrome** — a single floating dock that grows in-place into a Chapters or Settings sheet; brightness via top-bar popover + left-edge drag
- **Design system** — "Muji × paper reading × matcha" aesthetic; Cream Light and Sumi Dark themes with a full token layer (`NyanColors`, `NyanTypography`, `NyanSpacing`, `NyanRadius`, `NyanShadows`)
- **Privacy shelf** — PIN-protected hidden bookshelf (Pro)
- **Bookmarks, highlights & notes** — in all three formats, persisted locally (PDFs need a text layer)
- **In-book search** — full text, with chapter or page for every hit
- **EPUB formatting** — bold, italics, lists, tables, ruby, links and pop-up footnotes
- **PDF** — real outline, text selection, night mode that recolours the page
- **Typography** — bundled sans and serif, your own font file, size, line height, margins, paragraph spacing, first-line indent, justification
- **Library** — edit title, author and cover; tags; reading / unread / finished filters
- **Reading comfort** — full-screen reading, optional volume-key page turning (Android), choice of TXT encoding, password-protected PDFs (Android; iOS untested)
- **Notes export** — highlights and notes of a book as Markdown or plain text
- **Open with** — open TXT, EPUB and PDF from other apps; TXT in UTF-8, UTF-16, GBK and Big5
- **Languages** — English, 简体中文, 繁體中文

---

## Platform Support

| Platform | Status |
|---|---|
| Android | ✅ Primary (tested on device) |
| iOS | ⚠️ Primary target, untested — no real-device verification yet |
| Windows / macOS / Linux | 🔲 TBC. Windows and Linux have no PDF text layer (no selection, highlights, search or real outline in PDFs) |

---

## Getting Started

### Prerequisites

- [Flutter SDK](https://flutter.dev/docs/get-started/install) `>=3.27`
- Android Studio or VS Code with the Flutter extension
- An Android or iOS device / emulator

### Install dependencies

```bash
flutter pub get
```

### Font assets

Subsets of **Noto Sans SC** and **Noto Serif SC** are committed and bundled; nothing to download. To regenerate them, see [`assets/fonts/README.md`](assets/fonts/README.md).

### Run

```bash
flutter run
```

### Build APK

```bash
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`

A release build needs a key (below). For one that is only for testing, set `NYAN_ALLOW_DEBUG_SIGNING=true` first; it is signed with the debug key and can never be updated to a real release.

### Sign a release

1. Create a keystore once, outside of Git, and back it up. An app published with it cannot be updated without it:

   ```bash
   keytool -genkey -v -keystore android/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```

2. Copy `android/key.properties.example` to `android/key.properties` and fill in the passwords. Both files are git-ignored.
3. Build as above.

### Publish a release

Pushing a version tag builds the APKs on GitHub ([`release.yml`](.github/workflows/release.yml)) and puts them in a **draft** release. Nothing is public until you publish the draft.

Once, store the key under **Settings → Secrets and variables → Actions**:

| Secret | Value |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | The keystore file as Base64. PowerShell: `[Convert]::ToBase64String([IO.File]::ReadAllBytes((Resolve-Path android/upload-keystore.jks))) \| Set-Clipboard` |
| `ANDROID_KEYSTORE_PASSWORD` | Keystore password |
| `ANDROID_KEY_ALIAS` | `upload` |
| `ANDROID_KEY_PASSWORD` | Key password |

For each release:

1. Raise `version` in `pubspec.yaml`, for example `1.0.1+2`. The number after `+` must grow every time, or phones refuse the update. Merge it to `main`.
2. Tag that commit and push the tag: `git tag v1.0.1`, then `git push origin v1.0.1`.
3. Check the draft under **Releases** and publish it.

The build stops if the tag and `pubspec.yaml` disagree, the commit is not on `main`, a test fails or the key is missing.

### Privacy policy

[English](assets/privacy/en.md) · [简体中文](assets/privacy/zh.md) · [繁體中文](assets/privacy/zh_Hant.md). The app shows the same files.

### Application ID

The application ID is `io.github.hakku99.nyanread`. Builds from before it changed (`com.example.nyan_read`) are a separate app to Android: export the reading records there, import the books here, then import the records.

### Build for Windows

`pdfx` ships a CMake script that current CMake rejects. In PowerShell:

```powershell
$env:CMAKE_POLICY_VERSION_MINIMUM = '3.5'; flutter build windows
```

---

## Architecture

The project follows a strict five-layer architecture:

```
Presentation  →  Controller  →  Engine  →  Service  →  Platform / Infra
```

- **Engine** (`ReaderEngine`) is the format-agnostic reading contract; TXT, EPUB, and PDF each have their own implementation.
- **Services** (`DatabaseService`, `ReaderPreferencesService`) own all persistence; widgets never touch SQLite or SharedPreferences directly.
- **State** is managed with `flutter_riverpod` + `get_it`; high-frequency values (progress, brightness) use `ValueNotifier` to avoid full-tree rebuilds.

Full guidelines, protected surfaces, and the architecture roadmap are documented in [`AGENTS.md`](AGENTS.md).

---

## Design System

UI token definitions live in `lib/core/theme/`:

| File | Covers |
|---|---|
| `nyan_colors.dart` | Atomic colour constants + semantic error/success palette |
| `nyan_typography.dart` | Font families, size ladder, weight rules |
| `nyan_spacing.dart` | 8pt grid constants + 44pt min tap target |
| `nyan_radius.dart` | One Paper concentric corner-radius family |
| `nyan_shadows.dart` | Themed shadow/glow-ring tokens |

Theme-sensitive colours must be accessed through `Theme.of(context).extension<NyanTheme>()` — never reference `NyanColors.creamXxx` / `inkNightXxx` directly in widgets. See [`AGENTS.md §4`](AGENTS.md) for the full design philosophy and token truth table.

---

## Development

```bash
# Static analysis
flutter analyze

# Tests
flutter test
```

Commits follow [Conventional Commits](https://www.conventionalcommits.org/): `feat:` / `fix:` / `refactor:` / `perf:` / `docs:` / `test:` / `chore:`, subject ≤ 50 characters.

---

## License

[PolyForm Noncommercial 1.0.0](LICENSE): free to use, change and share for any noncommercial purpose. Commercial use needs separate permission from the copyright holder.

免费供个人及其他非商业用途使用、修改和分享；商业使用须另行取得作者许可。

Bundled fonts and packages keep their own licences; the app lists them under Settings → About → License.
