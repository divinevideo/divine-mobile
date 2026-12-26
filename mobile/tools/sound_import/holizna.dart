// ABOUTME: HoliznaCC0's CC0 music collections on OpenGameArt, which hosts each as
// ABOUTME: one or more zips, plus two single tracks, and the tracks left out.

import 'package:http/http.dart' as http;

import 'sound_candidate.dart';
import 'zip_archive.dart';

/// The artist's OpenGameArt profile, which every collection below links.
const holiznaProfile = 'https://opengameart.org/users/holizna';

/// The artist name the files and pages use.
const holiznaCreator = 'HoliznaCC0';

/// OpenGameArt's robots.txt asks every crawler to wait this long between
/// requests; the catalog and the zip downloads keep to it.
const openGameArtCrawlDelay = Duration(seconds: 10);

const _files = 'https://opengameart.org/sites/default/files';

/// One collection page on OpenGameArt.
class HoliznaCollection {
  const HoliznaCollection({
    required this.slug,
    required this.zips,
    this.tags = const [],
  });

  /// The page's path segment, which also keys its tracks' ids.
  final String slug;

  /// The file names of its zips under OpenGameArt's file directory.
  final List<String> zips;

  /// Search tags from the collection's own title.
  final List<String> tags;

  /// The collection's page, which shows its CC0 licence.
  String get page => 'https://opengameart.org/content/$slug';
}

/// Every music collection on [holiznaProfile], checked on 2026-11-30: each
/// page's licence field is CC0, and its text says the music is public domain
/// CC0. Every zip holds each track as MP3 and OGG; the MP3 is read.
///
/// Left out: "We Drove All Night - Game Soundtrack", whose page carries an
/// attribution notice and mentions sample packs, unlike the rest.
const holiznaCollections = <HoliznaCollection>[
  HoliznaCollection(
    slug: 'adventure-chiptunes-collection',
    zips: ['action_chiptune.zip'],
    tags: ['chiptune', 'adventure'],
  ),
  HoliznaCollection(
    slug: 'caves-collection',
    zips: ['caves_zip_0.zip'],
    tags: ['ambient', 'cave'],
  ),
  HoliznaCollection(
    slug: 'chill-beats-collection',
    zips: ['chill_beats.zip'],
    tags: ['chill', 'beats'],
  ),
  HoliznaCollection(
    slug: 'chill-chiptunes-collection',
    zips: ['chill_chiptunes.zip'],
    tags: ['chiptune', 'chill'],
  ),
  HoliznaCollection(
    slug: 'chillout-instrumentals-collection',
    zips: ['chillout_instrumentals.zip'],
    tags: ['chillout', 'instrumental'],
  ),
  HoliznaCollection(
    slug: 'funk-collection',
    zips: ['funk_collection_.zip'],
    tags: ['funk'],
  ),
  HoliznaCollection(
    slug: 'game-boi-collection',
    zips: ['gameboi_zip_0.zip'],
    tags: ['chiptune', 'gameboy'],
  ),
  HoliznaCollection(
    slug: 'game-over-collection',
    zips: ['game_over.zip'],
    tags: ['gameover', 'videogamemusic'],
  ),
  HoliznaCollection(
    slug: 'gamer-beats-collection',
    zips: ['gamer_beats.zip'],
    tags: ['beats', 'videogamemusic'],
  ),
  HoliznaCollection(
    slug: 'happy-chiptunes-collection',
    zips: ['happy_chiptunes.zip'],
    tags: ['chiptune', 'happy'],
  ),
  HoliznaCollection(
    slug: 'happy-lo-fi-lofi-collection',
    zips: ['happy_lo-fi_lofi_collection.zip'],
    tags: ['lofi', 'happy'],
  ),
  HoliznaCollection(
    slug: 'happy-pop-electronic-collection',
    zips: ['happy_electronic.zip'],
    tags: ['pop', 'electronic', 'happy'],
  ),
  HoliznaCollection(
    slug: 'haunted-mansion-collection',
    zips: ['haunted_mansion.zip'],
    tags: ['spooky', 'videogamemusic'],
  ),
  HoliznaCollection(
    slug: 'horror-beats-collection',
    zips: ['horror_beats.zip', 'horror_beats_2.zip'],
    tags: ['horror', 'beats'],
  ),
  HoliznaCollection(
    slug: 'lo-fi-and-chill-collection',
    zips: [
      'lo-fi_and_chill_lofi_collection.zip',
      'lo-fi_and_chill_lofi_collection_2.zip',
      'lo-fi_and_chill_lofi_collection_3.zip',
    ],
    tags: ['lofi', 'chill'],
  ),
  HoliznaCollection(
    slug: 'quiet-village-collection',
    zips: ['quiet_village.zip'],
    tags: ['calm', 'videogamemusic'],
  ),
  HoliznaCollection(
    slug: 'relaxing-instrumentals-collection',
    zips: ['relaxing_instrumentals.zip'],
    tags: ['relaxing', 'instrumental'],
  ),
  HoliznaCollection(
    slug: 'retro-wave-collection',
    zips: ['retro_wave_1.zip', 'retro_wave_2.zip'],
    tags: ['retrowave', 'synthwave'],
  ),
  HoliznaCollection(
    slug: 'sad-lo-fi-lofi-collectioni',
    zips: ['sad_lofi_1.zip', 'sad_lofi_2.zip'],
    tags: ['lofi', 'sad'],
  ),
  HoliznaCollection(
    slug: 'scifi-collection',
    zips: ['scifi.zip'],
    tags: ['scifi', 'electronic'],
  ),
  HoliznaCollection(
    slug: 'title-screens-beginnings-collection',
    zips: ['title_screens.zip'],
    tags: ['intro', 'videogamemusic'],
  ),
];

