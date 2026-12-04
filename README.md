# Marginleaf

A small, fast, native Mac app for reading and editing Markdown, with inline comments you can copy out and hand to someone else (or to an AI agent).

It opens fast, stays small, and does one thing: show a note nicely, or show its source so you can edit it.

> Apple Silicon, macOS 13 or later. Free and open source (MIT).

## Why

AI tools write a lot of Markdown: plans, specs, summaries, documentation. Reviewing it is the awkward part. The raw file is tiring to read, and in a preview you usually can't mark what you want changed, so you end up copying passages into a chat and explaining where each one came from.

Marginleaf lets you read the rendered note, comment on it where you are, and copy all the comments out in one go, each with its quoted passage and line numbers. I built it because I couldn't find an app that combined a good preview with that way of commenting.

Use it to:

- review a plan or spec written by an AI agent and send back precise corrections
- give feedback on a README or design note to a colleague
- read long Markdown comfortably, and fix the source when it's quicker than asking

The loop: open the file, select text or click in a block's left margin, write the comment, press `Shift+Cmd+C`, paste into your agent or chat.

## Features

- **Preview and Source** are the same file in two views. `Cmd+E` switches between them.
- **Preview:** GitHub-flavoured Markdown (tables, task lists, strikethrough, autolinks), images next to the note or from the web, light and dark mode that follows the system, prose in a readable column while tables and code use the full window width.
- **Diagrams:** a ```` ```mermaid ```` block is drawn as a diagram (flowcharts, sequence, timeline, and the rest of what [Mermaid](https://mermaid.js.org) supports), in light or dark. Offline; the library is bundled and only loaded when a note has a diagram. A diagram with a mistake stays as code, with the reason as a tooltip.
- **Source:** a plain native text view with light Markdown colouring. No toolbar, no autocomplete, built to stay responsive on large files.
- **Inline comments**, in both Preview and Source:
  - Select text and press `Option+Cmd+M` (or right-click → Comment), write, `Cmd+Enter` saves.
  - To comment on a whole paragraph, list item, table or code block, move the pointer to its left margin in the Preview: the block is outlined and the pointer turns into a comment bubble. Click to comment.
  - Highlights are yellow; click one to edit or delete it. The toolbar toggle hides them.
  - `Shift+Cmd+C` copies every comment, with the highlighted text and line numbers, as Markdown.
  - Comments live next to the note in `note.md.comments.json`. They follow the text when you edit the note, as long as the passage still starts the same way. Add `*.comments.json` to your `.gitignore` if you don't want them committed.
  - The copied Markdown includes the file's full path on your Mac. Check it before pasting somewhere shared.
- **File explorer** on the left, like a notes vault: `Ctrl+Cmd+S` shows or hides it, `Shift+Cmd+O` picks another folder.
- **Outline** on the right: `Option+Cmd+O` (or the toolbar button) shows a table of contents built from the note's headings, indented by level. Click one and the Preview or Source scrolls to it. It follows your edits.
- **Read aloud:** `Option+Cmd+R` (or the speaker button) reads the note, or just the selected text, with the system voice. Offline, nothing to download. Press again to pause; media keys and AirPods work too. Code blocks are skipped, links are read by their text, tables row by row, and each paragraph is read in its own language. Speed is under *View → Reading Speed*. For a much better voice, install an Enhanced or Premium one in System Settings → Accessibility → Spoken Content → System Voice → Manage Voices, then pick it under *View → Reading Voice*.
- **Find and replace** in Source (`Option+Cmd+F`).
- **Safe saving:** line endings (LF/CRLF), BOM and the trailing newline are preserved, and an unchanged file saves back byte for byte.
- **Live reload:** if the file changes on disk (git, an editor, a script) Marginleaf reloads it, or asks if you have unsaved edits.
- **Careful with untrusted notes:** raw HTML in a note is dropped and the preview runs no scripts. Images from the web are loaded, so the server hosting them can see your IP address.
- **Not supported for now:** footnotes show as plain text, because of an [open bug](https://github.com/github/cmark-gfm/security/advisories/GHSA-84x9-qqwv-3w4q) in the Markdown library.

## Install

You need an Apple Silicon Mac with macOS 13 or later.

1. Download `Marginleaf.dmg` from the [latest release](../../releases/latest).
2. Open it. A window appears with the app and an Applications folder: **drag Marginleaf onto Applications**.
3. First launch: Marginleaf is not signed with an Apple Developer ID (that costs $99 a year), so macOS blocks it the first time. Do either of these once:
   - **macOS 15 or later:** open the app, dismiss the warning, then go to *System Settings → Privacy & Security*, scroll down and click **Open Anyway**.
   - **Any version:** run `xattr -dr com.apple.quarantine /Applications/Marginleaf.app` in Terminal.

   On a company-managed Mac these may be blocked. Check your IT rules before bypassing the warning.
4. Optional, make it the default for Markdown: select any `.md` file in Finder, *File → Get Info → Open with → Marginleaf → Change All…*.

Prefer to build it yourself? See below.

## Build from source

You need a Mac with Xcode or the Xcode command line tools (Swift 5.9 or later).

```sh
git clone https://github.com/fernandomoitinho/marginleaf.git
cd marginleaf
swift test                      # unit tests
bash scripts/make-app.sh        # builds build/Marginleaf.app and build/Marginleaf.dmg
open build/Marginleaf.app
```

`create-dmg` (`brew install create-dmg`) is optional: with it the disk image gets the drag-to-Applications layout, without it you get a plain image.

## How it is put together

```
Sources/MarginleafCore/   Pure Swift, no AppKit, unit-tested:
                          Renderer (Markdown → HTML via cmark-gfm), Style (preview CSS),
                          TextCodec (UTF-8, CRLF, BOM round trips), FenceScanner (code fences),
                          Comments (model, JSON sidecar, copy format),
                          Outline (headings and their source lines),
                          SpeechPlan (what to read aloud: headings, paragraphs, tables).
