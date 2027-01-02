# Viora

<!-- Written in ASD-STE100 Simplified Technical English style:
     short sentences, active voice, one instruction in each sentence. -->

## 1. General

Viora (based on upstream `subhashhhhhh/Velvet`, MIT) is a native YouTube client for macOS. It is free and open source (MIT). People install it from GitHub Releases (`sayon999-d/viora`) and the Homebrew cask (`Casks/viora.rb`), and it updates itself. Each change goes to real users, not only to the maintainer.

The primary goal is low memory usage. Each change must keep memory usage low.

Viora uses these items:

- macOS 15 (Sequoia) or later, on Apple silicon and Intel. Do not use APIs that need a later macOS without an `#available` check. Do not add code or downloads that only work on one processor; use `#if arch(x86_64)` where they differ (as in `ToolManager` and `ReleaseFeed`).
- Two project files: `Viora.xcodeproj` (Xcode 27 format) and `project.yml` (xcodegen, for Xcode 26). Bundle ID is `com.sayon.viora`. URL scheme is `viora://` (with `velvet://` as a legacy fallback). Keep the build settings the same in the two files. `install.sh` selects the correct one.
- Releases are built and signed with `"Viora Self-Signed"` by `.github/workflows/release.yml`, which also updates `updates/latest.json` and `Casks/viora.rb`.
- Swift 6 and SwiftUI. The default actor isolation is the main actor.
- mpv (MPVKit 1.0.0) for playback.
- yt-dlp and a JavaScript runtime (deno) to get the stream URLs. `ToolManager` downloads and updates these tools.
- The InnerTube WEB API for feeds, the watch page, comments and account actions.

## 2. Source structure

All source files are in `Viora/`. The unit tests are in `VioraTests/`.

| Folder | Contents |
|---|---|
| `App/` | `AppModel` (central state, navigation, PiP logic, debug hooks), app entry, memory relief. |
| `InnerTube/` | API client, JSON types, parsers for videos, the watch page, library, live chat. |
| `Auth/` | Google sign-in (cookie capture in a web view), session storage. |
| `Security/` | Keychain session storage (`SecureSessionStore`) and migration helpers. |
| `Models/` | Value types: `Video`, `WatchDetails`, `Account`. |
| `Playback/` | mpv player, player view and controls, session, stream resolver, SponsorBlock, PiP, captions, Now Playing, live chat. |
| `Feeds/` | Home feed, topic chips, video cards, DeArrow. |
| `Library/` | History, Watch Later, Playlists, watch progress. |
| `Channels/` | Channel pages. |
| `Shorts/` | Vertical Shorts player. |
| `Settings/` | `Preferences` and the settings window. |
| `Tools/` | yt-dlp and runtime download, checksum check, rollback, process runner. |
| `Downloads/` | Videos saved for offline viewing: separate video and audio files that mpv plays together, so they play in Viora only. |
| `Updates/` | Viora's own updates: release feed, signature check, installer. Signing and releases: `docs/signing.md`, `.github/workflows/release.yml`, `scripts/release.sh`. |
| `Images/` | Image pipeline (downsampling, memory cache, PiP trim), animated images. |
| `Views/` | Root view, shared controls (`Controls.swift`: `Chip`, `SegmentedTabs`; use these, not the system segmented picker), the custom sidebar (`Sidebar.swift`) and top bar (`TopBar.swift`), window-level player layer. Pages put their Back button, title and actions in the top bar with `.topBarBack`, `.topBarTitle`, `.topBarActions` and `.topBarRefresh`, not with `.toolbar`. |

The website is in `site/`: Astro, static files on Cloudflare Workers. Cloudflare's build runs `npx wrangler deploy` in `site`; `site/wrangler.jsonc` makes that build the site (`npm run build`) and upload `dist`. Do not add the Astro Cloudflare adapter: it builds the pages in the Workers runtime, which cannot read the files outside `site`. It reads the version and download links from `updates/latest.json` at build time, and its changelog page from `docs/releases/*.md` (versions up to the manifest's), so a release needs no change to the site. Keep its text and its memory figures (`site/src/data.ts`) the same as the README. Write the text pages (help, privacy, shortcuts, open links, the memory write-up) in ASD-STE100 Simplified Technical English, as the README. The link-preview cards are React components in `site/scripts/og/render.jsx`; run `npm run og` in `site` after a change to them or to the memory figures, and commit `site/public/og`. `/watch?v=<id>` on the site hands a video to the app through `viora://watch` (`YouTubeLink.swift`); keep the two formats the same.

## 3. Rules for code

1. Parse InnerTube responses with recursive searches. Do not use long fixed paths. YouTube changes its layouts frequently.
2. Do parsing and network work off the main actor. Use `nonisolated` types and `@concurrent` functions.
3. Do not keep large JSON trees in memory. Call `MemoryRelief.soon()` after a large parse.
4. Load images through `ImagePipeline`. Do not load full-size images.
5. Keep the mpv options in `MPVPlayer` that control memory and CPU. Do not increase the cache sizes without a measurement.
6. Use the private PIP.framework only through `PictureInPicture.swift`.
7. Add a setting to `Preferences` for each new optional behavior. Add the toggle to `SettingsView`.
8. Write a comment when the reason for code is not clear. Do not write comments that only repeat the code.
9. Do not add analytics, telemetry or crash reporting. Do not add a connection to a new service without a reason. List each service that Viora connects to in README §3.
10. Keep `README.md` correct. When a change adds or removes a feature, a shortcut or a setting category, update the README in the same commit. The README uses ASD-STE100 Simplified Technical English.
11. Do not make user-visible text that says Viora is a personal app. Write errors and help for users who are not the maintainer.

## 4. Build

To build a Debug version, run this command:

```sh
xcodebuild -project Viora.xcodeproj -scheme Viora -derivedDataPath <scratchpad>/dd \
  CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY="Viora Self-Signed" DEVELOPMENT_TEAM="" OTHER_CODE_SIGN_FLAGS="--timestamp=none" build
