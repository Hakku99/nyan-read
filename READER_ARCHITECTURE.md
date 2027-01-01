# Reader Architecture Map

This document describes the reader as it is built now. Item numbers such as 01A, 05 or 13 refer to the repair plan summarized in [`docs/READER_HISTORY.md`](docs/READER_HISTORY.md). Rules live in [`AGENTS.md`](AGENTS.md).

## 1. Reader Architecture Overview

The reader is organized as a small layered system:

1. UI layer
   - `ReaderPage` creates the reader session and binds gestures, the One Paper chrome (floating dock that grows in-place into Chapters/Settings sheets), overlays, and menu UI.
   - `ReaderMenu` gates visible controls using `ReaderCapabilities`.
   - `ChapterListWidget` renders the table of contents from typed `ReaderChapter` data.

2. Session controller layer
   - `ReaderController` is the orchestration point for one open book.
   - It owns the active `ReaderEngine` and delegates specialized concerns to managers.

3. Manager layer
   - `ReadingProgressManager` owns progress polling, save cadence, and restore.
   - `ContentMetaManager` owns chapters, current chapter sync, bookmarks, highlights, and snippet backfill.
   - `ReaderSettingsManager` owns reader typography/theme settings and persistence.
     Stored background colours are ids: `paintedCanvas` decides what the standard two look like.
   - Reader chrome, its dialogs and the search page use `readerThemeData(canvas)` (AGENTS.md §4). Pages pushed over
     the book that still have the old look get the app theme in the canvas's brightness.

4. Engine contract layer
   - `ReaderEngine` defines the shared engine lifecycle and navigation contract.
   - Optional capability interfaces expose text, search, snippet, page-metrics, visibility and presentation behavior only where it is real.

5. Engine implementation layer
   - `TxtReaderEngine`
   - `EpubReaderEngine`
   - `PdfReaderEngine`

6. Persistence / infrastructure layer
   - `DatabaseService` stores reading positions, progress, bookmarks, and highlights.
   - `ReaderPreferencesService` stores reader UI preferences.
   - `BookSourceAccess` provides file access and source normalization.

### Data Flow Summary

`Book -> ReaderController -> ReaderEngine.initialize() -> chapters + reader widget -> ReadingProgressManager / ContentMetaManager -> DatabaseService / preferences`

The UI does not talk to storage directly. The reader page talks to the controller, the controller talks to managers and the engine, and managers talk to persistence.

## 2. Component Interaction Diagram

```mermaid
flowchart TD
    A["Bookshelf / open book action"] --> B["ReaderPage"]
    B --> C["ReaderController"]
    C --> D["ReaderEngineFactory"]
    D --> E["TXT / EPUB / PDF engine"]

    C --> F["ReadingProgressManager"]
    C --> G["ContentMetaManager"]
    C --> H["ReaderSettingsManager"]

    H --> I["ReaderPreferencesService"]
    F --> J["DatabaseService"]
    G --> J

    E --> K["buildReader() widget tree"]
    E --> L["ReadingPosition"]
    E --> M["ReaderChapter + ChapterLocator"]

    B --> N["ReaderMenu"]
    N --> O["ReaderCapabilities"]
    O --> E

    G --> P["TextReaderCapability?"]
    G --> Q["TextExtractionCapability?"]
    B --> P
```

## 3. ReaderEngine Contract

Current core `ReaderEngine` responsibilities live in [`lib/modules/reader/reader_engine/reader_engine.dart`](./lib/modules/reader/reader_engine/reader_engine.dart).

### Core responsibilities

- `initialize()`
  - Load the source book, parse it, and prepare internal engine state.
- `buildReader(BuildContext context)`
  - Return the widget subtree that renders the book content.
- `goToPosition(ReadingPosition position)`
  - Restore or jump to a unified reading position.
  - This is the current restore entry point; there is no separate `restorePosition()` method.
- `getCurrentPosition()`
  - Return the current logical reading location.
- `setConfig(ReaderConfig config)`
  - Apply engine-supported reader appearance settings: colours, size, line height, bundled or user font, margins, paragraph spacing, first-line indent, justification. PDF uses only the colours.
- `getProgress()`
  - Return normalized reading progress from `0.0` to `1.0`.
- `seekToProgress(double progress)`
  - Jump to a normalized progress position.
- `getChapters()`
  - Return typed chapter data as `List<ReaderChapter>`.
- `goToChapter(ChapterLocator locator)`
  - Navigate using a typed chapter locator.
- `nextPage()` / `previousPage()`
  - Perform the engine's forward/backward navigation step.
- `hasBottomBar`
  - Indicates whether the engine renders its own bottom information bar.
- `dispose()`
  - Release controller/listener/file resources.

### Contract boundaries

The core contract is now intentionally narrow:
- text highlighting is not part of the base contract
- snippet extraction is not part of the base contract
- page metrics are not part of the base contract

