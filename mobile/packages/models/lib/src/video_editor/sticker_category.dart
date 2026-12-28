/// The part of the bundled sticker catalog a sticker is listed in.
///
/// Declared in the order the sticker picker shows them. The manifest names
/// them by [name], so renaming one means renaming it there too.
enum StickerCategory {
  /// Party, music, stage and film.
  party,

  /// Hands, faces and hearts.
  hands,

  /// Animals, plants and nature.
  animals,

  /// Food and drink.
  food,

  /// Old and new gadgets.
  retro,

  /// Sport, summer and travel.
  travel,

  /// Road signs, warnings and app symbols.
  signs,

  /// Things around the house, beauty and everything else.
  everyday,
}