/// The artist's two single-track pages, each with the MP3 it was uploaded
/// with first.
const holiznaSingles = <({String slug, String title, String file})>[
  (
    slug: 'all-the-fight-left',
    title: 'All The Fight Left!',
    file: '01_holiznacc0_-_all_the_fight_left.mp3',
  ),
  (slug: 'chills', title: 'Chills', file: '01_holiznacc0_-_chills.mp3'),
];

/// Titles left out because one of the artist's albums on Free Music
/// Archive that is built on samples or band recordings has a track of the
/// same name, so the two may be the same recording.
const holiznaLeftOutTitles = {'Pretty Little Lies', 'Waves'};

/// The title of the track in the zip entry [entryName], named
/// `Folder/01 HoliznaCC0 - Title.mp3`, or null when the entry is not an MP3.
String? holiznaTrackTitle(String entryName) {
  final name = entryName.substring(entryName.lastIndexOf('/') + 1);
  if (!name.toLowerCase().endsWith('.mp3')) return null;
  final base = name.replaceFirst(
    RegExp(r'(\.mp3)+$', caseSensitive: false),
    '',
  );
  final match = RegExp(
    r'^\d+\s+HoliznaCC0\s+-\s+(.+)$',
    caseSensitive: false,
  ).firstMatch(base);
  return (match?.group(1) ?? base).trim();
}

/// The candidates for the tracks of [collection]'s zip [zip], which lists
/// [entries].
List<SoundCandidate> holiznaCandidates(
  HoliznaCollection collection,
  String zip,
  List<ZipEntry> entries,
) => [
  for (final entry in entries)
    if (holiznaTrackTitle(entry.name) case final title?)
      if (!holiznaLeftOutTitles.contains(title))
        _candidate(
          id: 'holizna:${collection.slug}/$zip/${entry.name}',
          downloadUrl: '$_files/$zip',
          archiveEntry: entry.name,
          page: collection.page,
          title: title,
          tags: collection.tags,
          expectedBytes: entry.size,
        ),
];

/// The candidates for [holiznaSingles].
List<SoundCandidate> holiznaSingleCandidates() => [
  for (final single in holiznaSingles)
    _candidate(
      id: 'holizna:${single.slug}/${single.file}',
      downloadUrl: '$_files/${single.file}',
      page: 'https://opengameart.org/content/${single.slug}',
      title: single.title,
    ),
];

SoundCandidate _candidate({
  required String id,
  required String downloadUrl,
  required String page,
  required String title,
  String? archiveEntry,
  List<String> tags = const [],
  int? expectedBytes,
}) => SoundCandidate(
  id: id,
  downloadUrl: downloadUrl,
  archiveEntry: archiveEntry,
  sourcePage: page,
  title: title,
  kind: SoundKind.music,
  creatorName: holiznaCreator,
  creatorUrl: holiznaProfile,
  license: SoundLicense.cc0,
  tags: normalizeSearchTags(tags),
  expectedBytes: expectedBytes,
);

/// Lists every collection's zips, [interval] apart, and returns their
/// candidates followed by the singles'.
Future<List<SoundCandidate>> loadHoliznaCatalog(
  http.Client client, {
  required String userAgent,
  Duration interval = openGameArtCrawlDelay,
}) async {
  final candidates = <SoundCandidate>[];
  var first = true;
  for (final collection in holiznaCollections) {
    for (final zip in collection.zips) {
      if (!first) await Future<void>.delayed(interval);
      first = false;
      final entries = await listRemoteZip(
        client,
        Uri.parse('$_files/$zip'),
        userAgent: userAgent,
      );
      candidates.addAll(holiznaCandidates(collection, zip, entries));
    }
  }
  return candidates..addAll(holiznaSingleCandidates());
}