Those behaviors are exposed only through optional capability interfaces.

## 4. Optional Capability Interfaces

Optional capabilities also live in [`lib/modules/reader/reader_engine/reader_engine.dart`](./lib/modules/reader/reader_engine/reader_engine.dart).

### `TextReaderCapability`

Purpose:
- bind text interaction callbacks
- push render highlights into an engine
- read paragraph text for anchor healing and selection workflows

Methods:
- `configureInteractions(...)`
- `setHighlights(List<Highlight>)`
- `getParagraphText(int paragraphIndex)`

Implemented by:
- TXT, EPUB and PDF

Why:
- TXT and EPUB share a paragraph model. In a PDF the "paragraph" is the page: `paragraph_index` of a highlight is the zero-based page, its offsets count UTF-16 units of the page's text.

### `TextSearchCapability`

Purpose:
- find text in the whole book

Methods:
- `search(String query)`: a stream of `ReaderSearchHit` batches in reading order, at most `kMaxSearchHits` in total. Cancelling the subscription stops the work.

Implemented by:
- TXT, EPUB and PDF. TXT and EPUB search their paragraph bytes in an isolate; PDF goes page by page and also matches across line breaks. `text_search.dart` holds the shared matching.

### `TextExtractionCapability`

Purpose:
- extract snippets from the current location
- backfill bookmark text from a stored `ReadingPosition`

Methods:
- `getSnippet()`
- `getTextAtPosition(ReadingPosition position)`

Implemented by:
- TXT and EPUB

Why:
- Both resolve paragraph text reliably; PDF bookmarks show the page number instead.

### `PageMetricsCapability`

Purpose:
- expose page count and current page index only where those values are real and meaningful

Methods:
- `getPageCount()`
- `getCurrentPageIndex()`

Implemented by:
- TXT
- PDF

Not implemented by:
- EPUB

Why:
- TXT has pagination estimation logic.
- PDF has true page numbers.
- EPUB's previous `0 / 0` values were placeholders, so EPUB is intentionally outside this interface.

### `PositionVisibilityCapability`

Purpose:
- tell whether a saved position is on the screen, so the bookmark button can show its state

Methods:
- `isPositionVisible(position)` (read-only; never moves the page)

Implemented by:
- TXT, EPUB (by the line the position points at)
- PDF (by page number)

### `ProgressLookupCapability`

Purpose:
- tell which place a progress value stands for, so the progress bar can name the chapter or page under the finger before it jumps

Methods:
- `positionForProgress(progress)` (read-only; `null` while the book is not ready)

Implemented by:
- TXT and EPUB: the paragraph start nearest to the value; `seekToProgress` goes to the same place
- PDF: the page whose own progress (page / count) is nearest. `seekToProgress` spreads the pages over 0..1 instead and is not its inverse.

### `PagePresentationCapability`

Purpose:
- tell when the target page is ready to be shown, so a page turn does not animate an unfinished page

Methods:
- `waitForPagePresentation(PageTurnRequest request)`: `false` reveals the normal loader without animating

Implemented by:
- EPUB (visible images) and PDF (page image). TXT needs no wait beyond its committed layout.

## 5. Key Models

### `ReadingPosition`

Unified position model used for save/restore and current-location tracking.

Fields:
- `paragraphIndex` (+ optional `paragraphLeadingEdge` / `paragraphTrailingEdge` viewport refinement)
- Optional `textOffset` (UTF-16 in the exact displayed paragraph),
  `textViewportOffset` (normalized reading-line top), `layoutIdentity`, and
  `anchorVersion` (1). Added by item 05 for TXT/EPUB reflow restoration.
- `pageNumber`
- `cfi` (legacy EPUB field — read for backward compatibility, no longer written)
- `chapterIndex`
- `enumVersion` (EPUB only: the paragraph enumeration the position was saved
  under; a marker, never consulted on restore)

Usage:
- TXT uses `paragraphIndex` + viewport edges + optional text anchor; the runtime
  snapshot remains a `TxtReadingPosition` for existing consumers.
- PDF uses `pageNumber`
- EPUB uses `paragraphIndex` + viewport edges (2026-07 self-hosted renderer;
  pre-rework rows also carried a `cfi`, which restore ignores in favor of the
  dual-written `paragraphIndex`)

`ReadingProgressManager` serializes and restores this model through `DatabaseService`.

TXT/EPUB mode and reflow restoration (05, 2026-10-22):

- `ReaderPage` keeps `SmoothPageReader` mounted in every mode; `enabled` only
  controls horizontal tap handling. A mode change cancels an undispatched old
  capture/animation. A stable keyed live-reader slot also prevents animation
  start/end from remounting the engine body. Mode-only changes preserve the live
  scrollable and paint. The live body has its own repaint boundary so translating
  it does not repeatedly paint paragraph text. Snapshot resolution and transition
  timing are unchanged.
