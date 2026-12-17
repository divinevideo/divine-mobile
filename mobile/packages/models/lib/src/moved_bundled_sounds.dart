// ABOUTME: Divine sounds the app used to ship as files and now plays from
// ABOUTME: Divine's media server, tied to the events that publish them.

import 'package:meta/meta.dart';

/// Where a sound the app used to ship as a file now plays from: the copy
/// Divine's sound library published, and the event that publishes it.
@immutable
class MovedBundledSound {
  /// Creates a record of a moved sound.
  const MovedBundledSound({
    required this.url,
    required this.eventId,
    required this.durationMs,
    this.mimeType = 'audio/mp4',
  });

  /// The published file on Divine's media server.
  final String url;

  /// The Kind 1063 event publishing [url], which a video made with the sound
  /// references.
  final String eventId;

  /// How long [url] plays, in milliseconds.
  ///
  /// Shorter than the shipped file where edge silence was trimmed, so a
  /// stored duration of the shipped file is replaced with this one.
  final int durationMs;

  /// [durationMs] as a [Duration].
  Duration get duration => Duration(milliseconds: durationMs);

  /// The MIME type of [url].
  final String mimeType;
}

/// The sounds the app no longer ships as files, by their id in its sound
/// manifest (`assets/sounds/sounds_manifest.json`).
///
/// The manifest still lists each one, without an `assetPath`, so the picker
/// keeps it among Divine's own sounds; this says where it plays from. It is
/// Dart rather than manifest data because drafts and saved sounds persist the
/// old `asset://` address, and `AudioEvent.fromJson` moves that address here
/// as it reads them, which it cannot do from an asset loaded asynchronously.
///
/// Each is the copy Divine's sound library account published on 2026-11-24
/// with the manifest id as its `divine_sound` tag: the shipped recording with
/// edge silence trimmed and loudness normalized, as AAC.
/// `mobile/docs/DIVINE_SOUNDS.md` describes them.
const Map<String, MovedBundledSound> movedBundledSounds = {
  'freesound_oh_no_crowd': MovedBundledSound(
    url:
        'https://media.divine.video/f37058d4b220c5486970080ecd167a7652caad70f4e63871ed500d638f060f7f',
    eventId: 'c379153953d47402666e4c0cf19e66214ecd415126f02f0a02af9110f8400253',
    durationMs: 5953,
  ),
  'freesound_yay': MovedBundledSound(
    url:
        'https://media.divine.video/9ff5f7a3283a56bec82b146d5ceb5087eab2de85d686bf7d78dcaa35a3e3a6ae',
    eventId: 'b330048e66b92e75275672d391f70b7c19baa5b4408a3da7125b82f72d06d021',
    durationMs: 4754,
  ),
  'freesound_countdown_fire': MovedBundledSound(
    url:
        'https://media.divine.video/6d2dd16f60679fcec1aef30c50d25454535b82f58cfe8bf129b65dfb760de307',
    eventId: '066d695936435cf08a6f7dd679b47a2d9f8d21af4b041f8266e8a176da2786b9',
    durationMs: 5759,
  ),
  'freesound_baritone': MovedBundledSound(
    url:
        'https://media.divine.video/fe0c1abd347311365fbdc25fd898aff2df55c1044b0e633662594ae2924865ed',
    eventId: 'dd41faec2a27a1175baa1c228f3c5a5b3892822685f040f5fe92005f08cec7c6',
    durationMs: 4363,
  ),
  'freesound_radio_tuning': MovedBundledSound(
    url:
        'https://media.divine.video/78ccfa03fed4fa94e7e406fb1c2b404ff4deeb66adf62c40ca0aec786d1e79d4',
    eventId: 'def0dd674309cad1b349074a08df11af33bd4b62cff84aa89ab6baaa44938f17',
    durationMs: 5904,
  ),
  'freesound_take_your_seats': MovedBundledSound(
    url:
        'https://media.divine.video/472fdd1ac2ece4b0175a88c4c5b76eb192ba298c8eed9711f3de05c6bdae8727',
    eventId: 'b8b7864bd0dc5ebc0e621e76fea60fdea7a044c8906f9d3216590c99f6cdc089',
    durationMs: 4376,
  ),
  'freesound_cops_radio': MovedBundledSound(
    url:
        'https://media.divine.video/8399896291dc6fd3efcebbc1580881aa03c71d450b0a18a7ace37c2997abb995',
    eventId: '088f99e489e21260117e929f9f0d84ce9663f143d87879d95acdc682c396d089',
    durationMs: 4576,
  ),
  'freesound_hello_acapella': MovedBundledSound(
    url:
        'https://media.divine.video/ea0874ab05a48c145ae413bfade48a45ff1f327f9ca5944f71ceca0030fb6bdc',
    eventId: 'ed41cbb636162e40abb8d2f035db36f21c14d8670d2dfe7b9459fd0ce32fd6b4',
    durationMs: 4018,
  ),
  'freesound_321_fight': MovedBundledSound(
    url:
        'https://media.divine.video/23db8f47fd4a7252ad6f9eca4d7074114d04ea9370592b92f206b48b99372312',
    eventId: '776e7c6925fead5f0b9d4c6d1116ebc26258a37063e7a16dae6655579623c005',
    durationMs: 4960,
  ),
  'freesound_group_shush': MovedBundledSound(
    url:
        'https://media.divine.video/d0350f92c90540f87ecef0ee0bf72c92662cdfe78a801eedaedbb3aad4eaafbb',
    eventId: 'a6207efc9e60f3b6ecb6492f0df23b7c366201987d5446629b32e36fd8ca5b42',
    durationMs: 4247,
  ),
  'freesound_radio_announcement': MovedBundledSound(
    url:
        'https://media.divine.video/912b440598af6e6fe0290ad34cca26ba59fdde64c4a19cc156a0ea7c351264e6',
    eventId: '651f1403aba86c4144847099636f5a4cf9acae03b30cf86e24165f3dbc8817f6',
    durationMs: 4259,
  ),
  'freesound_stand_clear': MovedBundledSound(
    url:
        'https://media.divine.video/d089f91ee9e2ce7803126efda01c3d3d05f47f8b5db00410b4a2a5dd768b4a21',
    eventId: '31556f5796e16c812c5d2a6c21fcf2f6fc8ad255c6eadef8942cb6b31bda85e1',
    durationMs: 4810,
  ),
  'freesound_feminine_hmm': MovedBundledSound(
    url:
        'https://media.divine.video/a5f38f7ae51b5c8c281e8ece79768f99d3d59ac114c1c53147594ed9e3e617ed',
    eventId: '26b53c8b473bf61faff1f538860859bb8991d86f7715dfba2a0149f8a55fb95c',
    durationMs: 4570,
  ),
  'freesound_operator_voicemail': MovedBundledSound(
    url:
        'https://media.divine.video/436b49a723c745cade3ff8256f8ddb66007248a2f3efb479499f505769b677ea',
    eventId: 'd195da4114afe486bc7780c16a302ed32aa766fd68d36b7c07dd855a1c809867',
    durationMs: 4333,
  ),
  'freesound_drugs': MovedBundledSound(
    url:
        'https://media.divine.video/201af32466374142d37b671e291ae4022c93f77ec86b856e6eb579b7cdf9c6e7',
    eventId: '0d1ab08a18d45dc92b1b0b58e9c3a7278041a9ba0f35adb078d01d78898775a6',
    durationMs: 4394,
  ),
  'freesound_dance_future': MovedBundledSound(
    url:
        'https://media.divine.video/de7b52f9d9e5ca6f53fe11b81aa1d215d312255347c6283ccbef2d691499d6d7',
    eventId: '76ab6684cf83d318a08b7c4a8f36db9c84faca24a161fd0fed3c0198d480958c',
    durationMs: 4202,
  ),
  'freesound_sitcom_laughter': MovedBundledSound(
    url:
        'https://media.divine.video/a0a7628e7bcd38ad01a590c632e9a0afc47e2d49d0dbc01dcd07c40c55445f2a',
    eventId: '0e259f8ef9a1180bfcacdb027db247ac691cdcdc797e4456098052fbae735195',
    durationMs: 5714,
  ),
  'freesound_elevator_music': MovedBundledSound(
    url:
        'https://media.divine.video/e517b0fabcfb4c7a77f3b621555328a824c1c84f73bdef03fc0efe76b41b9884',
    eventId: 'f3f09a39d036476b14a2d73554164362f3223b95d69a40950ab51b18a461275c',
    durationMs: 5832,
  ),
  'freesound_bossa_nova_shopping': MovedBundledSound(
    url:
        'https://media.divine.video/c117f25d6f9d407c81b9eb0b5af90515438de7fe5fab0513d35c5cfa759193fe',
    eventId: '0242d8ce2dc800648a44a1eb3643cfa4030aa54085cf36876f2a1e18e213720f',
    durationMs: 6009,
  ),
  'freesound_bossa_nova_chords': MovedBundledSound(
    url:
        'https://media.divine.video/3e8ceb491ae2d34e2687c22245e3d284ec374dad6aaa113b4c7e955df4e2ec69',
    eventId: 'a3da70ddcfce3a1d607407821d56135522e5ec96c80fd8024b6f244d15119b33',
    durationMs: 6001,
  ),
  'freesound_bossa_nova_guitar': MovedBundledSound(
    url:
        'https://media.divine.video/14c244dfeb858dd4cd55f30fc7da7642b79e297eff0f94070af7d5d7ed3e962f',
    eventId: '26b659b55a8d1257579f4ab905664f4d0783dac066d1f555ba5b40a23f871282',
    durationMs: 5333,
  ),
  'freesound_vibrant_energy': MovedBundledSound(
    url:
        'https://media.divine.video/2fe124c396c39e41218d3b852aa3859f4b4f515271ccbc58ecc78eedebb6e9cd',
    eventId: '82e4dc46159c1993d6e9d70e10ebe6a2b2dbbc77f5d25731a8cb3f9ad7f40e36',
    durationMs: 6001,
  ),
};
