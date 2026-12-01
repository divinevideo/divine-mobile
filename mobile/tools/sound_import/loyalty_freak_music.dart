// ABOUTME: Albums by Komiku and Loyalty Freak Music (one artist, CC0) from the
// ABOUTME: artist's own site, which hosts each as a zip, and the tracks left out.

import 'package:http/http.dart' as http;

import 'sound_candidate.dart';
import 'zip_archive.dart';

/// The artist's site, which offers every album below as a free MP3 zip.
const loyaltyFreakSite = 'https://loyaltyfreakmusic.com';

/// One album on [loyaltyFreakSite].
class LoyaltyFreakRelease {
  const LoyaltyFreakRelease({
    required this.slug,
    required this.title,
    required this.artist,
    required this.zipUrl,
    this.genres = const [],
  });

  /// The album's path segment on the site, which also keys its tracks' ids.
  final String slug;
  final String title;

  /// `Komiku` or `Loyalty Freak Music`, the album page's "By" line.
  final String artist;
  final String zipUrl;

  /// The album page's genres, except "utilitarian music", which the site
  /// gives nearly every album.
  final List<String> genres;

  /// The album's page, which shows its CC0 badge.
  String get page => '$loyaltyFreakSite/music/$slug/';
}

/// Every album the site credits to Komiku or Loyalty Freak Music, checked on
/// 2026-11-30: each page links CC0 1.0 as its licence, and most zips also
/// hold a "Licence CC0.txt".
///
/// Komiku and Loyalty Freak Music are one artist. Its other names
/// (Monplaisir, Rrrrrose Azerty and the rest) are not read: nobody has
/// listened to or checked those albums.
///
/// Left out: "Fuzzy Trip in Remixland" and its "Vol. 2", which the artist
/// made from samples of old records it could not confirm are in the public
/// domain. [loyaltyFreakLeftOut] names the single tracks left out.
const loyaltyFreakReleases = <LoyaltyFreakRelease>[
  LoyaltyFreakRelease(
    slug: 'bleeps-and-bloops',
    title: 'BLEEPS AND BLOOPS',
    artist: 'Loyalty Freak Music',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2025/05/Loyalty-Freak-Music-BLEEPS-AND-BLOOPS.zip',
    genres: ['electronic', 'soundtrack', 'videogame music'],
  ),
  LoyaltyFreakRelease(
    slug: 'lofi-ftw',
    title: 'LOFI FTW',
    artist: 'Loyalty Freak Music',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2024/09/Loyalty-Freak-Music-LOFI-FTW.zip',
    genres: ['alternative', 'guitar', 'lofi'],
  ),
  LoyaltyFreakRelease(
    slug: 'game-music',
    title: 'GAME MUSIC',
    artist: 'Loyalty Freak Music',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2024/08/Loyalty-Freak-Music-GAME-MUSIC.zip',
    genres: ['role playing game', 'soundtrack', 'spooky', 'videogame music'],
  ),
  LoyaltyFreakRelease(
    slug: 'chill-for-real',
    title: 'CHILL FOR REAL !',
    artist: 'Loyalty Freak Music',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2023/12/Loyalty-Freak-Music-CHILL-FOR-REAL-.zip',
    genres: ['alternative', 'guitar', 'lofi'],
  ),
  LoyaltyFreakRelease(
    slug: 'you-heard-it-somewhere',
    title: 'YOU HEARD IT SOMEWHERE !',
    artist: 'Loyalty Freak Music',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2022/11/Loyalty-Freak-Music-YOU-HEARD-IT-SOMEWHERE-.zip',
    genres: ['folk', 'guitar', 'lofi', 'psychfolk', 'spooky'],
  ),
  LoyaltyFreakRelease(
    slug: 'little-cat-in-the-big-wide-space',
    title: 'Little Cat in the Big Wide Space',
    artist: 'Komiku',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2022/06/Komiku-Little-Cat-in-the-Big-Wide-Space.zip',
    genres: ['drone', 'electronic'],
  ),
  LoyaltyFreakRelease(
    slug: 'incredible-kart-game',
    title: 'Incredible Kart Game',
    artist: 'Komiku',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2021/08/Komiku-Incredible-Kart-Game.zip',
    genres: [
      'cute',
      'metal',
      'rock',
      'role playing game',
      'soundtrack',
      'videogame music',
    ],
  ),
  LoyaltyFreakRelease(
    slug: 'lofi-ambient-songs',
    title: 'LOFI AMBIENT SONGS !',
    artist: 'Loyalty Freak Music',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2021/07/Loyalty-Freak-Music-LOFI-AMBIENT-SONGS-.zip',
    genres: [
      'alternative',
      'ambient',
      'guitar',
      'hypnagogic',
      'lofi',
      'shoegaze',
    ],
  ),
  LoyaltyFreakRelease(
    slug: 'the-binge-watchers-score-2',
    title: 'The Binge Watchers : Score 2',
    artist: 'Komiku',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2021/04/Komiku-The-Binge-Watchers-Score-2.zip',
    genres: ['ambient', 'electronic', 'lofi', 'soundtrack'],
  ),
  LoyaltyFreakRelease(
    slug: 'the-adventure-goes-on-vol-2',
    title: 'The adventure goes on, vol.2',
    artist: 'Komiku',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2021/01/Komiku-The-adventure-goes-on-vol.2.zip',
    genres: [
      'alternative',
      'folk',
      'guitar',
      'lofi',
      'role playing game',
      'soundtrack',
      'videogame music',
    ],
  ),
  LoyaltyFreakRelease(
    slug: 'a-tale-is-never-forgotten',
    title: 'A Tale is never forgotten',
    artist: 'Komiku',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2020/12/Komiku-A-Tale-is-never-forgotten.zip',
    genres: [
      'acoustic',
      'ambient',
      'folk',
      'guitar',
      'rock',
      'role playing game',
      'soundtrack',
      'videogame music',
    ],
  ),
  LoyaltyFreakRelease(
    slug: 'holiday-season-songs',
    title: 'HOLIDAY SEASON SONGS',
    artist: 'Loyalty Freak Music',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2020/11/Loyalty-Freak-Music-HOLIDAY-SEASON-SONGS-.zip',
    genres: ['ambient', 'cute', 'holiday', 'soundtrack'],
  ),
  LoyaltyFreakRelease(
    slug: 'poupis-incredible-adventures',
    title: 'Poupi’s Incredible Adventures !',
    artist: 'Komiku',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2020/09/komiku-poupi-adventures.zip',
    genres: [
      'doggos',
      'electronic',
      'lofi',
      'progressive',
      'role playing game',
      'soundtrack',
    ],
  ),
  LoyaltyFreakRelease(
    slug: 'lofi-guitar-ambiences',
    title: 'LOFI GUITAR AMBIENCES !',
    artist: 'Loyalty Freak Music',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2020/09/Loyalty-Freak-Music-LOFI-GUITAR-AMBIENCES-.zip',
    genres: [
      'alternative',
      'guitar',
      'lofi',
      'progressive',
      'rock',
      'shoegaze',
      'vaporwave',
    ],
  ),
  LoyaltyFreakRelease(
    slug: 'the-adventure-goes-on-vol-1',
    title: 'The adventure goes on, vol.1',
    artist: 'Komiku',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2020/09/Komiku-The-adventure-goes-on-vol.1.zip',
    genres: ['acoustic', 'folk', 'role playing game', 'soundtrack'],
  ),
  LoyaltyFreakRelease(
    slug: 'animal-summer-music-camp',
    title: 'Animal Summer Music Camp',
    artist: 'Komiku',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2020/09/Komiku-Animal-Summer-Music-Camp.zip',
    genres: [
      'acoustic',
      'folk',
      'improvisation',
      'role playing game',
      'soundtrack',
    ],
  ),
  LoyaltyFreakRelease(
    slug: 'game-jam-vol2',
    title: 'GAME JAM VOL2 !!!!',
    artist: 'Loyalty Freak Music',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2020/09/Loyalty-Freak-Music-GAME-JAM-VOL2-.zip',
    genres: ['cute', 'rock', 'soundtrack', 'synthwave', 'videogame music'],
  ),
  LoyaltyFreakRelease(
    slug: 'ambient-work-for-movies-and-games-vol-2',
    title: 'AMBIENT WORK FOR MOVIES AND GAMES !! Vol 2',
    artist: 'Loyalty Freak Music',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2020/09/Loyalty-Freak-Music-AMBIENT-WORK-FOR-MOVIES-AND-GAMES-Vol-2.zip',
    genres: [
      'ambient',
      'drone',
      'noise',
      'soundtrack',
      'spooky',
      'videogame music',
    ],
  ),
  LoyaltyFreakRelease(
    slug: 'ambient-work-for-movies-and-games-vol%e2%80%8b-%e2%80%8b1',
    title: 'AMBIENT WORK FOR MOVIES AND GAMES !! Vol.1',
    artist: 'Loyalty Freak Music',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2020/09/Loyalty-Freak-Music-AMBIENT-WORK-FOR-MOVIES-AND-GAMES-Vol\u200b.\u200b1.zip',
    genres: [
      'ambient',
      'electronic',
      'movie soundtrack',
      'soundtrack',
      'spooky',
      'videogame music',
    ],
  ),
  LoyaltyFreakRelease(
    slug: 'helice-awesome-dance-adventure',
    title: 'Helice Awesome Dance Adventure !!',
    artist: 'Komiku',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2020/09/Komiku-Helice-Awesome-Dance-Adventure-.zip',
    genres: ['cute', 'electronic', 'role playing game', 'soundtrack'],
  ),
  LoyaltyFreakRelease(
    slug: 'game-jam-vol-1',
    title: 'GAME JAM VOL 1 !!!',
    artist: 'Loyalty Freak Music',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2020/09/Loyalty-Freak-Music-GAME-JAM-VOL-1-.zip',
    genres: [
      'ambient',
      'electronic',
      'soundtrack',
      'spooky',
      'synthwave',
      'videogame music',
    ],
  ),
  LoyaltyFreakRelease(
    slug: 'build-your-own-audio-adventure',
    title: 'BUILD YOUR OWN AUDIO ADVENTURE !',
    artist: 'Loyalty Freak Music',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2020/09/Loyalty-Freak-Music-BUILD-YOUR-OWN-AUDIO-ADVENTURE-.zip',
    genres: ['cute', 'role playing game', 'soundtrack', 'spooky'],
  ),
  LoyaltyFreakRelease(
    slug: 'roller-disco-dance-dance',
    title: 'ROLLER DISCO DANCE DANCE !!',
    artist: 'Loyalty Freak Music',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2020/09/Loyalty-Freak-Music-ROLLER-DISCO-DANCE-DANCE-.zip',
    genres: ['electronic', 'synthwave'],
  ),
  LoyaltyFreakRelease(
    slug: 'witchy-batty-spooky-halloween-in-september',
    title: 'WITCHY, BATTY, SPOOKY, HALLOWEEN IN SEPTEMBER !!',
    artist: 'Loyalty Freak Music',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2020/09/Loyalty-Freak-Music-WITCHY-BATTY-SPOOKY-HALLOWEEN-IN-SEPTEMBER-.zip',
    genres: ['ambient', 'field recordings', 'rock', 'soundtrack', 'spooky'],
  ),
  LoyaltyFreakRelease(
    slug: 'instrumental-rb-beats-to-sing-or-rap-on',
    title: 'INSTRUMENTAL R&B BEATS TO SING OR RAP ON',
    artist: 'Loyalty Freak Music',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2020/09/Loyalty-Freak-Music-INSTRUMETAL-RB-BEATS-TO-SING-OR-RAP-ON.zip',
    genres: ['electronic', 'rnb', 'synthwave', 'techno'],
  ),
  LoyaltyFreakRelease(
    slug: 'tale-on-the-late',
    title: 'Tale on the Late',
    artist: 'Komiku',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2020/09/Komiku-Tale-on-the-Late.zip',
    genres: ['acoustic', 'folk', 'role playing game', 'soundtrack'],
  ),
  LoyaltyFreakRelease(
    slug: 'melodies-with-a-beat',
    title: 'MELODIES WITH A BEAT',
    artist: 'Loyalty Freak Music',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2020/09/Loyalty-Freak-Music-MELODIES-WITH-A-BEAT.zip',
    genres: ['ambient', 'lofi', 'vaporwave'],
  ),
  LoyaltyFreakRelease(
    slug: 'hyper-metal',
    title: 'HYPER METAL !',
    artist: 'Loyalty Freak Music',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2020/09/Loyalty-Freak-Music-HYPER-METAL-.zip',
    genres: ['alternative', 'metal', 'rock'],
  ),
  LoyaltyFreakRelease(
    slug: 'robot-dance',
    title: 'ROBOT DANCE!',
    artist: 'Loyalty Freak Music',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2020/09/Loyalty-Freak-Music-ROBOT-DANCE-.zip',
    genres: ['electronic', 'synthwave', 'techno'],
  ),
  LoyaltyFreakRelease(
    slug: 'minimal-ambient-bounce',
    title: 'MINIMAL AMBIENT BOUNCE',
    artist: 'Loyalty Freak Music',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2020/09/Loyalty-Freak-Music-MINIMAL-AMBIENT-BOUNCE.zip',
    genres: ['ambient', 'electronic', 'techno'],
  ),
  LoyaltyFreakRelease(
    slug: 'to-chill-and-stay-awake',
    title: 'TO CHILL AND STAY AWAKE !',
    artist: 'Loyalty Freak Music',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2020/09/Loyalty-Freak-Music-TO-CHILL-AND-STAY-AWAKE-.zip',
    genres: ['ambient', 'electronic', 'lofi', 'vaporwave'],
  ),
  LoyaltyFreakRelease(
    slug: 'the-girl-with-a-baseball-bat',
    title: 'THE GIRL WITH A BASEBALL BAT',
    artist: 'Komiku',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2020/09/Komiku-THE-GIRL-WITH-THE-BASEBALL-BAT.zip',
    genres: ['role playing game', 'shitty flute and silly songs', 'soundtrack'],
  ),
  LoyaltyFreakRelease(
    slug: 'ultra-person-vol-4',
    title: 'ULTRA PERSON VOL 4',
    artist: 'Komiku',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2020/09/Komiku-ULTRA-PERSON-VOL4.zip',
    genres: ['electronic', 'lofi', 'role playing game', 'soundtrack'],
  ),
  LoyaltyFreakRelease(
    slug: 'ultra-person-vol3',
    title: 'ULTRA PERSON VOL3',
    artist: 'Komiku',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2020/09/Komiku-ULTRA-PERSON-VOL-3.zip',
    genres: ['electronic', 'lofi', 'role playing game', 'soundtrack'],
  ),
  LoyaltyFreakRelease(
    slug: 'positive-attitude',
    title: 'POSITIVE ATTITUDE !',
    artist: 'Loyalty Freak Music',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2020/09/Loyalty-Freak-Music-POSITIVE-ATTITUDE.zip',
    genres: ['ambient', 'cute'],
  ),
  LoyaltyFreakRelease(
    slug: 'ultra-person-vol2',
    title: 'ULTRA PERSON VOL2',
    artist: 'Komiku',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2020/09/Komiku-ULTRA-PERSON-VOL2.zip',
    genres: ['electronic', 'lofi', 'role playing game', 'soundtrack'],
  ),
  LoyaltyFreakRelease(
    slug: 'ultra-person-vol1',
    title: 'ULTRA PERSON VOL1',
    artist: 'Komiku',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2020/09/Komiku-ULTRA-PERSON-VOL1.zip',
    genres: ['electronic', 'role playing game', 'soundtrack'],
  ),
  LoyaltyFreakRelease(
    slug: 'its-time-for-adventure-vol-5',
    title: 'It’s time for adventure vol 5',
    artist: 'Komiku',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2020/09/Komiku-Its-time-for-adventure-vol-5.zip',
    genres: [
      'acoustic',
      'folk',
      'lofi',
      'progressive',
      'rock',
      'role playing game',
      'soundtrack',
    ],
  ),
  LoyaltyFreakRelease(
    slug: 'the-bingewatcher-score-1',
    title: 'The Bingewatcher : Score 1',
    artist: 'Komiku',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2020/09/Komiku-The-Bingewatcher-Score-1.zip',
    genres: [
      'alternative',
      'electronic',
      'noise',
      'role playing game',
      'soundtrack',
      'techno',
    ],
  ),
  LoyaltyFreakRelease(
    slug: 'its-time-for-adventure-vol-4',
    title: 'It’s time for adventure vol 4',
    artist: 'Komiku',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2020/09/Komiku-Its-time-for-adventure-vol-4.zip',
    genres: ['acoustic', 'folk', 'role playing game', 'soundtrack'],
  ),
  LoyaltyFreakRelease(
    slug: 'its-time-for-adventure-vol-3',
    title: 'It’s time for adventure vol 3',
    artist: 'Komiku',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2020/09/Komiku-Time-for-adventure-vol-3.zip',
    genres: ['acoustic', 'folk', 'role playing game', 'soundtrack'],
  ),
  LoyaltyFreakRelease(
    slug: 'its-time-for-adventure-vol-2',
    title: 'It’s time for adventure vol 2',
    artist: 'Komiku',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2020/09/Komiku-Its-time-for-adventure-vol-2.zip',
    genres: ['acoustic', 'folk', 'role playing game', 'soundtrack'],
  ),
  LoyaltyFreakRelease(
    slug: 'time-for-adventure-vol-1',
    title: 'Time for adventure vol 1',
    artist: 'Komiku',
    zipUrl: 'https://loyaltyfreakmusic.com/wp-content/uploads/2020/09/Time-for-adventure-vol-1.zip',
    genres: ['acoustic', 'ambient', 'folk', 'role playing game', 'soundtrack'],
  ),
];