- Engines own the last committed viewport snapshot and the accepted restore.
  Text widgets register only mounted geometry handles in `TextLayoutAnchors`;
  no second controller/widget position owner or whole-book layout pass is added.
- Anchors use the actual `RenderEditable` line/caret geometry, including the
  actual font, heading style, padding and text scaling. Capturing the last
  committed frame avoids sampling already-rescaled text with old viewport edges.
  Build-phase progress reads never query render geometry, and detached text
  handles are ignored; measurement belongs to commands/committed-frame callbacks.
- Layout identity includes format, platform, locale/direction, viewport size,
  typography and scaled body/heading sizes. Matching layouts retain exact edges;
  changed layouts restore the original character on the first reading line.
  The accepted character survives repeated reflows until navigation/scrolling
  changes the reading location. Boundary correction must finish before the
  restored pixels are committed. When a short book fits entirely in the new
  viewport, the still-visible retained paragraph remains the logical position
  (including progress/chapter selection), even below the top of the viewport.
  Scrolling or a new drag releases that exception. A partially visible final
  text line is a valid fallback when no fully visible line remains in its row.
- Reflow targets stay authoritative for saves until layout commits. A paint-only
  gate suppresses intermediate paragraph-start frames; new drags can supersede
  restoration. The page painted before stays on screen meanwhile, so dragging
  the font size never empties the page. The first restore after opening, and a
  viewport that changes size, have no such page and stay hidden. Stale serials cannot overwrite newer navigation or layout.
- The JSON change is additive; unknown/invalid optional anchor fields fall back
  safely. Old records without text offsets keep legacy edge/paragraph recovery;
  their exact former text cannot be reconstructed after reflow. Existing JSON
  columns need no schema migration. Older builds ignore the new keys and may
  discard the precision when saving again. Fonts/rendering changes require
  reviewing the layout/anchor version before reusing historical geometry.
- Paragraph enumeration, highlights, chapter locators, progress percentages and
  PDF positioning remain unchanged. Clipped EPUB image slots use the existing
  edge fields to recover their row-relative position after reflow (item 10).

### `ChapterLocator`

Typed navigation payload for chapter jumps.

Fields:
- `chapterIndex`
- `pageNumber`
- `contentIndex`

Usage:
- TXT chapter navigation uses `chapterIndex` as the starting paragraph index
- PDF chapter navigation uses `pageNumber`
- EPUB chapter navigation uses `contentIndex`

### `ReaderChapter`

Typed TOC / chapter list item.

Fields:
- `title`
- `locator`
- `index`
- `isSynthetic`

Usage:
- `ReaderEngine.getChapters()` returns `List<ReaderChapter>`
- `ChapterListWidget` renders it directly
- `ContentMetaManager` uses `ReaderChapter.locator` for previous/next chapter navigation

### `ReaderCapabilities`

UI-facing capability matrix. Since P2-4 each capability is a `CapabilityLevel` (`none / limited / full`) rather than a boolean; `supportsXxx` boolean getters remain as convenience wrappers (`level != none`).

Fields:
- `typography: CapabilityLevel`
- `theme: CapabilityLevel`
- `highlights: CapabilityLevel`
- `annotations: CapabilityLevel`
- `pageAnimation: CapabilityLevel`
- `chapterNavigation: ReaderChapterNavigation` (`none / semantic / synthetic`)

Usage:
- `ReaderMenu` hides unsupported controls
- `ReaderPage` hides TOC drawer behavior for engines without chapter navigation
- managers use capabilities to decide whether highlight flows should run

## 6. Engine Responsibilities and Capability Matrix

### TXT engine

File: [`lib/modules/reader/reader_engine/txt/txt_reader.dart`](./lib/modules/reader/reader_engine/txt/txt_reader.dart)

Role:
- decode TXT bytes (UTF-8, UTF-16, GBK or Big5, detected from the content, or
  the encoding the user picked: `ReaderPreferencesService.txtEncodingFor`).
  Picking one reopens the book with a new controller; line indexes stay valid
  between UTF-8, GBK and Big5, which share the line break byte
- split content into paragraphs
- detect chapters from text patterns
- render paragraph list with highlights
- estimate pagination and expose page metrics

Core characteristics:
- paragraph-based reading model
- chapter detection is regex-based
- highlight rendering and anchor healing are supported
- pagination is layout-sensitive and cached by layout key

The TXT page estimate uses the selected font family and the effective size
from `TextScaler.scale(fontSize)` as part of the layout key. The estimator
measures a sample at one text style, so the scaled size identifies its input
even for nonlinear scaling. Viewport and typography changes both request an
estimate. The engine records the requested key before checking in-flight work
and publishes results only for that key. Returning from A to B to A can reuse
A's pending estimate, while a late B result cannot replace it. The estimate
feeds the page bar. Navigation and restore use viewport anchors separately.

