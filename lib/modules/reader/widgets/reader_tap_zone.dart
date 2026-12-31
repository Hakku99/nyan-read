/// Where a tap lands: the ends turn the page, the middle 40% opens the
/// controls. Across the width in left/right mode, down the height in up/down
/// mode.
enum ReaderTapZone {
  previous,
  center,
  next;

  static ReaderTapZone at(double offset, double extent) {
    if (offset < extent * .30) return previous;
    if (offset > extent * .70) return next;
    return center;
  }
}
