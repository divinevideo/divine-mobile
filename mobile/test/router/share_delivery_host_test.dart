// ABOUTME: Verify the share delivery banner's copy, timing and navigation.
import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/share_delivery/share_delivery_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/environment_config.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/router/app_router.dart';
import 'package:openvine/router/navigator_keys.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/router/share_delivery_host.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/video_sharing_service.dart';

import '../helpers/test_pubkeys.dart';

class _MockAuthService extends Mock implements AuthService {}

class _MockDmRepository extends Mock implements DmRepository {}

class _TestEnvironment extends CurrentEnvironmentNotifier {
  @override
  EnvironmentConfig build() => EnvironmentConfig.production;

  void switchTo(EnvironmentConfig config) => state = config;
}

const _home = 'home';

ShareDeliveryRecipient _queued(String name, {required int seed}) => (
  name: name,
  pubkey: testPubkeyFromSeed(seed),
  outcome: ShareResult.queued('rumor-$name', 'chat-$name'),
);

ShareDeliveryRecipient _refused(String name, {required int seed}) => (
  name: name,
  pubkey: testPubkeyFromSeed(seed),
  outcome: const ShareResult.failure(ShareRefusal.blocked),
);

/// Pumps a [ShareDeliveryHost] whose delivery streams the test drives.
class _Harness {
  _Harness() {
    when(() => auth.currentPublicKeyHex).thenAnswer((_) => owner);
    when(
      () => repository.watchDeliveryState(
        ownerPubkey: any(named: 'ownerPubkey'),
        rumorId: any(named: 'rumorId'),
      ),
    ).thenAnswer(
      (invocation) => deliveries
          .putIfAbsent(
            invocation.namedArguments[#rumorId] as String,
            StreamController<DmDeliveryState>.broadcast,
          )
          .stream,
    );
  }

  final auth = _MockAuthService();
  final repository = _MockDmRepository();
  final deliveries = <String, StreamController<DmDeliveryState>>{};
  String owner = testPubkeyFromSeed(1);
  bool restricted = false;
  late final ProviderContainer providers;

  Future<ShareDeliveryCubit> pump(WidgetTester tester) async {
    final router = GoRouter(
      navigatorKey: NavigatorKeys.root,
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const Scaffold(body: Text(_home)),
        ),
        // Like the real chat and Rooms screens, the composer is the last thing
        // in the body, so a floating snackbar lands on it.
        for (final path in ['/inbox/conversation/:id', RoutePaths.chat])
          GoRoute(
            path: path,
            builder: (_, state) => Scaffold(
              body: Column(
                children: [
                  Expanded(child: Text('Opened ${state.pathParameters["id"]}')),
                  const TextField(),
                ],
              ),
            ),
          ),
      ],
    );
    providers = ProviderContainer(
      overrides: [
        goRouterProvider.overrideWithValue(router),
        authServiceProvider.overrideWithValue(auth),
        dmRepositoryProvider.overrideWithValue(repository),
        isDmRestrictedProvider.overrideWith((ref) => restricted),
        currentEnvironmentProvider.overrideWith(_TestEnvironment.new),
      ],
    );
    addTearDown(providers.dispose);
    addTearDown(
      () => Future.wait(deliveries.values.map((stream) => stream.close())),
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: providers,
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (_, child) => ShareDeliveryHost(child: child!),
        ),
      ),
    );
    return tester.element(find.text(_home)).read<ShareDeliveryCubit>();
  }

  Future<void> share(
    WidgetTester tester,
    ShareDeliveryCubit cubit,
    List<ShareDeliveryRecipient> recipients,
  ) async {
    cubit.track(ownerPubkey: owner, recipients: recipients);
    await tester.pumpAndSettle();
  }

  Future<void> deliver(
    WidgetTester tester,
    String name,
    DmDeliveryState state,
  ) async {
    deliveries['rumor-$name']!.add(state);
    // The first pump runs the stream microtasks that schedule a frame; the
    // second draws it without advancing the clock.
    await tester.pump();
    await tester.pump();
  }
}

