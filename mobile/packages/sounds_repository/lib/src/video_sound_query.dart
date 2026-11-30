import 'dart:math';

import 'package:meta/meta.dart';

/// What to look for when suggesting sounds for a video: the moods its music
/// should have and, sometimes, a word for what it shows.
@immutable
class VideoSoundQuery {
  /// Creates a query for [moods], most fitting first, and a [subject].
  const VideoSoundQuery({required this.moods, this.subject});

  /// Mood words in the sound library's own vocabulary, the feel tags its
  /// music carries (`bouncy`, `calming`, `epic` ...), most fitting first.
  final List<String> moods;

  /// A word for what the video shows, such as `dog`, matched against sound
  /// titles. Always one of a fixed list, never a label the classifier made
  /// up, so a search says no more about an unpublished video than this word.
  final String? subject;

  @override
  bool operator ==(Object other) =>
      other is VideoSoundQuery &&
      other.subject == subject &&
      other.moods.length == moods.length &&
      Iterable<int>.generate(
        moods.length,
      ).every((index) => other.moods[index] == moods[index]);

  @override
  int get hashCode => Object.hash(Object.hashAll(moods), subject);
}

/// The query for a video whose frames an on-device classifier described with
/// [labels], or `null` when nothing it saw says what the video should sound
/// like.
///
/// Each label counts with its highest confidence in any frame, toward the
/// themes that list it. Apple's and Android's classifiers name things
/// differently (`sunset_sunrise`, `Sunset`), so every theme lists both
/// spellings. The strongest theme gives the moods; a second theme at least
/// [secondThemeShare] as strong adds its own first mood, so a dog on a beach
/// sounds playful and relaxed. A theme weaker than [minThemeScore] counts
/// for nothing.
VideoSoundQuery? videoSoundQueryFor(
  Iterable<({String label, double confidence})> labels,
) {
  final confidences = <String, double>{};
  for (final (:label, :confidence) in labels) {
    final name = label.toLowerCase().replaceAll(RegExp('[_-]'), ' ').trim();
    confidences[name] = max(confidences[name] ?? 0, confidence);
  }

  final scored = [
    for (final (index, theme) in _themes.indexed)
      (
        theme: theme,
        index: index,
        score: _themeLabels[index].fold<double>(
          0,
          (sum, label) => sum + (confidences[label] ?? 0),
        ),
      ),
  ]..removeWhere((entry) => entry.score < minThemeScore);
  if (scored.isEmpty) return null;
  // Ties go to the theme listed first, which is the more specific one.
  scored.sort((a, b) {
    final byScore = b.score.compareTo(a.score);
    return byScore != 0 ? byScore : a.index.compareTo(b.index);
  });

  final first = scored.first;
  final second =
      scored.length > 1 && scored[1].score >= first.score * secondThemeShare
      ? scored[1].theme
      : null;
  final moods = <String>[
    ...first.theme.moods.take(second == null ? 3 : 2),
  ];
  if (second != null) {
    // Every theme has three moods, so one is not among the first two.
    moods.add(second.moods.firstWhere((mood) => !moods.contains(mood)));
  }
  return VideoSoundQuery(
    moods: List.unmodifiable(moods),
    subject: first.theme.subject ?? second?.subject,
  );
}

/// The weakest theme score that counts: one label seen at this confidence.
@visibleForTesting
const minThemeScore = 0.5;

/// How strong a second theme must be, against the first, to add a mood.
@visibleForTesting
const secondThemeShare = 0.6;

/// A kind of scene, the labels that show it and the moods its music has.
class _Theme {
  const _Theme({required this.labels, required this.moods, this.subject});

  /// Lowercased labels from Apple's and Android's classifiers, `_` and `-`
  /// read as spaces, separated by commas.
  final String labels;

  /// Three of the library's feel tags, most fitting first.
  final List<String> moods;

  /// A title word for sounds about the scene, if one fits.
  final String? subject;
}

/// The labels of each of [_themes], in the same order.
final List<Set<String>> _themeLabels = [
  for (final theme in _themes)
    {for (final label in theme.labels.split(',')) label.trim()},
];

