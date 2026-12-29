enum ReaderErrorType {
  fileNotFound,
  unsupportedFormat,
  parseFailed,
  passwordRequired,
  unknown,
}

class ReaderErrorState {
  final ReaderErrorType type;
  /// Shown on this device only: it may name the book or its file.
  final String? technicalMessage;

  /// What a report to the developer says. Made only of things that cannot name
  /// a book: its format, the type of the exception and where it was thrown.
  final String? report;
  final String? userMessage;

  ReaderErrorState({
    required this.type,
    this.technicalMessage,
    this.report,
    this.userMessage,
  });
}