Navigation and restore (01A/02, 2026-10-19):
- Single visible paragraphs at least one viewport high advance by 0.92 of the
  actual content viewport, including across their trailing edge. Ordinary
  paragraph selection retains its existing viewport-distance policy.
- TXT uses the public Flutter `ScrollPosition` obtained from scroll metrics for
  pixel motion. It does not pass negative alignment to `ItemScrollController`
  or import dependency internals. Adjacent turns avoid the positioned list's
  two-list `scrollTo` transition.
- While the system disables animations, every engine jumps to the same target in
  swipe mode too: scroll positions ignore that setting on their own.
- Restore synchronously establishes an index anchor and applies its saved
  leading-edge pixel offset before the next paint. Pre-attachment targets stay
  in the engine and are applied once metrics become available; the initial
  uncorrected layout is hidden. `getCurrentPosition()` reports the accepted
  target until that layout commits, protecting concurrent saves.
- A mounted restore Future completes after the target frame; a pre-attachment
  request returns once accepted so initialization can proceed to mount the view.
- Navigation generations prevent superseded restore completion from replacing
  a newer target. Layout changes cancel old driven motion; teardown detaches
  the public scroll position. Same-layout backward history keeps pixel anchors.
- `ReadingPosition` JSON, paragraph enumeration, database schema, progress and
  page-count estimation are unchanged. Old index-only positions still work.
  Item 05 subsequently adds optional character anchors and stable mode switching.

TXT turn-history validity (04, 2026-10-22):
- Up to 48 completed forward turns retain both start and end viewport anchors.
  Previous reuses an anchor only when its endpoint matches the current paragraph,
  edges, scroll offset and viewport epoch within two logical pixels.
- User drag/scroll notifications invalidate history immediately; endpoint checks
  also reject unannounced external movement. Explicit navigation, font/size/mode
  changes, teardown and a replacement scroll position invalidate old records.
- A turn Future completes after the resulting frame so history records actual
  layout. Canceled, superseded, incomplete and no-op turns create no records.
  Even a boundary no-op supersedes an earlier animation and stops its motion.
- The unused forward stack is removed. Distance selection and the 300 ms vertical
  animation remain unchanged; the current engine position remains authoritative.
- No public signatures, position JSON, persistence schema, paragraph enumeration
  or page-count estimation change. Clearing history on a layout change does not
  itself provide cross-layout anchoring; item 05 adds that separately.

The shared `SmoothPageReader` waits for paint using `endOfFrame`, reserves a
turn before asynchronous snapshot capture, and falls back to one direct turn
when capture is unavailable. It no longer reads `debugNeedsPaint` in production.
Capture/animation disposal and dispatch failures release the turn reservation.
Item 08 replaces the midpoint switch with a preparation phase: the outgoing
snapshot covers the live reader, navigation runs once, and the 360 ms slide
starts only after target presentation is ready. The engine remains the sole
owner of position; cancelling presentation never rolls back accepted navigation.
The target snapshot uses a painted frame. In item 13C, the controller opts
EPUB into reusing the final frame awaited by its readiness callback after the
visible image checks. If Flutter already has another frame scheduled, the turn
waits for that paint before capturing. Readiness without the EPUB paint opt-in
still waits for a frame after the callback. The private `frameReady` capture
path reads the selected frame directly, since another `endOfFrame` from idle
would schedule an extra covered frame. Outgoing capture waits for paint as well.
EPUB widget tests compare the reused text and illustration pixels with the
settled target. The turn pipeline also covers delayed image paint, cancellation
and timeout. These tests verify frame order and pixels. Device latency remains
unmeasured for this change.

`PageTurnRequest` invalidates capture, queued navigation and image waits on
layout/mode changes, overlay opening, backgrounding, disposal or the UI deadline.
`ReaderController.nextPage/previousPage` accept an optional request; existing
callers remain source-compatible. Queue failures now reach their caller while a
separate recovery future keeps the queue usable. `currentPosition` delegates to
the engine, and `waitForPagePresentation` is the UI-facing readiness entry point.
No `ReaderEngine` navigation signature, position JSON or database schema changes.
The reader body's narrow selector includes mode and typography/color inputs as
well as `renderEpoch`: the preferences service provider alone does not subscribe
to its notifier. A programmatic preference change must update the gesture surface
and cancel old presentation even without an unrelated parent rebuild.

The additive optional `PagePresentationCapability` exposes
`waitForPagePresentation(PageTurnRequest)`. PDF waits on the existing public
`PdfPageImageProvider` for the target page; EPUB waits on mounted visible image
blocks and their existing decode cache. TXT uses its completed navigation layout
plus a committed frame. Image listeners are removed on completion/cancellation;
the capability owns neither a second position nor a second image cache.