/// Why a track of [release] titled [title] is left out, or null to keep it.
///
/// - "Lack of Color - …" tracks were made for a brand's commercials, and the
///   brand may claim videos that use them.
/// - GAME MUSIC's "Ghost Mansion" and "Ghost Gardening" remix "Cave 02" by
///   Beau Buckley, which is CC BY-SA.
/// - The Halloween album's "Hello Michael !" and "Hello Regan !" may quote
///   the themes of the films they are named after.
String? loyaltyFreakLeftOut(LoyaltyFreakRelease release, String title) {
  if (title.startsWith('Lack of Color - ')) return 'made for commercials';
  return switch ((release.slug, title)) {
    ('game-music', 'Ghost Mansion' || 'Ghost Gardening') =>
      'remixes a CC BY-SA track',
    (
      'witchy-batty-spooky-halloween-in-september',
      'Hello Michael !' || 'Hello Regan !',
    ) =>
      'may quote a film theme',
    _ => null,
  };
}

/// The title of the track in the zip entry [entryName], or null when the
/// entry is not an MP3.
///
/// Most entries are named `Artist - Album - 01 Title.mp3`. "Time for
/// adventure vol 1" names them `Komiku_-_01_-_Title.mp3` with the accents
/// and apostrophes dropped, so its titles come from [_firstAlbumTitles]. The
/// Halloween album's entries are just the title. A trailing ` -` stands for
/// a question mark the file name could not hold, and `-eyes-` style words
/// for emoji, which are dropped with any zero-width spaces.
String? loyaltyFreakTrackTitle(String entryName) {
  final name = entryName.substring(entryName.lastIndexOf('/') + 1);
  if (!name.toLowerCase().endsWith('.mp3')) return null;
  final base = name.substring(0, name.length - 4);
  final String title;
  if (RegExp(r'^.+? - .+? - \d+ (.+)$').firstMatch(base) case final match?) {
    title = match.group(1)!;
  } else if (RegExp(r'^.+?_-_\d+_-_(.+)$').firstMatch(base) case final match?) {
    final raw = match.group(1)!;
    title = _firstAlbumTitles[raw] ?? raw.replaceAll('_', ' ');
  } else {
    title = base;
  }
  final cleaned = title
      .replaceAll(RegExp('[\u200b-\u200d\ufeff]'), '')
      .replaceFirst(RegExp(r'(\s+-[A-Za-z0-9_]+-)+$'), '')
      .trim();
  if (RegExp(r'^-(.+)-$').firstMatch(cleaned) case final match?) {
    return match.group(1)!.trim();
  }
  return cleaned.replaceFirst(RegExp(r' -$'), ' ?');
}

