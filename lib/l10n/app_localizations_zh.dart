// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get settingsTitle => '设置';

  @override
  String get appearance => '外观';

  @override
  String get themePreset => '预设主题';

  @override
  String get themePresetSubtitle => '阅读时的 Nyan Read 外观';

  @override
  String get readingSettings => '阅读设置';

  @override
  String get reading => '阅读';

  @override
  String get readerQuickProgressSubtitle => '章节跳转与阅读位置';

  @override
  String get readerQuickToolsSubtitle => '书签、笔记与完整设置';

  @override
  String get readerQuickOpenFullSettings => '全部设置';

  @override
  String get readerMenuBackToQuick => '快捷';

  @override
  String get readerEdgeBrightnessOn => '左缘滑动调亮：开';

  @override
  String get readerEdgeBrightnessOff => '左缘滑动调亮：关';

  @override
  String get pageTurnMode => '翻页模式';

  @override
  String get pageTurnModeSubtitle => '阅读时翻页的方向';

  @override
  String get pageTurnModeTap => '点击翻页';

  @override
  String get pageTurnModeSwipe => '滑动翻页';

  @override
  String get pageTurnModeDisabled => '禁用翻页';

  @override
  String get pageTurnModeLeftRight => '左右翻页';

  @override
  String get pageTurnModeUpDown => '上下翻页';

  @override
  String get pageTurnTap => '点击';

  @override
  String get pageTurnSwipe => '滑动';

  @override
  String get pageTurnDisabled => '禁用';

  @override
  String get readerFontFamily => '字体';

  @override
  String get readerFontFamilySans => '无衬线';

  @override
  String get readerFontFamilySerif => '衬线';

  @override
  String get pageAnimation => '翻页动画';

  @override
  String get pageAnimationFade => '方向性淡入过渡';

  @override
  String get pageAnimationPaper => '仿真纸张效果';

  @override
  String get pageAnimationNone => '无动画';

  @override
  String get pageAnimFade => '方向淡入';

  @override
  String get pageAnimPaper => '仿真';

  @override
  String get pageAnimNone => '无';

  @override
  String get readingReminder => '休息提醒';

  @override
  String get readingReminderSubtitle => '提示我稍作休息';

  @override
  String get reminderInterval => '休息间隔';

  @override
  String get reminderIntervalSubtitle => '阅读多久后提醒你休息。';

  @override
  String reminderMinutes(int minutes) {
    return '$minutes 分钟';
  }

  @override
  String get reminderEvery15min => '每 15 分钟';

  @override
  String get reminderEvery30min => '每 30 分钟';

  @override
  String get reminderEvery45min => '每 45 分钟';

  @override
  String get reminderEveryHour => '每小时';

  @override
  String get reminderEvery90min => '每 90 分钟';

  @override
  String get dataManagement => '数据管理';

  @override
  String get deleteFilesOnRemove => '删除时移除文件';

  @override
  String get deleteFilesOnRemoveSubtitle => '删除书籍时一并移除原始文件';

  @override
  String get lockPrivateShelf => '锁定私密书架';

  @override
  String get tts => 'TTS (语音朗读)';

  @override
  String get ads => '广告';

  @override
  String get adsSubtitle => '显示广告 (免费版)';

  @override
  String get upgradeToPro => '升级到专业版';

  @override
  String get upgradeToProSubtitle => '解锁私密书架等专业功能';

  @override
  String get pro => '专业版';

  @override
  String get admin => '管理';

  @override
  String get adminPanelSubtitle => '功能开关与隐私控制';

  @override
  String get about => '关于';

  @override
  String get lockPrivacyShelfSubtitle => '需要 PIN 码才能打开';

  @override
  String get adminPanel => '管理面板';

  @override
  String get adminPanelTitle => '管理面板';

  @override
  String get adminPanelModeSection => '模式';

  @override
  String get adminProModeEnabled => '启用专业模式';

  @override
  String get adminProModeSubtitle => '解锁此次会话的全部专业功能。';

  @override
  String get adminForceUnlockPrivacyShelf => '强制解锁私密书架';

  @override
  String get adminForceUnlockPrivacyShelfSubtitle => '跳过此次会话的 PIN 校验。';

  @override
  String get adminForceProNudge => '强制展示专业版引导';

  @override
  String get adminForceProNudgeSubtitle => '在广告位显示升级专业版的卡片。';

  @override
  String get adminFeatureFlagsSection => '功能开关';

  @override
  String get adminStateOn => '开启';

  @override
  String get adminStateOff => '关闭';

  @override
  String get adminPanelHintTitle => '仅供测试';

  @override
  String get adminPanelHintSubtitle => '此处更改仅影响当前会话，重启应用即可恢复默认。';

  @override
  String get language => '语言';

  @override
  String get languageSubtitle => '应用界面语言';

  @override
  String get bookDetails => '书籍详情';

  @override
  String get bookDetailsOverviewSection => '概览';

  @override
  String get bookDetailsSourceSection => '来源';

  @override
  String get originalPath => '原始路径';

  @override
  String get unknownAuthor => '未署名';

  @override
  String get readyToStart => '准备开始';

  @override
  String get title => '标题';

  @override
  String get author => '作者';

  @override
  String get format => '格式';

  @override
  String get bookFormatEpub => 'EPUB';

  @override
  String get bookFormatTxt => 'TXT';

  @override
  String get bookFormatPdf => 'PDF';

  @override
  String get privacy => '隐私';

  @override
  String get privateShelf => '隐私书架';

  @override
  String get publicShelf => '公开书架';

  @override
  String get readingProgress => '阅读进度';

  @override
  String get added => '添加时间';

  @override
  String get lastRead => '最后阅读';

  @override
  String get lastOpened => '上次打开';

  @override
  String get bookDetailsSourceSummaryDownloads => '存储于下载目录';

  @override
  String get bookDetailsSourceSummaryImported => '导入的文件';

  @override
  String get bookDetailsFullTitle => '完整书名';

  @override
  String get fileLocation => '文件位置';

  @override
  String get startReading => '开始阅读';

  @override
  String get continueReading => '继续阅读';

  @override
  String get copyPath => '复制路径';

  @override
  String get filePathCopied => '文件路径已复制到剪贴板';

  @override
  String get selectionCopy => '复制';

  @override
  String get selectionSearch => '搜索';

  @override
  String get copiedToClipboard => '已复制到剪贴板';

  @override
  String get couldNotOpenBrowserSearchCopied => '无法打开浏览器，搜索链接已复制';

  @override
  String get fileExists => '文件存在';

  @override
  String get fileNotFound => '文件未找到';

  @override
  String get fileUnavailableCta => '文件不可用';

  @override
  String get bookSourceUnavailableNotice =>
      '这本书的源文件可能已被移动、重命名、删除，或访问授权已失效。重新导入同一个文件即可恢复，阅读进度和笔记不会丢失。';

  @override
  String get unknown => '未知';

  @override
  String get never => '从未';

  @override
  String get backToBookshelf => '返回书架';

  @override
  String get retry => '重试';

  @override
  String get reportToDeveloper => '报告给开发者';

  @override
  String get showTechnicalDetails => '显示技术细节';

  @override
  String get hideTechnicalDetails => '隐藏技术细节';

  @override
  String get couldNotLaunchEmail => '无法启动邮件客户端';

  @override
  String get failedToOpenEmail => '无法打开邮件应用';

  @override
  String get addNote => '添加笔记';

  @override
  String get editNote => '编辑笔记';

  @override
  String get addNoteHint => '写点什么…';

  @override
  String get deleteHighlight => '删除高亮';

  @override
  String get deleteHighlightTitle => '删除这条高亮？';

  @override
  String get deleteHighlightBody => '写在上面的笔记也会一起删除，无法恢复。';

  @override
  String get delete => '删除';

  @override
  String get remove => '移出';

  @override
  String get undo => '撤销';

  @override
  String get export => '导出';

  @override
  String get cancel => '取消';

  @override
  String get save => '保存';

  @override
  String get selected => '已选择';

  @override
  String get viewDetails => '查看详情';

  @override
  String get moveToPublic => '设为公开';

  @override
  String get moveToPrivate => '设为私密';

  @override
  String get selectAll => '全选';

  @override
  String get deselectAll => '取消全选';

  @override
  String get appTitle => 'Nyan Read ฅ^•ﻌ•^ฅ';

  @override
  String get enjoyReading => '享受阅读时光';

  @override
  String get bookshelf => '书架';

  @override
  String get listView => '列表视图';

  @override
  String get gridView => '网格视图';

  @override
  String get sort => '排序';

  @override
  String get sortBy => '排序方式';

  @override
  String get sortShelfBy => '书架排序';

  @override
  String get sortOrderAsc => '升序';

  @override
  String get sortOrderDesc => '降序';

  @override
  String get lastReadAsc => '最近阅读升序';

  @override
  String get lastReadDesc => '最近阅读降序';

  @override
  String get addedAsc => '添加时间升序';

  @override
  String get addedDesc => '添加时间降序';

  @override
  String get titleAsc => '书名升序';

  @override
  String get titleDesc => '书名降序';

  @override
  String get sortLastReadAscSub => '最早打开的在前';

  @override
  String get sortLastReadDescSub => '最近打开的在前';

  @override
  String get sortTitleAscSub => 'A → Z';

  @override
  String get sortTitleDescSub => 'Z → A';

  @override
  String get sortAddedAscSub => '最早添加的在前';

  @override
  String get sortAddedDescSub => '最新添加的在前';

  @override
  String get lockPrivacyShelf => '锁定隐私书架';

  @override
  String get unlockPrivacyShelf => '解锁隐私书架';

  @override
  String deleteBooksTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '删除 $count 本书？',
    );
    return '$_temp0';
  }

  @override
  String get actionCannotBeUndone => '阅读进度、书签及笔记将一并删除，设备上的源文件保留不变。';

  @override
  String deleteBooksButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '删除 $count 本书',
    );
    return '$_temp0';
  }

  @override
  String get alsoDeleteLocalFiles => '同时删除本地文件';

  @override
  String get alsoDeleteFilesFromDevice => '同时删除设备上的文件';

  @override
  String get alsoDeleteFilesFromDeviceDesc => '原始 EPUB/PDF 文件将被永久删除，而不只是移出书架。';

  @override
  String get deleteButton => '删除';

  @override
  String deletedBooks(int count) {
    return '已移出 $count 本书';
  }

  @override
  String movedBooks(int count, String shelf) {
    return '已将 $count 本书移至$shelf书架';
  }

  @override
  String get emptyPrivateShelf => '这个私密空间还是空的。\n在公开书架选择书籍，点击锁定图标即可移动到这里。';

  @override
  String get emptyShelfInstructions => '你的书架还是空的！\n点击下方的 + 按钮导入书籍。';

  @override
  String get importFiles => '导入文件';

  @override
  String get importBooksTitle => '导入书籍';

  @override
  String get importBooksSubtitle => '继续向书架添加书籍。';

  @override
  String get importBooksEmptySubtitle => '导入第一本书，开始阅读。';

  @override
  String get importFilesSubtitle => '浏览并打开 .txt、.epub 或 .pdf 文件';

  @override
  String get addLibraryFolder => '添加书库文件夹';

  @override
  String get addLibraryFolderSubtitle => '引用文件夹内的全部书籍，不复制文件';

  @override
  String get libraryFolderEmpty => '该文件夹里没有找到 TXT/EPUB/PDF 文件';

  @override
  String get shelfFilterAll => '全部';

  @override
  String get shelfFilterReading => '在读';

  @override
  String get shelfFilterUnread => '未读';

  @override
  String get shelfFilterNoMatches => '该筛选下暂无书籍';

  @override
  String get supportedFormats => '支持的格式';

  @override
  String get supportedFormatsSubtitle => '纯文本、电子书和文档文件。';

  @override
  String get supportedFormatsDescription =>
      'Nyan Read 目前支持从设备中导入 TXT、EPUB 和 PDF 文件。';

  @override
  String get importingBooksTitle => '导入中';

  @override
  String get importingBooksSubtitle => '正在把书放进书架…';

  @override
  String importingBooksProgress(int current, int total) {
    return '正在导入 $current / $total';
  }

  @override
  String get importCancelled => '已取消导入';

  @override
  String importedBooks(int count, String shelf) {
    return '已导入 $count 本书';
  }

  @override
  String get emptyShelfMessage => '这里空空如也，导入一本书吧？';

  @override
  String get privacyShelfLocked => '隐私书架已锁定';

  @override
  String get setPrivacyPassword => '设置隐私密码';

  @override
  String get password => '密码';

  @override
  String get confirmPassword => '确认密码';

  @override
  String get passwordsDoNotMatch => '密码不匹配';

  @override
  String get unlockPrivacyShelfTitle => '解锁隐私书架';

  @override
  String get invalidPassword => '密码错误';

  @override
  String get unlock => '解锁';

  @override
  String get pinEyebrow => '隐私书架';

  @override
  String get pinEnter => '输入 PIN 码';

  @override
  String get pinSet => '设置 PIN 码';

  @override
  String get pinConfirm => '确认 PIN 码';

  @override
  String get pinSubtitleVerify => '输入 PIN 码以打开隐私书架。';

  @override
  String get pinSubtitleSetup => '设置一个 4 位数字 PIN 码，保护您的隐私书架。';

  @override
  String get pinSubtitleConfirm => '再次输入 PIN 码以确认。';

  @override
  String get pinMismatch => '两次 PIN 不一致，请重试';

  @override
  String get pinIncorrect => 'PIN 码错误，请重试。';

  @override
  String pinTemporarilyLocked(int seconds) {
    return 'PIN 码暂时锁定，请在 $seconds 秒后重试。';
  }

  @override
  String get pinVerificationUnavailable => '无法验证 PIN 码，请重试。';

  @override
  String get pinForgot => '忘记 PIN？';

  @override
  String get pinStoredDeviceOnly => '仅存储在此设备上';

  @override
  String get pinBiometricReason => '验证您的身份以打开隐私书架。';

  @override
  String get pinForgotDeviceReason => '验证您的身份以重设隐私书架 PIN。';

  @override
  String get pinDeviceAuthUnavailable => '设备验证暂时不可用。';

  @override
  String get pinForgotSheetTitle => '忘记 PIN？';

  @override
  String get pinForgotSheetBody => '选择找回隐私书架的方式。';

  @override
  String get pinForgotVerifyTitle => '使用设备锁验证';

  @override
  String get pinForgotVerifySubtitle => '通过指纹、面容或手机锁屏验证后设置新 PIN，私密书籍会完整保留。';

  @override
  String get pinForgotEraseTitle => '清空隐私书架';

  @override
  String get pinForgotEraseSubtitle => '删除所有私密书籍，并重新设置 PIN。';

  @override
  String get pinEraseConfirmTitle => '清空隐私书架？';

  @override
  String get pinEraseConfirmBody => '所有私密书籍及其阅读进度、书签和高亮都会被删除，且无法恢复。公共书架不受影响。';

  @override
  String get pinEraseConfirmAction => '清空';

  @override
  String get pinEraseDone => '隐私书架已清空';

  @override
  String get pinEraseDoneDesc => '下次打开时可以设置新的 PIN。';

  @override
  String get pinEraseFailed => '无法清空隐私书架，PIN 保持不变。';

  @override
  String get fontSize => '字体大小';

  @override
  String get lineHeight => '行高';

  @override
  String get themeCream => '米白';

  @override
  String get themeSepia => '棕褐';

  @override
  String get themeSumi => '墨色';

  @override
  String get themeCharcoal => '炭黑';

  @override
  String get readerMenuDisplay => '显示';

  @override
  String get readerMenuText => '文本';

  @override
  String get readerMenuTheme => '主题';

  @override
  String get readingTheme => '阅读主题';

  @override
  String get readerBackgroundFollowsTheme => '跟随应用主题';

  @override
  String readerSheetProgressSubtitle(String percent) {
    return '阅读进度 $percent';
  }

  @override
  String get readerBrightness => '亮度';

  @override
  String get readerSoftwareDimModeActive => '已进入屏幕调暗模式';

  @override
  String get readerWarmth => '暖色温';

  @override
  String get readerWarmthHint => '降低夜间刺眼感';

  @override
  String get readerFollowSystemBrightness => '跟随系统亮度';

  @override
  String get readerAutoBrightness => '自动';

  @override
  String get readerBrightnessFollowingSystem => '跟随系统亮度';

  @override
  String get readerTypographyFineTune => '精细调整';

  @override
  String get readerTypographyFineTuneSubtitle => '字体大小与行高';

  @override
  String get readerBrightnessDim => '暗';

  @override
  String get readerBrightnessNormal => '正常';

  @override
  String get readerBrightnessBright => '亮';

  @override
  String get readerWarmthLow => '关';

  @override
  String get readerWarmthMedium => '中';

  @override
  String get readerWarmthHigh => '高';

  @override
  String get readerTypographyCompact => '紧凑';

  @override
  String get readerTypographyStandard => '标准';

  @override
  String get readerTypographyComfortable => '舒展';

  @override
  String get readerTypographyPreviewSample => '春日和风，纸页轻响，阅读让时间慢下来。';

  @override
  String readerResetSection(String section) {
    return '重置$section';
  }

  @override
  String get readerResetAppearance => '恢复默认';

  @override
  String get readerResetAppearanceHint => '字体、行距、主题、暖色温与亮度模式';

  @override
  String get readerResetCurrentTab => '重置本页';

  @override
  String get readerResetCurrentTabHint => '仅恢复当前分区';

  @override
  String get readerResetAll => '全部重置';

  @override
  String get readerResetAllConfirmTitle => '要重置全部阅读外观吗？';

  @override
  String get readerResetAllConfirmMessage => '将恢复字体、行距、主题、暖色温与亮度的默认设置。';

  @override
  String get readerResetAllConfirmAction => '全部重置';

  @override
  String get tableOfContents => '目录';

  @override
  String readerSettingsProgressHint(Object pct) {
    return '阅读进度 $pct%';
  }

  @override
  String chapterOfCount(int current, int total) {
    return '第 $current 章 / 共 $total 章';
  }

  @override
  String get readerDockChapters => '目录';

  @override
  String get readerDockHighlights => '高亮';

  @override
  String get jumpToCurrentChapter => '定位当前章节';

  @override
  String chapterListProgressLabel(int current, int total) {
    return '已读 $current / $total 章';
  }

  @override
  String get addBookmark => '添加书签';

  @override
  String get bookmarks => '书签';

  @override
  String get highlightsAndNotes => '高亮与笔记';

  @override
  String allBooksInLibrary(int count) {
    return '所有书籍已在书库中（已跳过 $count 个重复项）。';
  }

  @override
  String duplicatesSkipped(int count) {
    return '已跳过 $count 个重复项。';
  }

  @override
  String booksRelinked(int count) {
    return '已重新关联 $count 本书';
  }

  @override
  String get importGrantWarningTitle => '已授权的文件较多';

  @override
  String importGrantWarningBody(int count) {
    return 'Android 只会保留有限数量的单文件授权，目前已有 $count 个。继续逐个导入可能导致较早导入的书无法打开。导入文件夹只占用一个授权，即可覆盖其中所有书。';
  }

  @override
  String get importGrantWarningUseFolder => '导入文件夹';

  @override
  String get importGrantWarningContinue => '仍然继续';

  @override
  String get noChaptersDetected => '未检测到章节';

  @override
  String chapterCount(int count) {
    return '$count 章';
  }

  @override
  String chapterName(int index) {
    return '第 $index 章';
  }

  @override
  String pdfPageStart(int page) {
    return '第 $page 页';
  }

  @override
  String bookmarksTitle(int count) {
    return '书签 ($count)';
  }

  @override
  String bookmarksSavedCount(int count) {
    return '已存 $count 个';
  }

  @override
  String get noBookmarksYet => '暂无书签';

  @override
  String get bookmarkContextTitle => '阅读痕迹';

  @override
  String get bookmarkContextDescription => '点开片段返回原文，左滑即可删除。';

  @override
  String get bookmarkEmptyDescription => '想重温的段落，会留在这里。';

  @override
  String get bookmarkEmptyHint => '阅读时轻点书签即可保存';

  @override
  String get bookmarkNoteTag => '有笔记';

  @override
  String bookmarkName(int index) {
    return '书签 #$index';
  }

  @override
  String get failedToDeleteBookmark => '删除书签失败，请重试';

  @override
  String notesAndHighlightsTitle(int count) {
    return '笔记与高亮 ($count)';
  }

  @override
  String get noHighlightsYet => '暂无高亮';

  @override
  String highlightsCount(int count) {
    return '$count 条高亮';
  }

  @override
  String get failedToLoadBookmarks => '无法加载书签';

  @override
  String get failedToLoadHighlights => '无法加载高亮';

  @override
  String get failedToLoadHint => '读取本地数据失败，请重试。';

  @override
  String get failedToSaveNote => '保存笔记失败，请重试';

  @override
  String get longPressToCreateHighlight => '长按文本创建高亮';

  @override
  String highlightName(int index) {
    return '高亮 #$index';
  }

  @override
  String paragraphIndex(int index) {
    return '段落 $index';
  }

  @override
  String get themeCreamLight => '奶油白';

  @override
  String get themeCreamLightHint => '温暖纸感，默认';

  @override
  String get themeSumiDark => '墨色黑';

  @override
  String get themeSumiDarkHint => '深夜护眼';

  @override
  String get themeMatchSystem => '跟随系统';

  @override
  String get themeMatchSystemHint => '随设备深色模式切换';

  @override
  String get pageTurnLeftRight => '左右翻页';

  @override
  String get pageTurnLeftRightHint => '水平翻页';

  @override
  String get pageTurnUpDown => '上下翻页';

  @override
  String get pageTurnUpDownHint => '垂直翻页';

  @override
  String get languageEnglishHint => 'English';

  @override
  String get languageChineseHint => '中文 · 简体中文';

  @override
  String get timeToday => '今天';

  @override
  String get timeYesterday => '昨天';

  @override
  String get timeThreeDaysAgo => '3天前';

  @override
  String get timeSevenDaysAgo => '7天前';

  @override
  String get timeLongAgo => '很久以前';

  @override
  String get neverRead => '从未阅读';

  @override
  String get errorFileNotFoundTitle => '这本书迷路了';

  @override
  String get errorFileNotFoundBody =>
      '找不到源文件——它可能已被移动、删除，或访问授权已失效。重新导入同一个文件即可恢复，阅读进度和笔记不会丢失。';

  @override
  String get errorUnsupportedFormatTitle => 'Nyan 还不能读取这种格式';

  @override
  String get errorUnsupportedFormatBody => '暂不支持该文件类型。';

  @override
  String get errorParseFailedTitle => '书页像是粘在一起了';

  @override
  String get errorParseFailedBody => '无法打开此文件，它可能已损坏。';

  @override
  String get errorUnknownTitle => '出了点问题';

  @override
  String get errorUnknownBody => '发生了意外错误，请稍后再试。';

  @override
  String get emptyShelfTitle => '书架正在等待新的故事';

  @override
  String get emptyShelfSubtitle => '导入一本书开始阅读';

  @override
  String get exportData => '导出阅读记录';

  @override
  String get exportDataSubtitle => '进度、笔记、封面和设置，不含书籍文件';

  @override
  String get exportDataSheetSubtitle => '选择阅读记录的保存方式，不含书籍文件';

  @override
  String get saveToDevice => '保存到设备';

  @override
  String get saveToDeviceSubtitle => '存储到你选择的文件夹';

  @override
  String get shareVia => '分享...';

  @override
  String get shareViaSubtitle => '通过 Gmail、Drive 等应用发送';

  @override
  String get importData => '导入阅读记录';

  @override
  String get importDataSubtitle => '恢复进度、笔记、封面和阅读设置';

  @override
  String importSuccess(int count) {
    return '成功恢复 $count 本书！';
  }

  @override
  String importUnmatchedNote(int count) {
    return '另有 $count 本在本机找不到对应的书。';
  }

  @override
  String get importMovedToPrivateNote => '部分已按备份放入私密书架。';

  @override
  String importNoLocalBooks(int count) {
    return '备份中的 $count 本书在本机找不到，请先导入书籍文件，再重新导入阅读记录。';
  }

  @override
  String get importNothingRestored => '没有可恢复的内容：没有匹配的书，或本地进度更新。';

  @override
  String importFailed(String error) {
    return '导入失败：$error';
  }

  @override
  String importNothingSucceeded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '所选的 $count 个文件都未能导入。',
    );
    return '$_temp0';
  }

  @override
  String get readerNoContentLoaded => '没有可显示的内容';

  @override
  String get readerImageDefaultAlt => '图片';

  @override
  String readerImageUnavailable(String alt) {
    return '[$alt不可用]';
  }

  @override
  String readerImageRemoteBlocked(String alt) {
    return '[已拦截网络图片：$alt]';
  }

  @override
  String readerImageUnsupportedSource(String alt) {
    return '[不支持的图片来源：$alt]';
  }

  @override
  String readerImageLoadFailed(String alt) {
    return '[$alt加载失败]';
  }

  @override
  String get exportSaved => '导出已保存到设备';

  @override
  String get exportFailed => '导出失败，请重试';

  @override
  String get searchHint => '搜索书名或作者';

  @override
  String get searchRecent => '最近';

  @override
  String get searchPrivateNotSaved => '私密书架中的搜索不会被保存。';

  @override
  String get searchClear => '清除';

  @override
  String searchResultCount(int count, String query) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '找到 $count 条\"$query\"的结果',
      one: '找到 $count 条\"$query\"的结果',
    );
    return '$_temp0';
  }

  @override
  String searchNoMatchTitle(String query) {
    return '没有匹配\"$query\"的书籍';
  }

  @override
  String get searchNoMatchSubtitle => '换个书名或作者名试试。';

  @override
  String filesNotDeleted(int count) {
    return '有 $count 个文件无法删除，请手动删除';
  }

  @override
  String errorDeletingBooks(String error) {
    return '删除书籍失败：$error';
  }

  @override
  String get undoFailed => '撤销失败，请重试';

  @override
  String errorMovingBooks(String error) {
    return '移动书籍失败：$error';
  }

  @override
  String get timeEarlier => '更早';

  @override
  String notesBookSubtitle(String title) {
    return '《$title》';
  }

  @override
  String get notesContextTitle => '片段与批注';

  @override
  String get notesContextDescription => '点开可回到原文，长按可编辑，左滑可删除。';

  @override
  String get notesEmptyTitle => '还没有留下片段';

  @override
  String get notesEmptyDescription => '想回看的句子与批注，会收在这里。';

  @override
  String get notesEmptyHint => '阅读时长按文字即可创建高亮';

  @override
  String get noteTagLabel => '批注';

  @override
  String get failedToDeleteHighlight => '删除高亮失败，请重试';

  @override
  String get keepScreenOn => '屏幕常亮';

  @override
  String get keepScreenOnSubtitle => '阅读时保持亮屏，10 分钟无操作后恢复自动息屏';

  @override
  String get openDocumentFailed => '无法打开这个文件';

  @override
  String get openDocumentUnsupported => '喵阅支持 TXT、EPUB 和 PDF。';

  @override
  String get readerFontImport => '导入字体…';

  @override
  String get readerFontImportFailed => '无法使用这个字体文件';

  @override
  String get readerMargins => '页边距';

  @override
  String get readerMarginsNarrow => '窄';

  @override
  String get readerMarginsWide => '宽';

  @override
  String get readerParagraphSpacing => '段落间距';

  @override
  String get readerParagraphStyle => '段落样式';

  @override
  String get readerFirstLineIndent => '首行缩进';

  @override
  String get readerJustify => '两端对齐';

  @override
  String get shelfFilterFinished => '已读完';

  @override
  String get markFinished => '标为读完';

  @override
  String get markUnfinished => '取消读完';

  @override
  String get bookTags => '标签';

  @override
  String get bookTagsNone => '暂无标签';

  @override
  String get bookTagsNewHint => '新标签';

  @override
  String get editBook => '编辑书籍';

  @override
  String get bookTitleRequired => '书名不能为空';

  @override
  String get bookSaveFailed => '保存失败';

  @override
  String get bookCoverChange => '更换封面';

  @override
  String get bookCoverReset => '移除封面';

  @override
  String get bookCoverFailed => '无法使用这张图片';

  @override
  String get finishedPromptTitle => '读完了吗？';

  @override
  String get finishedPromptLater => '还没有';

  @override
  String finishedPromptBody(String title) {
    return '《$title》已经看到结尾了。';
  }

  @override
  String get readerJumped => '已跳转';

  @override
  String get readerJumpBack => '返回原处';

  @override
  String get readerGoToNote => '前往注释';

  @override
  String get readerOpenLinkTitle => '在浏览器中打开此链接？';

  @override
  String get readerOpenLink => '打开';

  @override
  String get readerOpenLinkFailed => '无法打开链接';

  @override
  String get readerSearchHint => '搜索本书';

  @override
  String readerSearchCount(int count) {
    return '$count 处结果';
  }

  @override
  String readerSearchTooMany(int count) {
    return '仅显示前 $count 处，可以多输入几个字缩小范围。';
  }

  @override
  String get readerSearchNone => '书中没有找到。';

  @override
  String get readerSearchNonePdf => '没有找到。扫描版 PDF 只有图片没有文字，无法搜索。';

  @override
  String get readerSearchFailed => '搜索失败，请重试。';

  @override
  String get languageTraditionalHint => '中文 · 繁体中文';

  @override
  String get pinUnlockBiometrics => '使用生物识别解锁';

  @override
  String readerPageOfCount(int current, int total) {
    return '第 $current / $total 页';
  }

  @override
  String get readerPreviousPage => '上一页';

  @override
  String get readerNextPage => '下一页';

  @override
  String get previousChapter => '上一章';

  @override
  String get nextChapter => '下一章';

  @override
  String get failedToLoadShelf => '无法打开书架';

  @override
  String get deleteBooksWithFilesBody => '阅读进度、书签、笔记及设备上的源文件将一并删除。';

  @override
  String importSomeFailed(int count) {
    return '有 $count 个文件未能导入。';
  }

  @override
  String get libraryFolderTruncated => '文件夹太大或层级太深，只扫描了一部分，其余请按子文件夹分别添加。';

  @override
  String get libraryFolderUnreadable => '无法读取该文件夹，可能已被移动或授权已失效，请重新添加。';

  @override
  String get libraryRescanNothingNew => '书库文件夹里没有新书';

  @override
  String get rescanLibraryFolders => '重新扫描书库文件夹';

  @override
  String rescanLibraryFoldersSubtitle(int count) {
    return '从已添加的 $count 个文件夹导入新书';
  }

  @override
  String get immersiveReading => '全屏阅读';

  @override
  String get immersiveReadingSubtitle => '阅读时隐藏系统状态栏和导航栏，点按页面中央恢复';

  @override
  String get volumeKeyPageTurn => '音量键翻页';

  @override
  String get volumeKeyPageTurnSubtitle => '音量减键下一页，音量加键上一页';

  @override
  String get exportNotes => '导出笔记';

  @override
  String get exportNotesSubtitle => '按书中顺序导出高亮和笔记';

  @override
  String get exportNotesMarkdown => 'Markdown';

  @override
  String get exportNotesMarkdownHint => '适合 Obsidian、Notion 等笔记软件';

  @override
  String get exportNotesText => '纯文本';

  @override
  String get exportNotesTextHint => '任何软件都能打开';

  @override
  String get exportNotesDestination => '选择笔记的保存方式';

  @override
  String get txtEncoding => '文字编码';

  @override
  String get txtEncodingHint => '文字显示为乱码时，可在此更换';

  @override
  String get txtEncodingAuto => '自动识别';

  @override
  String get pdfPasswordTitle => '此 PDF 已加密';

  @override
  String get pdfPasswordBody => '输入密码后即可阅读，密码不会被保存。';

  @override
  String get pdfPasswordEnter => '输入密码';

  @override
  String get pdfPasswordOpen => '打开';

  @override
  String get pdfPasswordWrong => '密码不正确，无法打开此 PDF。';

  @override
  String get exportNoteLabel => '笔记：';

  @override
  String get libraryFolderSomeUnreadable => '有书库文件夹无法读取，请重新添加。';

  @override
  String get license => '许可证';

  @override
  String get licenseSubtitle => '个人及非商业使用免费 · 字体与开源组件';

  @override
  String get licenseLegalese =>
      'Copyright 2026 Hakku99。依 PolyForm Noncommercial 1.0.0 免费供非商业使用，商业使用须取得许可。';

  @override
  String get diagnosticLog => '导出诊断日志';

  @override
  String get diagnosticLogSubtitle => '最近 3 天的记录，只保存在本机';

  @override
  String get diagnosticLogDestination => '文本文件，发送前可先查看。书名、文件路径和书籍内容均已去除。';

  @override
  String restoreMissingTitle(int count) {
    return '有 $count 本书不在这台设备上';
  }

  @override
  String get restoreMissingBody => '请选择存放这些书的文件夹。书是按内容识别的，改过名字或换了位置也没关系。';

  @override
  String get restoreChooseFolder => '选择文件夹';

  @override
  String get restoreSkip => '暂不';

  @override
  String get restoreSearching => '正在寻找书籍';

  @override
  String get restoreSearchingBody => '正在读取文件夹…';

  @override
  String restoreSearchingProgress(int current, int total) {
    return '已检查 $current / $total 个文件';
  }

  @override
  String get restoreNoneFound => '这个文件夹里没有缺少的书，请换一个试试。';

  @override
  String get privacyPolicy => '隐私政策';

  @override
  String get privacyPolicySubtitle => '不收集任何数据；哪些内容会离开本机';

  @override
  String get removeBookmark => '移除书签';

  @override
  String get bookmarkRemoved => '已移除书签';

  @override
  String highlightsRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已删除 $count 条高亮',
      one: '已删除高亮',
    );
    return '$_temp0';
  }

  @override
  String bookmarksRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已移除 $count 个书签',
      one: '已移除书签',
    );
    return '$_temp0';
  }

  @override
  String get bookmarkFailed => '书签操作失败，请重试';

  @override
  String get appSettings => '应用设置';

  @override
  String get clearText => '清除文字';

  @override
  String get increaseFontSize => '增大字号';

  @override
  String get decreaseFontSize => '减小字号';

  @override
  String get highlightYellow => '黄色高亮';

  @override
  String get highlightGreen => '绿色高亮';

  @override
  String get highlightBlue => '蓝色高亮';

  @override
  String get highlightPink => '粉色高亮';

  @override
  String get highlightOrange => '橙色高亮';

  @override
  String get discardChangesTitle => '放弃修改？';

  @override
  String get discardChangesBody => '这里的修改还没有保存。';

  @override
  String get discardChanges => '放弃';

  @override
  String get keepEditing => '继续编辑';

  @override
  String get restReminderTitle => '让眼睛休息一下';

  @override
  String get restReminderBody => '先把目光移开书页，看看远处。';

  @override
  String get restReminderRemaining => '剩余时间';
}