Capture has a 350 ms deadline and navigation/readiness each have a 1500 ms
deadline, bounded by the reader's overall 3 s request. A late GPU capture is
disposed and cannot dispatch navigation; only one capture can remain pending.
Unavailable captures fall back to one direct navigation. A target-image timeout
reveals the reader's normal loading state instead of animating an unready page.
Navigation errors reach the existing localized error feedback.

The live body stays mounted throughout preparation and animation.

Rendering of a turn (item 13: this code is in production, but its overall
performance acceptance has not passed; see `docs/READER_HISTORY.md`):
- The live body stays in one repaint boundary, and only that body is captured.
  Snapshots keep device pixel resolution and use bilinear sampling while moving.
- TXT/EPUB also capture the ready target once and suppress live painting with a
  static opacity 0 during the slide; layout and state stay mounted. Both images
  are disposed when presentation ends. The target image is limited to 16 MiB;
  larger viewports or an unavailable capture keep live painting.
- PDF already paints an image and uses only the outgoing capture.
- Do not trade this for lower-resolution snapshots, a shorter animation or a
  whole-book layout cache.

G1 routes ordinary horizontal touch drags from the text selection recognizer
into the reader's existing navigation callbacks. `ReaderSelectableText` uses
public `EditableText` / `TextSelectionGestureDetectorBuilder` APIs, retaining
native long-press selection, handles and vertical scrolling. `ReaderTextGestures`
provides UI routing only; position and paragraph layout ownership do not change.
See `docs/READER_HISTORY.md`.
G2 moves horizontal taps into the winning text recognizer: side-zone touch
multi-taps navigate without selecting words; center single taps wait for the
double-tap window while center pointer-down immediately cancels presentation.
Mounted selection ownership and input epochs suppress navigation during selection
and invalidate delayed controls after a newer input. No reading position is
stored in this UI registry. See `docs/READER_HISTORY.md`.

Implements optional capabilities:
- `TextReaderCapability`
- `TextExtractionCapability`
- `TextSearchCapability`
- `PageMetricsCapability`
- `PositionVisibilityCapability`
- `ProgressLookupCapability`

### EPUB engine

File: [`lib/modules/reader/reader_engine/epub/epub_reader.dart`](./lib/modules/reader/reader_engine/epub/epub_reader.dart)

Role (2026-07 self-hosted stack — no epub_view/epubx dependency):
- parse the package via `epub_package_parser.dart` (container/OPF/NCX/nav)
  and linearize chapter HTML into paragraphs in a helper isolate
  (`epub_parse_helpers.dart`); images/fonts are never eagerly decompressed
- content enumeration is **spine-primary** (2026-07, enumeration v2): every
  spine file is linearized exactly once in spine order; TOC-referenced files
  missing from the spine are appended afterwards; the flattened TOC only
  maps titles/anchors into that stream (`kEpubEnumerationVersion`). Chapter
  start indexes may be non-monotonic for TOCs listed out of spine order —
  `ContentMetaManager` scans for `max start <= current`, it does not bisect
- render paragraphs through the same `ScrollablePositionedList` +
  `HighlightableText` machinery as TXT
- map the TOC tree into typed `ReaderChapter` with an id → paragraph anchor map
- restore and persist location by absolute paragraph index; EPUB payloads
  written since the spine-primary switch carry `enumVersion` in their JSON
  (forensic marker, never consulted on restore)
- **enumeration v3 (2026-11):** `<svg><image xlink:href|href>` pages emit image
  paragraphs, and `<rt>`/`<rp>` text is dropped from the base text. Books
  with svg images gain slots (a Sigil cover page shifts every later index by
  1), so their stored positions/bookmarks/progress drift once — there is no
  remap for those. Highlights self-heal: `ContentMetaManager._healHighlights`
  falls back to `AnchorHealer.findHealedInWindow` (±20 paragraphs; the full
  `pre+exact+post` signature is searched across the whole window first,
  nearest first and forward before backward, and only then is the lenient
  same-paragraph match tried) and writes the new `paragraph_index` back. The
  fast path also requires the stored context to still surround the offsets.
  Rows without context heal only to a text that is unique in the window;
  otherwise they stay out of rendering (the DB row is kept). Only svg images
  that the archive can serve count as slots (not `defs`/`pattern`/`mask`
  content, `data:` or remote hrefs). Books without svg images keep the same
  paragraph indices as v2, but ruby books change paragraph TEXT: a highlight
  whose selection or context includes annotation text no longer matches and
  does not heal

Core characteristics:
- progress is paragraph based rather than page based
- chapter navigation uses `contentIndex`
- typography/theme/highlights are engine-driven (`ReaderConfig` +
  `TextReaderCapability`), like TXT
