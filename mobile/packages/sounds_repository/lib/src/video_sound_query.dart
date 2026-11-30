import 'dart:math';

import 'package:meta/meta.dart';

/// What to look for when suggesting sounds for a video: the moods its music
/// should have and, sometimes, a word for what it shows.
@immutable
class VideoSoundQuery {
  /// Creates a query for [moods], most fitting first, and a [subject].
  const VideoSoundQuery({required this.moods, this.subject});

  /// Tags in the sound library's own vocabulary, most fitting first: mostly
  /// the feel words its music carries (`bouncy`, `calming`, `epic` ...),
  /// sometimes an instrument or style (`piano`, `8bit`).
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
///
/// Everyday themes (people, rooms, screens, art) count only when no other
/// theme does. Most videos show a person, so a person on a beach still sounds
/// like the beach. Some of them sound calmer for a dark video and livelier
/// for a colourful one, as its [look] says.
VideoSoundQuery? videoSoundQueryFor(
  Iterable<({String label, double confidence})> labels, {
  VideoLook look = VideoLook.plain,
}) {
  final confidences = <String, double>{};
  for (final (:label, :confidence) in labels) {
    final name = label.toLowerCase().replaceAll(RegExp('[_-]'), ' ').trim();
    confidences[name] = max(confidences[name] ?? 0, confidence);
  }

  var scored = _scoredThemes(confidences, everyday: false);
  if (scored.isEmpty) scored = _scoredThemes(confidences, everyday: true);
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
    ...first.theme.moodsFor(look).take(second == null ? 3 : 2),
  ];
  if (second != null) {
    // Every theme has three moods, so one is not among the first two.
    moods.add(
      second.moodsFor(look).firstWhere((mood) => !moods.contains(mood)),
    );
  }
  return VideoSoundQuery(
    moods: List.unmodifiable(moods),
    subject: first.theme.subject ?? second?.subject,
  );
}

/// The themes, everyday or not, that [confidences] score at least
/// [minThemeScore] for.
List<({_Theme theme, int index, double score})> _scoredThemes(
  Map<String, double> confidences, {
  required bool everyday,
}) => [
  for (final (index, theme) in _themes.indexed)
    if (theme.everyday == everyday)
      (
        theme: theme,
        index: index,
        score: _themeLabels[index].fold<double>(
          0,
          (sum, label) => sum + (confidences[label] ?? 0),
        ),
      ),
]..removeWhere((entry) => entry.score < minThemeScore);

/// The weakest theme score that counts: one label seen at this confidence.
@visibleForTesting
const minThemeScore = 0.5;

/// How strong a second theme must be, against the first, to add a mood.
@visibleForTesting
const secondThemeShare = 0.6;

/// How a video looks overall, from the brightness and colour of its frames.
enum VideoLook {
  /// Mostly dark, such as at night or in a dim room.
  dark,

  /// Neither dark nor especially colourful.
  plain,

  /// Bright and colourful.
  vivid;

  /// The look of frames whose pixels average [luma] (Rec. 709 weights on
  /// sRGB values) and [chroma] (the largest minus the smallest of red,
  /// green and blue), both from 0 to 1.
  static VideoLook of({required double luma, required double chroma}) {
    if (luma < darkLuma) return dark;
    if (luma >= vividLuma && chroma >= vividChroma) return vivid;
    return plain;
  }

  /// Below this average brightness a video looks dark: about a fifth of the
  /// videos posted to Divine.
  @visibleForTesting
  static const darkLuma = 0.3;

  /// A video at least this bright and [vividChroma] colourful looks vivid.
  @visibleForTesting
  static const vividLuma = 0.4;

  /// See [vividLuma]: together about a sixth of the videos posted.
  @visibleForTesting
  static const vividChroma = 0.18;
}

/// A kind of scene, the labels that show it and the moods its music has.
class _Theme {
  const _Theme({
    required this.labels,
    required this.moods,
    this.darkMoods,
    this.vividMoods,
    this.subject,
    this.everyday = false,
  });

  /// Lowercased labels from Apple's and Android's classifiers, `_` and `-`
  /// read as spaces, separated by commas.
  final String labels;

  /// Three of the library's tags, most fitting first: feel words, and now
  /// and then an instrument or style such as `piano` or `8bit`. Each set
  /// matches at least a dozen tracks, and its first two several dozen.
  final List<String> moods;