/// The translations for Chinese, using the Han script (`zh_Hant`).
class AppLocalizationsZhHant extends AppLocalizationsZh {
  AppLocalizationsZhHant() : super('zh_Hant');

  @override
  String get settingsTitle => '設定';

  @override
  String get appearance => '外觀';

  @override
  String get themePreset => '主題';

  @override
  String get themePresetSubtitle => '閱讀時的 Nyan Read 外觀';

  @override
  String get readingSettings => '閱讀設定';

  @override
  String get reading => '閱讀';

  @override
  String get readerQuickProgressSubtitle => '章節跳轉與閱讀位置';

  @override
  String get readerQuickToolsSubtitle => '書籤、筆記與完整設定';

  @override
  String get readerQuickOpenFullSettings => '全部設定';

  @override
  String get readerMenuBackToQuick => '快捷';

  @override
  String get readerEdgeBrightnessOn => '左緣滑動調亮：開';

  @override
  String get readerEdgeBrightnessOff => '左緣滑動調亮：關';

  @override
  String get pageTurnMode => '翻頁模式';

  @override
  String get pageTurnModeSubtitle => '閱讀時翻頁的方向';

  @override
  String get pageTurnModeTap => '點選翻頁';

  @override
  String get pageTurnModeSwipe => '滑動翻頁';