Sources/Marginleaf/       The app (AppKit + WebKit):
                          MarkdownDocument (NSDocument: read, write, external changes),
                          DocumentWindowController (toolbar, Source/Preview, sidebar),
                          CommentsController (selection, highlights, popover, injected script),
                          MarkdownHighlighter (per-paragraph colouring), SidebarViewController,
                          OutlineViewController (the table of contents),
                          MermaidRenderer (draws ```mermaid blocks from outside the page),
                          SpeechController (read aloud via AVSpeechSynthesizer, media keys),
                          MainMenu, AppDelegate.
Resources/                Info.plist, app icon, disk image background, mermaid.min.js (Mermaid 11, MIT).
scripts/                  make-app.sh (.app and .dmg), smoke.sh (CI launch check).
Tests/MarginleafCoreTests/
```

Design notes:

- The Preview is a `WKWebView` with page JavaScript turned off and a strict Content-Security-Policy. The comment script runs in a separate content world through `WKUserScript`, so it works even though the note's own scripts cannot.
- cmark's `sourcepos` option tags each block with its source lines. That is how a comment made on rendered text gets a line number, and how comments are found again after the file changes.
- Typing only recolours the paragraph being edited, so a keystroke costs the same whatever the file size.
- Saving runs on a background thread from a snapshot taken on the main thread, so a slow disk never freezes the window.

## Contributing

Issues and pull requests are welcome. Please run `swift test` first and keep the app light: no new dependencies unless there is a strong reason. Features that are out of scope on purpose: tabs, split view, PDF export, cross-file search, wikilinks, sync.

## Credits and license

MIT, see [LICENSE](LICENSE). Markdown rendering by GitHub's [cmark-gfm](https://github.com/github/cmark-gfm) through [swift-cmark](https://github.com/swiftlang/swift-cmark) (BSD-2-Clause). Licence texts for bundled code are in [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md), which also ships inside the app.