/// The titles of "Time for adventure vol 1" whose file names lost accents
/// or apostrophes, as the artist titles them on OpenGameArt.
const Map<String, String> _firstAlbumTitles = {
  'Fouler_lhorizon': "Fouler l'horizon",
  'Un_dsert': 'Un désert',
  'De_lherbe_sous_les_pieds': "De l'herbe sous les pieds",
  'Lorage_et_laventure': "L'orage et l'aventure",
};

/// At most this many genre tags per track, as for incompetech's music.
const _maxTags = 5;

/// The candidates for the tracks of [release], whose zip lists [entries].
List<SoundCandidate> loyaltyFreakCandidates(
  LoyaltyFreakRelease release,
  List<ZipEntry> entries,
) => [
  for (final entry in entries)
    if (loyaltyFreakTrackTitle(entry.name) case final title?)
      if (loyaltyFreakLeftOut(release, title) == null)
        SoundCandidate(
          id: 'loyaltyfreakmusic:${release.slug}/${entry.name}',
          downloadUrl: release.zipUrl,
          archiveEntry: entry.name,
          sourcePage: release.page,
          title: title,
          kind: SoundKind.music,
          creatorName: release.artist,
          creatorUrl: loyaltyFreakSite,
          license: SoundLicense.cc0,
          tags: normalizeSearchTags(release.genres).take(_maxTags).toList(),
          expectedBytes: entry.size,
        ),
];

/// Lists every album's zip, [interval] apart, and returns their candidates.
Future<List<SoundCandidate>> loadLoyaltyFreakCatalog(
  http.Client client, {
  required String userAgent,
  Duration interval = const Duration(seconds: 2),
}) async {
  final candidates = <SoundCandidate>[];
  for (final (index, release) in loyaltyFreakReleases.indexed) {
    if (index > 0) await Future<void>.delayed(interval);
    final entries = await listRemoteZip(
      client,
      Uri.parse(release.zipUrl),
      userAgent: userAgent,
    );
    candidates.addAll(loyaltyFreakCandidates(release, entries));
  }
  return candidates;
}