  @override
  String get pageTurnModeDisabled => '停用翻頁';

  @override
  String get pageTurnModeLeftRight => '左右翻頁';

  @override
  String get pageTurnModeUpDown => '上下翻頁';

  @override
  String get pageTurnTap => '點選';

  @override
  String get pageTurnSwipe => '滑動';

  @override
  String get pageTurnDisabled => '停用';

  @override
  String get readerFontFamily => '字型';

  @override
  String get readerFontFamilySans => '無襯線';

  @override
  String get readerFontFamilySerif => '襯線';

  @override
  String get pageAnimation => '翻頁動畫';

  @override
  String get pageAnimationFade => '方向性淡入過渡';

  @override
  String get pageAnimationPaper => '模擬紙張效果';

  @override
  String get pageAnimationNone => '無動畫';

  @override
  String get pageAnimFade => '方向淡入';

  @override
  String get pageAnimPaper => '模擬';

  @override
  String get pageAnimNone => '無';

  @override
  String get readingReminder => '休息提醒';

  @override
  String get readingReminderSubtitle => '提示我稍作休息';

  @override
  String get reminderInterval => '休息間隔';

  @override
  String get reminderIntervalSubtitle => '閱讀多久後提醒你休息。';

  @override
  String reminderMinutes(int minutes) {
    return '$minutes 分鐘';
  }

