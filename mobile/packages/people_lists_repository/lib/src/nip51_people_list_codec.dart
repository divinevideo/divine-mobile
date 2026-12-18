// ABOUTME: Encodes and decodes NIP-51 kind 30000 people (follow set) events.
// ABOUTME: Preserves full Nostr pubkeys and skips app-managed reserved d tags.

import 'package:equatable/equatable.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';

/// Raw Nostr event payload produced by [Nip51PeopleListCodec.encode].
///
/// The publisher owns signing and relay selection, so the codec only returns
/// the kind, tags, and content fields required to build the final [Event].
class PeopleListEventPayload extends Equatable {
  /// Creates a new payload.
  const PeopleListEventPayload({
    required this.kind,
    required this.tags,
    this.content = '',
  });

  /// Nostr event kind. Always [Nip51PeopleListCodec.kind] for people lists.
  final int kind;

  /// Ordered tags for the event.
  ///
  /// For an existing list this preserves every untouched source tag and all
  /// of its positions, except a `client` tag. A new member receives a
  /// minimal `p` tag.
  final List<List<String>> tags;

  /// Event content, preserved verbatim from an existing list.
  ///
  /// NIP-51 clients may store private list items here as ciphertext.
  final String content;

  @override
  List<Object?> get props => [kind, tags, content];
}

/// Codec for NIP-51 kind 30000 people (follow set) events.
///
/// Follow sets are parameterised replaceable events. Each event is identified
/// by the combination of pubkey + kind + `d` tag. This codec:
///
/// * Encodes a [UserList] into a [PeopleListEventPayload].
/// * Decodes a kind 30000 [Event] into a [UserList], or `null` when the event
///   does not describe a user-editable people list (missing `d`, wrong kind,
///   or one of the reserved app-managed lists in [reservedDTags]).
abstract final class Nip51PeopleListCodec {
  /// NIP-51 kind for people / follow sets.
  static const int kind = 30000;

  /// Reserved `d` tag value used by the app's block list.
  static const String blockedDTag = 'block';

  /// Reserved `d` tag value used by the app's new-post notification
  /// subscription list ("bells").
  static const String notifyDTag = 'notify';

  /// Reserved `d` tag values for app-managed kind 30000 lists.
  ///
  /// Events with these identifiers are filtered out of the user-facing list
  /// collection so app-managed lists cannot be renamed, edited, or deleted as
  /// ordinary people lists. Deleting the notify list would silently clear
  /// every bell the user has set.
  static const Set<String> reservedDTags = {blockedDTag, notifyDTag};

  /// Kind 30000 identifiers other clients use for machinery, not curation.
  ///
  /// Each is a set nobody would browse, so public discovery and search skip
  /// them. The repository also hides them from the owner's collection and
  /// refuses ordinary people-list edits or deletions of these coordinates.
  ///
  /// * `mute`: per-client mute sets.
  /// * `dm-contacts`: DM address books.
  /// * `dm-archive`: archived DM threads.
  static const Set<String> machineryDTags = {
    'mute',
    'dm-contacts',
    'dm-archive',
  };

  /// Whether the NIP-40 `expiration` in [tags] has been reached at [now].
  ///
  /// Relays stop serving such an event and refuse it when it is published
  /// again, so an expired list is gone rather than editable. A missing or
  /// non-numeric `expiration` never expires.
  static bool hasExpired(List<List<String>> tags, {required DateTime now}) {
    final expiration = int.tryParse(_firstTagValue(tags, 'expiration') ?? '');
    return expiration != null &&
        expiration <= now.millisecondsSinceEpoch ~/ 1000;
  }

  /// Encodes [list] into a [PeopleListEventPayload].
  ///
  /// When [sourceTags] is supplied, the payload is a membership edit over the
  /// complete source event: non-member tags and surviving `p` tags are kept
  /// verbatim, removed members lose every matching tag, and new members are
  /// appended as minimal `p` tags. [sourceContent] is carried through without
  /// interpretation so private items written by another client survive.
  ///
  /// A source `client` tag is dropped: it names the app that published the
  /// source, and the signing path adds Divine's own only while the user's
  /// attribution setting is on.
  ///
  /// With no source, this creates a new list with `d`, `title`, optional
  /// metadata, and minimal `p` tags. The source arguments must either both be
  /// present or both be absent.
  static PeopleListEventPayload encode(
    UserList list, {
    List<List<String>>? sourceTags,
    String? sourceContent,
  }) {
    if ((sourceTags == null) != (sourceContent == null)) {
      throw ArgumentError(
        'sourceTags and sourceContent must both be present or both be absent',
      );
    }
    if (sourceTags != null) {
      return _encodeMembershipEdit(
        dTag: list.id,
        pubkeys: list.pubkeys,
        sourceTags: sourceTags,
        sourceContent: sourceContent!,
      );
    }

    final tags = <List<String>>[
      ['d', list.id],
      ['title', list.name],
    ];

    final description = list.description?.trim();
    if (description != null && description.isNotEmpty) {
      tags.add(['description', description]);
    }

    final imageUrl = list.imageUrl?.trim();
    if (imageUrl != null && imageUrl.isNotEmpty) {
      tags.add(['image', imageUrl]);
    }

    for (final pubkey in list.pubkeys) {
      if (pubkey.isNotEmpty) {
        tags.add(['p', pubkey]);
      }
    }

    return PeopleListEventPayload(kind: kind, tags: tags);
  }