- page metrics are intentionally not exposed
- inline formatting (bold, italics, underline, sup/sub, ruby, links), block
  styles (headings, lists, quotes, alignment) and tables are kept beside the
  paragraph text, which they never change: paragraph indices and offsets are
  the same as without them. Book fonts, sizes and colours are dropped, and so
  are CSS selectors with combinators or ids
- a tap on a link reaches the reader through `onLinkTapped`: footnotes open in
  a sheet, inner links jump with a way back, web links ask before opening

Paragraph progress (14): each paragraph or image slot has equal weight.
The engine divides the anchor index plus the fraction of that slot above the
viewport by the slot count. During restore it uses the accepted target and its
edges when available. Missing edges contribute zero fractional progress, and a
detached viewport retains the last estimate. The value reaches 1.0 when the
scrollable viewport reaches its end with the final slot's trailing edge visible.
Incomplete estimates are capped at 99.49% so whole-percent labels cannot round
up to completion. Progress seeks still map to a whole paragraph using the
legacy normalized seek formula. Saved position anchors remain the source of
exact restore locations.

Navigation and restore (03, 2026-10-22):
- Adjacent EPUB turns move 0.92 of the actual content viewport, clamped at
  document boundaries. Counting visible paragraphs is no longer used: a
  partially visible paragraph may still contain many unread screens.
- Pixel movement uses the public Flutter ScrollPosition. Tap mode jumps under
  the existing horizontal wrapper; vertical mode retains its 250 ms curve.
- Up to 48 completed turn anchors support reverse traversal, including a
  shortened boundary turn. Anchors are invalidated by gestures, explicit
  navigation, layout/image size changes, or mismatched viewport geometry.
- Index navigation and saved leading-edge offsets are applied synchronously
  before the target paint. The engine retains a pre-mount restore and reports
  that accepted target until its layout completes; Book metadata also retains
  the full position. Generations reject stale async completions.
- Chapter, bookmark and progress seeks share this immediate restore path;
  vertical progress seeks no longer use the positioned list's two-list
  animated transition. Adjacent vertical turns remain animated.
- Image slots store the full ZIP path resolved from the actual chapter
  directory. Exact path spelling wins, with a unique case-insensitive full
  path as a fallback. Missing or ambiguous resources keep their image slots
  and show the load error. This preserves paragraph and chapter indexes.
  The streaming extractor opens that exact entry in an isolate.
- EPUB image retention (16) shares one in-flight extraction and first decode
  per resolved ZIP path. Mounted blocks and presentation waits pin their
  data. The idle encoded-byte LRU retains up to 32 images and 16 MiB per
  engine, dropping the matching completed Flutter cache entry on eviction
  without clearing live tracking. Flutter still owns decoded images and
  their live listeners.
  First-decoded dimensions outlive byte eviction within the session so known
  slots keep the same geometry on the first remounted frame and while reloading
  or showing an error. A first-time size change still invalidates turn history.
  Closing the engine detaches decode waits and discards late results.
- Cold and reflowed image restores (10) apply the saved clipped fraction to
  the laid-out row, including its paragraph gap. A cold placeholder provides
  provisional geometry until the target image reports its decoded size. A
  visible target remains the logical anchor if a book boundary clamps the
  restore. An actual scroll or newer navigation supersedes that anchor.
- After the target frame paints, EPUB readiness checks the visible image
  blocks again and waits for any newly visible block or pending restoration.
  Stable pages use the same ready frame. Cancellation or the existing
  preparation timeout during readiness reveals the accepted navigation.
- No public method signatures, position JSON fields, enumeration version,
  paragraph ordering, database schema or dependencies change. Item 05 adds
  cross-layout text anchoring. Item 08 adds shared target readiness and
  cancellation, described above and in `docs/READER_HISTORY.md`;
  item 13 remains separate.

Implements optional capabilities:
- `TextReaderCapability`
- `TextExtractionCapability`
- `TextSearchCapability`
- `PositionVisibilityCapability`
- `ProgressLookupCapability`
- `PagePresentationCapability`

### PDF engine

File: [`lib/modules/reader/reader_engine/pdf/pdf_reader.dart`](./lib/modules/reader/reader_engine/pdf/pdf_reader.dart)

Role:
- open PDF through `pdfx`
- restore and persist location by page number
- expose the document's outline as chapters, or an entry every ten pages when it has none

Core characteristics:
- true page-number navigation
- two libraries: pdfx draws the pages, `pdfrx_engine` (PDFium) opens the same
  file for outline and text behind `PdfTextSource`. If that fails the book
  still opens, without text. It is off on Windows and Linux: on Windows both
  would call one `pdfium.dll` from two threads, which PDFium does not allow
- `PdfiumDocument` lets PDFium draw the pages as well, for files pdfx cannot
  open. That includes encrypted ones: pdfx takes no password on phones. The
  engine reports `PdfPasswordRequired`, `unlock()` tries a password, the next
  `initialize()` shows the document. Passwords are not stored and nothing
  decrypted is written to disk