  @override
  String get reminderEvery15min => '每 15 分鐘';

  @override
  String get reminderEvery30min => '每 30 分鐘';

  @override
  String get reminderEvery45min => '每 45 分鐘';

  @override
  String get reminderEveryHour => '每小時';

  @override
  String get reminderEvery90min => '每 90 分鐘';

  @override
  String get dataManagement => '資料管理';

  @override
  String get deleteFilesOnRemove => '刪除時移除檔案';

  @override
  String get deleteFilesOnRemoveSubtitle => '刪除書籍時一併移除原始檔案';

  @override
  String get lockPrivateShelf => '鎖定私密書架';

  @override
  String get tts => 'TTS (語音朗讀)';

  @override
  String get ads => '廣告';

  @override
  String get adsSubtitle => '顯示廣告 (免費版)';

  @override
  String get upgradeToPro => '升級到專業版';

  @override
  String get upgradeToProSubtitle => '解鎖私密書架等專業功能';

  @override
  String get pro => '專業版';

  @override
  String get admin => '管理';

  @override
  String get adminPanelSubtitle => '功能開關與隱私控制';

  @override
  String get about => '關於';

  @override
  String get lockPrivacyShelfSubtitle => '需要 PIN 碼才能開啟';

  @override
  String get adminPanel => '管理面板';

