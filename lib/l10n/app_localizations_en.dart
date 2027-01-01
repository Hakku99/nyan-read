// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get settingsTitle => 'Settings';

  @override
  String get appearance => 'Appearance';

  @override
  String get themePreset => 'Theme Preset';

  @override
  String get themePresetSubtitle => 'How Nyan Read looks while you read.';

  @override
  String get readingSettings => 'Reading Settings';

  @override
  String get reading => 'Reading';

  @override
  String get readerQuickProgressSubtitle => 'Chapter seek and position';

  @override
  String get readerQuickToolsSubtitle => 'Bookmarks, notes, and full settings';

  @override
  String get readerQuickOpenFullSettings => 'All settings';

  @override
  String get readerMenuBackToQuick => 'Quick';

  @override
  String get readerEdgeBrightnessOn => 'Left edge brightness: on';

  @override
  String get readerEdgeBrightnessOff => 'Left edge brightness: off';

  @override
  String get pageTurnMode => 'Page Turn Mode';

  @override
  String get pageTurnModeSubtitle => 'The direction pages move as you read.';

  @override
  String get pageTurnModeTap => 'Tap to turn pages';

  @override
  String get pageTurnModeSwipe => 'Swipe to turn pages';

  @override
  String get pageTurnModeDisabled => 'Page turning disabled';

  @override
  String get pageTurnModeLeftRight => 'Left-right';

  @override
  String get pageTurnModeUpDown => 'Up-down';

  @override
  String get pageTurnTap => 'Tap';

  @override
  String get pageTurnSwipe => 'Swipe';

  @override
  String get pageTurnDisabled => 'Disabled';

  @override
  String get readerFontFamily => 'Font';

  @override
  String get readerFontFamilySans => 'Sans';

  @override
  String get readerFontFamilySerif => 'Serif';

  @override
  String get pageAnimation => 'Page Animation';

  @override
  String get pageAnimationFade => 'Directional fade transition';

  @override
  String get pageAnimationPaper => 'Subtle paper effect';

  @override
  String get pageAnimationNone => 'No animation';

  @override
  String get pageAnimFade => 'Directional Fade';

  @override
  String get pageAnimPaper => 'Paper';

  @override
  String get pageAnimNone => 'None';

  @override
  String get readingReminder => 'Rest Reminder';

  @override
  String get readingReminderSubtitle =>
      'Nudge me to take a break while reading';

  @override
  String get reminderInterval => 'Rest Interval';

  @override
  String get reminderIntervalSubtitle =>
      'How long to read before we suggest a break.';

  @override
  String reminderMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get reminderEvery15min => 'Every 15 minutes';

  @override
  String get reminderEvery30min => 'Every 30 minutes';

  @override
  String get reminderEvery45min => 'Every 45 minutes';

  @override
  String get reminderEveryHour => 'Every hour';

  @override
  String get reminderEvery90min => 'Every 90 minutes';

  @override
  String get dataManagement => 'Data Management';

  @override
  String get deleteFilesOnRemove => 'Delete Files on Remove';

  @override
  String get deleteFilesOnRemoveSubtitle =>
      'Remove source files when deleting a book';

  @override
  String get lockPrivateShelf => 'Lock Private Shelf';

  @override
  String get tts => 'TTS (Text-to-Speech)';

  @override
  String get ads => 'Ads';

  @override
  String get adsSubtitle => 'Shown in the free version';

  @override
  String get upgradeToPro => 'Upgrade to Pro';

  @override
  String get upgradeToProSubtitle => 'Unlock Private Shelf and more';

  @override
  String get pro => 'Pro';

  @override
  String get admin => 'Admin';

  @override
  String get adminPanelSubtitle => 'Feature flags & privacy controls';

  @override
  String get about => 'About';

  @override
  String get lockPrivacyShelfSubtitle => 'Require PIN to open';

  @override
  String get adminPanel => 'Admin Panel';

  @override
  String get adminPanelTitle => 'Admin Panel';

  @override
  String get adminPanelModeSection => 'Mode';

  @override
  String get adminProModeEnabled => 'Pro Mode Enabled';

  @override
  String get adminProModeSubtitle =>
      'Unlocks all Pro features in this session.';

  @override
  String get adminForceUnlockPrivacyShelf => 'Force Unlock Private Shelf';

  @override
  String get adminForceUnlockPrivacyShelfSubtitle =>
      'Bypass PIN for this session.';

  @override
  String get adminForceProNudge => 'Force Pro Nudge';

  @override
  String get adminForceProNudgeSubtitle =>
      'Show the Pro upgrade card in the ad slot.';

  @override
  String get adminFeatureFlagsSection => 'Feature Flags';

  @override
  String get adminStateOn => 'On';

  @override
  String get adminStateOff => 'Off';

  @override
  String get adminPanelHintTitle => 'For testing only';

  @override
  String get adminPanelHintSubtitle =>
      'Changes here affect only this session. Restart the app to reset to defaults.';

  @override
  String get language => 'Language';

  @override
  String get languageSubtitle => 'App display language.';

  @override
  String get bookDetails => 'Book Details';

  @override
  String get bookDetailsOverviewSection => 'Overview';

  @override
  String get bookDetailsSourceSection => 'Source';

  @override
  String get originalPath => 'Original Path';

  @override
  String get unknownAuthor => 'Unknown author';

  @override
  String get readyToStart => 'Ready to start';

  @override
  String get title => 'Title';

  @override
  String get author => 'Author';

  @override
  String get format => 'Format';

  @override
  String get bookFormatEpub => 'EPUB';

  @override
  String get bookFormatTxt => 'TXT';

  @override
  String get bookFormatPdf => 'PDF';

  @override
  String get privacy => 'Privacy';

  @override
  String get privateShelf => 'Private Shelf';

  @override
  String get publicShelf => 'Public Shelf';

  @override
  String get readingProgress => 'Reading Progress';

  @override
  String get added => 'Added';

  @override
  String get lastRead => 'Last Read';

  @override
  String get lastOpened => 'Last Opened';

  @override
  String get bookDetailsSourceSummaryDownloads => 'Saved from Downloads';

  @override
  String get bookDetailsSourceSummaryImported => 'Imported file';

  @override
  String get bookDetailsFullTitle => 'Full Title';

  @override
  String get fileLocation => 'File Location';

  @override
  String get startReading => 'Start Reading';

  @override
  String get continueReading => 'Continue Reading';

  @override
  String get copyPath => 'Copy Path';

  @override
  String get filePathCopied => 'File path copied to clipboard';

  @override
  String get selectionCopy => 'Copy';

  @override
  String get selectionSearch => 'Search';

  @override
  String get copiedToClipboard => 'Copied to clipboard';

  @override
  String get couldNotOpenBrowserSearchCopied =>
      'Could not open browser — search link copied';

  @override
  String get fileExists => 'File exists';

  @override
  String get fileNotFound => 'File not found';

  @override
  String get fileUnavailableCta => 'File unavailable';

  @override
  String get bookSourceUnavailableNotice =>
      'This book\'s source file may have been moved, renamed, deleted, or access has expired. Import the same file again to restore it; your progress and notes are kept.';

  @override
  String get unknown => 'Unknown';

  @override
  String get never => 'Never';

  @override
  String get backToBookshelf => 'Back to Bookshelf';

  @override
  String get retry => 'Retry';

  @override
  String get reportToDeveloper => 'Report to developer';

  @override
  String get showTechnicalDetails => 'Show technical details';

  @override
  String get hideTechnicalDetails => 'Hide technical details';

  @override
  String get couldNotLaunchEmail => 'Could not launch email client';

  @override
  String get failedToOpenEmail => 'The email app could not be opened.';

  @override
  String get addNote => 'Add Note';

  @override
  String get editNote => 'Edit Note';

  @override
  String get addNoteHint => 'Add a note...';

  @override
  String get deleteHighlight => 'Delete highlight';

  @override
  String get deleteHighlightTitle => 'Delete this highlight?';

  @override
  String get deleteHighlightBody =>
      'The note on it goes too, and neither can be brought back.';

  @override
  String get delete => 'Delete';

  @override
  String get remove => 'Remove';

  @override
  String get undo => 'Undo';

  @override
  String get export => 'Export';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get selected => 'Selected';

  @override
  String get viewDetails => 'View Details';

  @override
  String get moveToPublic => 'Make Public';

  @override
  String get moveToPrivate => 'Make Private';

  @override
  String get selectAll => 'Select All';

  @override
  String get deselectAll => 'Deselect All';

  @override
  String get appTitle => 'Nyan Read ฅ^•ﻌ•^ฅ';

  @override
  String get enjoyReading => 'Enjoy your reading';

  @override
  String get bookshelf => 'Bookshelf';

  @override
  String get listView => 'List View';

  @override
  String get gridView => 'Grid View';

  @override
  String get sort => 'Sort';

  @override
  String get sortBy => 'Sort by';

  @override
  String get sortShelfBy => 'Sort shelf by';

  @override
  String get sortOrderAsc => 'Ascending';

  @override
  String get sortOrderDesc => 'Descending';

  @override
  String get lastReadAsc => 'Last Read Ascending';

  @override
  String get lastReadDesc => 'Last Read Descending';

  @override
  String get addedAsc => 'Added Ascending';

  @override
  String get addedDesc => 'Added Descending';

  @override
  String get titleAsc => 'Title Ascending';

  @override
  String get titleDesc => 'Title Descending';

  @override
  String get sortLastReadAscSub => 'Oldest opened first';

  @override
  String get sortLastReadDescSub => 'Recently opened first';

  @override
  String get sortTitleAscSub => 'A → Z';

  @override
  String get sortTitleDescSub => 'Z → A';

  @override
  String get sortAddedAscSub => 'Oldest first';

  @override
  String get sortAddedDescSub => 'Newest first';

  @override
  String get lockPrivacyShelf => 'Lock Private Shelf';

  @override
  String get unlockPrivacyShelf => 'Unlock Private Shelf';

  @override
  String deleteBooksTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete $count books?',
      one: 'Delete $count book?',
    );
    return '$_temp0';
  }

  @override
  String get actionCannotBeUndone =>
      'Their reading progress, bookmarks and notes are removed too.';

  @override
  String deleteBooksButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete $count books',
      one: 'Delete $count book',
    );
    return '$_temp0';
  }

  @override
  String get alsoDeleteLocalFiles => 'Also delete local files';

  @override
  String get alsoDeleteFilesFromDevice => 'Also delete files from device';

  @override
  String get alsoDeleteFilesFromDeviceDesc =>
      'The original files are deleted for good, not just taken off the shelf.';

  @override
  String get deleteButton => 'Delete';

  @override
  String deletedBooks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Removed $count books',
      one: 'Removed $count book',
    );
    return '$_temp0';
  }

  @override
  String movedBooks(int count, String shelf) {
    return 'Moved $count books into $shelf';
  }

  @override
  String get emptyPrivateShelf =>
      'This private space is empty.\nSelect books from the public shelf and tap the Lock icon to move them here.';

  @override
  String get emptyShelfInstructions =>
      'Your shelf is empty!\nTap the + button below to import some books.';

  @override
  String get importFiles => 'Import Files';

  @override
  String booksSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selected',
      one: '$count selected',
    );
    return '$_temp0';
  }

  @override
  String get readingNow => 'Reading now';

  @override
  String importBooksTo(String shelf) {
    return 'Added to the $shelf. TXT, EPUB and PDF.';
  }

  @override
  String get importBooksTitle => 'Import Books';

  @override
  String get importFilesSubtitle => 'Browse and open .txt, .epub or .pdf';

  @override
  String get addLibraryFolder => 'Add library folder';

  @override
  String get addLibraryFolderSubtitle =>
      'Reference every book inside a folder — nothing is copied';

  @override
  String get libraryFolderEmpty => 'No TXT/EPUB/PDF files found in that folder';

  @override
  String get shelfFilterAll => 'All';

  @override
  String get shelfFilterReading => 'Reading';

  @override
  String get shelfFilterUnread => 'Unread';

  @override
  String get shelfFilterNoMatches => 'No books match this filter';

  @override
  String get supportedFormatsDescription =>
      'Nyan Read currently supports importing TXT, EPUB, and PDF files from your device.';

  @override
  String get importingBooksTitle => 'Importing';

  @override
  String get importingBooksSubtitle => 'Placing books onto your shelf...';

  @override
  String importingBooksProgress(int current, int total) {
    return 'Importing $current of $total';
  }

  @override
  String get importCancelled => 'Import cancelled';

  @override
  String importedBooks(int count, String shelf) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Imported $count books',
      one: 'Imported $count book',
    );
    return '$_temp0';
  }

  @override
  String get emptyShelfMessage => 'It\'s empty here. Import a book?';

  @override
  String get privacyShelfLocked => 'Private Shelf Locked';

  @override
  String get setPrivacyPassword => 'Set Privacy Password';

  @override
  String get password => 'Password';

  @override
  String get confirmPassword => 'Confirm Password';

  @override
  String get passwordsDoNotMatch => 'Passwords do not match';

  @override
  String get unlockPrivacyShelfTitle => 'Unlock Private Shelf';

  @override
  String get invalidPassword => 'Invalid Password';

  @override
  String get unlock => 'Unlock';

  @override
  String get pinEyebrow => 'Private Shelf';

  @override
  String get pinEnter => 'Enter your PIN';

  @override
  String get pinSet => 'Set a PIN';

  @override
  String get pinConfirm => 'Confirm your PIN';

  @override
  String get pinSubtitleVerify => 'Enter your code to open your private shelf.';

  @override
  String get pinSubtitleSetup =>
      'Choose a 4-digit code to keep your private shelf for your eyes only.';

  @override
  String get pinSubtitleConfirm => 'Re-enter the code once more to confirm.';

  @override
  String get pinMismatch => 'PINs don\'t match — try again';

  @override
  String get pinIncorrect => 'Incorrect PIN. Try again.';

  @override
  String pinTemporarilyLocked(int seconds) {
    return 'PIN temporarily locked. Try again in $seconds s.';
  }

  @override
  String get pinVerificationUnavailable =>
      'Couldn\'t check your PIN. Try again.';

  @override
  String get pinForgot => 'Forgot PIN?';

  @override
  String get pinStoredDeviceOnly => 'Stored on this device only';

  @override
  String get pinBiometricReason =>
      'Verify your identity to open your private shelf.';

  @override
  String get pinForgotDeviceReason =>
      'Verify it\'s you to reset your private shelf PIN.';

  @override
  String get pinDeviceAuthUnavailable =>
      'Device verification isn\'t available right now.';

  @override
  String get pinForgotSheetTitle => 'Forgot your PIN?';

  @override
  String get pinForgotSheetBody =>
      'Choose how to get back into your private shelf.';

  @override
  String get pinForgotVerifyTitle => 'Verify with device lock';

  @override
  String get pinForgotVerifySubtitle =>
      'Use your fingerprint, face or screen lock, then set a new PIN. Your private books are kept.';

  @override
  String get pinForgotEraseTitle => 'Erase private shelf';

  @override
  String get pinForgotEraseSubtitle =>
      'Delete every private book and start over with a new PIN.';

  @override
  String get pinEraseConfirmTitle => 'Erase your private shelf?';

  @override
  String get pinEraseConfirmBody =>
      'Every private book is deleted along with its reading progress, bookmarks and highlights. This can\'t be undone. Your public shelf is not affected.';

  @override
  String get pinEraseConfirmAction => 'Erase';

  @override
  String get pinEraseDone => 'Private shelf erased';

  @override
  String get pinEraseDoneDesc => 'You can set a new PIN next time you open it.';

  @override
  String get pinEraseFailed =>
      'Couldn\'t erase the private shelf. Your PIN is unchanged.';

  @override
  String get fontSize => 'Font Size';

  @override
  String get lineHeight => 'Line Height';

  @override
  String get themeCream => 'Off-white';

  @override
  String get themeSepia => 'Sepia';

  @override
  String get themeSumi => 'Sumi';

  @override
  String get themeCharcoal => 'Charcoal';

  @override
  String get readerMenuDisplay => 'Display';

  @override
  String get readerMenuText => 'Text';

  @override
  String get readerMenuTheme => 'Theme';

  @override
  String get readingTheme => 'Reading Theme';

  @override
  String get readerBackgroundFollowsTheme => 'Match app theme';

  @override
  String readerSheetProgressSubtitle(String percent) {
    return 'Reading progress $percent';
  }

  @override
  String get readerBrightness => 'Brightness';

  @override
  String get readerSoftwareDimModeActive => 'Screen dim active';

  @override
  String get readerWarmth => 'Warmth';

  @override
  String get readerWarmthHint => 'Reduce glare at night';

  @override
  String get readerFollowSystemBrightness => 'Follow system brightness';

  @override
  String get readerAutoBrightness => 'Auto';

  @override
  String get readerBrightnessFollowingSystem => 'Following system brightness';

  @override
  String get readerTypographyFineTune => 'Fine-tune';

  @override
  String get readerTypographyFineTuneSubtitle => 'Font size and line height';

  @override
  String get readerBrightnessDim => 'Dim';

  @override
  String get readerBrightnessNormal => 'Normal';

  @override
  String get readerBrightnessBright => 'Bright';

  @override
  String get readerWarmthLow => 'Off';

  @override
  String get readerWarmthMedium => 'Medium';

  @override
  String get readerWarmthHigh => 'High';

  @override
  String get readerTypographyCompact => 'Compact';

  @override
  String get readerTypographyStandard => 'Standard';

  @override
  String get readerTypographyComfortable => 'Comfortable';

  @override
  String get readerTypographyPreviewSample =>
      'The quick brown fox jumps over the lazy dog.';

  @override
  String readerResetSection(String section) {
    return 'Reset $section';
  }

  @override
  String get readerResetAppearance => 'Reset to defaults';

  @override
  String get readerResetAppearanceHint =>
      'Font, spacing, theme, warmth, and brightness mode';

  @override
  String get readerResetCurrentTab => 'Reset this tab';

  @override
  String get readerResetCurrentTabHint => 'Only the current section';

  @override
  String get readerResetAll => 'Reset all';

  @override
  String get readerResetAllConfirmTitle => 'Reset all reading appearance?';

  @override
  String get readerResetAllConfirmMessage =>
      'This restores defaults for font, spacing, theme, warmth, and brightness.';

  @override
  String get readerResetAllConfirmAction => 'Reset all';

  @override
  String get tableOfContents => 'Table of Contents';

  @override
  String readerSettingsProgressHint(Object pct) {
    return 'Reading progress $pct%';
  }

  @override
  String chapterOfCount(int current, int total) {
    return 'Chapter $current of $total';
  }

  @override
  String get readerDockChapters => 'Chapters';

  @override
  String get readerDockHighlights => 'Highlights';

  @override
  String get jumpToCurrentChapter => 'Jump to current';

  @override
  String chapterListProgressLabel(int current, int total) {
    return '$current / $total chapters';
  }

  @override
  String get addBookmark => 'Bookmark this page';

  @override
  String get bookmarks => 'Bookmarks';

  @override
  String get highlightsAndNotes => 'Highlights & Notes';

  @override
  String allBooksInLibrary(int count) {
    return 'All books already in library ($count duplicates skipped).';
  }

  @override
  String duplicatesSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Skipped $count duplicate items.',
      one: 'Skipped $count duplicate item.',
    );
    return '$_temp0';
  }

  @override
  String booksRelinked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Re-linked $count books',
      one: 'Re-linked $count book',
    );
    return '$_temp0';
  }

  @override
  String get importGrantWarningTitle => 'Many files already authorized';

  @override
  String importGrantWarningBody(int count) {
    return 'Android only keeps access to a limited number of individually imported files, and this app already holds $count. Importing more may make older books unreadable. Importing a folder uses a single authorization for every book inside.';
  }

  @override
  String get importGrantWarningUseFolder => 'Import a folder';

  @override
  String get importGrantWarningContinue => 'Continue anyway';

  @override
  String get noChaptersDetected => 'No chapters detected';

  @override
  String chapterCount(int count) {
    return '$count chapters';
  }

  @override
  String chapterName(int index) {
    return 'Chapter $index';
  }

  @override
  String pdfPageStart(int page) {
    return 'Page $page';
  }

  @override
  String bookmarksTitle(int count) {
    return 'Bookmarks ($count)';
  }

  @override
  String bookmarksSavedCount(int count) {
    return '$count saved';
  }

  @override
  String get noBookmarksYet => 'No bookmarks yet';

  @override
  String get bookmarkContextTitle => 'Reading marks';

  @override
  String get bookmarkContextDescription =>
      'Tap a passage to return. Swipe left to delete.';

  @override
  String get bookmarkEmptyDescription =>
      'Passages worth returning to will gather here.';

  @override
  String get bookmarkEmptyHint => 'Tap the bookmark while reading to save one.';

  @override
  String get bookmarkNoteTag => 'Note';

  @override
  String bookmarkName(int index) {
    return 'Bookmark #$index';
  }

  @override
  String get failedToDeleteBookmark =>
      'The bookmark could not be deleted. Please try again.';

  @override
  String notesAndHighlightsTitle(int count) {
    return 'Notes & Highlights ($count)';
  }

  @override
  String get noHighlightsYet => 'No highlights yet';

  @override
  String highlightsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count highlights',
      one: '1 highlight',
    );
    return '$_temp0';
  }

  @override
  String get failedToLoadBookmarks => 'Couldn\'t load bookmarks';

  @override
  String get failedToLoadHighlights => 'Couldn\'t load highlights';

  @override
  String get failedToLoadHint =>
      'Reading from storage failed. Please try again.';

  @override
  String get failedToSaveNote =>
      'The note could not be saved. Please try again.';

  @override
  String get longPressToCreateHighlight =>
      'Long-press on text to create highlights';

  @override
  String highlightName(int index) {
    return 'Highlight #$index';
  }

  @override
  String paragraphIndex(int index) {
    return 'Paragraph $index';
  }

  @override
  String get themeCreamLight => 'Off-white';

  @override
  String get themeCreamLightHint => 'Warm paper — the default';

  @override
  String get themeSumiDark => 'Sumi Dark';

  @override
  String get themeSumiDarkHint => 'Ink night for low light';

  @override
  String get themeMatchSystem => 'Match System';

  @override
  String get themeMatchSystemHint => 'Follow your device setting';

  @override
  String get pageTurnLeftRight => 'Left & Right';

  @override
  String get pageTurnLeftRightHint => 'Turn pages horizontally';

  @override
  String get pageTurnUpDown => 'Up & Down';

  @override
  String get pageTurnUpDownHint => 'Turn pages vertically';

  @override
  String get languageEnglishHint => 'English';

  @override
  String get languageChineseHint => 'Chinese · 简体中文';

  @override
  String get timeToday => 'Today';

  @override
  String get timeYesterday => 'Yesterday';

  @override
  String get timeThreeDaysAgo => '3 days ago';

  @override
  String get timeSevenDaysAgo => '7 days ago';

  @override
  String get timeLongAgo => 'Long ago';

  @override
  String get neverRead => 'Never read';

  @override
  String get errorFileNotFoundTitle => 'This book lost its way';

  @override
  String get errorFileNotFoundBody =>
      'The file can\'t be found — it may have been moved or deleted, or access has expired. Import the same file again to restore it; your progress and notes are kept.';

  @override
  String get errorUnsupportedFormatTitle => 'Nyan can\'t read this format';

  @override
  String get errorUnsupportedFormatBody =>
      'This file type isn\'t supported yet.';

  @override
  String get errorParseFailedTitle => 'These pages are stuck together';

  @override
  String get errorParseFailedBody =>
      'We couldn\'t open this file. It might be corrupted.';

  @override
  String get errorUnknownTitle => 'Something went wrong';

  @override
  String get errorUnknownBody =>
      'An unexpected error occurred. Please try again.';

  @override
  String get emptyShelfTitle => 'Bookshelf is waiting for stories';

  @override
  String get emptyShelfSubtitle => 'Import a book to start reading';

  @override
  String get exportData => 'Export Reading Data';

  @override
  String get exportDataSubtitle =>
      'Progress, notes, covers and settings — no book files';

  @override
  String get exportDataSheetSubtitle =>
      'Choose where your reading data goes. Book files are not included.';

  @override
  String get saveToDevice => 'Save to Device';

  @override
  String get saveToDeviceSubtitle => 'Store it in a folder you choose';

  @override
  String get shareVia => 'Share...';

  @override
  String get shareViaSubtitle => 'Send via Gmail, Drive or another app';

  @override
  String get importData => 'Import Reading Data';

  @override
  String get importDataSubtitle =>
      'Brings back progress, notes, covers and reading settings';

  @override
  String importSuccess(int count) {
    return 'Successfully restored $count books!';
  }

  @override
  String importUnmatchedNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more books aren\'t on this device.',
      one: '1 more book isn\'t on this device.',
    );
    return '$_temp0';
  }

  @override
  String get importMovedToPrivateNote =>
      'Some were moved to the private shelf.';

  @override
  String importNoLocalBooks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'None of the $count books in this backup are on this device.',
      one: 'The book in this backup isn\'t on this device.',
    );
    return '$_temp0 Import the book files first, then import your reading data again.';
  }

  @override
  String get importNothingRestored =>
      'Nothing to restore: no matching books, or your local progress is newer.';

  @override
  String get importFailed => 'Import failed. Check the file and try again.';

  @override
  String importNothingSucceeded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Could not import any of the $count selected files.',
      one: 'Could not import the selected file.',
    );
    return '$_temp0';
  }

  @override
  String get readerNoContentLoaded => 'No content loaded';

  @override
  String get readerImageDefaultAlt => 'Image';

  @override
  String readerImageUnavailable(String alt) {
    return '[$alt unavailable]';
  }

  @override
  String readerImageRemoteBlocked(String alt) {
    return '[$alt remote image blocked]';
  }

  @override
  String readerImageUnsupportedSource(String alt) {
    return '[$alt unsupported source]';
  }

  @override
  String readerImageLoadFailed(String alt) {
    return '[$alt load failed]';
  }

  @override
  String get exportSaved => 'Export saved to device';

  @override
  String get exportFailed => 'Export failed. Please try again.';

  @override
  String get searchHint => 'Search title or author';

  @override
  String get searchRecent => 'Recent';

  @override
  String get searchPrivateNotSaved =>
      'Searches in the private shelf are not saved.';

  @override
  String get searchClear => 'Clear';

  @override
  String searchResultCount(int count, String query) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count results for \"$query\"',
      one: '$count result for \"$query\"',
    );
    return '$_temp0';
  }

  @override
  String searchNoMatchTitle(String query) {
    return 'No books match \"$query\"';
  }

  @override
  String get searchNoMatchSubtitle => 'Try a different title or author name.';

  @override
  String filesNotDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files could not be deleted. Please remove them manually.',
      one: '1 file could not be deleted. Please remove it manually.',
    );
    return '$_temp0';
  }

  @override
  String get errorDeletingBooks =>
      'Could not delete the books. Please try again.';

  @override
  String get undoFailed => 'Undo failed. Please try again.';

  @override
  String get errorMovingBooks => 'Could not move the books. Please try again.';

  @override
  String get timeEarlier => 'Earlier';

  @override
  String notesBookSubtitle(String title) {
    return '$title';
  }

  @override
  String get notesContextTitle => 'Reading notes';

  @override
  String get notesContextDescription =>
      'Tap to return, long-press to edit, swipe left to delete.';

  @override
  String get notesEmptyTitle => 'No reading notes yet';

  @override
  String get notesEmptyDescription =>
      'Lines worth returning to will gather here.';

  @override
  String get notesEmptyHint =>
      'Long-press while reading to save a highlight or note.';

  @override
  String get noteTagLabel => 'Note';

  @override
  String get failedToDeleteHighlight =>
      'The highlight could not be deleted. Please try again.';

  @override
  String get keepScreenOn => 'Keep Screen On';

  @override
  String get keepScreenOnSubtitle =>
      'While reading; sleeps after 10 minutes without a touch';

  @override
  String get openDocumentFailed => 'Couldn\'t open this file';

  @override
  String get openDocumentUnsupported =>
      'Nyan Read opens TXT, EPUB and PDF books.';

  @override
  String get readerFontImport => 'Import…';

  @override
  String get readerFontImportFailed => 'This file is not a usable font';

  @override
  String get readerMargins => 'Margins';

  @override
  String get readerMarginsNarrow => 'Narrow';

  @override
  String get readerMarginsWide => 'Wide';

  @override
  String get readerParagraphSpacing => 'Paragraph spacing';

  @override
  String get readerParagraphStyle => 'Paragraphs';

  @override
  String get readerFirstLineIndent => 'Indent';

  @override
  String get readerJustify => 'Justify';

  @override
  String get shelfFilterFinished => 'Finished';

  @override
  String get markFinished => 'Finished';

  @override
  String get markUnfinished => 'Not finished';

  @override
  String get bookTags => 'Tags';

  @override
  String get bookTagsNone => 'No tags';

  @override
  String get bookTagsNewHint => 'New tag';

  @override
  String get editBook => 'Edit book';

  @override
  String get bookTitleRequired => 'The title cannot be empty';

  @override
  String get bookSaveFailed => 'Could not save the change';

  @override
  String get bookCoverChange => 'Change cover';

  @override
  String get bookCoverReset => 'Remove';

  @override
  String get bookCoverFailed => 'Could not use this picture';

  @override
  String get finishedPromptTitle => 'Finished reading?';

  @override
  String get finishedPromptLater => 'Not yet';

  @override
  String finishedPromptBody(String title) {
    return 'You reached the end of “$title”.';
  }

  @override
  String get readerJumped => 'Jumped';

  @override
  String get readerJumpBack => 'Go back';

  @override
  String get readerGoToNote => 'Go to the note';

  @override
  String get readerOpenLinkTitle => 'Open this link in the browser?';

  @override
  String get readerOpenLink => 'Open';

  @override
  String get readerOpenLinkFailed => 'Could not open the link';

  @override
  String get readerSearchHint => 'Search in this book';

  @override
  String readerSearchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count results',
      one: '1 result',
    );
    return '$_temp0';
  }

  @override
  String readerSearchTooMany(int count) {
    return 'First $count results. Add a word to narrow it down.';
  }

  @override
  String get readerSearchNone => 'Not found in this book.';

  @override
  String get readerSearchNonePdf =>
      'Not found. Scanned PDFs contain pictures, not text, and cannot be searched.';

  @override
  String get readerSearchFailed => 'Search failed. Please try again.';

  @override
  String get languageTraditionalHint => 'Chinese · Traditional';

  @override
  String get pinUnlockBiometrics => 'Unlock with biometrics';

  @override
  String readerPageOfCount(int current, int total) {
    return 'Page $current of $total';
  }

  @override
  String get readerPreviousPage => 'Previous page';

  @override
  String get readerNextPage => 'Next page';

  @override
  String get previousChapter => 'Previous chapter';

  @override
  String get nextChapter => 'Next chapter';

  @override
  String get failedToLoadShelf => 'Couldn\'t open your bookshelf';

  @override
  String get deleteBooksWithFilesBody =>
      'Their reading progress, bookmarks, notes and the files on this device are removed too.';

  @override
  String importSomeFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files could not be imported.',
      one: '$count file could not be imported.',
    );
    return '$_temp0';
  }

  @override
  String get libraryFolderTruncated =>
      'The folder is too large or too deep, so only part of it was scanned. Add its subfolders separately.';

  @override
  String get libraryFolderUnreadable =>
      'The folder can\'t be read. It may have been moved, or access has expired. Add it again to restore it.';

  @override
  String get libraryRescanNothingNew => 'No new books in your library folders';

  @override
  String get rescanLibraryFolders => 'Rescan library folders';

  @override
  String rescanLibraryFoldersSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add new books from your $count folders',
      one: 'Add new books from your $count folder',
    );
    return '$_temp0';
  }

  @override
  String get immersiveReading => 'Full-screen Reading';

  @override
  String get immersiveReadingSubtitle =>
      'Hides the system bars until you tap the page';

  @override
  String get volumeKeyPageTurn => 'Volume Keys Turn Pages';

  @override
  String get volumeKeyPageTurnSubtitle =>
      'Volume down goes forward, volume up goes back';

  @override
  String get exportNotes => 'Export Notes';

  @override
  String get exportNotesSubtitle => 'Highlights and notes, in book order';

  @override
  String get exportNotesMarkdown => 'Markdown';

  @override
  String get exportNotesMarkdownHint => 'For Obsidian, Notion and similar apps';

  @override
  String get exportNotesText => 'Plain text';

  @override
  String get exportNotesTextHint => 'Opens anywhere';

  @override
  String get exportNotesDestination => 'Choose where the notes go';

  @override
  String get txtEncoding => 'Text Encoding';

  @override
  String get txtEncodingHint => 'Change this if the text looks garbled';

  @override
  String get txtEncodingAuto => 'Detect automatically';

  @override
  String get pdfPasswordTitle => 'This PDF is locked';

  @override
  String get pdfPasswordBody =>
      'Enter its password to read it. The password is not saved.';

  @override
  String get pdfPasswordEnter => 'Enter password';

  @override
  String get pdfPasswordOpen => 'Open';

  @override
  String get pdfPasswordWrong => 'That password doesn\'t open this PDF.';

  @override
  String get exportNoteLabel => 'Note:';

  @override
  String get libraryFolderSomeUnreadable =>
      'Some library folders can\'t be read. Add them again to restore them.';

  @override
  String get license => 'License';

  @override
  String get licenseSubtitle =>
      'Free for noncommercial use · fonts and packages';

  @override
  String get licenseLegalese =>
      'Copyright 2026 Hakku99. Free for noncommercial use under PolyForm Noncommercial 1.0.0; commercial use needs permission.';

  @override
  String get diagnosticLog => 'Export Diagnostic Log';

  @override
  String get diagnosticLogSubtitle =>
      'The last 3 days, kept on this device only';

  @override
  String get diagnosticLogDestination =>
      'A text file you can read before sending it. Book titles, file paths and book text are left out.';

  @override
  String restoreMissingTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count books aren\'t on this device',
      one: '1 book isn\'t on this device',
    );
    return '$_temp0';
  }

  @override
  String get restoreMissingBody =>
      'Choose the folder your books are in. They are recognised by their content, so a new name or place doesn\'t matter.';

  @override
  String get restoreChooseFolder => 'Choose folder';

  @override
  String get restoreSkip => 'Not now';

  @override
  String get restoreSearching => 'Looking for your books';

  @override
  String get restoreSearchingBody => 'Reading the folder...';

  @override
  String restoreSearchingProgress(int current, int total) {
    return 'Checked $current of $total files';
  }

  @override
  String get restoreNoneFound =>
      'None of the missing books are in that folder. Try another one.';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get privacyPolicySubtitle =>
      'Nothing is collected; what can leave this device, and when';

  @override
  String get removeBookmark => 'Remove bookmark';

  @override
  String get bookmarkRemoved => 'Bookmark removed';

  @override
  String highlightsRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count highlights deleted',
      one: 'Highlight deleted',
    );
    return '$_temp0';
  }

  @override
  String bookmarksRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bookmarks removed',
      one: 'Bookmark removed',
    );
    return '$_temp0';
  }

  @override
  String get bookmarkFailed =>
      'The bookmark could not be changed. Please try again.';

  @override
  String get appSettings => 'App settings';

  @override
  String get clearText => 'Clear text';

  @override
  String get increaseFontSize => 'Larger text';

  @override
  String get decreaseFontSize => 'Smaller text';

  @override
  String get highlightYellow => 'Yellow highlight';

  @override
  String get highlightGreen => 'Green highlight';

  @override
  String get highlightBlue => 'Blue highlight';

  @override
  String get highlightPink => 'Pink highlight';

  @override
  String get highlightOrange => 'Orange highlight';

  @override
  String get discardChangesTitle => 'Discard your changes?';

  @override
  String get discardChangesBody => 'What you changed here has not been saved.';

  @override
  String get discardChanges => 'Discard';

  @override
  String get keepEditing => 'Keep editing';

  @override
  String get restReminderTitle => 'Rest your eyes';

  @override
  String get restReminderBody =>
      'Look away from the page and into the distance for a moment.';

  @override
  String get restReminderRemaining => 'Remaining';
}