- `PdfPageOverlay` lies on each page image, inside the zoom, through the
  vendored photo_view's `PhotoViewImageScope`: selection, handles, highlights
- night mode: on dark canvases a colour matrix maps paper to the canvas colour
  and ink to the text colour, keeping hues. Photos are recoloured as well
- scanned PDFs have no text: nothing to select, highlight or find
- the chapter list waits for the document's page count independently of
  position restoration and viewport attachment

PDF location restoration during loading (item 06):
- `initialize()` still returns before document loading finishes. After
  initialization, the engine retains one latest pending page/progress target;
  chapter jumps and early page turns participate in the same navigation order.
  This is a requested target, not a second owner of the current position.
- Document resolution alone is insufficient: pdfx 2.9.2 reports document success
  before its PageView attaches. A private viewport widget releases navigation
  after the loaded view's frame, using public pdfx APIs and no fixed delay.
  Unmounted callbacks cannot mark a detached viewport ready; remounting also
  checks an already-loaded document.
- Page targets are clamped to the document's page range. A pending progress
  target resolves against the loaded page count, including any subsequent early
  next/previous steps. Newer requests supersede older requests rather than
  replaying an old restore over a later user action.
- Navigation futures wait until the target is handed to the mounted page
  controller. Superseded requests and disposal release waiters without replay;
  document-open errors reject pending/future navigation, while PdfView displays
  its existing error state. Completion does not imply decoded page pixels;
  `waitForPagePresentation` remains the separate presentation readiness gate.
- Public method signatures and database persistence are unchanged. Targeted
  regressions are in `test/pdf_page_presentation_test.dart`; these channel-based
  tests establish lifecycle/order behavior, not native rendering performance.

PDF native resource ownership:
- The engine owns the opened `PdfDocument`. In pinned pdfx 2.9.2,
  `PdfController.dispose()` releases only the page controller, so engine disposal
  separately schedules document closure exactly once, including late opens.
- Every page-image future submitted through the page builder is observed until
  completion. pdfx resolves it only after its `finally` closes the native page;
  cleanup drains all such futures, including queued requests, before closing
  the document. Waiting only for the renderer would race native page closure.
- A non-failing load-settlement signal separates cleanup from the original
  document-open error. The existing loader/navigation paths report that error;
  disposal does not re-await a rejected document future or close a missing
  document.
- Temporary source deletion follows successful document closure (or failed-open
  settlement when no document exists). Close failure is reported through
  `FlutterError.reportError` and leaves the temporary source intact. Cleanup is
  asynchronous because the public `dispose()` contract remains synchronous;
  it adds no fixed delay and does not block the UI.
- `test/pdf_document_lifecycle_test.dart` covers normal/repeated disposal, late
  loading, in-flight rendering, page closure, queued requests, failed open,
  temporary-file ordering and close failure. Rendering dimensions, page cache
  policy and position restoration are unchanged. Item 13B-4's performance
  variation and complex-PDF coverage remain open; resource cleanup is not a
  demonstrated fix for the historical slow frames.

Implements optional capabilities:
- `PageMetricsCapability`
- `TextReaderCapability`
- `TextSearchCapability`
- `PositionVisibilityCapability`
- `ProgressLookupCapability`
- `PagePresentationCapability`

### Capability matrix

| Engine | Typography | Theme | Highlights | Annotations | Page Animation | Chapter Navigation | TextReaderCapability | TextExtractionCapability | PageMetricsCapability | TextSearchCapability | PositionVisibilityCapability | ProgressLookupCapability | PagePresentationCapability |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| TXT | full | full | full | full | none | semantic | Yes | Yes | Yes | Yes | Yes | Yes | No |
| EPUB | full | full | full | full | none | semantic | Yes | Yes | No | Yes | Yes | Yes | Yes |
| PDF | none | limited | limited | limited | none | synthetic¹ | Yes | No | Yes | Yes | Yes | Yes | Yes |

¹ Declared statically; chapters from a real outline have `isSynthetic == false`.

## 7. Navigation and Restore Flows

### Book open flow

1. A `Book` is passed into `ReaderPage`.
2. `ReaderPage` creates `ReaderController(book)`.
3. `ReaderController` creates the active engine via `ReaderEngineFactory.create(book)`.
4. Controller constructs:
   - `ReaderSettingsManager`
   - `ContentMetaManager`
   - `ReadingProgressManager`
5. `ReaderController._loadBook()` executes:
   - `engine.initialize()`
   - `metaManager.loadChapters()`
   - `progressManager.restoreLastPosition()`
   - `metaManager.syncCurrentChapterFromPosition(...)`
   - `metaManager.loadHighlights()`
6. `ReaderPage` displays `engine.buildReader(context)`.

### Progress restore flow