  @override
  String get adminPanelTitle => '管理面板';

  @override
  String get adminPanelModeSection => '模式';

  @override
  String get adminProModeEnabled => '啟用專業模式';

  @override
  String get adminProModeSubtitle => '解鎖本次執行期間的全部專業功能。';

  @override
  String get adminForceUnlockPrivacyShelf => '強制解鎖私密書架';

  @override
  String get adminForceUnlockPrivacyShelfSubtitle => '跳過本次執行期間的 PIN 驗證。';

  @override
  String get adminForceProNudge => '強制展示專業版引導';

  @override
  String get adminForceProNudgeSubtitle => '在廣告位顯示升級專業版的卡片。';

  @override
  String get adminFeatureFlagsSection => '功能開關';

  @override
  String get adminStateOn => '開啟';

  @override
  String get adminStateOff => '關閉';

  @override
  String get adminPanelHintTitle => '僅供測試';

  @override
  String get adminPanelHintSubtitle => '此處更改僅影響本次執行期間，重新啟動應用程式即可恢復預設。';

  @override
  String get language => '語言';

  @override
  String get languageSubtitle => '應用程式介面語言';

  @override
  String get bookDetails => '書籍詳情';

  @override
  String get bookDetailsOverviewSection => '概覽';

  @override
  String get bookDetailsSourceSection => '來源';

  @override
  String get originalPath => '原始路徑';

  @override
  String get unknownAuthor => '未署名';

  @override
  String get readyToStart => '準備開始';

  @override
  String get title => '標題';

  @override
  String get author => '作者';

  @override
  String get format => '格式';

  @override
  String get bookFormatEpub => 'EPUB';

  @override
  String get bookFormatTxt => 'TXT';

  @override
  String get bookFormatPdf => 'PDF';

  @override
  String get privacy => '隱私';

  @override
  String get privateShelf => '隱私書架';

  @override
  String get publicShelf => '公開書架';

  @override
  String get readingProgress => '閱讀進度';

  @override
  String get added => '加入時間';

  @override
  String get lastRead => '最後閱讀';

  @override
  String get lastOpened => '上次開啟';

  @override
  String get bookDetailsSourceSummaryDownloads => '儲存於下載目錄';

  @override
  String get bookDetailsSourceSummaryImported => '匯入的檔案';

  @override
  String get bookDetailsFullTitle => '完整書名';

  @override
  String get fileLocation => '檔案位置';

  @override
  String get startReading => '開始閱讀';

  @override
  String get continueReading => '繼續閱讀';

  @override
  String get copyPath => '複製路徑';

  @override
  String get filePathCopied => '檔案路徑已複製到剪貼簿';

  @override
  String get selectionCopy => '複製';

  @override
  String get selectionSearch => '搜尋';

  @override
  String get copiedToClipboard => '已複製到剪貼簿';

  @override
  String get couldNotOpenBrowserSearchCopied => '無法開啟瀏覽器，搜尋連結已複製';

  @override
  String get fileExists => '檔案存在';

  @override
  String get fileNotFound => '檔案未找到';

  @override
  String get fileUnavailableCta => '檔案不可用';

  @override
  String get bookSourceUnavailableNotice =>
      '這本書的原始檔案可能已被移動、重新命名、刪除，或存取授權已失效。重新匯入同一個檔案即可恢復，閱讀進度和筆記不會丟失。';

  @override
  String get unknown => '未知';

  @override
  String get never => '從未';

  @override
  String get backToBookshelf => '返回書架';

  @override
  String get retry => '重試';

  @override
  String get reportToDeveloper => '回報給開發者';

  @override
  String get showTechnicalDetails => '顯示技術細節';

  @override
  String get hideTechnicalDetails => '隱藏技術細節';

  @override
  String get couldNotLaunchEmail => '無法啟動郵件應用程式';

  @override
  String get failedToOpenEmail => '無法開啟郵件應用程式';

  @override
  String get addNote => '新增筆記';

  @override
  String get editNote => '編輯筆記';

  @override
  String get addNoteHint => '寫點什麼…';

  @override
  String get deleteHighlight => '刪除高亮';

  @override
  String get deleteHighlightTitle => '刪除這條高亮？';

  @override
  String get deleteHighlightBody => '寫在上面的筆記也會一起刪除，無法復原。';

  @override
  String get delete => '刪除';

  @override
  String get remove => '移出';

  @override
  String get undo => '復原';

  @override
  String get export => '匯出';

  @override
  String get cancel => '取消';

  @override
  String get save => '儲存';

  @override
  String get selected => '已選擇';

  @override
  String get viewDetails => '檢視詳情';

  @override
  String get moveToPublic => '設為公開';

  @override
  String get moveToPrivate => '設為私密';

  @override
  String get selectAll => '全選';

  @override
  String get deselectAll => '取消全選';

  @override
  String get appTitle => 'Nyan Read ฅ^•ﻌ•^ฅ';

  @override
  String get enjoyReading => '享受閱讀時光';

  @override
  String get bookshelf => '書架';

  @override
  String get listView => '列表檢視';

  @override
  String get gridView => '網格檢視';

  @override
  String get sort => '排序';

  @override
  String get sortBy => '排序方式';

  @override
  String get sortShelfBy => '書架排序';

  @override
  String get sortOrderAsc => '升序';

  @override
  String get sortOrderDesc => '降序';

  @override
  String get lastReadAsc => '最近閱讀升序';

  @override
  String get lastReadDesc => '最近閱讀降序';

  @override
  String get addedAsc => '加入時間升序';

  @override
  String get addedDesc => '加入時間降序';

  @override
  String get titleAsc => '書名升序';

  @override
  String get titleDesc => '書名降序';

  @override
  String get sortLastReadAscSub => '最早開啟的在前';

  @override
  String get sortLastReadDescSub => '最近開啟的在前';

  @override
  String get sortTitleAscSub => 'A → Z';

