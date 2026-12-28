/// How high above the line the middle of a letter reaches where that is not
/// the height of a capital, as a share of the font size: letters without a
/// stem that reaches up, and those that are open at the top.
const Map<String, double> _tops = {
  'acegmnopqrsz\u00DFhbd': 0.5,
  'HMNWXKk': 0.36,
  'wx': 0.28,
  'uvyUVYJL': 0.12,
};
const double _capital = 0.68;

/// How high above the line something that hangs a [letter] by its middle
/// meets it, as a share of the font size.
double letterTop(String letter) {
  for (final MapEntry(key: letters, value: top) in _tops.entries) {
    if (letters.contains(letter)) return top;
  }
  return _capital;
}