1. `ReadingProgressManager.restoreLastPosition()` queries `DatabaseService.getBookPosition(book.id)`.
2. Stored payload is decoded into `ReadingPosition.fromJson(type, payload)`.
3. The manager calls `engine.goToPosition(position)`.
4. After restore, the manager refreshes current engine position/progress.
5. Legacy EPUB rows that carry a `cfi` fall back to the saved normalized progress if the restore leaves the engine at the start. Positions saved today have no such fallback.

### Progress save flow

1. `ReadingProgressManager` polls the engine periodically and on save events.
2. `engine.getCurrentPosition()` returns a unified `ReadingPosition`.
3. `engine.getProgress()` returns normalized progress.
4. The manager writes both to `DatabaseService.updateBookPosition(...)`.

### Chapter navigation flow

1. `ContentMetaManager.loadChapters()` gets `List<ReaderChapter>` from the engine.
2. `ChapterListWidget` renders those `ReaderChapter` items.
3. UI taps call `ReaderController.jumpToChapter(index, chapter.locator)`.
4. Controller delegates to `ContentMetaManager.jumpToChapter(...)`.
5. The manager calls `engine.goToChapter(locator)`.
6. The manager then resyncs current chapter index and saves progress.

### Progress bar flow

1. While the bar is dragged, `ReaderController.positionForProgress(...)` gives the place and the dock shows its chapter, or its page in a PDF. The book does not move.
2. On release `ReaderPage` calls `jumpWithReturn(...)`, the path search results and links use. The jump itself does not save; the 30 s autosave, pausing and leaving do.
3. The toast above the dock leads back to where the first drag began, until the controls close or the reader moves another way.
4. A PDF without an outline steps by page: its synthetic chapters are only marks every ten pages.

### Highlight / bookmark text flow

1. Selection events in all three formats are bound through `TextReaderCapability.configureInteractions(...)`.
2. `ContentMetaManager` uses `TextReaderCapability.getParagraphText(...)` for anchor healing.
3. Bookmark creation uses `TextExtractionCapability.getSnippet()`.
4. Bookmark snippet backfill uses `TextExtractionCapability.getTextAtPosition(...)`.

## 8. Main Files

- [`lib/modules/reader/reader_page.dart`](./lib/modules/reader/reader_page.dart)
- [`lib/modules/reader/controllers/reading_progress_manager.dart`](./lib/modules/reader/controllers/reading_progress_manager.dart)
- [`lib/modules/reader/controllers/content_meta_manager.dart`](./lib/modules/reader/controllers/content_meta_manager.dart)
- [`lib/modules/reader/controllers/reader_settings_manager.dart`](./lib/modules/reader/controllers/reader_settings_manager.dart)
- [`lib/modules/reader/reader_engine/reader_engine.dart`](./lib/modules/reader/reader_engine/reader_engine.dart)
- [`lib/modules/reader/reader_engine/txt/txt_reader.dart`](./lib/modules/reader/reader_engine/txt/txt_reader.dart)
- [`lib/modules/reader/reader_engine/epub/epub_reader.dart`](./lib/modules/reader/reader_engine/epub/epub_reader.dart)
- [`lib/modules/reader/reader_engine/pdf/pdf_reader.dart`](./lib/modules/reader/reader_engine/pdf/pdf_reader.dart)
- [`lib/modules/reader/widgets/chapter_list_widget.dart`](./lib/modules/reader/widgets/chapter_list_widget.dart)
- [`lib/modules/reader/widgets/reader_menu.dart`](./lib/modules/reader/widgets/reader_menu.dart)

## 9. Remaining Technical Debt

The reader architecture is much cleaner than before, but a few cleanup items remain:

1. Compatibility wrappers for old engine-specific positions still exist.
   - `TxtReadingPosition`
   - `EpubReadingPosition`
   - `PdfReadingPosition`
   These are now mostly thin wrappers around `ReadingPosition`.

2. PDF chapter data is synthetic when the file has no outline.
   - `ReaderChapter` supports `isSynthetic`, but there is no richer typed distinction yet.

3. TXT page metrics are estimated, not exact layout pages.
   - They are still useful, but should not be interpreted as a universal page abstraction.

## 10. Future Extension Points

The current architecture is well positioned for incremental extension:

1. Add a new engine
   - implement `ReaderEngine`
   - add only the optional capabilities that are real
   - declare `ReaderCapabilities`

2. PDF text layer on Windows
   - needs page drawing to move from pdfx to pdfrx as well, so that one library owns PDFium

3. Add typed synthetic navigation models
   - if PDF TOC evolves, split semantic chapters from synthetic navigation more explicitly

4. Add text-to-speech
   - text-capable engines can expose another optional capability instead of expanding the core contract

5. Add advanced page metrics
   - if future engines support reliable page semantics, extend `PageMetricsCapability` instead of widening `ReaderEngine`
