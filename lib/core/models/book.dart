import 'dart:convert';

class BookStorageType {
  static const String externalPath = 'external_path';
  static const String appPrivateCopy = 'app_private_copy';

  static const Set<String> _knownValues = {
    externalPath,
    appPrivateCopy,
  };

  static String normalize(String? value) {
    if (value != null && _knownValues.contains(value)) {
      return value;
    }
    return externalPath;
  }
}

class BookSourceType {
  static const String filePath = 'file_path';
  static const String androidContentUri = 'android_content_uri';

  /// Child document uri under a persisted ACTION_OPEN_DOCUMENT_TREE grant
  /// (docs/DESIGN_LIBRARY_FOLDERS.md). Reads identically to
  /// [androidContentUri]; the distinct type exists because these books must
  /// NOT take a per-file persisted grant (access flows from the tree grant)
  /// and their locator embeds the owning tree for folder bookkeeping.
  static const String androidTreeUri = 'android_tree_uri';

  static const Set<String> _knownValues = {
    filePath,
    androidContentUri,
    androidTreeUri,
  };

  static String normalize(String? value) {
    if (value != null && _knownValues.contains(value)) {
      return value;
    }
    return filePath;
  }
}

class Book {
  final String id;
  final String title;
  final String author;
  final String sourceLocator;
  final String sourceType;
  final String format; // 'epub', 'txt', 'pdf'
  final String? titleSortKey;
  final bool isPrivate;
  final int totalPages;
  final double currentProgress;
  final String? lastPositionType;
  final String? lastPositionPayload;
  final int? lastReadAt;
  final int? addedAt;
  final String? contentSignature;
  final String storageType;

  /// When the book was finished; null while it is not.
  final int? finishedAt;
  final List<String> tags;

  /// File name of a user-chosen cover (see BookCoverStore), or null.
  final String? coverPath;

  Book({
    required this.id,
    required this.title,
    required this.author,
    String? filePath,
    String? sourceLocator,
    this.sourceType = BookSourceType.filePath,
    required this.format,
    this.titleSortKey,
    this.isPrivate = false,
    this.totalPages = 0,
    this.currentProgress = 0.0,
    this.lastPositionType,
    this.lastPositionPayload,
    this.lastReadAt,
    this.addedAt,
    this.contentSignature,
    this.storageType = BookStorageType.externalPath,
    this.finishedAt,
    this.tags = const [],
    this.coverPath,
  }) : sourceLocator = sourceLocator ?? filePath ?? '';

  String get filePath => sourceLocator;
  bool get isAndroidContentUri =>
      sourceType == BookSourceType.androidContentUri;
  bool get isAndroidTreeUri => sourceType == BookSourceType.androidTreeUri;
  bool get isFinished => finishedAt != null;

  /// The author, or null when the file named none. Rows of such books hold the
  /// word "Unknown", which must not reach the screen.
  String? get knownAuthor {
    final name = author.trim();
    return name.isEmpty || name.toLowerCase() == 'unknown' ? null : name;
  }
  bool get isFilePathSource => sourceType == BookSourceType.filePath;

  Book copyWith({
    String? title,
    String? author,
    int? Function()? finishedAt,
    List<String>? tags,
    String? Function()? coverPath,
  }) =>
      Book.fromMap({
        ...toMap(),
        if (title != null) ...{'title': title, 'title_sort_key': null},
        if (author != null) 'author': author,
        if (finishedAt != null) 'finished_at': finishedAt(),
        if (tags != null) 'tags': encodeTags(tags),
        if (coverPath != null) 'cover_path': coverPath(),
      });

  /// Tags are stored as a JSON list in one column: they belong to the book
  /// row, so undo, backup and restore carry them without extra tables.
  static String? encodeTags(Iterable<String> tags) =>
      tags.isEmpty ? null : jsonEncode(tags.toList());

  static List<String> decodeTags(Object? raw) {
    if (raw is! String || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      return decoded is List
          ? List.unmodifiable(decoded.whereType<String>())
          : const [];
    } on FormatException {
      return const []; // A damaged value only costs the tags.
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'author': author,
      'file_path': sourceLocator,
      'source_type': sourceType,
      'format': format,
      'title_sort_key': titleSortKey,
      'is_private': isPrivate ? 1 : 0,
      'total_pages': totalPages,
      'current_progress': currentProgress,
      'last_position_type': lastPositionType,
      'last_position_payload': lastPositionPayload,
      'last_read_at': lastReadAt,
      'added_at': addedAt,
      'content_signature': contentSignature,
      'storage_type': storageType,
      'finished_at': finishedAt,
      'tags': encodeTags(tags),
      'cover_path': coverPath,
    };
  }

  factory Book.fromMap(Map<String, dynamic> map) {
    return Book(
      id: map['id'],
      title: map['title'],
      author: map['author'] ?? 'Unknown',
      sourceLocator: map['file_path'],
      sourceType: BookSourceType.normalize(map['source_type'] as String?),
      // Lowercased on read so rows imported as 'PDF' before the import path
      // normalised the extension still match the 'pdf' checks in the reader.
      format: (map['format'] as String).toLowerCase(),
      titleSortKey: map['title_sort_key'] as String?,
      isPrivate: map['is_private'] == 1,
      totalPages: map['total_pages'] ?? 0,
      currentProgress: map['current_progress'] ?? 0.0,
      // Same reason as `format`: legacy rows stored the type in uppercase.
      lastPositionType: (map['last_position_type'] as String?)?.toLowerCase(),
      lastPositionPayload: map['last_position_payload'],
      lastReadAt: map['last_read_at'] as int?,
      addedAt: map['added_at'] as int?,
      contentSignature: map['content_signature'],
      storageType: BookStorageType.normalize(map['storage_type'] as String?),
      finishedAt: (map['finished_at'] as num?)?.toInt(),
      tags: decodeTags(map['tags']),
      coverPath: map['cover_path'] as String?,
    );
  }
}