  /// Encodes a change to [list]'s name and description over the complete
  /// source event.
  ///
  /// The `title` tag is rewritten to [UserList.name] in place, or added after
  /// the `d` tag when the source has none. The `description` tag is rewritten
  /// to [UserList.description] in place, added after the title when the
  /// source has none, or dropped when the description is empty. Any further
  /// `title` or `description` tag is dropped, since each names one value, and
  /// so is a `client` tag, as in [encode]. Every other source tag is kept
  /// verbatim in its position and
  /// [sourceContent] passes through without interpretation, so members, the
  /// image and private items written by another client survive the edit.
  ///
  /// Throws [ArgumentError] when [sourceTags] does not carry the `d` tag of
  /// [list].
  static PeopleListEventPayload encodeInfoEdit(
    UserList list, {
    required List<List<String>> sourceTags,
    required String sourceContent,
  }) {
    if (_firstTagValue(sourceTags, 'd') != list.id) {
      throw ArgumentError.value(
        sourceTags,
        'sourceTags',
        'must contain the d tag represented by the list',
      );
    }
    final description = list.description?.trim() ?? '';
    final descriptionTag = description.isEmpty
        ? null
        : ['description', description];
    var titleWritten = false;
    var descriptionWritten = descriptionTag == null;
    final tags = <List<String>>[];

    for (final tag in Nip89ClientTag.withoutClientTag(sourceTags)) {
      switch (tag.firstOrNull) {
        case 'title':
          if (!titleWritten) {
            tags.add(['title', list.name]);
            titleWritten = true;
          }
        case 'description':
          if (!descriptionWritten) {
            tags.add(descriptionTag!);
            descriptionWritten = true;
          }
        default:
          tags.add(List<String>.of(tag));
      }
    }

    if (!titleWritten) {
      tags.insert(_afterTag(tags, 'd'), ['title', list.name]);
    }
    if (!descriptionWritten) {
      tags.insert(_afterTag(tags, 'title'), descriptionTag!);
    }
    return PeopleListEventPayload(
      kind: kind,
      tags: tags,
      content: sourceContent,
    );
  }

  /// Encodes an app-managed reserved list into a [PeopleListEventPayload].
  ///
  /// Reserved lists (see [reservedDTags]) never become a [UserList], so they
  /// cannot go through [encode]. Emits one `p` tag per non-empty pubkey,
  /// never truncated.
  ///
  /// An empty [pubkeys] is legitimate — it is how the user clears the list —
  /// and produces an event with `d` and `title` but no `p` tags.
  ///
  /// When [sourceTags] is supplied, membership is edited over the complete
  /// source event as in [encode], which also drops a `client` tag, and
  /// [sourceContent] passes through verbatim. The source arguments must
  /// either both be present or both be absent.
  ///
  /// [addresses], when given, are the list's `a` tags: event coordinates
  /// such as a series' `30005:<pubkey>:<d>`. They are edited the way
  /// [pubkeys] edit the `p` tags. Left null, every `a` tag of the source is
  /// kept as it is.
  static PeopleListEventPayload encodeReserved({
    required String dTag,
    required String title,
    required Iterable<String> pubkeys,
    Iterable<String>? addresses,
    List<List<String>>? sourceTags,
    String? sourceContent,
  }) {
    assert(
      reservedDTags.contains(dTag),
      'encodeReserved is only for app-managed lists in reservedDTags',
    );
    if ((sourceTags == null) != (sourceContent == null)) {
      throw ArgumentError(
        'sourceTags and sourceContent must both be present or both be absent',
      );
    }
    if (sourceTags != null) {
      return _encodeMembershipEdit(
        dTag: dTag,
        pubkeys: pubkeys,
        addresses: addresses,
        sourceTags: sourceTags,
        sourceContent: sourceContent!,
      );
    }
    return PeopleListEventPayload(
      kind: kind,
      tags: [
        ['d', dTag],
        ['title', title],
        for (final pubkey in pubkeys)
          if (pubkey.isNotEmpty) ['p', pubkey],
        for (final address in {...?addresses})
          if (address.isNotEmpty) ['a', address],
      ],
    );
  }