/// Specific scenes first, so a tie goes to them.
const _themes = <_Theme>[
  _Theme(
    subject: 'dog',
    moods: ['bouncy', 'humorous', 'uplifting'],
    labels:
        'dog, canine, leash, australian shepherd, basenji, basset, '
        'basset hound, beagle, bernese mountain, bichon, bulldog, '
        'cairn terrier, cavalier, chihuahua, collie, corgi, dachshund, '
        'dalmatian, doberman, german shepherd, greyhound, hound, husky, '
        'irish wolfhound, jack russell terrier, malamute, malinois, mastiff, '
        'newfoundland, pitbull, pomeranian, poodle, pug, retriever, '
        'ridgeback, rottweiler, saint bernard, schnauzer, setter, sheepdog, '
        'shetland sheepdog, shikoku, spaniel, terrier, vizsla, weimaraner',
  ),
  _Theme(
    subject: 'cat',
    moods: ['bouncy', 'humorous', 'bright'],
    labels: 'cat, feline, kitten, adult cat, pixie bob, ragdoll, sphynx',
  ),
  _Theme(
    moods: ['bouncy', 'humorous', 'bright'],
    labels:
        'pet, hamster, gerbil, rabbit, ferret, chinchilla, parakeet, parrot, '
        'cockatoo, goldfish, fishbowl, tortoise, turtle, guppy',
  ),
  _Theme(
    subject: 'baby',
    moods: ['bouncy', 'humorous', 'bright'],
    labels: 'baby, diaper, crib, pacifier, high chair, stroller, bib',
  ),
  _Theme(
    subject: 'birthday',
    moods: ['bright', 'bouncy', 'uplifting'],
    labels: 'birthday cake, cupcake, gift, balloon, candle',
  ),
  _Theme(
    subject: 'wedding',
    moods: ['uplifting', 'relaxed', 'bright'],
    labels:
        'wedding, wedding cake, wedding dress, bride, bridesmaid, groom, '
        'marriage, veil, tuxedo',
  ),
  _Theme(
    subject: 'christmas',
    moods: ['bright', 'uplifting', 'calming'],
    labels:
        'christmas, christmas tree, christmas decoration, santa claus, '
        'candy cane, gingerbread, mistletoe, holly, poinsettia, wreath, '
        'hanukkah',
  ),
  _Theme(
    subject: 'halloween',
    moods: ['eerie', 'mysterious', 'humorous'],
    labels:
        'jack o lantern, skull, skeleton, scarecrow, spiderweb, grave, '
        'gargoyle',
  ),
  _Theme(
    subject: 'party',
    moods: ['grooving', 'driving', 'uplifting'],
    labels:
        'party, nightclub, deejay, disco ball, dancing, dance, breakdancing, '
        'bellydance, samba, karaoke, concert, prom, carnival, fairground, '
        'celebration, fireworks, firecracker, pyrotechnics, sparkler, '
        'cocktail',
  ),
  _Theme(
    moods: ['grooving', 'bright', 'relaxed'],
    labels:
        'music, musical instrument, musician, singer, song, microphone, '
        'guitar, piano, drum, bongo drum, violin, cello, saxophone, trumpet, '
        'ukulele, harp, flute, turntable, speakers music, orchestra, '
        'headphones',
  ),
  _Theme(
    moods: ['humorous', 'bouncy', 'bright'],
    labels:
        'smile, laugh, fun, clown, juggling, circus, puppet, costume, '
        'playground, slide toy, swing playground, swing, trampoline, seesaw, '
        'toy, stuffed animals, stuffed toy, plush, lego',
  ),
  _Theme(
    moods: ['bright', 'relaxed', 'grooving'],
    labels:
        'beach, sand, shore, island, palm tree, sunbathing, sunhat, '
        'swimsuit, swimwear, surfing, surfboard, pool, swimming, jetski, '
        'snorkeling, sandcastle, vacation, coconut, sailboat, yacht, '
        'waterskiing, wakeboarding, windsurfing, kiteboarding, bodyboard',
  ),
  _Theme(
    moods: ['calming', 'relaxed', 'bright'],
    labels:
        'sunset sunrise, sunset, lake, river, creek, pier, dock, ocean, '
        'water body, waterways, harbour, rainbow, blue sky, cloudy',
  ),
  _Theme(
    moods: ['calming', 'relaxed', 'uplifting'],
    labels:
        'forest, jungle, foliage, garden, flower, flora, blossom, plant, '
        'field, prairie, grass, hill, park, trail, vineyard, orchard, '
        'butterfly, bird, sunflower, tulip, rose, picnic, camping, tent',
  ),
  _Theme(
    moods: ['epic', 'uplifting', 'driving'],
    labels:
        'mountain, cliff, canyon, glacier, iceberg, volcano, desert, '
        'sand dune, dune, aurora, waterfall, hiking, backpacking, '
        'rock climbing, skydiving, parachute, hangglider, parasailing, '
        'airplane, aircraft, airliner, airshow, helicopter, drone machine, '
        'aviation, rocket',
  ),
  _Theme(
    moods: ['driving', 'action', 'intense'],
    labels:
        'skateboard, skateboarding, skateboarder, skatepark, longboard, '
        'bicycle, cycling, motocross, motorcycle, motorsport, racing, race, '
        'go kart, formula one car, nascar, grand prix, sportscar, running, '
        'marathon, track, athletics, soccer, football, basketball, rugby, '
        'hockey, tennis, volleyball, baseball, sport, sports, workout, '
        'health club, dumbbell, barbell, treadmill, boxing, kickboxing, '
        'martial arts, wrestling, skiing, snowboarding, gymnastics, '
        'rollerskating, stadium, competition',
  ),
  _Theme(
    moods: ['bright', 'uplifting', 'calming'],
    labels:
        'snow, snowman, snowball, blizzard, icicle, ice skating, ice skates, '
        'sled, sledding, winter sport, igloo',
  ),
  _Theme(
    moods: ['mystical', 'calming', 'mysterious'],
    labels: 'night sky, moon, star, nebula, comet, celestial body, space, sun',
  ),
  _Theme(
    moods: ['dark', 'intense', 'suspenseful'],
    labels:
        'storm, thunderstorm, lightning, tornado, fog, haze, cave, caving, '
        'ruins, shipwreck',
  ),
  _Theme(
    moods: ['grooving', 'relaxed', 'driving'],
    labels:
        'cityscape, skyscraper, skyline, street, alley, crosswalk, '
        'traffic light, storefront, graffiti, neon, train, train station, '
        'streetcar, tramway, bus, car, automobile, road, bridge',
  ),
  _Theme(
    moods: ['driving', 'bouncy', 'action'],
    labels: 'videogame, gamepad, joystick, games',
  ),
  _Theme(
    moods: ['bright', 'bouncy', 'grooving'],
    labels:
        'food, cuisine, meal, lunch, supper, fast food, dessert, cake, '
        'baked goods, pastry, pizza, sushi, hamburger, cheeseburger, hotdog, '
        'hot dog, pasta, spaghetti, ramen, taco, burrito, salad, sandwich, '
        'steak, grill, ice cream, frozen dessert, gelato, coffee, '
        'cappuccino, tea drink, bubble tea, smoothie, juice, fruit, '
        'vegetable, bread, cookie, donut, pancake, waffle, croissant, '
        'chocolate, candy, popcorn, fries, restaurant, kitchen, pot cooking, '
        'pan, cutting board',
  ),
  _Theme(
    moods: ['bouncy', 'bright', 'uplifting'],
    labels:
        'horse, cow, cattle, sheep, goat, pig, poultry, duck, farm, barn, '
        'zoo, elephant, giraffe, lion, tiger, bear, penguin, panda, koala, '
        'kangaroo, zebra, llama, squirrel, deer, fox, dolphin, seal, '
        'sealion, otter',
  ),
  _Theme(
    moods: ['calming', 'mystical', 'relaxed'],
    labels:
        'underwater, scuba, scuba diving, diving, aquarium, fishtank, reef, '
        'coral reef, jellyfish, fish, whale',
  ),
];
