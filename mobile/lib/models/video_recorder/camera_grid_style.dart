// ABOUTME: Which lines the recorder's grid draws over the live preview
// ABOUTME: Thirds for composing a shot, or halves, quarters and fine squares

/// Which lines the recorder's grid draws over the live preview.
enum CameraGridStyle {
  /// Two lines across and two down, to compose a shot by the rule of thirds.
  thirds,

  /// One line across and one down through the middle, to keep everything on
  /// one side of a split screen.
  halves,

  /// Three lines across and three down, for split screens of up to four.
  quarters,

  /// Many lines that form small squares, counted out from the middle, to put
  /// things exactly where they were in another shot.
  squares;

  /// The style saved as [name], or [thirds] for none or an unknown one.
  static CameraGridStyle fromName(String? name) =>
      values.asNameMap()[name] ?? thirds;
}
