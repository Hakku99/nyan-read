import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('zh'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant')
  ];

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @themePreset.
  ///
  /// In en, this message translates to:
  /// **'Theme Preset'**
  String get themePreset;

  /// No description provided for @themePresetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'How Nyan Read looks while you read.'**
  String get themePresetSubtitle;

  /// No description provided for @readingSettings.
  ///
  /// In en, this message translates to:
  /// **'Reading Settings'**
  String get readingSettings;

  /// No description provided for @reading.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get reading;

  /// No description provided for @readerQuickProgressSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Chapter seek and position'**
  String get readerQuickProgressSubtitle;

  /// No description provided for @readerQuickToolsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks, notes, and full settings'**
  String get readerQuickToolsSubtitle;

  /// No description provided for @readerQuickOpenFullSettings.
  ///
  /// In en, this message translates to:
  /// **'All settings'**
  String get readerQuickOpenFullSettings;

  /// No description provided for @readerMenuBackToQuick.
  ///
  /// In en, this message translates to:
  /// **'Quick'**
  String get readerMenuBackToQuick;

  /// No description provided for @readerEdgeBrightnessOn.
  ///
  /// In en, this message translates to:
  /// **'Left edge brightness: on'**
  String get readerEdgeBrightnessOn;

  /// No description provided for @readerEdgeBrightnessOff.
  ///
  /// In en, this message translates to:
  /// **'Left edge brightness: off'**
  String get readerEdgeBrightnessOff;

  /// No description provided for @pageTurnMode.
  ///
  /// In en, this message translates to:
  /// **'Page Turn Mode'**
  String get pageTurnMode;

  /// No description provided for @pageTurnModeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The direction pages move as you read.'**
  String get pageTurnModeSubtitle;

  /// No description provided for @pageTurnModeTap.
  ///
  /// In en, this message translates to:
  /// **'Tap to turn pages'**
  String get pageTurnModeTap;

  /// No description provided for @pageTurnModeSwipe.
  ///
  /// In en, this message translates to:
  /// **'Swipe to turn pages'**
  String get pageTurnModeSwipe;

  /// No description provided for @pageTurnModeDisabled.
  ///
  /// In en, this message translates to:
  /// **'Page turning disabled'**
  String get pageTurnModeDisabled;

  /// No description provided for @pageTurnModeLeftRight.
  ///
  /// In en, this message translates to:
  /// **'Left-right'**
  String get pageTurnModeLeftRight;

  /// No description provided for @pageTurnModeUpDown.
  ///
  /// In en, this message translates to:
  /// **'Up-down'**
  String get pageTurnModeUpDown;

  /// No description provided for @pageTurnTap.
  ///
  /// In en, this message translates to:
  /// **'Tap'**
  String get pageTurnTap;

  /// No description provided for @pageTurnSwipe.
  ///
  /// In en, this message translates to:
  /// **'Swipe'**
  String get pageTurnSwipe;

  /// No description provided for @pageTurnDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get pageTurnDisabled;

  /// No description provided for @readerFontFamily.
  ///
  /// In en, this message translates to:
  /// **'Font'**
  String get readerFontFamily;

  /// No description provided for @readerFontFamilySans.
  ///
  /// In en, this message translates to:
  /// **'Sans'**
  String get readerFontFamilySans;

  /// No description provided for @readerFontFamilySerif.
  ///
  /// In en, this message translates to:
  /// **'Serif'**
  String get readerFontFamilySerif;

  /// No description provided for @pageAnimation.
  ///
  /// In en, this message translates to:
  /// **'Page Animation'**
  String get pageAnimation;

  /// No description provided for @pageAnimationFade.
  ///
  /// In en, this message translates to:
  /// **'Directional fade transition'**
  String get pageAnimationFade;

  /// No description provided for @pageAnimationPaper.
  ///
  /// In en, this message translates to:
  /// **'Subtle paper effect'**
  String get pageAnimationPaper;

  /// No description provided for @pageAnimationNone.
  ///
  /// In en, this message translates to:
  /// **'No animation'**
  String get pageAnimationNone;

  /// No description provided for @pageAnimFade.
  ///
  /// In en, this message translates to:
  /// **'Directional Fade'**
  String get pageAnimFade;

  /// No description provided for @pageAnimPaper.
  ///
  /// In en, this message translates to:
  /// **'Paper'**
  String get pageAnimPaper;

  /// No description provided for @pageAnimNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get pageAnimNone;

  /// No description provided for @readingReminder.
  ///
  /// In en, this message translates to:
  /// **'Rest Reminder'**
  String get readingReminder;

  /// No description provided for @readingReminderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Nudge me to take a break while reading'**
  String get readingReminderSubtitle;

  /// No description provided for @reminderInterval.
  ///
  /// In en, this message translates to:
  /// **'Rest Interval'**
  String get reminderInterval;

  /// No description provided for @reminderIntervalSubtitle.
  ///
  /// In en, this message translates to:
  /// **'How long to read before we suggest a break.'**
  String get reminderIntervalSubtitle;

  /// No description provided for @reminderMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String reminderMinutes(int minutes);

  /// No description provided for @reminderEvery15min.
  ///
  /// In en, this message translates to:
  /// **'Every 15 minutes'**
  String get reminderEvery15min;

  /// No description provided for @reminderEvery30min.
  ///
  /// In en, this message translates to:
  /// **'Every 30 minutes'**
  String get reminderEvery30min;

  /// No description provided for @reminderEvery45min.
  ///
  /// In en, this message translates to:
  /// **'Every 45 minutes'**
  String get reminderEvery45min;

  /// No description provided for @reminderEveryHour.
  ///
  /// In en, this message translates to:
  /// **'Every hour'**
  String get reminderEveryHour;

  /// No description provided for @reminderEvery90min.
  ///
  /// In en, this message translates to:
  /// **'Every 90 minutes'**
  String get reminderEvery90min;

  /// No description provided for @dataManagement.
  ///
  /// In en, this message translates to:
  /// **'Data Management'**
  String get dataManagement;

  /// No description provided for @deleteFilesOnRemove.
  ///
  /// In en, this message translates to:
  /// **'Delete Files on Remove'**
  String get deleteFilesOnRemove;

  /// No description provided for @deleteFilesOnRemoveSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Remove source files when deleting a book'**
  String get deleteFilesOnRemoveSubtitle;

  /// No description provided for @lockPrivateShelf.
  ///
  /// In en, this message translates to:
  /// **'Lock Private Shelf'**
  String get lockPrivateShelf;

  /// No description provided for @tts.
  ///
  /// In en, this message translates to:
  /// **'TTS (Text-to-Speech)'**
  String get tts;

  /// No description provided for @ads.
  ///
  /// In en, this message translates to:
  /// **'Ads'**
  String get ads;

  /// No description provided for @adsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Shown in the free version'**
  String get adsSubtitle;

  /// No description provided for @upgradeToPro.
  ///
  /// In en, this message translates to:
  /// **'Upgrade to Pro'**
  String get upgradeToPro;

  /// No description provided for @upgradeToProSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Unlock Private Shelf and more'**
  String get upgradeToProSubtitle;

  /// No description provided for @pro.
  ///
  /// In en, this message translates to:
  /// **'Pro'**
  String get pro;

  /// No description provided for @admin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get admin;

  /// No description provided for @adminPanelSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Feature flags & privacy controls'**
  String get adminPanelSubtitle;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @lockPrivacyShelfSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Require PIN to open'**
  String get lockPrivacyShelfSubtitle;

  /// No description provided for @adminPanel.
  ///
  /// In en, this message translates to:
  /// **'Admin Panel'**
  String get adminPanel;

  /// No description provided for @adminPanelTitle.
  ///
  /// In en, this message translates to:
  /// **'Admin Panel'**
  String get adminPanelTitle;

  /// No description provided for @adminPanelModeSection.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get adminPanelModeSection;

  /// No description provided for @adminProModeEnabled.
  ///
  /// In en, this message translates to:
  /// **'Pro Mode Enabled'**
  String get adminProModeEnabled;

  /// No description provided for @adminProModeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Unlocks all Pro features in this session.'**
  String get adminProModeSubtitle;

  /// No description provided for @adminForceUnlockPrivacyShelf.
  ///
  /// In en, this message translates to:
  /// **'Force Unlock Private Shelf'**
  String get adminForceUnlockPrivacyShelf;

  /// No description provided for @adminForceUnlockPrivacyShelfSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Bypass PIN for this session.'**
  String get adminForceUnlockPrivacyShelfSubtitle;

  /// No description provided for @adminForceProNudge.
  ///
  /// In en, this message translates to:
  /// **'Force Pro Nudge'**
  String get adminForceProNudge;

  /// No description provided for @adminForceProNudgeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Show the Pro upgrade card in the ad slot.'**
  String get adminForceProNudgeSubtitle;

  /// No description provided for @adminFeatureFlagsSection.
  ///
  /// In en, this message translates to:
  /// **'Feature Flags'**
  String get adminFeatureFlagsSection;

  /// No description provided for @adminStateOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get adminStateOn;

  /// No description provided for @adminStateOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get adminStateOff;

  /// No description provided for @adminPanelHintTitle.
  ///
  /// In en, this message translates to:
  /// **'For testing only'**
  String get adminPanelHintTitle;

  /// No description provided for @adminPanelHintSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Changes here affect only this session. Restart the app to reset to defaults.'**
  String get adminPanelHintSubtitle;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'App display language.'**
  String get languageSubtitle;

  /// No description provided for @bookDetails.
  ///
  /// In en, this message translates to:
  /// **'Book Details'**
  String get bookDetails;

  /// No description provided for @bookDetailsOverviewSection.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get bookDetailsOverviewSection;

  /// No description provided for @bookDetailsSourceSection.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get bookDetailsSourceSection;

  /// No description provided for @originalPath.
  ///
  /// In en, this message translates to:
  /// **'Original Path'**
  String get originalPath;

  /// No description provided for @unknownAuthor.
  ///
  /// In en, this message translates to:
  /// **'Unknown author'**
  String get unknownAuthor;

  /// No description provided for @readyToStart.
  ///
  /// In en, this message translates to:
  /// **'Ready to start'**
  String get readyToStart;

  /// No description provided for @title.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get title;

  /// No description provided for @author.
  ///
  /// In en, this message translates to:
  /// **'Author'**
  String get author;

  /// No description provided for @format.
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get format;

  /// No description provided for @bookFormatEpub.
  ///
  /// In en, this message translates to:
  /// **'EPUB'**
  String get bookFormatEpub;

  /// No description provided for @bookFormatTxt.
  ///
  /// In en, this message translates to:
  /// **'TXT'**
  String get bookFormatTxt;

  /// No description provided for @bookFormatPdf.
  ///
  /// In en, this message translates to:
  /// **'PDF'**
  String get bookFormatPdf;

  /// No description provided for @privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacy;

  /// No description provided for @privateShelf.
  ///
  /// In en, this message translates to:
  /// **'Private Shelf'**
  String get privateShelf;

  /// No description provided for @publicShelf.
  ///
  /// In en, this message translates to:
  /// **'Public Shelf'**
  String get publicShelf;

  /// No description provided for @readingProgress.
  ///
  /// In en, this message translates to:
  /// **'Reading Progress'**
  String get readingProgress;

  /// No description provided for @added.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get added;

  /// No description provided for @lastRead.
  ///
  /// In en, this message translates to:
  /// **'Last Read'**
  String get lastRead;

  /// No description provided for @lastOpened.
  ///
  /// In en, this message translates to:
  /// **'Last Opened'**
  String get lastOpened;

  /// No description provided for @bookDetailsSourceSummaryDownloads.
  ///
  /// In en, this message translates to:
  /// **'Saved from Downloads'**
  String get bookDetailsSourceSummaryDownloads;

  /// No description provided for @bookDetailsSourceSummaryImported.
  ///
  /// In en, this message translates to:
  /// **'Imported file'**
  String get bookDetailsSourceSummaryImported;

  /// No description provided for @bookDetailsFullTitle.
  ///
  /// In en, this message translates to:
  /// **'Full Title'**
  String get bookDetailsFullTitle;

  /// No description provided for @fileLocation.
  ///
  /// In en, this message translates to:
  /// **'File Location'**
  String get fileLocation;

  /// No description provided for @startReading.
  ///
  /// In en, this message translates to:
  /// **'Start Reading'**
  String get startReading;

  /// No description provided for @continueReading.
  ///
  /// In en, this message translates to:
  /// **'Continue Reading'**
  String get continueReading;

  /// No description provided for @copyPath.
  ///
  /// In en, this message translates to:
  /// **'Copy Path'**
  String get copyPath;

  /// No description provided for @filePathCopied.
  ///
  /// In en, this message translates to:
  /// **'File path copied to clipboard'**
  String get filePathCopied;

  /// No description provided for @selectionCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get selectionCopy;

  /// No description provided for @selectionSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get selectionSearch;

  /// No description provided for @copiedToClipboard.
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard'**
  String get copiedToClipboard;

  /// No description provided for @couldNotOpenBrowserSearchCopied.
  ///
  /// In en, this message translates to:
  /// **'Could not open browser — search link copied'**
  String get couldNotOpenBrowserSearchCopied;

  /// No description provided for @fileExists.
  ///
  /// In en, this message translates to:
  /// **'File exists'**
  String get fileExists;

  /// No description provided for @fileNotFound.
  ///
  /// In en, this message translates to:
  /// **'File not found'**
  String get fileNotFound;

  /// No description provided for @fileUnavailableCta.
  ///
  /// In en, this message translates to:
  /// **'File unavailable'**
  String get fileUnavailableCta;

  /// No description provided for @bookSourceUnavailableNotice.
  ///
  /// In en, this message translates to:
  /// **'This book\'s source file may have been moved, renamed, deleted, or access has expired. Import the same file again to restore it; your progress and notes are kept.'**
  String get bookSourceUnavailableNotice;

  /// No description provided for @unknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get unknown;

  /// No description provided for @never.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get never;

  /// No description provided for @backToBookshelf.
  ///
  /// In en, this message translates to:
  /// **'Back to Bookshelf'**
  String get backToBookshelf;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @reportToDeveloper.
  ///
  /// In en, this message translates to:
  /// **'Report to developer'**
  String get reportToDeveloper;

  /// No description provided for @showTechnicalDetails.
  ///
  /// In en, this message translates to:
  /// **'Show technical details'**
  String get showTechnicalDetails;

  /// No description provided for @hideTechnicalDetails.
  ///
  /// In en, this message translates to:
  /// **'Hide technical details'**
  String get hideTechnicalDetails;

  /// No description provided for @couldNotLaunchEmail.
  ///
  /// In en, this message translates to:
  /// **'Could not launch email client'**
  String get couldNotLaunchEmail;

  /// No description provided for @failedToOpenEmail.
  ///
  /// In en, this message translates to:
  /// **'The email app could not be opened.'**
  String get failedToOpenEmail;

  /// No description provided for @addNote.
  ///
  /// In en, this message translates to:
  /// **'Add Note'**
  String get addNote;

  /// No description provided for @editNote.
  ///
  /// In en, this message translates to:
  /// **'Edit Note'**
  String get editNote;

  /// No description provided for @addNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Add a note...'**
  String get addNoteHint;

  /// No description provided for @deleteHighlight.
  ///
  /// In en, this message translates to:
  /// **'Delete highlight'**
  String get deleteHighlight;

  /// No description provided for @deleteHighlightTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this highlight?'**
  String get deleteHighlightTitle;

  /// No description provided for @deleteHighlightBody.
  ///
  /// In en, this message translates to:
  /// **'The note on it goes too, and neither can be brought back.'**
  String get deleteHighlightBody;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @export.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get export;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @selected.
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get selected;

  /// No description provided for @viewDetails.
  ///
  /// In en, this message translates to:
  /// **'View Details'**
  String get viewDetails;

  /// No description provided for @moveToPublic.
  ///
  /// In en, this message translates to:
  /// **'Make Public'**
  String get moveToPublic;

  /// No description provided for @moveToPrivate.
  ///
  /// In en, this message translates to:
  /// **'Make Private'**
  String get moveToPrivate;

  /// No description provided for @selectAll.
  ///
  /// In en, this message translates to:
  /// **'Select All'**
  String get selectAll;

  /// No description provided for @deselectAll.
  ///
  /// In en, this message translates to:
  /// **'Deselect All'**
  String get deselectAll;

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Nyan Read ฅ^•ﻌ•^ฅ'**
  String get appTitle;

  /// No description provided for @enjoyReading.
  ///
  /// In en, this message translates to:
  /// **'Enjoy your reading'**
  String get enjoyReading;

  /// No description provided for @bookshelf.
  ///
  /// In en, this message translates to:
  /// **'Bookshelf'**
  String get bookshelf;

  /// No description provided for @listView.
  ///
  /// In en, this message translates to:
  /// **'List View'**
  String get listView;

  /// No description provided for @gridView.
  ///
  /// In en, this message translates to:
  /// **'Grid View'**
  String get gridView;

  /// No description provided for @sort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get sort;

  /// No description provided for @sortBy.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get sortBy;

  /// No description provided for @sortShelfBy.
  ///
  /// In en, this message translates to:
  /// **'Sort shelf by'**
  String get sortShelfBy;

  /// No description provided for @sortOrderAsc.
  ///
  /// In en, this message translates to:
  /// **'Ascending'**
  String get sortOrderAsc;

  /// No description provided for @sortOrderDesc.
  ///
  /// In en, this message translates to:
  /// **'Descending'**
  String get sortOrderDesc;

  /// No description provided for @lastReadAsc.
  ///
  /// In en, this message translates to:
  /// **'Last Read Ascending'**
  String get lastReadAsc;

  /// No description provided for @lastReadDesc.
  ///
  /// In en, this message translates to:
  /// **'Last Read Descending'**
  String get lastReadDesc;

  /// No description provided for @addedAsc.
  ///
  /// In en, this message translates to:
  /// **'Added Ascending'**
  String get addedAsc;

  /// No description provided for @addedDesc.
  ///
  /// In en, this message translates to:
  /// **'Added Descending'**
  String get addedDesc;

  /// No description provided for @titleAsc.
  ///
  /// In en, this message translates to:
  /// **'Title Ascending'**
  String get titleAsc;

  /// No description provided for @titleDesc.
  ///
  /// In en, this message translates to:
  /// **'Title Descending'**
  String get titleDesc;

  /// No description provided for @sortLastReadAscSub.
  ///
  /// In en, this message translates to:
  /// **'Oldest opened first'**
  String get sortLastReadAscSub;

  /// No description provided for @sortLastReadDescSub.
  ///
  /// In en, this message translates to:
  /// **'Recently opened first'**
  String get sortLastReadDescSub;

  /// No description provided for @sortTitleAscSub.
  ///
  /// In en, this message translates to:
  /// **'A → Z'**
  String get sortTitleAscSub;

  /// No description provided for @sortTitleDescSub.
  ///
  /// In en, this message translates to:
  /// **'Z → A'**
  String get sortTitleDescSub;

  /// No description provided for @sortAddedAscSub.
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get sortAddedAscSub;

  /// No description provided for @sortAddedDescSub.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get sortAddedDescSub;

  /// No description provided for @lockPrivacyShelf.
  ///
  /// In en, this message translates to:
  /// **'Lock Private Shelf'**
  String get lockPrivacyShelf;

  /// No description provided for @unlockPrivacyShelf.
  ///
  /// In en, this message translates to:
  /// **'Unlock Private Shelf'**
  String get unlockPrivacyShelf;

  /// No description provided for @deleteBooksTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Delete {count} book?} other{Delete {count} books?}}'**
  String deleteBooksTitle(int count);

  /// No description provided for @actionCannotBeUndone.
  ///
  /// In en, this message translates to:
  /// **'Their reading progress, bookmarks and notes are removed too.'**
  String get actionCannotBeUndone;

  /// No description provided for @deleteBooksButton.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Delete {count} book} other{Delete {count} books}}'**
  String deleteBooksButton(int count);

  /// No description provided for @alsoDeleteLocalFiles.
  ///
  /// In en, this message translates to:
  /// **'Also delete local files'**
  String get alsoDeleteLocalFiles;

  /// No description provided for @alsoDeleteFilesFromDevice.
  ///
  /// In en, this message translates to:
  /// **'Also delete files from device'**
  String get alsoDeleteFilesFromDevice;

  /// No description provided for @alsoDeleteFilesFromDeviceDesc.
  ///
  /// In en, this message translates to:
  /// **'The original EPUB/PDF files will be permanently removed, not just the shelf entries.'**
  String get alsoDeleteFilesFromDeviceDesc;

  /// No description provided for @deleteButton.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteButton;

  /// No description provided for @deletedBooks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Removed {count} book} other{Removed {count} books}}'**
  String deletedBooks(int count);

  /// No description provided for @movedBooks.
  ///
  /// In en, this message translates to:
  /// **'Moved {count} books into {shelf}'**
  String movedBooks(int count, String shelf);

  /// No description provided for @emptyPrivateShelf.
  ///
  /// In en, this message translates to:
  /// **'This private space is empty.\nSelect books from the public shelf and tap the Lock icon to move them here.'**
  String get emptyPrivateShelf;

  /// No description provided for @emptyShelfInstructions.
  ///
  /// In en, this message translates to:
  /// **'Your shelf is empty!\nTap the + button below to import some books.'**
  String get emptyShelfInstructions;

  /// No description provided for @importFiles.
  ///
  /// In en, this message translates to:
  /// **'Import Files'**
  String get importFiles;

  /// No description provided for @importBooksTitle.
  ///
  /// In en, this message translates to:
  /// **'Import Books'**
  String get importBooksTitle;

  /// No description provided for @importBooksSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add more books to your shelf.'**
  String get importBooksSubtitle;

  /// No description provided for @importBooksEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add your first book to get started.'**
  String get importBooksEmptySubtitle;

  /// No description provided for @importFilesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Browse and open .txt, .epub or .pdf'**
  String get importFilesSubtitle;

  /// No description provided for @addLibraryFolder.
  ///
  /// In en, this message translates to:
  /// **'Add library folder'**
  String get addLibraryFolder;

  /// No description provided for @addLibraryFolderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Reference every book inside a folder — nothing is copied'**
  String get addLibraryFolderSubtitle;

  /// No description provided for @libraryFolderEmpty.
  ///
  /// In en, this message translates to:
  /// **'No TXT/EPUB/PDF files found in that folder'**
  String get libraryFolderEmpty;

  /// No description provided for @shelfFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get shelfFilterAll;

  /// No description provided for @shelfFilterReading.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get shelfFilterReading;

  /// No description provided for @shelfFilterUnread.
  ///
  /// In en, this message translates to:
  /// **'Unread'**
  String get shelfFilterUnread;

  /// No description provided for @shelfFilterNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No books match this filter'**
  String get shelfFilterNoMatches;

  /// No description provided for @supportedFormats.
  ///
  /// In en, this message translates to:
  /// **'Supported Formats'**
  String get supportedFormats;

  /// No description provided for @supportedFormatsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Plain text, e-book, and document files.'**
  String get supportedFormatsSubtitle;

  /// No description provided for @supportedFormatsDescription.
  ///
  /// In en, this message translates to:
  /// **'Nyan Read currently supports importing TXT, EPUB, and PDF files from your device.'**
  String get supportedFormatsDescription;

  /// No description provided for @importingBooksTitle.
  ///
  /// In en, this message translates to:
  /// **'Importing'**
  String get importingBooksTitle;

  /// No description provided for @importingBooksSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Placing books onto your shelf...'**
  String get importingBooksSubtitle;

  /// No description provided for @importingBooksProgress.
  ///
  /// In en, this message translates to:
  /// **'Importing {current} of {total}'**
  String importingBooksProgress(int current, int total);

  /// No description provided for @importCancelled.
  ///
  /// In en, this message translates to:
  /// **'Import cancelled'**
  String get importCancelled;

  /// No description provided for @importedBooks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Imported {count} book} other{Imported {count} books}}'**
  String importedBooks(int count, String shelf);

  /// No description provided for @emptyShelfMessage.
  ///
  /// In en, this message translates to:
  /// **'It\'s empty here. Import a book?'**
  String get emptyShelfMessage;

  /// No description provided for @privacyShelfLocked.
  ///
  /// In en, this message translates to:
  /// **'Private Shelf Locked'**
  String get privacyShelfLocked;

  /// No description provided for @setPrivacyPassword.
  ///
  /// In en, this message translates to:
  /// **'Set Privacy Password'**
  String get setPrivacyPassword;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm Password'**
  String get confirmPassword;

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get passwordsDoNotMatch;

  /// No description provided for @unlockPrivacyShelfTitle.
  ///
  /// In en, this message translates to:
  /// **'Unlock Private Shelf'**
  String get unlockPrivacyShelfTitle;

  /// No description provided for @invalidPassword.
  ///
  /// In en, this message translates to:
  /// **'Invalid Password'**
  String get invalidPassword;

  /// No description provided for @unlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get unlock;

  /// No description provided for @pinEyebrow.
  ///
  /// In en, this message translates to:
  /// **'Private Shelf'**
  String get pinEyebrow;

  /// No description provided for @pinEnter.
  ///
  /// In en, this message translates to:
  /// **'Enter your PIN'**
  String get pinEnter;

  /// No description provided for @pinSet.
  ///
  /// In en, this message translates to:
  /// **'Set a PIN'**
  String get pinSet;

  /// No description provided for @pinConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm your PIN'**
  String get pinConfirm;

  /// No description provided for @pinSubtitleVerify.
  ///
  /// In en, this message translates to:
  /// **'Enter your code to open your private shelf.'**
  String get pinSubtitleVerify;

  /// No description provided for @pinSubtitleSetup.
  ///
  /// In en, this message translates to:
  /// **'Choose a 4-digit code to keep your private shelf for your eyes only.'**
  String get pinSubtitleSetup;

  /// No description provided for @pinSubtitleConfirm.
  ///
  /// In en, this message translates to:
  /// **'Re-enter the code once more to confirm.'**
  String get pinSubtitleConfirm;

  /// No description provided for @pinMismatch.
  ///
  /// In en, this message translates to:
  /// **'PINs don\'t match — try again'**
  String get pinMismatch;

  /// No description provided for @pinIncorrect.
  ///
  /// In en, this message translates to:
  /// **'Incorrect PIN. Try again.'**
  String get pinIncorrect;

  /// No description provided for @pinTemporarilyLocked.
  ///
  /// In en, this message translates to:
  /// **'PIN temporarily locked. Try again in {seconds} s.'**
  String pinTemporarilyLocked(int seconds);

  /// No description provided for @pinVerificationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t check your PIN. Try again.'**
  String get pinVerificationUnavailable;

  /// No description provided for @pinForgot.
  ///
  /// In en, this message translates to:
  /// **'Forgot PIN?'**
  String get pinForgot;

  /// No description provided for @pinStoredDeviceOnly.
  ///
  /// In en, this message translates to:
  /// **'Stored on this device only'**
  String get pinStoredDeviceOnly;

  /// No description provided for @pinBiometricReason.
  ///
  /// In en, this message translates to:
  /// **'Verify your identity to open your private shelf.'**
  String get pinBiometricReason;

  /// No description provided for @pinForgotDeviceReason.
  ///
  /// In en, this message translates to:
  /// **'Verify it\'s you to reset your private shelf PIN.'**
  String get pinForgotDeviceReason;

  /// No description provided for @pinDeviceAuthUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Device verification isn\'t available right now.'**
  String get pinDeviceAuthUnavailable;

  /// No description provided for @pinForgotSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Forgot your PIN?'**
  String get pinForgotSheetTitle;

  /// No description provided for @pinForgotSheetBody.
  ///
  /// In en, this message translates to:
  /// **'Choose how to get back into your private shelf.'**
  String get pinForgotSheetBody;

  /// No description provided for @pinForgotVerifyTitle.
  ///
  /// In en, this message translates to:
  /// **'Verify with device lock'**
  String get pinForgotVerifyTitle;

  /// No description provided for @pinForgotVerifySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Use your fingerprint, face or screen lock, then set a new PIN. Your private books are kept.'**
  String get pinForgotVerifySubtitle;

  /// No description provided for @pinForgotEraseTitle.
  ///
  /// In en, this message translates to:
  /// **'Erase private shelf'**
  String get pinForgotEraseTitle;

  /// No description provided for @pinForgotEraseSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Delete every private book and start over with a new PIN.'**
  String get pinForgotEraseSubtitle;

  /// No description provided for @pinEraseConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Erase your private shelf?'**
  String get pinEraseConfirmTitle;

  /// No description provided for @pinEraseConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Every private book is deleted along with its reading progress, bookmarks and highlights. This can\'t be undone. Your public shelf is not affected.'**
  String get pinEraseConfirmBody;

  /// No description provided for @pinEraseConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Erase'**
  String get pinEraseConfirmAction;

  /// No description provided for @pinEraseDone.
  ///
  /// In en, this message translates to:
  /// **'Private shelf erased'**
  String get pinEraseDone;

  /// No description provided for @pinEraseDoneDesc.
  ///
  /// In en, this message translates to:
  /// **'You can set a new PIN next time you open it.'**
  String get pinEraseDoneDesc;

  /// No description provided for @pinEraseFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t erase the private shelf. Your PIN is unchanged.'**
  String get pinEraseFailed;

  /// No description provided for @fontSize.
  ///
  /// In en, this message translates to:
  /// **'Font Size'**
  String get fontSize;

  /// No description provided for @lineHeight.
  ///
  /// In en, this message translates to:
  /// **'Line Height'**
  String get lineHeight;

  /// No description provided for @themeCream.
  ///
  /// In en, this message translates to:
  /// **'Off-white'**
  String get themeCream;

  /// No description provided for @themeSepia.
  ///
  /// In en, this message translates to:
  /// **'Sepia'**
  String get themeSepia;

  /// No description provided for @themeSumi.
  ///
  /// In en, this message translates to:
  /// **'Sumi'**
  String get themeSumi;

  /// No description provided for @themeCharcoal.
  ///
  /// In en, this message translates to:
  /// **'Charcoal'**
  String get themeCharcoal;

  /// No description provided for @readerMenuDisplay.
  ///
  /// In en, this message translates to:
  /// **'Display'**
  String get readerMenuDisplay;

  /// No description provided for @readerMenuText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get readerMenuText;

  /// No description provided for @readerMenuTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get readerMenuTheme;

  /// No description provided for @readingTheme.
  ///
  /// In en, this message translates to:
  /// **'Reading Theme'**
  String get readingTheme;

  /// No description provided for @readerBackgroundFollowsTheme.
  ///
  /// In en, this message translates to:
  /// **'Match app theme'**
  String get readerBackgroundFollowsTheme;

  /// No description provided for @readerSheetProgressSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Reading progress {percent}'**
  String readerSheetProgressSubtitle(String percent);

  /// No description provided for @readerBrightness.
  ///
  /// In en, this message translates to:
  /// **'Brightness'**
  String get readerBrightness;

  /// No description provided for @readerSoftwareDimModeActive.
  ///
  /// In en, this message translates to:
  /// **'Screen dim active'**
  String get readerSoftwareDimModeActive;

  /// No description provided for @readerWarmth.
  ///
  /// In en, this message translates to:
  /// **'Warmth'**
  String get readerWarmth;

  /// No description provided for @readerWarmthHint.
  ///
  /// In en, this message translates to:
  /// **'Reduce glare at night'**
  String get readerWarmthHint;

  /// No description provided for @readerFollowSystemBrightness.
  ///
  /// In en, this message translates to:
  /// **'Follow system brightness'**
  String get readerFollowSystemBrightness;

  /// No description provided for @readerAutoBrightness.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get readerAutoBrightness;

  /// No description provided for @readerBrightnessFollowingSystem.
  ///
  /// In en, this message translates to:
  /// **'Following system brightness'**
  String get readerBrightnessFollowingSystem;

  /// No description provided for @readerTypographyFineTune.
  ///
  /// In en, this message translates to:
  /// **'Fine-tune'**
  String get readerTypographyFineTune;

  /// No description provided for @readerTypographyFineTuneSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Font size and line height'**
  String get readerTypographyFineTuneSubtitle;

  /// No description provided for @readerBrightnessDim.
  ///
  /// In en, this message translates to:
  /// **'Dim'**
  String get readerBrightnessDim;

  /// No description provided for @readerBrightnessNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get readerBrightnessNormal;

  /// No description provided for @readerBrightnessBright.
  ///
  /// In en, this message translates to:
  /// **'Bright'**
  String get readerBrightnessBright;

  /// No description provided for @readerWarmthLow.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get readerWarmthLow;

  /// No description provided for @readerWarmthMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get readerWarmthMedium;

  /// No description provided for @readerWarmthHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get readerWarmthHigh;

  /// No description provided for @readerTypographyCompact.
  ///
  /// In en, this message translates to:
  /// **'Compact'**
  String get readerTypographyCompact;

  /// No description provided for @readerTypographyStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get readerTypographyStandard;

  /// No description provided for @readerTypographyComfortable.
  ///
  /// In en, this message translates to:
  /// **'Comfortable'**
  String get readerTypographyComfortable;

  /// No description provided for @readerTypographyPreviewSample.
  ///
  /// In en, this message translates to:
  /// **'The quick brown fox jumps over the lazy dog.'**
  String get readerTypographyPreviewSample;

  /// Per-tab reset button label in the reader settings sheet. {section} is the tab name (Display / Text / Theme).
  ///
  /// In en, this message translates to:
  /// **'Reset {section}'**
  String readerResetSection(String section);

  /// No description provided for @readerResetAppearance.
  ///
  /// In en, this message translates to:
  /// **'Reset to defaults'**
  String get readerResetAppearance;

  /// No description provided for @readerResetAppearanceHint.
  ///
  /// In en, this message translates to:
  /// **'Font, spacing, theme, warmth, and brightness mode'**
  String get readerResetAppearanceHint;

  /// No description provided for @readerResetCurrentTab.
  ///
  /// In en, this message translates to:
  /// **'Reset this tab'**
  String get readerResetCurrentTab;

  /// No description provided for @readerResetCurrentTabHint.
  ///
  /// In en, this message translates to:
  /// **'Only the current section'**
  String get readerResetCurrentTabHint;

  /// No description provided for @readerResetAll.
  ///
  /// In en, this message translates to:
  /// **'Reset all'**
  String get readerResetAll;

  /// No description provided for @readerResetAllConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset all reading appearance?'**
  String get readerResetAllConfirmTitle;

  /// No description provided for @readerResetAllConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'This restores defaults for font, spacing, theme, warmth, and brightness.'**
  String get readerResetAllConfirmMessage;

  /// No description provided for @readerResetAllConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Reset all'**
  String get readerResetAllConfirmAction;

  /// No description provided for @tableOfContents.
  ///
  /// In en, this message translates to:
  /// **'Table of Contents'**
  String get tableOfContents;

  /// Meta text shown on the right of the Reader Settings sheet header. {pct} is replaced with the rounded reading-progress percentage.
  ///
  /// In en, this message translates to:
  /// **'Reading progress {pct}%'**
  String readerSettingsProgressHint(Object pct);

  /// No description provided for @chapterOfCount.
  ///
  /// In en, this message translates to:
  /// **'Chapter {current} of {total}'**
  String chapterOfCount(int current, int total);

  /// Short label for the Chapters tile in the reader bottom dock (must fit alongside 4 other tiles in a narrow strip).
  ///
  /// In en, this message translates to:
  /// **'Chapters'**
  String get readerDockChapters;

  /// Short label for the Highlights tile in the reader bottom dock (must fit alongside 3 other tiles in a narrow strip).
  ///
  /// In en, this message translates to:
  /// **'Highlights'**
  String get readerDockHighlights;

  /// No description provided for @jumpToCurrentChapter.
  ///
  /// In en, this message translates to:
  /// **'Jump to current'**
  String get jumpToCurrentChapter;

  /// No description provided for @chapterListProgressLabel.
  ///
  /// In en, this message translates to:
  /// **'{current} / {total} chapters'**
  String chapterListProgressLabel(int current, int total);

  /// No description provided for @addBookmark.
  ///
  /// In en, this message translates to:
  /// **'Bookmark this page'**
  String get addBookmark;

  /// No description provided for @bookmarks.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks'**
  String get bookmarks;

  /// No description provided for @highlightsAndNotes.
  ///
  /// In en, this message translates to:
  /// **'Highlights & Notes'**
  String get highlightsAndNotes;

  /// No description provided for @allBooksInLibrary.
  ///
  /// In en, this message translates to:
  /// **'All books already in library ({count} duplicates skipped).'**
  String allBooksInLibrary(int count);

  /// No description provided for @duplicatesSkipped.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Skipped {count} duplicate item.} other{Skipped {count} duplicate items.}}'**
  String duplicatesSkipped(int count);

  /// No description provided for @booksRelinked.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Re-linked {count} book} other{Re-linked {count} books}}'**
  String booksRelinked(int count);

  /// No description provided for @importGrantWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'Many files already authorized'**
  String get importGrantWarningTitle;

  /// No description provided for @importGrantWarningBody.
  ///
  /// In en, this message translates to:
  /// **'Android only keeps access to a limited number of individually imported files, and this app already holds {count}. Importing more may make older books unreadable. Importing a folder uses a single authorization for every book inside.'**
  String importGrantWarningBody(int count);

  /// No description provided for @importGrantWarningUseFolder.
  ///
  /// In en, this message translates to:
  /// **'Import a folder'**
  String get importGrantWarningUseFolder;

  /// No description provided for @importGrantWarningContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue anyway'**
  String get importGrantWarningContinue;

  /// No description provided for @noChaptersDetected.
  ///
  /// In en, this message translates to:
  /// **'No chapters detected'**
  String get noChaptersDetected;

  /// No description provided for @chapterCount.
  ///
  /// In en, this message translates to:
  /// **'{count} chapters'**
  String chapterCount(int count);

  /// No description provided for @chapterName.
  ///
  /// In en, this message translates to:
  /// **'Chapter {index}'**
  String chapterName(int index);

  /// Fallback table-of-contents entry for a PDF without an outline; the page the group of pages starts on.
  ///
  /// In en, this message translates to:
  /// **'Page {page}'**
  String pdfPageStart(int page);

  /// No description provided for @bookmarksTitle.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks ({count})'**
  String bookmarksTitle(int count);

  /// No description provided for @bookmarksSavedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} saved'**
  String bookmarksSavedCount(int count);

  /// No description provided for @noBookmarksYet.
  ///
  /// In en, this message translates to:
  /// **'No bookmarks yet'**
  String get noBookmarksYet;

  /// No description provided for @bookmarkContextTitle.
  ///
  /// In en, this message translates to:
  /// **'Reading marks'**
  String get bookmarkContextTitle;

  /// No description provided for @bookmarkContextDescription.
  ///
  /// In en, this message translates to:
  /// **'Tap a passage to return. Swipe left to delete.'**
  String get bookmarkContextDescription;

  /// No description provided for @bookmarkEmptyDescription.
  ///
  /// In en, this message translates to:
  /// **'Passages worth returning to will gather here.'**
  String get bookmarkEmptyDescription;

  /// No description provided for @bookmarkEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the bookmark while reading to save one.'**
  String get bookmarkEmptyHint;

  /// No description provided for @bookmarkNoteTag.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get bookmarkNoteTag;

  /// No description provided for @bookmarkName.
  ///
  /// In en, this message translates to:
  /// **'Bookmark #{index}'**
  String bookmarkName(int index);

  /// No description provided for @failedToDeleteBookmark.
  ///
  /// In en, this message translates to:
  /// **'The bookmark could not be deleted. Please try again.'**
  String get failedToDeleteBookmark;

  /// No description provided for @notesAndHighlightsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notes & Highlights ({count})'**
  String notesAndHighlightsTitle(int count);

  /// No description provided for @noHighlightsYet.
  ///
  /// In en, this message translates to:
  /// **'No highlights yet'**
  String get noHighlightsYet;

  /// No description provided for @highlightsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 highlight} other{{count} highlights}}'**
  String highlightsCount(int count);

  /// No description provided for @failedToLoadBookmarks.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load bookmarks'**
  String get failedToLoadBookmarks;

  /// No description provided for @failedToLoadHighlights.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load highlights'**
  String get failedToLoadHighlights;

  /// No description provided for @failedToLoadHint.
  ///
  /// In en, this message translates to:
  /// **'Reading from storage failed. Please try again.'**
  String get failedToLoadHint;

  /// No description provided for @failedToSaveNote.
  ///
  /// In en, this message translates to:
  /// **'The note could not be saved. Please try again.'**
  String get failedToSaveNote;

  /// No description provided for @longPressToCreateHighlight.
  ///
  /// In en, this message translates to:
  /// **'Long-press on text to create highlights'**
  String get longPressToCreateHighlight;

  /// No description provided for @highlightName.
  ///
  /// In en, this message translates to:
  /// **'Highlight #{index}'**
  String highlightName(int index);

  /// No description provided for @paragraphIndex.
  ///
  /// In en, this message translates to:
  /// **'Paragraph {index}'**
  String paragraphIndex(int index);

  /// No description provided for @themeCreamLight.
  ///
  /// In en, this message translates to:
  /// **'Off-white'**
  String get themeCreamLight;

  /// No description provided for @themeCreamLightHint.
  ///
  /// In en, this message translates to:
  /// **'Warm paper — the default'**
  String get themeCreamLightHint;

  /// No description provided for @themeSumiDark.
  ///
  /// In en, this message translates to:
  /// **'Sumi Dark'**
  String get themeSumiDark;

  /// No description provided for @themeSumiDarkHint.
  ///
  /// In en, this message translates to:
  /// **'Ink night for low light'**
  String get themeSumiDarkHint;

  /// No description provided for @themeMatchSystem.
  ///
  /// In en, this message translates to:
  /// **'Match System'**
  String get themeMatchSystem;

  /// No description provided for @themeMatchSystemHint.
  ///
  /// In en, this message translates to:
  /// **'Follow your device setting'**
  String get themeMatchSystemHint;

  /// No description provided for @pageTurnLeftRight.
  ///
  /// In en, this message translates to:
  /// **'Left & Right'**
  String get pageTurnLeftRight;

  /// No description provided for @pageTurnLeftRightHint.
  ///
  /// In en, this message translates to:
  /// **'Turn pages horizontally'**
  String get pageTurnLeftRightHint;

  /// No description provided for @pageTurnUpDown.
  ///
  /// In en, this message translates to:
  /// **'Up & Down'**
  String get pageTurnUpDown;

  /// No description provided for @pageTurnUpDownHint.
  ///
  /// In en, this message translates to:
  /// **'Turn pages vertically'**
  String get pageTurnUpDownHint;

  /// No description provided for @languageEnglishHint.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglishHint;

  /// No description provided for @languageChineseHint.
  ///
  /// In en, this message translates to:
  /// **'Chinese · 简体中文'**
  String get languageChineseHint;

  /// No description provided for @timeToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get timeToday;

  /// No description provided for @timeYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get timeYesterday;

  /// No description provided for @timeThreeDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'3 days ago'**
  String get timeThreeDaysAgo;

  /// No description provided for @timeSevenDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'7 days ago'**
  String get timeSevenDaysAgo;

  /// No description provided for @timeLongAgo.
  ///
  /// In en, this message translates to:
  /// **'Long ago'**
  String get timeLongAgo;

  /// No description provided for @neverRead.
  ///
  /// In en, this message translates to:
  /// **'Never read'**
  String get neverRead;

  /// No description provided for @errorFileNotFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'This book lost its way'**
  String get errorFileNotFoundTitle;

  /// No description provided for @errorFileNotFoundBody.
  ///
  /// In en, this message translates to:
  /// **'The file can\'t be found — it may have been moved or deleted, or access has expired. Import the same file again to restore it; your progress and notes are kept.'**
  String get errorFileNotFoundBody;

  /// No description provided for @errorUnsupportedFormatTitle.
  ///
  /// In en, this message translates to:
  /// **'Nyan can\'t read this format'**
  String get errorUnsupportedFormatTitle;

  /// No description provided for @errorUnsupportedFormatBody.
  ///
  /// In en, this message translates to:
  /// **'This file type isn\'t supported yet.'**
  String get errorUnsupportedFormatBody;

  /// No description provided for @errorParseFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'These pages are stuck together'**
  String get errorParseFailedTitle;

  /// No description provided for @errorParseFailedBody.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t open this file. It might be corrupted.'**
  String get errorParseFailedBody;

  /// No description provided for @errorUnknownTitle.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get errorUnknownTitle;

  /// No description provided for @errorUnknownBody.
  ///
  /// In en, this message translates to:
  /// **'An unexpected error occurred. Please try again.'**
  String get errorUnknownBody;

  /// No description provided for @emptyShelfTitle.
  ///
  /// In en, this message translates to:
  /// **'Bookshelf is waiting for stories'**
  String get emptyShelfTitle;

  /// No description provided for @emptyShelfSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Import a book to start reading'**
  String get emptyShelfSubtitle;

  /// No description provided for @exportData.
  ///
  /// In en, this message translates to:
  /// **'Export Reading Data'**
  String get exportData;

  /// No description provided for @exportDataSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Progress, notes, covers and settings — no book files'**
  String get exportDataSubtitle;

  /// No description provided for @exportDataSheetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose where your reading data goes. Book files are not included.'**
  String get exportDataSheetSubtitle;

  /// No description provided for @saveToDevice.
  ///
  /// In en, this message translates to:
  /// **'Save to Device'**
  String get saveToDevice;

  /// No description provided for @saveToDeviceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Store it in a folder you choose'**
  String get saveToDeviceSubtitle;

  /// No description provided for @shareVia.
  ///
  /// In en, this message translates to:
  /// **'Share...'**
  String get shareVia;

  /// No description provided for @shareViaSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Send via Gmail, Drive or another app'**
  String get shareViaSubtitle;

  /// No description provided for @importData.
  ///
  /// In en, this message translates to:
  /// **'Import Reading Data'**
  String get importData;

  /// No description provided for @importDataSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Brings back progress, notes, covers and reading settings'**
  String get importDataSubtitle;

  /// No description provided for @importSuccess.
  ///
  /// In en, this message translates to:
  /// **'Successfully restored {count} books!'**
  String importSuccess(int count);

  /// No description provided for @importUnmatchedNote.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 more book isn\'t on this device.} other{{count} more books aren\'t on this device.}}'**
  String importUnmatchedNote(int count);

  /// No description provided for @importMovedToPrivateNote.
  ///
  /// In en, this message translates to:
  /// **'Some were moved to the private shelf.'**
  String get importMovedToPrivateNote;

  /// No description provided for @importNoLocalBooks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{The book in this backup isn\'t on this device.} other{None of the {count} books in this backup are on this device.}} Import the book files first, then import your reading data again.'**
  String importNoLocalBooks(int count);

  /// No description provided for @importNothingRestored.
  ///
  /// In en, this message translates to:
  /// **'Nothing to restore: no matching books, or your local progress is newer.'**
  String get importNothingRestored;

  /// No description provided for @importFailed.
  ///
  /// In en, this message translates to:
  /// **'Import failed. Check the file and try again.'**
  String get importFailed;

  /// No description provided for @importNothingSucceeded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Could not import the selected file.} other{Could not import any of the {count} selected files.}}'**
  String importNothingSucceeded(int count);

  /// No description provided for @readerNoContentLoaded.
  ///
  /// In en, this message translates to:
  /// **'No content loaded'**
  String get readerNoContentLoaded;

  /// No description provided for @readerImageDefaultAlt.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get readerImageDefaultAlt;

  /// No description provided for @readerImageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'[{alt} unavailable]'**
  String readerImageUnavailable(String alt);

  /// No description provided for @readerImageRemoteBlocked.
  ///
  /// In en, this message translates to:
  /// **'[{alt} remote image blocked]'**
  String readerImageRemoteBlocked(String alt);

  /// No description provided for @readerImageUnsupportedSource.
  ///
  /// In en, this message translates to:
  /// **'[{alt} unsupported source]'**
  String readerImageUnsupportedSource(String alt);

  /// No description provided for @readerImageLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'[{alt} load failed]'**
  String readerImageLoadFailed(String alt);

  /// No description provided for @exportSaved.
  ///
  /// In en, this message translates to:
  /// **'Export saved to device'**
  String get exportSaved;

  /// No description provided for @exportFailed.
  ///
  /// In en, this message translates to:
  /// **'Export failed. Please try again.'**
  String get exportFailed;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search title or author'**
  String get searchHint;

  /// No description provided for @searchRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get searchRecent;

  /// No description provided for @searchPrivateNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Searches in the private shelf are not saved.'**
  String get searchPrivateNotSaved;

  /// No description provided for @searchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get searchClear;

  /// No description provided for @searchResultCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} result for \"{query}\"} other{{count} results for \"{query}\"}}'**
  String searchResultCount(int count, String query);

  /// No description provided for @searchNoMatchTitle.
  ///
  /// In en, this message translates to:
  /// **'No books match \"{query}\"'**
  String searchNoMatchTitle(String query);

  /// No description provided for @searchNoMatchSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Try a different title or author name.'**
  String get searchNoMatchSubtitle;

  /// No description provided for @filesNotDeleted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 file could not be deleted. Please remove it manually.} other{{count} files could not be deleted. Please remove them manually.}}'**
  String filesNotDeleted(int count);

  /// No description provided for @errorDeletingBooks.
  ///
  /// In en, this message translates to:
  /// **'Could not delete the books. Please try again.'**
  String get errorDeletingBooks;

  /// No description provided for @undoFailed.
  ///
  /// In en, this message translates to:
  /// **'Undo failed. Please try again.'**
  String get undoFailed;

  /// No description provided for @errorMovingBooks.
  ///
  /// In en, this message translates to:
  /// **'Could not move the books. Please try again.'**
  String get errorMovingBooks;

  /// No description provided for @timeEarlier.
  ///
  /// In en, this message translates to:
  /// **'Earlier'**
  String get timeEarlier;

  /// No description provided for @notesBookSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{title}'**
  String notesBookSubtitle(String title);

  /// No description provided for @notesContextTitle.
  ///
  /// In en, this message translates to:
  /// **'Reading notes'**
  String get notesContextTitle;

  /// No description provided for @notesContextDescription.
  ///
  /// In en, this message translates to:
  /// **'Tap to return, long-press to edit, swipe left to delete.'**
  String get notesContextDescription;

  /// No description provided for @notesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No reading notes yet'**
  String get notesEmptyTitle;

  /// No description provided for @notesEmptyDescription.
  ///
  /// In en, this message translates to:
  /// **'Lines worth returning to will gather here.'**
  String get notesEmptyDescription;

  /// No description provided for @notesEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Long-press while reading to save a highlight or note.'**
  String get notesEmptyHint;

  /// No description provided for @noteTagLabel.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get noteTagLabel;

  /// No description provided for @failedToDeleteHighlight.
  ///
  /// In en, this message translates to:
  /// **'The highlight could not be deleted. Please try again.'**
  String get failedToDeleteHighlight;

  /// No description provided for @keepScreenOn.
  ///
  /// In en, this message translates to:
  /// **'Keep Screen On'**
  String get keepScreenOn;

  /// No description provided for @keepScreenOnSubtitle.
  ///
  /// In en, this message translates to:
  /// **'While reading; sleeps after 10 minutes without a touch'**
  String get keepScreenOnSubtitle;

  /// No description provided for @openDocumentFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open this file'**
  String get openDocumentFailed;

  /// No description provided for @openDocumentUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Nyan Read opens TXT, EPUB and PDF books.'**
  String get openDocumentUnsupported;

  /// No description provided for @readerFontImport.
  ///
  /// In en, this message translates to:
  /// **'Import…'**
  String get readerFontImport;

  /// No description provided for @readerFontImportFailed.
  ///
  /// In en, this message translates to:
  /// **'This file is not a usable font'**
  String get readerFontImportFailed;

  /// No description provided for @readerMargins.
  ///
  /// In en, this message translates to:
  /// **'Margins'**
  String get readerMargins;

  /// No description provided for @readerMarginsNarrow.
  ///
  /// In en, this message translates to:
  /// **'Narrow'**
  String get readerMarginsNarrow;

  /// No description provided for @readerMarginsWide.
  ///
  /// In en, this message translates to:
  /// **'Wide'**
  String get readerMarginsWide;

  /// No description provided for @readerParagraphSpacing.
  ///
  /// In en, this message translates to:
  /// **'Paragraph spacing'**
  String get readerParagraphSpacing;

  /// No description provided for @readerParagraphStyle.
  ///
  /// In en, this message translates to:
  /// **'Paragraphs'**
  String get readerParagraphStyle;

  /// No description provided for @readerFirstLineIndent.
  ///
  /// In en, this message translates to:
  /// **'Indent'**
  String get readerFirstLineIndent;

  /// No description provided for @readerJustify.
  ///
  /// In en, this message translates to:
  /// **'Justify'**
  String get readerJustify;

  /// No description provided for @shelfFilterFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get shelfFilterFinished;

  /// No description provided for @markFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get markFinished;

  /// No description provided for @markUnfinished.
  ///
  /// In en, this message translates to:
  /// **'Not finished'**
  String get markUnfinished;

  /// No description provided for @bookTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get bookTags;

  /// No description provided for @bookTagsNone.
  ///
  /// In en, this message translates to:
  /// **'No tags'**
  String get bookTagsNone;

  /// No description provided for @bookTagsNewHint.
  ///
  /// In en, this message translates to:
  /// **'New tag'**
  String get bookTagsNewHint;

  /// No description provided for @editBook.
  ///
  /// In en, this message translates to:
  /// **'Edit book'**
  String get editBook;

  /// No description provided for @bookTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'The title cannot be empty'**
  String get bookTitleRequired;

  /// No description provided for @bookSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the change'**
  String get bookSaveFailed;

  /// No description provided for @bookCoverChange.
  ///
  /// In en, this message translates to:
  /// **'Change cover'**
  String get bookCoverChange;

  /// No description provided for @bookCoverReset.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get bookCoverReset;

  /// No description provided for @bookCoverFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not use this picture'**
  String get bookCoverFailed;

  /// No description provided for @finishedPromptTitle.
  ///
  /// In en, this message translates to:
  /// **'Finished reading?'**
  String get finishedPromptTitle;

  /// No description provided for @finishedPromptLater.
  ///
  /// In en, this message translates to:
  /// **'Not yet'**
  String get finishedPromptLater;

  /// No description provided for @finishedPromptBody.
  ///
  /// In en, this message translates to:
  /// **'You reached the end of “{title}”.'**
  String finishedPromptBody(String title);

  /// No description provided for @readerJumped.
  ///
  /// In en, this message translates to:
  /// **'Jumped'**
  String get readerJumped;

  /// No description provided for @readerJumpBack.
  ///
  /// In en, this message translates to:
  /// **'Go back'**
  String get readerJumpBack;

  /// No description provided for @readerGoToNote.
  ///
  /// In en, this message translates to:
  /// **'Go to the note'**
  String get readerGoToNote;

  /// No description provided for @readerOpenLinkTitle.
  ///
  /// In en, this message translates to:
  /// **'Open this link in the browser?'**
  String get readerOpenLinkTitle;

  /// No description provided for @readerOpenLink.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get readerOpenLink;

  /// No description provided for @readerOpenLinkFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the link'**
  String get readerOpenLinkFailed;

  /// No description provided for @readerSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search in this book'**
  String get readerSearchHint;

  /// No description provided for @readerSearchCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 result} other{{count} results}}'**
  String readerSearchCount(int count);

  /// No description provided for @readerSearchTooMany.
  ///
  /// In en, this message translates to:
  /// **'First {count} results. Add a word to narrow it down.'**
  String readerSearchTooMany(int count);

  /// No description provided for @readerSearchNone.
  ///
  /// In en, this message translates to:
  /// **'Not found in this book.'**
  String get readerSearchNone;

  /// No description provided for @readerSearchNonePdf.
  ///
  /// In en, this message translates to:
  /// **'Not found. Scanned PDFs contain pictures, not text, and cannot be searched.'**
  String get readerSearchNonePdf;

  /// No description provided for @readerSearchFailed.
  ///
  /// In en, this message translates to:
  /// **'Search failed. Please try again.'**
  String get readerSearchFailed;

  /// No description provided for @languageTraditionalHint.
  ///
  /// In en, this message translates to:
  /// **'Chinese · Traditional'**
  String get languageTraditionalHint;

  /// No description provided for @pinUnlockBiometrics.
  ///
  /// In en, this message translates to:
  /// **'Unlock with biometrics'**
  String get pinUnlockBiometrics;

  /// No description provided for @readerPageOfCount.
  ///
  /// In en, this message translates to:
  /// **'Page {current} of {total}'**
  String readerPageOfCount(int current, int total);

  /// No description provided for @readerPreviousPage.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get readerPreviousPage;

  /// No description provided for @readerNextPage.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get readerNextPage;

  /// No description provided for @previousChapter.
  ///
  /// In en, this message translates to:
  /// **'Previous chapter'**
  String get previousChapter;

  /// No description provided for @nextChapter.
  ///
  /// In en, this message translates to:
  /// **'Next chapter'**
  String get nextChapter;

  /// No description provided for @failedToLoadShelf.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open your bookshelf'**
  String get failedToLoadShelf;

  /// No description provided for @deleteBooksWithFilesBody.
  ///
  /// In en, this message translates to:
  /// **'Their reading progress, bookmarks, notes and the files on this device are removed too.'**
  String get deleteBooksWithFilesBody;

  /// No description provided for @importSomeFailed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} file could not be imported.} other{{count} files could not be imported.}}'**
  String importSomeFailed(int count);

  /// No description provided for @libraryFolderTruncated.
  ///
  /// In en, this message translates to:
  /// **'The folder is too large or too deep, so only part of it was scanned. Add its subfolders separately.'**
  String get libraryFolderTruncated;

  /// No description provided for @libraryFolderUnreadable.
  ///
  /// In en, this message translates to:
  /// **'The folder can\'t be read. It may have been moved, or access has expired. Add it again to restore it.'**
  String get libraryFolderUnreadable;

  /// No description provided for @libraryRescanNothingNew.
  ///
  /// In en, this message translates to:
  /// **'No new books in your library folders'**
  String get libraryRescanNothingNew;

  /// No description provided for @rescanLibraryFolders.
  ///
  /// In en, this message translates to:
  /// **'Rescan library folders'**
  String get rescanLibraryFolders;

  /// No description provided for @rescanLibraryFoldersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Add new books from your {count} folder} other{Add new books from your {count} folders}}'**
  String rescanLibraryFoldersSubtitle(int count);

  /// No description provided for @immersiveReading.
  ///
  /// In en, this message translates to:
  /// **'Full-screen Reading'**
  String get immersiveReading;

  /// No description provided for @immersiveReadingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Hides the system bars until you tap the page'**
  String get immersiveReadingSubtitle;

  /// No description provided for @volumeKeyPageTurn.
  ///
  /// In en, this message translates to:
  /// **'Volume Keys Turn Pages'**
  String get volumeKeyPageTurn;

  /// No description provided for @volumeKeyPageTurnSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Volume down goes forward, volume up goes back'**
  String get volumeKeyPageTurnSubtitle;

  /// No description provided for @exportNotes.
  ///
  /// In en, this message translates to:
  /// **'Export Notes'**
  String get exportNotes;

  /// No description provided for @exportNotesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Highlights and notes, in book order'**
  String get exportNotesSubtitle;

  /// No description provided for @exportNotesMarkdown.
  ///
  /// In en, this message translates to:
  /// **'Markdown'**
  String get exportNotesMarkdown;

  /// No description provided for @exportNotesMarkdownHint.
  ///
  /// In en, this message translates to:
  /// **'For Obsidian, Notion and similar apps'**
  String get exportNotesMarkdownHint;

  /// No description provided for @exportNotesText.
  ///
  /// In en, this message translates to:
  /// **'Plain text'**
  String get exportNotesText;

  /// No description provided for @exportNotesTextHint.
  ///
  /// In en, this message translates to:
  /// **'Opens anywhere'**
  String get exportNotesTextHint;

  /// No description provided for @exportNotesDestination.
  ///
  /// In en, this message translates to:
  /// **'Choose where the notes go'**
  String get exportNotesDestination;

  /// No description provided for @txtEncoding.
  ///
  /// In en, this message translates to:
  /// **'Text Encoding'**
  String get txtEncoding;

  /// No description provided for @txtEncodingHint.
  ///
  /// In en, this message translates to:
  /// **'Change this if the text looks garbled'**
  String get txtEncodingHint;

  /// No description provided for @txtEncodingAuto.
  ///
  /// In en, this message translates to:
  /// **'Detect automatically'**
  String get txtEncodingAuto;

  /// No description provided for @pdfPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'This PDF is locked'**
  String get pdfPasswordTitle;

  /// No description provided for @pdfPasswordBody.
  ///
  /// In en, this message translates to:
  /// **'Enter its password to read it. The password is not saved.'**
  String get pdfPasswordBody;

  /// No description provided for @pdfPasswordEnter.
  ///
  /// In en, this message translates to:
  /// **'Enter password'**
  String get pdfPasswordEnter;

  /// No description provided for @pdfPasswordOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get pdfPasswordOpen;

  /// No description provided for @pdfPasswordWrong.
  ///
  /// In en, this message translates to:
  /// **'That password doesn\'t open this PDF.'**
  String get pdfPasswordWrong;

  /// No description provided for @exportNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Note:'**
  String get exportNoteLabel;

  /// No description provided for @libraryFolderSomeUnreadable.
  ///
  /// In en, this message translates to:
  /// **'Some library folders can\'t be read. Add them again to restore them.'**
  String get libraryFolderSomeUnreadable;

  /// No description provided for @license.
  ///
  /// In en, this message translates to:
  /// **'License'**
  String get license;

  /// No description provided for @licenseSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Free for noncommercial use · fonts and packages'**
  String get licenseSubtitle;

  /// No description provided for @licenseLegalese.
  ///
  /// In en, this message translates to:
  /// **'Copyright 2026 Hakku99. Free for noncommercial use under PolyForm Noncommercial 1.0.0; commercial use needs permission.'**
  String get licenseLegalese;

  /// No description provided for @diagnosticLog.
  ///
  /// In en, this message translates to:
  /// **'Export Diagnostic Log'**
  String get diagnosticLog;

  /// No description provided for @diagnosticLogSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The last 3 days, kept on this device only'**
  String get diagnosticLogSubtitle;

  /// No description provided for @diagnosticLogDestination.
  ///
  /// In en, this message translates to:
  /// **'A text file you can read before sending it. Book titles, file paths and book text are left out.'**
  String get diagnosticLogDestination;

  /// No description provided for @restoreMissingTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 book isn\'t on this device} other{{count} books aren\'t on this device}}'**
  String restoreMissingTitle(int count);

  /// No description provided for @restoreMissingBody.
  ///
  /// In en, this message translates to:
  /// **'Choose the folder your books are in. They are recognised by their content, so a new name or place doesn\'t matter.'**
  String get restoreMissingBody;

  /// No description provided for @restoreChooseFolder.
  ///
  /// In en, this message translates to:
  /// **'Choose folder'**
  String get restoreChooseFolder;

  /// No description provided for @restoreSkip.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get restoreSkip;

  /// No description provided for @restoreSearching.
  ///
  /// In en, this message translates to:
  /// **'Looking for your books'**
  String get restoreSearching;

  /// No description provided for @restoreSearchingBody.
  ///
  /// In en, this message translates to:
  /// **'Reading the folder...'**
  String get restoreSearchingBody;

  /// No description provided for @restoreSearchingProgress.
  ///
  /// In en, this message translates to:
  /// **'Checked {current} of {total} files'**
  String restoreSearchingProgress(int current, int total);

  /// No description provided for @restoreNoneFound.
  ///
  /// In en, this message translates to:
  /// **'None of the missing books are in that folder. Try another one.'**
  String get restoreNoneFound;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicy;

  /// No description provided for @privacyPolicySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing is collected; what can leave this device, and when'**
  String get privacyPolicySubtitle;

  /// No description provided for @removeBookmark.
  ///
  /// In en, this message translates to:
  /// **'Remove bookmark'**
  String get removeBookmark;

  /// No description provided for @bookmarkRemoved.
  ///
  /// In en, this message translates to:
  /// **'Bookmark removed'**
  String get bookmarkRemoved;

  /// No description provided for @highlightsRemoved.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Highlight deleted} other{{count} highlights deleted}}'**
  String highlightsRemoved(int count);

  /// No description provided for @bookmarksRemoved.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Bookmark removed} other{{count} bookmarks removed}}'**
  String bookmarksRemoved(int count);

  /// No description provided for @bookmarkFailed.
  ///
  /// In en, this message translates to:
  /// **'The bookmark could not be changed. Please try again.'**
  String get bookmarkFailed;

  /// No description provided for @appSettings.
  ///
  /// In en, this message translates to:
  /// **'App settings'**
  String get appSettings;

  /// No description provided for @clearText.
  ///
  /// In en, this message translates to:
  /// **'Clear text'**
  String get clearText;

  /// No description provided for @increaseFontSize.
  ///
  /// In en, this message translates to:
  /// **'Larger text'**
  String get increaseFontSize;

  /// No description provided for @decreaseFontSize.
  ///
  /// In en, this message translates to:
  /// **'Smaller text'**
  String get decreaseFontSize;

  /// No description provided for @highlightYellow.
  ///
  /// In en, this message translates to:
  /// **'Yellow highlight'**
  String get highlightYellow;

  /// No description provided for @highlightGreen.
  ///
  /// In en, this message translates to:
  /// **'Green highlight'**
  String get highlightGreen;

  /// No description provided for @highlightBlue.
  ///
  /// In en, this message translates to:
  /// **'Blue highlight'**
  String get highlightBlue;

  /// No description provided for @highlightPink.
  ///
  /// In en, this message translates to:
  /// **'Pink highlight'**
  String get highlightPink;

  /// No description provided for @highlightOrange.
  ///
  /// In en, this message translates to:
  /// **'Orange highlight'**
  String get highlightOrange;

  /// No description provided for @discardChangesTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard your changes?'**
  String get discardChangesTitle;

  /// No description provided for @discardChangesBody.
  ///
  /// In en, this message translates to:
  /// **'What you changed here has not been saved.'**
  String get discardChangesBody;

  /// No description provided for @discardChanges.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discardChanges;

  /// No description provided for @keepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get keepEditing;

  /// No description provided for @restReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Rest your eyes'**
  String get restReminderTitle;

  /// No description provided for @restReminderBody.
  ///
  /// In en, this message translates to:
  /// **'Look away from the page and into the distance for a moment.'**
  String get restReminderBody;

  /// No description provided for @restReminderRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get restReminderRemaining;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.scriptCode) {
          case 'Hant':
            return AppLocalizationsZhHant();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