bool _bannerIsError(WidgetTester tester) => tester
    .widget<DivineSnackbarContainer>(find.byType(DivineSnackbarContainer))
    .error;

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));
  final friend = _queued('Friend', seed: 2);

  group(ShareDeliveryHost, () {
    group('renders', () {
      testWidgets('a queued share as sending, without the error style', (
        tester,
      ) async {
        final harness = _Harness();
        final cubit = await harness.pump(tester);
        await harness.share(tester, cubit, [friend]);

        expect(find.text(l10n.dmPendingVideoSending), findsOneWidget);
        expect(_bannerIsError(tester), isFalse);
      });

      testWidgets('an accepted share as sent, without the error style', (
        tester,
      ) async {
        final harness = _Harness();
        final cubit = await harness.pump(tester);
        await harness.share(tester, cubit, [friend]);
        await harness.deliver(tester, 'Friend', DmDeliveryState.accepted);

        expect(find.text(l10n.shareSent), findsOneWidget);
        expect(_bannerIsError(tester), isFalse);
      });

      testWidgets('a failed delivery as not sent yet, in the error style', (
        tester,
      ) async {
        final harness = _Harness();
        final cubit = await harness.pump(tester);
        await harness.share(tester, cubit, [friend]);
        await harness.deliver(tester, 'Friend', DmDeliveryState.failed);

        expect(find.text(l10n.shareDeliveryFailed), findsOneWidget);
        expect(_bannerIsError(tester), isTrue);
      });

      testWidgets('an overdue queued share as queued', (tester) async {
        final harness = _Harness();
        final cubit = await harness.pump(tester);
        await harness.share(tester, cubit, [friend]);
        await tester.pump(ShareDeliveryCubit.overdueAfter);

        expect(find.text(l10n.crosspostStatusQueued), findsOneWidget);
        expect(find.text(l10n.dmPendingVideoSending), findsNothing);
      });

      testWidgets('an overdue held share as waiting for the recipient', (
        tester,
      ) async {
        final harness = _Harness();
        final cubit = await harness.pump(tester);
        await harness.share(tester, cubit, [friend]);
        await harness.deliver(tester, 'Friend', DmDeliveryState.held);
        expect(find.text(l10n.dmPendingVideoSending), findsOneWidget);

        await tester.pump(ShareDeliveryCubit.overdueAfter);

        expect(find.text(l10n.shareDeliveryHeld('Friend')), findsOneWidget);
      });

      testWidgets('a cancelled delivery as not sent to the recipient', (
        tester,
      ) async {
        final harness = _Harness();
        final cubit = await harness.pump(tester);
        await harness.share(tester, cubit, [friend]);
        await harness.deliver(tester, 'Friend', DmDeliveryState.cancelled);

        expect(find.text(l10n.shareCouldNotSendTo('Friend')), findsOneWidget);
      });

      testWidgets('a refused recipient beside a queued one', (tester) async {
        final harness = _Harness();
        final cubit = await harness.pump(tester);
        await harness.share(tester, cubit, [
          friend,
          _refused('Blocked', seed: 3),
        ]);

        expect(
          find.text(
            '${l10n.shareDeliveryForRecipient('Friend', l10n.dmPendingVideoSending)}'
            '\n${l10n.shareCouldNotSendTo('Blocked')}',
          ),
          findsOneWidget,
        );
        expect(_bannerIsError(tester), isTrue);
      });
    });

    group('dismissal', () {
      testWidgets('stays while queued and leaves dismissAfter after sending', (
        tester,
      ) async {
        final harness = _Harness();
        final cubit = await harness.pump(tester);
        await harness.share(tester, cubit, [friend]);
        await tester.pump(
          ShareDeliveryCubit.overdueAfter - const Duration(seconds: 1),
        );
        expect(find.text(l10n.dmPendingVideoSending), findsOneWidget);

        await harness.deliver(tester, 'Friend', DmDeliveryState.accepted);
        await tester.pump(
          ShareDeliveryHost.dismissAfter - const Duration(milliseconds: 100),
        );
        expect(find.text(l10n.shareSent), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 100));
        await tester.pumpAndSettle();
        expect(find.text(l10n.shareSent), findsNothing);
      });

      testWidgets('a dismissed failure does not return at the overdue limit', (
        tester,
      ) async {
        final harness = _Harness();
        final cubit = await harness.pump(tester);
        await harness.share(tester, cubit, [friend]);
        await harness.deliver(tester, 'Friend', DmDeliveryState.failed);
        expect(
          tester.takeAnnouncements().map((a) => a.message),
          [l10n.shareDeliveryFailed],
        );

        await tester.pump(ShareDeliveryHost.dismissAfter);
        await tester.pumpAndSettle();
        expect(find.text(l10n.shareDeliveryFailed), findsNothing);

        await tester.pump(
          ShareDeliveryCubit.overdueAfter - ShareDeliveryHost.dismissAfter,
        );
        await tester.pumpAndSettle();
        expect(find.text(l10n.shareDeliveryFailed), findsNothing);
        expect(tester.takeAnnouncements(), isEmpty);
      });

      testWidgets('a later share shows a banner after the last one left', (
        tester,
      ) async {
        final harness = _Harness();
        final cubit = await harness.pump(tester);
        await harness.share(tester, cubit, [friend]);
        await harness.deliver(tester, 'Friend', DmDeliveryState.accepted);
        await tester.pump(ShareDeliveryHost.dismissAfter);
        await tester.pumpAndSettle();
        expect(find.byType(DivineSnackbarContainer), findsNothing);

        await harness.share(tester, cubit, [_queued('Pal', seed: 3)]);
        expect(find.text(l10n.dmPendingVideoSending), findsOneWidget);
      });
    });

    group('resets', () {
      testWidgets('clears the banner when the environment changes', (
        tester,
      ) async {
        final harness = _Harness();
        final cubit = await harness.pump(tester);
        await harness.share(tester, cubit, [friend]);
        expect(find.text(l10n.dmPendingVideoSending), findsOneWidget);

        (harness.providers.read(
          currentEnvironmentProvider.notifier,
        ) as _TestEnvironment).switchTo(
          const EnvironmentConfig(environment: AppEnvironment.staging),
        );
        await tester.pumpAndSettle();

        expect(cubit.state, isNull);
        expect(find.text(l10n.dmPendingVideoSending), findsNothing);
      });
    });

    group('navigation', () {
      testWidgets(
        'View chat samples current restrictions and owner changes clear feedback',
        (tester) async {
          final harness = _Harness()..restricted = true;
          final cubit = await harness.pump(tester);
          await harness.share(tester, cubit, [friend]);
          expect(find.text(l10n.dmPendingVideoSending), findsOneWidget);
          final chat = find.text(l10n.dmReelReplyViewChat);
          await tester.tap(chat);
          await tester.pumpAndSettle();
          expect(find.text(_home), findsOneWidget);
          expect(find.text(l10n.dmPendingVideoSending), findsOneWidget);

          harness.restricted = false;
          harness.providers.invalidate(isDmRestrictedProvider);
          await harness.deliver(tester, 'Friend', DmDeliveryState.accepted);
          await tester.pumpAndSettle();
          expect(find.text(l10n.shareSent), findsOneWidget);
          await tester.tap(chat);
          await tester.pumpAndSettle();
          expect(find.text('Opened chat-Friend'), findsOneWidget);

          NavigatorKeys.root.currentState!.pop();
          await tester.pumpAndSettle();
          await harness.share(tester, cubit, [friend]);
          expect(find.text(l10n.dmPendingVideoSending), findsOneWidget);

          harness.owner = testPubkeyFromSeed(4);
          harness.providers
              .read(nostrSessionProvider.notifier)
              .update(
                NostrSessionReadiness.identityKnown(pubkey: harness.owner),
              );
          await tester.pumpAndSettle();
          expect(find.text(l10n.dmPendingVideoSending), findsNothing);
        },
      );

      testWidgets('View chat leaves the composer free to type in', (
        tester,
      ) async {
        final harness = _Harness();
        final cubit = await harness.pump(tester);
        await harness.share(tester, cubit, [friend]);

        await tester.tap(find.text(l10n.dmReelReplyViewChat));
        await tester.pumpAndSettle();
        expect(find.text('Opened chat-Friend'), findsOneWidget);

        await tester.tapAt(tester.getCenter(find.byType(TextField)));
        await tester.pump();
        expect(tester.testTextInput.isVisible, isTrue);
      });

      testWidgets('two quick View chat taps open the chat once', (
        tester,
      ) async {
        final harness = _Harness();
        final cubit = await harness.pump(tester);
        await harness.share(tester, cubit, [friend]);

        final chat = tester.getCenter(find.text(l10n.dmReelReplyViewChat));
        await tester.tapAt(chat);
        await tester.tapAt(chat);
        await tester.pumpAndSettle();
        expect(find.text('Opened chat-Friend'), findsOneWidget);

        NavigatorKeys.root.currentState!.pop();
        await tester.pumpAndSettle();
        expect(find.text(_home), findsOneWidget);
      });

      testWidgets('opening a chat another way clears the banner', (
        tester,
      ) async {
        final harness = _Harness();
        final cubit = await harness.pump(tester);
        await harness.share(tester, cubit, [friend, _queued('Pal', seed: 3)]);
        expect(find.byType(DivineSnackbarContainer), findsOneWidget);

        unawaited(
          tester
              .element(find.text(_home))
              .push<void>('/inbox/conversation/chat-Pal'),
        );
        await tester.pumpAndSettle();

        expect(find.text('Opened chat-Pal'), findsOneWidget);
        expect(find.byType(DivineSnackbarContainer), findsNothing);
      });

      testWidgets('delivery news stays out of an open chat', (tester) async {
        final harness = _Harness();
        final cubit = await harness.pump(tester);
        await harness.share(tester, cubit, [friend]);
        await tester.tap(find.text(l10n.dmReelReplyViewChat));
        await tester.pumpAndSettle();

        await harness.deliver(tester, 'Friend', DmDeliveryState.held);
        await tester.pump();
        expect(find.byType(DivineSnackbarContainer), findsNothing);
        await tester.pumpAndSettle();

        NavigatorKeys.root.currentState!.pop();
        await tester.pumpAndSettle();
        await harness.deliver(tester, 'Friend', DmDeliveryState.failed);
        await tester.pumpAndSettle();
        expect(find.text(l10n.shareDeliveryFailed), findsOneWidget);
      });

      testWidgets('a failure during another chat shows on leaving it', (
        tester,
      ) async {
        final harness = _Harness();
        final cubit = await harness.pump(tester);
        await harness.share(tester, cubit, [friend]);
        unawaited(
          tester
              .element(find.text(_home))
              .push<void>('/inbox/conversation/chat-Pal'),
        );
        await tester.pumpAndSettle();
        await harness.deliver(tester, 'Friend', DmDeliveryState.failed);
        await tester.pumpAndSettle();
        expect(find.byType(DivineSnackbarContainer), findsNothing);

        NavigatorKeys.root.currentState!.pop();
        await tester.pumpAndSettle();
        expect(find.text(l10n.shareDeliveryFailed), findsOneWidget);
      });

      testWidgets('a failure cut off by an opening chat shows on leaving it', (
        tester,
      ) async {
        final harness = _Harness();
        final cubit = await harness.pump(tester);
        cubit.track(ownerPubkey: harness.owner, recipients: [friend]);
        await harness.deliver(tester, 'Friend', DmDeliveryState.failed);
        // The banner is still animating in when the chat opens.
        unawaited(
          tester
              .element(find.text(_home))
              .push<void>('/inbox/conversation/chat-Pal'),
        );
        await tester.pumpAndSettle();
        expect(find.byType(DivineSnackbarContainer), findsNothing);

        NavigatorKeys.root.currentState!.pop();
        await tester.pumpAndSettle();
        expect(find.text(l10n.shareDeliveryFailed), findsOneWidget);
      });

      testWidgets('delivery news still shows on the not-found page', (
        tester,
      ) async {
        final harness = _Harness();
        final cubit = await harness.pump(tester);
        await harness.share(tester, cubit, [friend]);

        harness.providers.read(goRouterProvider).go('/nowhere');
        await tester.pumpAndSettle();
        expect(find.text(_home), findsNothing);
        expect(tester.takeException(), isNull);

        await harness.deliver(tester, 'Friend', DmDeliveryState.accepted);
        await tester.pumpAndSettle();
        expect(find.text(l10n.shareSent), findsOneWidget);
      });

      testWidgets('opening a room clears the banner', (tester) async {
        final harness = _Harness();
        final cubit = await harness.pump(tester);
        await harness.share(tester, cubit, [friend]);
        expect(find.byType(DivineSnackbarContainer), findsOneWidget);

        // The app names the community and channel in the address.
        final room = Uri(
          path: RoutePaths.chat,
          queryParameters: {'community': 'c', 'channel': 'general'},
        );
        unawaited(
          tester.element(find.text(_home)).push<void>(room.toString()),
        );
        await tester.pumpAndSettle();
        expect(find.byType(DivineSnackbarContainer), findsNothing);

        await tester.tapAt(tester.getCenter(find.byType(TextField)));
        await tester.pump();
        expect(tester.testTextInput.isVisible, isTrue);
      });

      testWidgets('View chat works while the banner slides in', (tester) async {
        final harness = _Harness();
        final cubit = await harness.pump(tester);
        cubit.track(ownerPubkey: harness.owner, recipients: [friend]);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));

        final chat = tester.getCenter(find.text(l10n.dmReelReplyViewChat));
        await tester.tapAt(chat);
        await tester.tapAt(chat);
        await tester.pump();
        expect(find.byType(DivineSnackbarContainer), findsNothing);
        await tester.pumpAndSettle();
        expect(find.text('Opened chat-Friend'), findsOneWidget);

        NavigatorKeys.root.currentState!.pop();
        await tester.pumpAndSettle();
        expect(find.text(_home), findsOneWidget);
      });

      testWidgets('a success during a chat stays quiet on leaving it', (
        tester,
      ) async {
        final harness = _Harness();
        final cubit = await harness.pump(tester);
        await harness.share(tester, cubit, [friend]);
        await tester.tap(find.text(l10n.dmReelReplyViewChat));
        await tester.pumpAndSettle();
        await harness.deliver(tester, 'Friend', DmDeliveryState.accepted);
        await tester.pumpAndSettle();

        NavigatorKeys.root.currentState!.pop();
        await tester.pumpAndSettle();
        expect(find.text(_home), findsOneWidget);
        expect(find.byType(DivineSnackbarContainer), findsNothing);
      });

      testWidgets('a failure already shown does not return on another page', (
        tester,
      ) async {
        final harness = _Harness();
        final cubit = await harness.pump(tester);
        await harness.share(tester, cubit, [friend]);
        await harness.deliver(tester, 'Friend', DmDeliveryState.failed);
        expect(find.text(l10n.shareDeliveryFailed), findsOneWidget);
        await tester.pump(ShareDeliveryHost.dismissAfter);
        await tester.pumpAndSettle();

        harness.providers.read(goRouterProvider).go('/nowhere');
        await tester.pumpAndSettle();
        expect(find.byType(DivineSnackbarContainer), findsNothing);
      });

      testWidgets('opening a chat leaves another snackbar alone', (
        tester,
      ) async {
        const other = 'Other notice';
        final harness = _Harness();
        final cubit = await harness.pump(tester);
        ScaffoldMessenger.of(tester.element(find.text(_home)))
            .showSnackBar(const SnackBar(content: Text(other)));
        await tester.pumpAndSettle();
        // The banner waits its turn behind the other snackbar.
        await harness.share(tester, cubit, [friend]);
        expect(find.byType(DivineSnackbarContainer), findsNothing);

        unawaited(
          tester
              .element(find.text(_home))
              .push<void>('/inbox/conversation/chat-Pal'),
        );
        await tester.pumpAndSettle();
        expect(find.text(other), findsOneWidget);
      });

      testWidgets('the host stops following chats once it is gone', (
        tester,
      ) async {
        final harness = _Harness();
        final cubit = await harness.pump(tester);
        await harness.share(tester, cubit, [friend]);
        await tester.pumpWidget(const SizedBox());

        final router = harness.providers.read(goRouterProvider);
        await router.routerDelegate.setNewRoutePath(
          router.configuration.findMatch(
            Uri.parse(RoutePaths.conversationForId('chat-Pal')),
          ),
        );
        expect(
          router.state.uri.path,
          RoutePaths.conversationForId('chat-Pal'),
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('a failure held back by a chat is announced once', (
        tester,
      ) async {
        final harness = _Harness();
        final cubit = await harness.pump(tester);
        await harness.share(tester, cubit, [friend]);
        await tester.tap(find.text(l10n.dmReelReplyViewChat));
        await tester.pumpAndSettle();
        await harness.deliver(tester, 'Friend', DmDeliveryState.failed);
        await tester.pumpAndSettle();
        // Drop earlier ones: this counts what leaving the chat announces.
        tester.takeAnnouncements();

        NavigatorKeys.root.currentState!.pop();
        await tester.pumpAndSettle();
        expect(
          tester.takeAnnouncements().map((a) => a.message),
          [l10n.shareDeliveryFailed],
        );
      });
    });
  });
}