  /// Decodes the member pubkeys of the app-managed reserved list [dTag].
  ///
  /// Returns `null` when [event] is not a kind [kind] event carrying that
  /// exact `d` tag, so callers can filter a mixed relay response. An empty
  /// list means the event exists and has no members — distinct from `null`.
  ///
  /// Full pubkeys are preserved; duplicates are collapsed while keeping first
  /// occurrence order.
  static List<String>? decodeReservedMembers(
    Event event, {
    required String dTag,
  }) {
    if (event.kind != kind) return null;
    if (_firstTagValue(event.tags, 'd') != dTag) return null;
    return _memberPubkeys(event.tags).toSet().toList(growable: false);
  }

  /// Decodes the `a` tag coordinates of the app-managed reserved list [dTag].
  ///
  /// Returns `null` for the same events [decodeReservedMembers] does.
  /// Duplicates are collapsed while keeping first occurrence order.
  static List<String>? decodeReservedAddresses(
    Event event, {
    required String dTag,
  }) {
    if (event.kind != kind) return null;
    if (_firstTagValue(event.tags, 'd') != dTag) return null;
    return _tagValues(event.tags, 'a').toSet().toList(growable: false);
  }

  /// Decodes [event] into a [UserList], or returns `null` when the event is
  /// not a user-facing people list.
  ///
  /// Returns `null` when:
  /// * [Event.kind] is not [kind].
  /// * The event has no non-empty `d` tag.
  /// * The `d` tag is one of [reservedDTags] (app-managed lists).
  ///
  /// The returned [UserList.name] prefers the `title` tag and falls back to
  /// the `d` tag when `title` is missing. Full 64-char pubkeys are preserved
  /// on every `p` tag.
  static UserList? decode(Event event) {
    if (event.kind != kind) {
      return null;
    }

    final dTag = _firstTagValue(event.tags, 'd');
    if (dTag == null || reservedDTags.contains(dTag)) {
      return null;
    }

    final pubkeys = _memberPubkeys(event.tags).toSet().toList(growable: false);

    final timestamp = DateTime.fromMillisecondsSinceEpoch(
      event.createdAt * 1000,
      isUtc: true,
    );

    return UserList(
      id: dTag,
      name: _firstTagValue(event.tags, 'title') ?? dTag,
      description: _firstTagValue(event.tags, 'description'),
      imageUrl: _firstTagValue(event.tags, 'image'),
      pubkeys: pubkeys,
      createdAt: timestamp,
      updatedAt: timestamp,
      nostrEventId: event.id.isEmpty ? null : event.id,
    );
  }

  /// Member pubkeys from every non-empty `p` tag, in tag order.
  static Iterable<String> _memberPubkeys(List<List<String>> tags) =>
      _tagValues(tags, 'p');

  /// Values of every non-empty tag named [name], in tag order.
  static Iterable<String> _tagValues(List<List<String>> tags, String name) =>
      tags
          .where(
            (tag) => tag.length >= 2 && tag[0] == name && tag[1].isNotEmpty,
          )
          .map((tag) => tag[1]);

  static PeopleListEventPayload _encodeMembershipEdit({
    required String dTag,
    required Iterable<String> pubkeys,
    required List<List<String>> sourceTags,
    required String sourceContent,
    Iterable<String>? addresses,
  }) {
    if (_firstTagValue(sourceTags, 'd') != dTag) {
      throw ArgumentError.value(
        sourceTags,
        'sourceTags',
        'must contain the d tag represented by the list',
      );
    }
    final members = {
      'p': pubkeys.where((pubkey) => pubkey.isNotEmpty).toList(),
      if (addresses != null)
        'a': addresses.where((address) => address.isNotEmpty).toList(),
    };
    final wanted = {
      for (final entry in members.entries) entry.key: entry.value.toSet(),
    };
    final sourced = {for (final name in members.keys) name: <String>{}};
    final tags = <List<String>>[];

    for (final tag in Nip89ClientTag.withoutClientTag(sourceTags)) {
      final kept = tag.length < 2 ? null : wanted[tag[0]];
      if (kept == null || tag[1].isEmpty) {
        tags.add(List<String>.of(tag));
        continue;
      }
      if (kept.contains(tag[1])) {
        tags.add(List<String>.of(tag));
        sourced[tag[0]]!.add(tag[1]);
      }
    }

    for (final entry in members.entries) {
      for (final value in entry.value) {
        if (sourced[entry.key]!.add(value)) tags.add([entry.key, value]);
      }
    }
    return PeopleListEventPayload(
      kind: kind,
      tags: tags,
      content: sourceContent,
    );
  }

  /// Index just past the first tag named [name], or the end when absent.
  static int _afterTag(List<List<String>> tags, String name) {
    final index = tags.indexWhere((tag) => tag.firstOrNull == name);
    return index == -1 ? tags.length : index + 1;
  }

  static String? _firstTagValue(List<List<String>> tags, String name) {
    for (final tag in tags) {
      if (tag.length >= 2 && tag[0] == name && tag[1].isNotEmpty) {
        return tag[1];
      }
    }
    return null;
  }
}
