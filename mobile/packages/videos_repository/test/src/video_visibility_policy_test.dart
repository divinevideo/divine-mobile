import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:videos_repository/videos_repository.dart';

final String _videoId = '1' * 64;
final String _author = 'a' * 64;
final String _reposter = 'd' * 64;
final String _otherReposter = 'e' * 64;
final String _parentId = '2' * 64;

final DateTime _now = DateTime.utc(2026, 12, 25, 12);
final int _nowSeconds = _now.millisecondsSinceEpoch ~/ 1000;

const _videoUrl = 'https://media.divine.video/video.mp4';

VideoEvent _video({
  String? videoUrl = _videoUrl,
  int eventKind = EventKind.videoVertical,
  String? reposterPubkey,
  List<String>? reposterPubkeys,
  int? expirationTimestamp,
  Map<String, String> rawTags = const {},
  List<String> warnLabels = const [],
}) => VideoEvent(
  id: _videoId,
  pubkey: _author,
  createdAt: _nowSeconds - 60,
  content: 'a video',
  timestamp: _now,
  videoUrl: videoUrl,
  eventKind: eventKind,
  reposterPubkey: reposterPubkey,
  reposterPubkeys: reposterPubkeys,
  expirationTimestamp: expirationTimestamp,
  rawTags: rawTags,
  warnLabels: warnLabels,
);

final Map<String, String> _replyTags = {'E': _parentId, 'e': _parentId};

/// A policy and a video that break every rule in [rules], and no other.
///
/// One URL cannot be both missing and insecure, so [rules] holds at most one
/// of the two media rules.
({VideoVisibilityPolicy policy, VideoEvent video}) _breaking(
  Set<VideoVisibilityRule> rules,
) {
  bool breaks(VideoVisibilityRule rule) => rules.contains(rule);
  return (
    policy: VideoVisibilityPolicy(
      isAuthorBlocked: (_) => breaks(VideoVisibilityRule.blocked),
      isUnavailable: (_) => breaks(VideoVisibilityRule.unavailable),
      isSourceHidden: (_) => breaks(VideoVisibilityRule.source),
      resolveLabels: (_) => (
        hide: breaks(VideoVisibilityRule.contentLabel),
        warnLabels: const [],
      ),
      isShapeHidden: (_) => breaks(VideoVisibilityRule.feedShape),
    ),
    video: _video(
      videoUrl: breaks(VideoVisibilityRule.missingMedia)
          ? null
          : breaks(VideoVisibilityRule.insecureMedia)
          ? 'http://media.example.com/video.mp4'
          : _videoUrl,
      expirationTimestamp: breaks(VideoVisibilityRule.expired)
          ? _nowSeconds - 1
          : null,
      rawTags: breaks(VideoVisibilityRule.threadOnlyReply)
          ? _replyTags
          : const {},
    ),
  );
}