  /// The moods instead of [moods] for a dark video, if they differ.
  final List<String>? darkMoods;

  /// The moods instead of [moods] for a vivid video, if they differ.
  final List<String>? vividMoods;

  /// The moods for a video that looks like [look].
  List<String> moodsFor(VideoLook look) => switch (look) {
    VideoLook.dark => darkMoods ?? moods,
    VideoLook.plain => moods,
    VideoLook.vivid => vividMoods ?? moods,
  };

  /// A title word for sounds about the scene, if one fits.
  final String? subject;

  /// Whether this is something most videos show, which counts only when no
  /// other theme does.
  final bool everyday;
}

/// The labels of each of [_themes], in the same order.
final List<Set<String>> _themeLabels = [
  for (final theme in _themes)
    {for (final label in theme.labels.split(',')) label.trim()},
];

/// Specific scenes first, so a tie goes to them; everyday ones last, the
/// most common, people, at the very end.
const _themes = <_Theme>[
  _Theme(
    subject: 'dog',
    moods: ['bouncy', 'humorous', 'uplifting'],
    labels:
        'dog, canine, leash, australian shepherd, basenji, basset, basset '
        'hound, beagle, bernese mountain, bichon, bulldog, cairn terrier, '
        'cavalier, chihuahua, collie, corgi, dachshund, dalmatian, doberman, '
        'german shepherd, greyhound, hound, husky, irish wolfhound, jack '
        'russell terrier, malamute, malinois, mastiff, newfoundland, pitbull, '
        'pomeranian, poodle, pug, retriever, ridgeback, rottweiler, saint '
        'bernard, schnauzer, setter, sheepdog, shetland sheepdog, shikoku, '
        'spaniel, terrier, vizsla, weimaraner',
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
        'cockatoo, goldfish, fishbowl, tortoise, turtle, guppy, terrarium',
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
    moods: ['uplifting', 'piano', 'relaxed'],
    labels:
        'wedding, wedding cake, wedding dress, bride, bridesmaid, groom, '
        'marriage, veil, tuxedo, ceremony, love',
  ),
  _Theme(
    subject: 'christmas',
    moods: ['bright', 'uplifting', 'bouncy'],
    labels:
        'christmas, christmas tree, christmas decoration, santa claus, candy '
        'cane, gingerbread, mistletoe, holly, poinsettia, wreath, hanukkah',
  ),
  _Theme(
    subject: 'halloween',
    moods: ['eerie', 'mysterious', 'humorous'],
    labels:
        'jack o lantern, skull, skeleton, scarecrow, spiderweb, grave, '
        'gargoyle, spider',
  ),
  _Theme(
    subject: 'party',
    moods: ['grooving', 'bouncy', 'driving'],
    labels:
        'party, nightclub, deejay, disco ball, dancing, dance, breakdancing, '
        'bellydance, samba, karaoke, concert, prom, carnival, fairground, '
        'celebration, fireworks, firecracker, pyrotechnics, sparkler, '
        'cocktail, bar, beer, wine, red wine, white wine, wine bottle, '
        'sparkling wine, liquor, tequila, margarita, martini, mojito, '
        'sangria, keg, decanter, alcohol, casino, poker, roulette, '
        'performance, entertainer, spotlight, theater, auditorium, parade, '
        'dragon parade, hula, ballet, ballet dancer, cheerleading, ballroom',
  ),
  _Theme(
    moods: ['grooving', 'bright', 'relaxed'],
    labels:
        'music, musical instrument, musician, singer, song, microphone, '
        'guitar, piano, drum, bongo drum, violin, cello, saxophone, trumpet, '
        'ukulele, harp, flute, turntable, speakers music, orchestra, '
        'headphones, accordion, brass music, clarinet, organ instrument, '
        'string instrument, tambourine, trombone, tuba, woodwind, xylophone, '
        'cassette, cd, record, stereo, subwoofer, musical, pop music',
  ),
  _Theme(
    moods: ['humorous', 'bouncy', 'bright'],
    labels:
        'smile, laugh, fun, clown, juggling, circus, puppet, costume, '
        'playground, slide toy, swing playground, swing, trampoline, seesaw, '
        'toy, figurine, stuffed animals, stuffed toy, plush, lego, amusement '
        'park, ferris wheel, carousel, rollercoaster, easter egg, board game, '
        'backgammon, chess, dice, domino, play card, jigsaw, puzzles, '
        'foosball, dartboard, kite, train toy, vehicle toy, blocks, doll, '
        'acrobat, superhero, superman, supervillain, joker, dragon, dinosaur, '
        'unicycle, tricycle, comics',
  ),
  _Theme(
    moods: ['bright', 'relaxed', 'grooving'],
    labels:
        'beach, sand, shore, island, palm tree, sunbathing, sunhat, swimsuit, '
        'swimwear, surfing, surfboard, pool, swimming, jetski, snorkeling, '
        'sandcastle, vacation, coconut, sailboat, yacht, waterskiing, '
        'wakeboarding, windsurfing, kiteboarding, bodyboard, hammock, '
        'lifesaver, lifejacket, seashell, speedboat, watersport, waterpolo, '
        'wetsuit, flipper',
  ),
  _Theme(
    moods: ['calming', 'relaxed', 'bright'],
    labels:
        'sunset sunrise, sunset, lake, river, creek, pier, dock, ocean, water '
        'body, waterways, harbour, rainbow, blue sky, cloudy, water, boat, '
        'barge, canoe, cruise ship, houseboat, kayak, rowboat, rowing, '
        'watercraft, skiff, brig, frigate, mast, oar, porthole, boathouse, '
        'fishing, dam, gull, swan, pelican, heron, sandpiper, stork, '
        'waterfowl, flamingo, puffin',
  ),
  _Theme(
    moods: ['calming', 'relaxed', 'uplifting'],
    labels:
        'forest, jungle, foliage, garden, flower, flora, blossom, plant, '
        'field, prairie, grass, hill, park, trail, vineyard, orchard, '
        'butterfly, bird, sunflower, tulip, rose, picnic, camping, tent, oak '
        'tree, maple tree, eucalyptus tree, evergreen, sequoia, willow, '
        'ferns, moss, ivy, bonsai, cactus, begonia, carnation, chrysanthemum, '
        'cornflower, daffodil, dahlia, daisy, dandelion, lily, marigold, '
        'orchid, petunia, snapdragon, bouquet, flower arrangement, petal, '
        'clover, nest, birdhouse, acorn, mushroom, path, wetland, swamp, '
        'mangrove, rice field, wheat, agriculture, greenhouse, wood natural, '
        'watering can, sprinkler, rake, mower, wheelbarrow, gazebo, pergola, '
        'patio, bonfire, embers, soil, rocks, rock, dove, eagle, hummingbird, '
        'owl, peregrine, pigeon, raptor, raven, sparrow, vulture, woodpecker, '
        'ant, bee, beehive, beekeeping, caterpillar, dragonfly, ladybug, '
        'moth, insect, snail, worm, centipede, millipede, scarab, larva',
  ),
  _Theme(
    moods: ['epic', 'driving', 'action'],
    labels:
        'mountain, cliff, canyon, glacier, iceberg, volcano, desert, sand '
        'dune, dune, aurora, waterfall, hiking, backpacking, rock climbing, '
        'skydiving, parachute, hangglider, parasailing, airplane, aircraft, '
        'airliner, airshow, helicopter, drone machine, aviation, rocket, '
        'geyser, lava, airport, hangar, propeller, balloon hotair, bungee, '
        'rafting, aerospace engineering',
  ),
  _Theme(
    moods: ['driving', 'action', 'intense'],
    labels:
        'skateboard, skateboarding, skateboarder, skatepark, longboard, '
        'bicycle, cycling, motocross, motorcycle, motorsport, racing, race, '
        'go kart, formula one car, nascar, grand prix, sportscar, running, '
        'marathon, track, athletics, soccer, football, basketball, rugby, '
        'hockey, tennis, volleyball, baseball, sport, sports, workout, health '
        'club, dumbbell, barbell, treadmill, boxing, kickboxing, martial '
        'arts, wrestling, skiing, snowboarding, gymnastics, rollerskating, '
        'stadium, competition, archery, arena, badminton, ballgames, ball, '
        'baseball bat, billiards, bleachers, bowling, cricket sport, fencing '
        'sport, frisbee, golf, golf ball, golf club, golf course, hurdle, '
        'paintball, ping pong, polo, puck, putt, racquet, rink, rollerskates, '
        'scoreboard, skating, softball, squash sport, sports equipment, sumo, '
        'jersey, pitch, curling, atv, scooter, helmet, muscle',
  ),
  _Theme(
    moods: ['bright', 'calming', 'relaxed'],
    labels:
        'snow, snowman, snowball, blizzard, icicle, ice skating, ice skates, '
        'sled, sledding, winter sport, igloo, ice, ski boot, ski equipment, '
        'snowboard, snowmobile, snowshoe, chairlift, cableway, earmuffs, '
        'mitten',
  ),
  _Theme(
    moods: ['mystical', 'calming', 'mysterious'],
    labels:
        'night sky, moon, star, nebula, comet, celestial body, space, sun, '
        'telescope, celestial body other',
  ),
  _Theme(
    moods: ['dark', 'intense', 'suspenseful'],
    labels:
        'storm, thunderstorm, lightning, tornado, fog, haze, cave, caving, '
        'ruins, shipwreck',
  ),
  _Theme(
    moods: ['grooving', 'relaxed', 'bass'],
    labels:
        'cityscape, skyscraper, skyline, street, alley, crosswalk, traffic '
        'light, storefront, graffiti, neon, train, train station, streetcar, '
        'tramway, bus, car, automobile, road, bridge, '
        'truck, semi truck, van, suv, jeep, convertible, limousine, '
        'motorhome, police car, firetruck, ambulance, engine vehicle, '
        'dashboard, windshield, odometer, tachometer, wheel, tire, rim, '
        'bumper, license plate, train real, track rail, railroad, monorail, '
        'rickshaw, parking lot, driveway, dirt road, road other, street sign, '
        'sidewalk, lamppost, manhole, hydrant, billboards, tunnel, building, '
        'construction, crane construction, bulldozer, backhoe, forklift, '
        'pylon, road safety equipment, asphalt, infrastructure, shopping '
        'cart, interior shop, payphone, mailbox, atm, factory, shipyard',
  ),
  _Theme(
    moods: ['8bit', 'arcade', 'retro'],
    labels: 'videogame, gamepad, joystick, games',
  ),
  _Theme(
    moods: ['bright', 'bouncy', 'grooving'],
    labels:
        'food, cuisine, meal, lunch, supper, fast food, dessert, cake, baked '
        'goods, pastry, pizza, sushi, hamburger, cheeseburger, hotdog, hot '
        'dog, pasta, spaghetti, ramen, taco, burrito, salad, sandwich, steak, '
        'grill, ice cream, frozen dessert, gelato, coffee, cappuccino, tea '
        'drink, bubble tea, smoothie, juice, fruit, vegetable, bread, cookie, '
        'donut, pancake, waffle, croissant, chocolate, candy, popcorn, fries, '
        'restaurant, kitchen, pot cooking, pan, cutting board, almond, '
        'antipasti, apple, apricot, arugula, artichoke, asparagus, avocado, '
        'bacon, bagel, baklava, banana, bean, beef, beet, berry, biryani, '
        'biscotti, biscuit, blackberry, blueberry, broccoli, brownie, '
        'bruschetta, butter, cake regular, cakestand, candy other, '
        'cantaloupe, caprese, caramel, carrot, casserole, cauliflower, '
        'celery, cereal, cheese, cheesecake, cherry, chestnut, chewing gum, '
        'chives, chocolate chip, chopsticks, cilantro, citrus fruit, clam, '
        'coffee bean, coleslaw, condiment, corn, cranberry, crepe, cucumber, '
        'curry, daikon, dill, dumpling, durian, edamame, egg, eggplant, '
        'falafel, fig, flan, fondue, fried chicken, fried egg, fruitcake, '
        'garlic, grain, grape, grapefruit, green beans, grilled chicken, '
        'guacamole, guava, gyoza, habanero, ham, herb, honey, honeydew, '
        'hummus, jalapeno, jello, jelly, kebab, kiwi, kohlrabi, leek, lemon, '
        'lemongrass, lettuce, lime, lollipop, lychee, macadamia, mandarine, '
        'mango, mangosteen, marshmallow, matzo, meat, meatball, melon, '
        'milkshake, muffin, mussel, mustard, naan, nachos, nectarine, nut, '
        'oatmeal, omelet, onion, oranges, oyster, paella, papaya, '
        'passionfruit, pea, peach, peanut, pear, pecan, pepper veggie, bell '
        'pepper, pepperoni, persimmon, pickle, pie, pierogi, pineapple, '
        'pistachio, pita, plum, pomegranate, popsicle, potato, pretzel, '
        'pudding, pumpkin, quesadilla, quinoa, radish, rambutan, raspberry, '
        'rhubarb, rice, risotto, roe, rotisserie, salami, samosa, satay, '
        'sauerkraut, sausage, scallop, scone, scrambled eggs, seafood, '
        'seasonings, seaweed, sesame, shawarma, shellfish, shellfish '
        'prepared, souffle, soup, souvlaki, spareribs, spice, spinach, '
        'springroll, starfruit, stir fry, strawberry, strudel, sugar cube, '
        'sunflower seeds, tabbouleh, taffy, tapas, tapioca pearls, taro, '
        'tempura, teriyaki, tiramisu, tomato, tortilla, turmeric, wasabi, '
        'watermelon, white bread, wonton, yogurt, yolk, zucchini, anchovy, '
        'mackerel, salmon, sardine, seabass, snapper, trout, tuna, lobster, '
        'crab, bento, couscous, pho, pasteles, icing, eating, menu, '
        'thanksgiving, drink, soda, cola, juicer, blender, kitchen '
        'countertop, kitchen oven, kitchen room, kitchen sink, kitchen '
        'faucet, countertop, oven, stove, brick oven, microwave, toaster, '
        'toaster oven, refrigerator, cookware, cookware and bakeware, steamer '
        'cookware, kettle, teapot, ladle, rolling pin, spatula, whisk, grater',
  ),
  _Theme(
    subject: 'horse',
    moods: ['driving', 'bouncy', 'grooving'],
    labels:
        'horse, equestrian, dressage, jockey horse, rodeo, saddle, horseshoe, '
        'bridle, rein',
  ),
  _Theme(
    moods: ['bouncy', 'bright', 'uplifting'],
    labels:
        'cow, cattle, sheep, goat, pig, poultry, duck, farm, barn, zoo, '
        'elephant, giraffe, lion, tiger, bear, penguin, panda, koala, '
        'kangaroo, zebra, llama, squirrel, deer, fox, dolphin, seal, sealion, '
        'otter, donkey, bull, herd, ranch, safari, bison, boar, bobcat, '
        'camel, cheetah, cougar, coyote wolf, elk, moose, hedgehog, '
        'hippopotamus, hyena, lemur, leopard, lynx, porcupine, prairie dog, '
        'raccoon, rhinoceros, skunk, walrus, alligator crocodile, crocodile, '
        'iguana, lizard, monitor lizard, chameleon, gecko, snake, snake '
        'other, python, rattlesnake, frog, toad, ostrich, peacock, toucan, '
        'tractor, silo, straw hay',
  ),
  _Theme(
    moods: ['calming', 'mystical', 'relaxed'],
    labels:
        'underwater, scuba, scuba diving, diving, aquarium, fishtank, reef, '
        'coral reef, jellyfish, fish, whale, angelfish, barracuda, clownfish, '
        'koi, lionfish, puffer fish, seahorse, shark, starfish, stingray, '
        'swordfish, urchin, conch, barnacle, sunfish, cetacean, cephalopod, '
        'pomacentridae, submarine water, submarine',
  ),
  _Theme(
    moods: ['uplifting', 'relaxed', 'bright'],
    labels:
        'castle, palace, church, cathedral, mosque, temple, pyramid, obelisk, '
        'megalith, lighthouse, clock tower, belltower, tower, dome, arch, '
        'fountain, windmill, watermill, stained glass, sundial, monument, '
        'museum, luggage, suitcase, passport, map, compass',
  ),
  _Theme(
    moods: ['calming', 'relaxed', 'mystical'],
    labels: 'yoga, jacuzzi, bath, bathing, sleep',
  ),
  _Theme(
    moods: ['uplifting', 'bright', 'bouncy'],
    labels: 'graduation, mortarboard, trophy, medal, podium',
  ),
  _Theme(
    everyday: true,
    moods: ['bouncy', 'humorous', 'bright'],
    labels: 'child',
  ),
  _Theme(
    everyday: true,
    moods: ['calming', 'relaxed', 'piano'],
    labels:
        'art, statue, painting, illustrations, origami, sewing, easel, '
        'paintbrush, watercolor paint, yarn, knitting, crochet, needlework, '
        'quilting, rangoli, diorama, miniature, glitter',
  ),
  _Theme(
    everyday: true,
    moods: ['bouncy', 'bright', 'uplifting'],
    labels:
        'animal, mammal, ungulates, rodent, marsupial, reptile, mollusk, '
        'gastropod, arthropods, fur, wing',
  ),
  _Theme(
    everyday: true,
    moods: ['calming', 'relaxed', 'uplifting'],
    darkMoods: ['calming', 'mystical', 'relaxed'],
    vividMoods: ['bright', 'calming', 'relaxed'],
    labels:
        'outdoor, land, sky, daytime, recreation, leisure, tree, vegetation, '
        'shrub, branch, twig',
  ),
  _Theme(
    everyday: true,
    moods: ['relaxed', 'grooving', 'calming'],
    darkMoods: ['relaxed', 'calming', 'piano'],
    vividMoods: ['bright', 'relaxed', 'grooving'],
    labels:
        'interior room, room, furniture, living room, bedroom, bed, bedding, '
        'bunk bed, sofa, couch, curtain, lamp, cabinet, bookshelf, shelf, '
        'decoration, housewares, seat, chair, table, pillow, cushion, '
        'bathroom, washbasin, desk, computer, laptop, computer monitor, '
        'computer keyboard, computer mouse, television, screenshot, document, '
        'handwriting, consumer electronics, phone, mobile phone, office '
        'supplies, tableware, utensil, cutlery, cup, mug, plate, bowl, '
        'drinking glass, bottle, apartment, domicile, house single, armchair, '
        'chaise, loveseat, folding chair, swivel chair, chair other, stool, '
        'bench, closet, drawer, cabinetry, chandelier, light bulb, lampshade, '
        'clock, vase, candlestick, door, window, stairs, elevator, escalator, '
        'balcony, porch, deck, garage, cellar, dining room, library, '
        'classroom, school, class, cubicle, whiteboard, chalkboard, '
        'blackboard, flipchart, sticky note, pen, book, magazine, newspaper, '
        'printed page, envelope, calendar, diagram, chart, typewriter, '
        'printer, calculator, keypad, computer tower, circuit board, '
        'diskette, camera, tripod, media, web page, icon, poster, '
        'presentation, conference, laundry machine, iron clothing, vacuum, '
        'mop, broom, trash can, toilet seat, shower, bathroom faucet, '
        'bathroom room, tablecloth, placemat, doily, centrepiece, handrail, '
        'armrest, flowerpot, decorative plant, electric fan, thermostat, '
        'fireplace, fork, spoon, knife, jar, jug, thermos, straw drinking, '
        'saucer, porcelain, tile, wall, tool, toolbox, hammer, wrench, '
        'screwdriver, pliers, power saw, chainsaw, axe, measuring tape, '
        'container, carton, cardboard box, crate, basket container, bucket, '
        'sack, paper bag, paper',
  ),
  _Theme(
    everyday: true,
    moods: ['bright', 'grooving', 'bouncy'],
    darkMoods: ['grooving', 'relaxed', 'bass'],
    vividMoods: ['bouncy', 'bright', 'uplifting'],
    labels:
        'people, adult, teen, person, selfie, dude, crowd, beard, hair, '
        'eyelash, eyeglasses, glasses, sunglasses, optical equipment, '
        'clothing, jacket, jeans, hat, cap, beanie, headgear, baseball hat, '
        'shoes, shoe, handbag, tattoo, sitting, standing, grandparent, '
        'hoodie, footwear, boot, sneaker, sneakers, sandal, high heel, '
        'loafer, moccasin, sock, scarf, necktie, tie, bowtie, suit, blazer, '
        'dress, gown, kimono, sari, kilt, poncho, cloak, apron, bathrobe, '
        'leotard, tights, leggings, shorts, outerwear, denim, fedora, cowboy '
        'hat, sombrero, tiara, jewelry, jewellery, necklace, bracelet, '
        'bangle, ring, watch, purse, bag, backpack, briefcase, wallet, glove, '
        'glove other, goggles, lipstick, cosmetic tool, henna, moustache, '
        'bangs, mouth, ear, toe, foot, skin, interaction, cool, model, '
        'leather, pocket, strap, mufti',
  ),
];