  @override
  String get sortTitleDescSub => 'Z → A';

  @override
  String get sortAddedAscSub => '最早新增的在前';

  @override
  String get sortAddedDescSub => '最近加入的在前';

  @override
  String get lockPrivacyShelf => '鎖定隱私書架';

  @override
  String get unlockPrivacyShelf => '解鎖隱私書架';

  @override
  String deleteBooksTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '刪除 $count 本書？',
    );
    return '$_temp0';
  }

  @override
  String get actionCannotBeUndone => '閱讀進度、書籤及筆記將一併刪除，裝置上的原始檔案保留不變。';

  @override
  String deleteBooksButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '刪除 $count 本書',
    );
    return '$_temp0';
  }

  @override
  String get alsoDeleteLocalFiles => '同時刪除本機檔案';

  @override
  String get alsoDeleteFilesFromDevice => '同時刪除裝置上的檔案';

  @override
  String get alsoDeleteFilesFromDeviceDesc => '原始 EPUB/PDF 檔案將被永久刪除，而不只是移出書架。';

  @override
  String get deleteButton => '刪除';

  @override
  String deletedBooks(int count) {
    return '已移出 $count 本書';
  }

  @override
  String movedBooks(int count, String shelf) {
    return '已將 $count 本書移至$shelf書架';
  }

  @override
  String get emptyPrivateShelf => '這個私密空間還是空的。\n在公開書架選擇書籍，點選鎖定圖示即可移動到這裡。';

  @override
  String get emptyShelfInstructions => '你的書架還是空的！\n點選下方的 + 按鈕匯入書籍。';

  @override
  String get importFiles => '匯入檔案';

  @override
  String get importBooksTitle => '匯入書籍';

  @override
  String get importBooksSubtitle => '繼續向書架新增書籍。';

  @override
  String get importBooksEmptySubtitle => '匯入第一本書，開始閱讀。';

  @override
  String get importFilesSubtitle => '瀏覽並開啟 .txt、.epub 或 .pdf 檔案';

  @override
  String get addLibraryFolder => '新增書庫資料夾';

  @override
  String get addLibraryFolderSubtitle => '引用資料夾內的全部書籍，不複製檔案';

  @override
  String get libraryFolderEmpty => '該資料夾裡沒有找到 TXT/EPUB/PDF 檔案';

  @override
  String get shelfFilterAll => '全部';

  @override
  String get shelfFilterReading => '閱讀中';

  @override
  String get shelfFilterUnread => '未讀';

  @override
  String get shelfFilterNoMatches => '該篩選下尚無書籍';

  @override
  String get supportedFormats => '支援的格式';

  @override
  String get supportedFormatsSubtitle => '純文字、電子書和文件檔案。';

  @override
  String get supportedFormatsDescription =>
      'Nyan Read 目前支援從裝置中匯入 TXT、EPUB 和 PDF 檔案。';

  @override
  String get importingBooksTitle => '匯入中';

  @override
  String get importingBooksSubtitle => '正在把書放進書架…';

  @override
  String importingBooksProgress(int current, int total) {
    return '正在匯入 $current / $total';
  }

  @override
  String get importCancelled => '已取消匯入';

  @override
  String importedBooks(int count, String shelf) {
    return '已匯入 $count 本書';
  }

  @override
  String get emptyShelfMessage => '這裡空空如也，匯入一本書吧？';

  @override
  String get privacyShelfLocked => '隱私書架已鎖定';

  @override
  String get setPrivacyPassword => '設定隱私密碼';

  @override
  String get password => '密碼';

  @override
  String get confirmPassword => '確認密碼';

  @override
  String get passwordsDoNotMatch => '兩次密碼不一致';

  @override
  String get unlockPrivacyShelfTitle => '解鎖隱私書架';

  @override
  String get invalidPassword => '密碼錯誤';

  @override
  String get unlock => '解鎖';

  @override
  String get pinEyebrow => '隱私書架';

  @override
  String get pinEnter => '輸入 PIN 碼';

  @override
  String get pinSet => '設定 PIN 碼';

  @override
  String get pinConfirm => '確認 PIN 碼';

  @override
  String get pinSubtitleVerify => '輸入 PIN 碼以開啟隱私書架。';

  @override
  String get pinSubtitleSetup => '設定一個 4 位數字 PIN 碼，保護您的隱私書架。';

  @override
  String get pinSubtitleConfirm => '再次輸入 PIN 碼以確認。';

  @override
  String get pinMismatch => '兩次 PIN 不一致，請重試';

  @override
  String get pinIncorrect => 'PIN 碼錯誤，請重試。';

  @override
  String pinTemporarilyLocked(int seconds) {
    return 'PIN 碼暫時鎖定，請在 $seconds 秒後重試。';
  }

  @override
  String get pinVerificationUnavailable => '無法驗證 PIN 碼，請重試。';

  @override
  String get pinForgot => '忘記 PIN？';

  @override
  String get pinStoredDeviceOnly => '僅儲存在此裝置上';

  @override
  String get pinBiometricReason => '驗證您的身份以開啟隱私書架。';

  @override
  String get pinForgotDeviceReason => '驗證您的身份以重設隱私書架 PIN。';

  @override
  String get pinDeviceAuthUnavailable => '裝置驗證暫時不可用。';

  @override
  String get pinForgotSheetTitle => '忘記 PIN？';

  @override
  String get pinForgotSheetBody => '選擇找回隱私書架的方式。';

  @override
  String get pinForgotVerifyTitle => '使用裝置鎖驗證';

  @override
  String get pinForgotVerifySubtitle => '透過指紋、臉部或手機螢幕鎖定驗證後設定新 PIN，私密書籍會完整保留。';

  @override
  String get pinForgotEraseTitle => '清空隱私書架';

  @override
  String get pinForgotEraseSubtitle => '刪除所有私密書籍，並重新設定 PIN。';

  @override
  String get pinEraseConfirmTitle => '清空隱私書架？';

  @override
  String get pinEraseConfirmBody => '所有私密書籍及其閱讀進度、書籤和劃線都會被刪除，且無法恢復。公開書架不受影響。';

  @override
  String get pinEraseConfirmAction => '清空';

  @override
  String get pinEraseDone => '隱私書架已清空';

  @override
  String get pinEraseDoneDesc => '下次開啟時可以設定新的 PIN。';

  @override
  String get pinEraseFailed => '無法清空隱私書架，PIN 保持不變。';

  @override
  String get fontSize => '字型大小';

  @override
  String get lineHeight => '行高';

  @override
  String get themeCream => '米白';

  @override
  String get themeSepia => '棕褐';

  @override
  String get themeSumi => '墨色';

  @override
  String get themeCharcoal => '炭黑';

  @override
  String get readerMenuDisplay => '顯示';

  @override
  String get readerMenuText => '文字';

  @override
  String get readerMenuTheme => '主題';

  @override
  String get readingTheme => '閱讀主題';

  @override
  String get readerBackgroundFollowsTheme => '跟隨應用程式主題';

  @override
  String readerSheetProgressSubtitle(String percent) {
    return '閱讀進度 $percent';
  }

  @override
  String get readerBrightness => '亮度';

  @override
  String get readerSoftwareDimModeActive => '已進入螢幕調暗模式';

  @override
  String get readerWarmth => '暖色溫';

  @override
  String get readerWarmthHint => '降低夜間刺眼感';

  @override
  String get readerFollowSystemBrightness => '跟隨系統亮度';

  @override
  String get readerAutoBrightness => '自動';

  @override
  String get readerBrightnessFollowingSystem => '跟隨系統亮度';

  @override
  String get readerTypographyFineTune => '精細調整';

  @override
  String get readerTypographyFineTuneSubtitle => '字型大小與行高';

  @override
  String get readerBrightnessDim => '暗';

  @override
  String get readerBrightnessNormal => '正常';

  @override
  String get readerBrightnessBright => '亮';

  @override
  String get readerWarmthLow => '關';

  @override
  String get readerWarmthMedium => '中';

  @override
  String get readerWarmthHigh => '高';

  @override
  String get readerTypographyCompact => '緊湊';

  @override
  String get readerTypographyStandard => '標準';

  @override
  String get readerTypographyComfortable => '舒展';

  @override
  String get readerTypographyPreviewSample => '春日和風，紙頁輕響，閱讀讓時間慢下來。';

  @override
  String readerResetSection(String section) {
    return '重設$section';
  }

  @override
  String get readerResetAppearance => '恢復預設';

  @override
  String get readerResetAppearanceHint => '字型、行距、主題、暖色溫與亮度模式';

  @override
  String get readerResetCurrentTab => '重設本頁';

  @override
  String get readerResetCurrentTabHint => '僅恢復目前分頁';

  @override
  String get readerResetAll => '全部重設';

  @override
  String get readerResetAllConfirmTitle => '要重設全部閱讀外觀嗎？';

  @override
  String get readerResetAllConfirmMessage => '將恢復字型、行距、主題、暖色溫與亮度的預設設定。';

  @override
  String get readerResetAllConfirmAction => '全部重設';

  @override
  String get tableOfContents => '目錄';

  @override
  String readerSettingsProgressHint(Object pct) {
    return '閱讀進度 $pct%';
  }

  @override
  String chapterOfCount(int current, int total) {
    return '第 $current 章 / 共 $total 章';
  }

  @override
  String get readerDockChapters => '目錄';

  @override
  String get readerDockHighlights => '劃線';

  @override
  String get jumpToCurrentChapter => '定位目前章節';

  @override
  String chapterListProgressLabel(int current, int total) {
    return '已讀 $current / $total 章';
  }

  @override
  String get addBookmark => '新增書籤';

  @override
  String get bookmarks => '書籤';

  @override
  String get highlightsAndNotes => '劃線與筆記';

  @override
  String allBooksInLibrary(int count) {
    return '所有書籍已在書庫中（已跳過 $count 個重複項）。';
  }

  @override
  String duplicatesSkipped(int count) {
    return '已跳過 $count 個重複項。';
  }

  @override
  String booksRelinked(int count) {
    return '已重新關聯 $count 本書';
  }

  @override
  String get importGrantWarningTitle => '已授權的檔案較多';

  @override
  String importGrantWarningBody(int count) {
    return 'Android 只會保留有限數量的單檔案授權，目前已有 $count 個。繼續逐個匯入可能導致較早匯入的書無法開啟。匯入資料夾只佔用一個授權，即可覆蓋其中所有書。';
  }

  @override
  String get importGrantWarningUseFolder => '匯入資料夾';

  @override
  String get importGrantWarningContinue => '仍要繼續';

  @override
  String get noChaptersDetected => '未偵測到章節';

  @override
  String chapterCount(int count) {
    return '$count 章';
  }

  @override
  String chapterName(int index) {
    return '第 $index 章';
  }

  @override
  String pdfPageStart(int page) {
    return '第 $page 頁';
  }

  @override
  String bookmarksTitle(int count) {
    return '書籤 ($count)';
  }

  @override
  String bookmarksSavedCount(int count) {
    return '已存 $count 個';
  }

  @override
  String get noBookmarksYet => '尚無書籤';

  @override
  String get bookmarkContextTitle => '閱讀痕跡';

  @override
  String get bookmarkContextDescription => '點開片段返回原文，左滑即可刪除。';

  @override
  String get bookmarkEmptyDescription => '想重溫的段落，會留在這裡。';

  @override
  String get bookmarkEmptyHint => '閱讀時輕點書籤即可儲存';

  @override
  String get bookmarkNoteTag => '有筆記';

  @override
  String bookmarkName(int index) {
    return '書籤 #$index';
  }

  @override
  String get failedToDeleteBookmark => '刪除書籤失敗，請重試';

  @override
  String notesAndHighlightsTitle(int count) {
    return '筆記與劃線 ($count)';
  }

  @override
  String get noHighlightsYet => '尚無劃線';

  @override
  String highlightsCount(int count) {
    return '$count 條劃線';
  }

  @override
  String get failedToLoadBookmarks => '無法載入書籤';

  @override
  String get failedToLoadHighlights => '無法載入劃線';

  @override
  String get failedToLoadHint => '讀取本機資料失敗，請重試。';

  @override
  String get failedToSaveNote => '儲存筆記失敗，請重試';

  @override
  String get longPressToCreateHighlight => '長按文字建立劃線';

  @override
  String highlightName(int index) {
    return '劃線 #$index';
  }

  @override
  String paragraphIndex(int index) {
    return '段落 $index';
  }

  @override
  String get themeCreamLight => '奶油白';

  @override
  String get themeCreamLightHint => '溫暖紙感，預設';

  @override
  String get themeSumiDark => '墨色黑';

  @override
  String get themeSumiDarkHint => '深夜護眼';

  @override
  String get themeMatchSystem => '跟隨系統';

  @override
  String get themeMatchSystemHint => '隨裝置深色模式切換';

  @override
  String get pageTurnLeftRight => '左右翻頁';

  @override
  String get pageTurnLeftRightHint => '水平翻頁';

  @override
  String get pageTurnUpDown => '上下翻頁';

  @override
  String get pageTurnUpDownHint => '垂直翻頁';

  @override
  String get languageEnglishHint => 'English';

  @override
  String get languageChineseHint => '中文 · 簡體中文';

  @override
  String get timeToday => '今天';

  @override
  String get timeYesterday => '昨天';

  @override
  String get timeThreeDaysAgo => '3天前';

  @override
  String get timeSevenDaysAgo => '7天前';

  @override
  String get timeLongAgo => '很久以前';

  @override
  String get neverRead => '從未閱讀';

  @override
  String get errorFileNotFoundTitle => '這本書迷路了';

  @override
  String get errorFileNotFoundBody =>
      '找不到原始檔案——它可能已被移動、刪除，或存取授權已失效。重新匯入同一個檔案即可恢復，閱讀進度和筆記不會丟失。';

  @override
  String get errorUnsupportedFormatTitle => 'Nyan 還不能讀取這種格式';

  @override
  String get errorUnsupportedFormatBody => '暫不支援該檔案類型。';

  @override
  String get errorParseFailedTitle => '書頁像是黏在一起了';

  @override
  String get errorParseFailedBody => '無法開啟此檔案，它可能已損壞。';

  @override
  String get errorUnknownTitle => '出了點問題';

  @override
  String get errorUnknownBody => '發生了意外錯誤，請稍後再試。';

  @override
  String get emptyShelfTitle => '書架正在等待新的故事';

  @override
  String get emptyShelfSubtitle => '匯入一本書開始閱讀';

  @override
  String get exportData => '匯出閱讀記錄';

  @override
  String get exportDataSubtitle => '進度、筆記、封面和設定，不含書籍檔案';

  @override
  String get exportDataSheetSubtitle => '選擇閱讀記錄的儲存方式，不含書籍檔案';

  @override
  String get saveToDevice => '儲存到裝置';

  @override
  String get saveToDeviceSubtitle => '儲存到你選擇的資料夾';

  @override
  String get shareVia => '分享...';

  @override
  String get shareViaSubtitle => '透過 Gmail、Drive 等應用程式傳送';

  @override
  String get importData => '匯入閱讀記錄';

  @override
  String get importDataSubtitle => '恢復進度、筆記、封面和閱讀設定';

  @override
  String importSuccess(int count) {
    return '成功恢復 $count 本書！';
  }

  @override
  String importUnmatchedNote(int count) {
    return '另有 $count 本在本機找不到對應的書。';
  }

  @override
  String get importMovedToPrivateNote => '部分已按備份放入私密書架。';

  @override
  String importNoLocalBooks(int count) {
    return '備份中的 $count 本書在本機找不到，請先匯入書籍檔案，再重新匯入閱讀記錄。';
  }

  @override
  String get importNothingRestored => '沒有可恢復的內容：沒有相符的書，或本機進度較新。';

  @override
  String importFailed(String error) {
    return '匯入失敗：$error';
  }

  @override
  String importNothingSucceeded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '所選的 $count 個檔案都未能匯入。',
    );
    return '$_temp0';
  }

  @override
  String get readerNoContentLoaded => '沒有可顯示的內容';

  @override
  String get readerImageDefaultAlt => '圖片';

  @override
  String readerImageUnavailable(String alt) {
    return '[$alt不可用]';
  }

  @override
  String readerImageRemoteBlocked(String alt) {
    return '[已攔截網路圖片：$alt]';
  }

  @override
  String readerImageUnsupportedSource(String alt) {
    return '[不支援的圖片來源：$alt]';
  }

  @override
  String readerImageLoadFailed(String alt) {
    return '[$alt載入失敗]';
  }

  @override
  String get exportSaved => '匯出已儲存到裝置';

  @override
  String get exportFailed => '匯出失敗，請重試';

  @override
  String get searchHint => '搜尋書名或作者';

  @override
  String get searchRecent => '最近';

  @override
  String get searchPrivateNotSaved => '私密書架中的搜尋不會被儲存。';

  @override
  String get searchClear => '清除';

  @override
  String searchResultCount(int count, String query) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '找到 $count 條「$query」的結果',
      one: '找到 $count 條「$query」的結果',
    );
    return '$_temp0';
  }

  @override
  String searchNoMatchTitle(String query) {
    return '沒有相符「$query」的書籍';
  }

  @override
  String get searchNoMatchSubtitle => '換個書名或作者名試試。';

  @override
  String filesNotDeleted(int count) {
    return '有 $count 個檔案無法刪除，請手動刪除';
  }

  @override
  String errorDeletingBooks(String error) {
    return '刪除書籍失敗：$error';
  }

  @override
  String get undoFailed => '復原失敗，請重試';

  @override
  String errorMovingBooks(String error) {
    return '移動書籍失敗：$error';
  }

  @override
  String get timeEarlier => '更早';

  @override
  String notesBookSubtitle(String title) {
    return '《$title》';
  }

  @override
  String get notesContextTitle => '片段與註記';

  @override
  String get notesContextDescription => '點開可回到原文，長按可編輯，左滑可刪除。';

  @override
  String get notesEmptyTitle => '還沒有留下片段';

  @override
  String get notesEmptyDescription => '想回看的句子與註記，會收在這裡。';

  @override
  String get notesEmptyHint => '閱讀時長按文字即可建立劃線';

  @override
  String get noteTagLabel => '註記';

  @override
  String get failedToDeleteHighlight => '刪除劃線失敗，請重試';

  @override
  String get keepScreenOn => '螢幕保持開啟';

  @override
  String get keepScreenOnSubtitle => '閱讀時保持螢幕開啟，10 分鐘未操作後恢復自動關閉';

  @override
  String get openDocumentFailed => '無法開啟這個檔案';

  @override
  String get openDocumentUnsupported => '喵閱支援 TXT、EPUB 和 PDF。';

  @override
  String get readerFontImport => '匯入字型…';

  @override
  String get readerFontImportFailed => '無法使用這個字型檔案';

  @override
  String get readerMargins => '頁邊距';

  @override
  String get readerMarginsNarrow => '窄';

  @override
  String get readerMarginsWide => '寬';

  @override
  String get readerParagraphSpacing => '段落間距';

  @override
  String get readerParagraphStyle => '段落樣式';

  @override
  String get readerFirstLineIndent => '首行縮排';

  @override
  String get readerJustify => '兩端對齊';

  @override
  String get shelfFilterFinished => '已讀完';

  @override
  String get markFinished => '標為讀完';

  @override
  String get markUnfinished => '取消讀完';

  @override
  String get bookTags => '標籤';

  @override
  String get bookTagsNone => '尚無標籤';

  @override
  String get bookTagsNewHint => '新標籤';

  @override
  String get editBook => '編輯書籍';

  @override
  String get bookTitleRequired => '書名不能為空';

  @override
  String get bookSaveFailed => '儲存失敗';

  @override
  String get bookCoverChange => '更換封面';

  @override
  String get bookCoverReset => '移除封面';

  @override
  String get bookCoverFailed => '無法使用這張圖片';

  @override
  String get finishedPromptTitle => '讀完了嗎？';

  @override
  String get finishedPromptLater => '還沒有';

  @override
  String finishedPromptBody(String title) {
    return '《$title》已經看到結尾了。';
  }

  @override
  String get readerJumped => '已跳轉';

  @override
  String get readerJumpBack => '返回原處';

  @override
  String get readerGoToNote => '前往註釋';

  @override
  String get readerOpenLinkTitle => '在瀏覽器中開啟此連結？';

  @override
  String get readerOpenLink => '開啟';

  @override
  String get readerOpenLinkFailed => '無法開啟連結';

  @override
  String get readerSearchHint => '搜尋本書';

  @override
  String readerSearchCount(int count) {
    return '$count 處結果';
  }

  @override
  String readerSearchTooMany(int count) {
    return '僅顯示前 $count 處，可以多輸入幾個字縮小範圍。';
  }

  @override
  String get readerSearchNone => '書中沒有找到。';

  @override
  String get readerSearchNonePdf => '沒有找到。掃描版 PDF 只有圖片沒有文字，無法搜尋。';

  @override
  String get readerSearchFailed => '搜尋失敗，請重試。';

  @override
  String get languageTraditionalHint => '中文 · 繁體中文';

  @override
  String get pinUnlockBiometrics => '使用生物識別解鎖';

  @override
  String readerPageOfCount(int current, int total) {
    return '第 $current / $total 頁';
  }

  @override
  String get readerPreviousPage => '上一頁';

  @override
  String get readerNextPage => '下一頁';

  @override
  String get previousChapter => '上一章';

  @override
  String get nextChapter => '下一章';

  @override
  String get failedToLoadShelf => '無法開啟書架';

  @override
  String get deleteBooksWithFilesBody => '閱讀進度、書籤、筆記及裝置上的原始檔案將一併刪除。';

  @override
  String importSomeFailed(int count) {
    return '有 $count 個檔案未能匯入。';
  }

  @override
  String get libraryFolderTruncated => '資料夾太大或層級太深，只掃描了一部分，其餘請按子資料夾分別新增。';

  @override
  String get libraryFolderUnreadable => '無法讀取該資料夾，可能已被移動或授權已失效，請重新新增。';

  @override
  String get libraryRescanNothingNew => '書庫資料夾裡沒有新書';

  @override
  String get rescanLibraryFolders => '重新掃描書庫資料夾';

  @override
  String rescanLibraryFoldersSubtitle(int count) {
    return '從已新增的 $count 個資料夾匯入新書';
  }

  @override
  String get immersiveReading => '全螢幕閱讀';

  @override
  String get immersiveReadingSubtitle => '閱讀時隱藏系統狀態列和導覽列，點按頁面中央恢復';

  @override
  String get volumeKeyPageTurn => '音量鍵翻頁';

  @override
  String get volumeKeyPageTurnSubtitle => '音量減鍵下一頁，音量加鍵上一頁';

  @override
  String get exportNotes => '匯出筆記';

  @override
  String get exportNotesSubtitle => '按書中順序匯出劃線和筆記';

  @override
  String get exportNotesMarkdown => 'Markdown';

  @override
  String get exportNotesMarkdownHint => '適合 Obsidian、Notion 等筆記軟體';

  @override
  String get exportNotesText => '純文字';

  @override
  String get exportNotesTextHint => '任何軟體都能開啟';

  @override
  String get exportNotesDestination => '選擇筆記的儲存方式';

  @override
  String get txtEncoding => '文字編碼';

  @override
  String get txtEncodingHint => '文字顯示為亂碼時，可在此更換';

  @override
  String get txtEncodingAuto => '自動識別';

  @override
  String get pdfPasswordTitle => '此 PDF 已加密';

  @override
  String get pdfPasswordBody => '輸入密碼後即可閱讀，密碼不會被儲存。';

  @override
  String get pdfPasswordEnter => '輸入密碼';

  @override
  String get pdfPasswordOpen => '開啟';

  @override
  String get pdfPasswordWrong => '密碼不正確，無法開啟此 PDF。';

  @override
  String get exportNoteLabel => '筆記：';

  @override
  String get libraryFolderSomeUnreadable => '有書庫資料夾無法讀取，請重新新增。';

  @override
  String get license => '授權條款';

  @override
  String get licenseSubtitle => '個人及非商業使用免費 · 字型與開源元件';

  @override
  String get licenseLegalese =>
      'Copyright 2026 Hakku99。依 PolyForm Noncommercial 1.0.0 免費供非商業使用，商業使用須取得許可。';

  @override
  String get diagnosticLog => '匯出診斷記錄';

  @override
  String get diagnosticLogSubtitle => '最近 3 天的記錄，只儲存在本機';

  @override
  String get diagnosticLogDestination => '文字檔，傳送前可先查看。書名、檔案路徑和書籍內容均已去除。';

  @override
  String restoreMissingTitle(int count) {
    return '有 $count 本書不在這台裝置上';
  }

  @override
  String get restoreMissingBody => '請選擇存放這些書的資料夾。書是按內容識別的，改過名字或換了位置也沒關係。';

  @override
  String get restoreChooseFolder => '選擇資料夾';

  @override
  String get restoreSkip => '暫不';

  @override
  String get restoreSearching => '正在尋找書籍';

  @override
  String get restoreSearchingBody => '正在讀取資料夾…';

  @override
  String restoreSearchingProgress(int current, int total) {
    return '已檢查 $current / $total 個檔案';
  }

  @override
  String get restoreNoneFound => '這個資料夾裡沒有缺少的書，請換一個試試。';

  @override
  String get privacyPolicy => '隱私權政策';

  @override
  String get privacyPolicySubtitle => '不收集任何資料；哪些內容會離開本機';

  @override
  String get removeBookmark => '移除書籤';

  @override
  String get bookmarkRemoved => '已移除書籤';

  @override
  String highlightsRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已刪除 $count 條劃線',
      one: '已刪除劃線',
    );
    return '$_temp0';
  }

  @override
  String bookmarksRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已移除 $count 個書籤',
      one: '已移除書籤',
    );
    return '$_temp0';
  }

  @override
  String get bookmarkFailed => '書籤操作失敗，請重試';

  @override
  String get appSettings => '應用程式設定';

  @override
  String get clearText => '清除文字';

  @override
  String get increaseFontSize => '放大字型';

  @override
  String get decreaseFontSize => '縮小字型';

  @override
  String get highlightYellow => '黃色劃線';

  @override
  String get highlightGreen => '綠色劃線';

  @override
  String get highlightBlue => '藍色劃線';

  @override
  String get highlightPink => '粉色劃線';

  @override
  String get highlightOrange => '橙色劃線';

  @override
  String get discardChangesTitle => '放棄修改？';

  @override
  String get discardChangesBody => '這裡的修改還沒有儲存。';

  @override
  String get discardChanges => '放棄';

  @override
  String get keepEditing => '繼續編輯';

  @override
  String get restReminderTitle => '讓眼睛休息一下';

  @override
  String get restReminderBody => '先把目光移開書頁，看看遠處。';

  @override
  String get restReminderRemaining => '剩餘時間';
}