void main() {
  group(VideoVisibilityPolicy, () {
    VideoVisibilityRule? hiddenBy(
      VideoEvent video, {
      VideoVisibilityPolicy policy = const VideoVisibilityPolicy(),
    }) => policy.decide(video, now: _now).hiddenBy;

    group('decide', () {
      test('shows a video no rule hides, unchanged', () {
        final (:policy, :video) = _breaking(const {});

        final decision = policy.decide(video, now: _now);

        expect(decision.hiddenBy, isNull);
        expect(decision.visible, same(video));
      });

      test('returns no video when a rule hides it', () {
        final (:policy, :video) = _breaking(const {
          VideoVisibilityRule.blocked,
        });

        expect(policy.decide(video, now: _now).visible, isNull);
      });

      for (final rule in VideoVisibilityRule.values) {
        test('hides a video that breaks only the ${rule.name} rule', () {
          final (:policy, :video) = _breaking({rule});

          expect(hiddenBy(video, policy: policy), equals(rule));
        });

        test('reports ${rule.name} ahead of every later rule', () {
          final (:policy, :video) = _breaking({
            rule,
            for (final later in VideoVisibilityRule.values)
              if (later.index > rule.index &&
                  later != VideoVisibilityRule.insecureMedia)
                later,
          });

          expect(hiddenBy(video, policy: policy), equals(rule));
        });
      }
    });

    group('blocks', () {
      test('checks the author by the author rule', () {
        final policy = VideoVisibilityPolicy(
          isAuthorBlocked: (pubkey) => pubkey == _author,
        );

        expect(
          hiddenBy(_video(), policy: policy),
          equals(VideoVisibilityRule.blocked),
        );
        expect(policy.isAuthorBlocked(_author), isTrue);
        expect(policy.isAuthorBlocked(_reposter), isFalse);
      });

      test('checks every account that reposted the video', () {
        final policy = VideoVisibilityPolicy(
          isReposterBlocked: (pubkey) => pubkey == _otherReposter,
        );

        expect(
          hiddenBy(_video(reposterPubkey: _otherReposter), policy: policy),
          equals(VideoVisibilityRule.blocked),
        );
        expect(
          hiddenBy(
            _video(
              reposterPubkey: _reposter,
              reposterPubkeys: [_reposter, _otherReposter],
            ),
            policy: policy,
          ),
          equals(VideoVisibilityRule.blocked),
        );
        expect(
          hiddenBy(_video(reposterPubkey: _reposter), policy: policy),
          isNull,
        );
      });

      test('keeps the author and reposter rules apart', () {
        final policy = VideoVisibilityPolicy(
          isAuthorBlocked: (pubkey) => pubkey == _reposter,
          isReposterBlocked: (pubkey) => pubkey == _author,
        );

        expect(
          hiddenBy(_video(reposterPubkey: _reposter), policy: policy),
          isNull,
        );
      });

      test('never asks about an empty pubkey', () {
        final policy = VideoVisibilityPolicy(
          isAuthorBlocked: (pubkey) => pubkey.isEmpty,
          isReposterBlocked: (pubkey) => pubkey.isEmpty,
        );

        expect(policy.isAuthorBlocked(''), isFalse);
        expect(hiddenBy(_video(reposterPubkey: ''), policy: policy), isNull);
      });
    });

    group('hiddenReasonFor a block', () {
      FeedHiddenReason reasonFor(VideoEvent video, {Set<String>? undoable}) =>
          VideoVisibilityPolicy(
            isAuthorBlocked: (pubkey) => pubkey == _author,
            isReposterBlocked: (pubkey) => pubkey == _reposter,
            canUnblock: undoable?.contains,
          ).hiddenReasonFor(video, VideoVisibilityRule.blocked);

      test('names a block of the author the viewer can undo', () {
        expect(
          reasonFor(_video(), undoable: {_author}),
          equals(FeedHiddenReason.blocked),
        );
      });

      test('names a block of the reposter the viewer can undo', () {
        expect(
          reasonFor(
            _video(reposterPubkeys: [_otherReposter, _reposter]),
            undoable: {_reposter},
          ),
          equals(FeedHiddenReason.blocked),
        );
      });

      test('never tells the viewer that the author blocked them', () {
        expect(
          reasonFor(_video(), undoable: {}),
          equals(FeedHiddenReason.unavailable),
        );
        expect(reasonFor(_video()), equals(FeedHiddenReason.unavailable));
      });
    });

    group('isBlockedOrSourceHidden', () {
      const asked = {VideoVisibilityRule.blocked, VideoVisibilityRule.source};

      for (final rule in VideoVisibilityRule.values) {
        final applies = asked.contains(rule);
        test('${applies ? 'applies' : 'skips'} the ${rule.name} rule', () {
          final (:policy, :video) = _breaking({rule});

          expect(policy.isBlockedOrSourceHidden(video), applies);
        });
      }
    });

    group('replies', () {
      test('hides a reply its creator kept out of feeds', () {
        expect(
          hiddenBy(
            _video(rawTags: {'A': '34236:$_author:root', 'a': 'parent'}),
          ),
          equals(VideoVisibilityRule.threadOnlyReply),
        );
      });

      test('shows a reply its creator also shared to feeds', () {
        expect(
          hiddenBy(
            _video(
              rawTags: {
                ..._replyTags,
                videoReplyVisibilityTagName: videoReplyVisibilityFeedValue,
              },
            ),
          ),
          isNull,
        );
      });

      test('takes a root or a parent alone for a mention', () {
        expect(hiddenBy(_video(rawTags: {'E': _parentId})), isNull);
        expect(hiddenBy(_video(rawTags: {'e': _parentId})), isNull);
      });

      test('applies to short videos only', () {
        expect(
          hiddenBy(
            _video(
              eventKind: EventKind.videoHorizontal,
              rawTags: _replyTags,
            ),
          ),
          isNull,
        );
      });
    });

    group('media', () {
      for (final url in [
        'http://media.example.com/video.mp4',
        'ftp://media.example.com/video.mp4',
        'media.example.com/video.mp4',
        'https:///video.mp4',
        'http://[broken/video.mp4',
      ]) {
        test('refuses $url', () {
          expect(
            hiddenBy(_video(videoUrl: url)),
            equals(VideoVisibilityRule.insecureMedia),
          );
        });
      }

      for (final url in [
        'https://media.example.com/video.mp4',
        'HTTPS://MEDIA.EXAMPLE.COM/video.mp4',
        'http://10.0.2.2:43003/video.mp4',
        'http://localhost:43003/video.mp4',
        'http://127.0.0.1:43003/video.mp4',
      ]) {
        test('accepts $url', () {
          expect(hiddenBy(_video(videoUrl: url)), isNull);
        });
      }

      test('reads an empty URL as missing media', () {
        expect(
          hiddenBy(_video(videoUrl: '')),
          equals(VideoVisibilityRule.missingMedia),
        );
      });
    });

    group('expiry', () {
      test('hides a video from the second it expires', () {
        expect(
          hiddenBy(_video(expirationTimestamp: _nowSeconds)),
          equals(VideoVisibilityRule.expired),
        );
        expect(
          hiddenBy(_video(expirationTimestamp: _nowSeconds + 1)),
          isNull,
        );
      });

      test('uses the current time when the caller gives none', () {
        const policy = VideoVisibilityPolicy();
        final currentSeconds = DateTime.now().millisecondsSinceEpoch ~/ 1000;

        expect(
          policy
              .decide(_video(expirationTimestamp: currentSeconds - 60))
              .hiddenBy,
          equals(VideoVisibilityRule.expired),
        );
        expect(
          policy
              .decide(_video(expirationTimestamp: currentSeconds + 3600))
              .hiddenBy,
          isNull,
        );
      });
    });

    test('asks about unavailable media by the video id', () {
      final policy = VideoVisibilityPolicy(
        isUnavailable: (videoId) => videoId == _videoId,
      );

      expect(
        hiddenBy(_video(), policy: policy),
        equals(VideoVisibilityRule.unavailable),
      );
    });

    group('exceptions', () {
      final everyLaterRule = {
        for (final rule in VideoVisibilityRule.values)
          if (rule != VideoVisibilityRule.missingMedia &&
              rule != VideoVisibilityRule.insecureMedia)
            rule,
      };

      test('ignoreBlocks leaves out only the block rule', () {
        final (:policy, :video) = _breaking(everyLaterRule);

        expect(
          policy.decide(video, now: _now, ignoreBlocks: true).hiddenBy,
          equals(VideoVisibilityRule.threadOnlyReply),
        );
      });

      test('includeReplyOnly leaves out only the reply rule', () {
        final (:policy, :video) = _breaking(
          everyLaterRule.difference({VideoVisibilityRule.blocked}),
        );

        expect(
          policy.decide(video, now: _now, includeReplyOnly: true).hiddenBy,
          equals(VideoVisibilityRule.expired),
        );
      });

      test('includeUnavailable leaves out only the unavailable rule', () {
        final (:policy, :video) = _breaking(const {
          VideoVisibilityRule.unavailable,
          VideoVisibilityRule.source,
          VideoVisibilityRule.contentLabel,
          VideoVisibilityRule.feedShape,
        });

        expect(
          policy.decide(video, now: _now, includeUnavailable: true).hiddenBy,
          equals(VideoVisibilityRule.source),
        );
      });

      test('includeFeedShape: false leaves out only the shape rule', () {
        final shape = _breaking(const {VideoVisibilityRule.feedShape});
        final shapeAndLabel = _breaking(const {
          VideoVisibilityRule.contentLabel,
          VideoVisibilityRule.feedShape,
        });

        expect(
          shape.policy
              .decide(shape.video, now: _now, includeFeedShape: false)
              .hiddenBy,
          isNull,
        );
        expect(
          shapeAndLabel.policy
              .decide(shapeAndLabel.video, now: _now, includeFeedShape: false)
              .hiddenBy,
          equals(VideoVisibilityRule.contentLabel),
        );
      });
    });

    group('warnings', () {
      VideoVisibilityPolicy warning(List<String> labels) =>
          VideoVisibilityPolicy(
            resolveLabels: (_) => (hide: false, warnLabels: labels),
          );

      test('puts the labels to warn about on the video', () {
        final shown = warning(['violence']).decide(_video(), now: _now).visible;

        expect(shown?.warnLabels, equals(['violence']));
      });

      test('replaces the warnings the video arrived with', () {
        final shown = warning([
          'violence',
        ]).decide(_video(warnLabels: ['nudity']), now: _now).visible;

        expect(shown?.warnLabels, equals(['violence']));
      });

      test('clears warnings that no longer apply', () {
        final shown = warning(
          const [],
        ).decide(_video(warnLabels: ['nudity']), now: _now).visible;

        expect(shown, isNotNull);
        expect(shown!.warnLabels, isEmpty);
      });

      test('returns the same video when its warnings are current', () {
        final video = _video(warnLabels: ['violence']);

        expect(
          warning(['violence']).decide(video, now: _now).visible,
          same(video),
        );
      });
    });

    group('decideBySettings', () {
      const settings = {
        VideoVisibilityRule.source,
        VideoVisibilityRule.contentLabel,
        VideoVisibilityRule.feedShape,
      };

      test('skips every rule that is not a viewer setting', () {
        final (:policy, :video) = _breaking(
          VideoVisibilityRule.values.toSet().difference({
            ...settings,
            VideoVisibilityRule.insecureMedia,
          }),
        );

        final decision = policy.decideBySettings(video);

        expect(decision.hiddenBy, isNull);
        expect(decision.visible, same(video));
      });

      for (final rule in settings) {
        test('applies the ${rule.name} rule', () {
          final (:policy, :video) = _breaking({rule});

          expect(policy.decideBySettings(video).hiddenBy, equals(rule));
        });
      }

      test('leaves shape to feeds on request', () {
        final (:policy, :video) = _breaking(const {
          VideoVisibilityRule.feedShape,
        });

        expect(
          policy.decideBySettings(video, includeFeedShape: false).visible,
          same(video),
        );
      });

      test('names the rules it applies as viewer settings', () {
        expect(
          VideoVisibilityRule.values.where((rule) => rule.isViewerSetting),
          unorderedEquals(settings),
        );
      });
    });

    group('isThreadOnlyReply', () {
      test('answers for a reply that other rules hide too', () {
        final (:policy, :video) = _breaking(const {
          VideoVisibilityRule.blocked,
          VideoVisibilityRule.threadOnlyReply,
          VideoVisibilityRule.expired,
        });

        expect(
          policy.decide(video, now: _now).hiddenBy,
          equals(VideoVisibilityRule.blocked),
        );
        expect(VideoVisibilityPolicy.isThreadOnlyReply(video), isTrue);
      });

      test('is false for a video that answers nothing', () {
        expect(VideoVisibilityPolicy.isThreadOnlyReply(_video()), isFalse);
      });
    });

    group('isHiddenByLabels', () {
      for (final rule in VideoVisibilityRule.values) {
        final applies = rule == VideoVisibilityRule.contentLabel;
        test('${applies ? 'applies' : 'skips'} the ${rule.name} rule', () {
          final (:policy, :video) = _breaking({rule});

          expect(policy.isHiddenByLabels(video), applies);
        });
      }

      test('answers for a video another setting hides first', () {
        final (:policy, :video) = _breaking(const {
          VideoVisibilityRule.source,
          VideoVisibilityRule.contentLabel,
        });

        expect(
          policy.decideBySettings(video).hiddenBy,
          equals(VideoVisibilityRule.source),
        );
        expect(policy.isHiddenByLabels(video), isTrue);
      });

      test('hides nothing without a label rule', () {
        expect(
          const VideoVisibilityPolicy().isHiddenByLabels(_video()),
          isFalse,
        );
      });
    });

    group('isRepostHiddenByLabels', () {
      Event repost(List<List<String>> tags) =>
          Event(_reposter, EventKind.genericRepost, tags, '', createdAt: 1);
      final labelled = repost([
        ['content-warning', 'violence'],
      ]);

      test('judges the repost event it is given', () {
        final policy = VideoVisibilityPolicy(
          isRepostHiddenByLabels: (repost) => repost.tags.isNotEmpty,
        );

        expect(policy.isRepostHiddenByLabels(labelled), isTrue);
        expect(policy.isRepostHiddenByLabels(repost([])), isFalse);
      });

      test('hides nothing without a repost rule', () {
        expect(
          const VideoVisibilityPolicy().isRepostHiddenByLabels(labelled),
          isFalse,
        );
      });
    });
  });
}
