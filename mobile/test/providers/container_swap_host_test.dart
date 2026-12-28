// ABOUTME: Tests ContainerSwapHost swaps the live container in place and
// ABOUTME: disposes the previous one after the frame.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/providers/container_swap_host.dart';

final _valueProvider = Provider<String>((_) => 'default');

final _sourceProvider = StateProvider<int>((_) => 0);
final _derivedProvider = Provider<int>((ref) => ref.watch(_sourceProvider));
final Provider<int> _screenProvider = Provider.autoDispose<int>((_) => 0);

void main() {
  ProviderContainer containerWith(String value) =>
      ProviderContainer(overrides: [_valueProvider.overrideWithValue(value)]);

  group('renders', () {
    testWidgets('renders the initial container', (tester) async {
      final controller = AccountSwitchController();
      await tester.pumpWidget(
        ContainerSwapHost(
          initialContainer: containerWith('A'),
          controller: controller,
          child: const _ValueText(),
        ),
      );

      expect(find.text('A'), findsOneWidget);
    });
  });

  group('swap', () {
    testWidgets('swap mounts the new container in place', (tester) async {
      final controller = AccountSwitchController();
      await tester.pumpWidget(
        ContainerSwapHost(
          initialContainer: containerWith('A'),
          controller: controller,
          child: const _ValueText(),
        ),
      );
      expect(find.text('A'), findsOneWidget);

      await controller.swapTo(containerWith('B'));
      await tester.pump();

      expect(find.text('B'), findsOneWidget);
      expect(find.text('A'), findsNothing);
    });

    testWidgets('the previous container is disposed after the swap', (
      tester,
    ) async {
      final controller = AccountSwitchController();
      final first = containerWith('A');
      await tester.pumpWidget(
        ContainerSwapHost(
          initialContainer: first,
          controller: controller,
          child: const _ValueText(),
        ),
      );

      await controller.swapTo(containerWith('B'));
      await tester.pump();

      // A disposed container throws when read.
      expect(() => first.read(_valueProvider), throwsStateError);
    });

    testWidgets('retains the previous container until cleanup settles', (
      tester,
    ) async {
      final controller = AccountSwitchController();
      final first = containerWith('A');
      final cleanupCompleter = Completer<void>();
      await tester.pumpWidget(
        ContainerSwapHost(
          initialContainer: first,
          controller: controller,
          child: const _ValueText(),
        ),
      );

      await controller.swapTo(
        containerWith('B'),
        beforePreviousContainerDispose: () => cleanupCompleter.future,
      );
      await tester.pump();

      expect(first.read(_valueProvider), 'A');

      cleanupCompleter.complete();
      await tester.pump();

      expect(() => first.read(_valueProvider), throwsStateError);
    });

    testWidgets('swap remounts container-owned child state', (tester) async {
      final controller = AccountSwitchController();
      var initStateCount = 0;
      await tester.pumpWidget(
        ContainerSwapHost(
          initialContainer: containerWith('A'),
          controller: controller,
          child: _LifecycleProbe(onInitState: () => initStateCount += 1),
        ),
      );
      expect(initStateCount, equals(1));

      await controller.swapTo(containerWith('B'));
      await tester.pump();

      expect(initStateCount, equals(2));
    });
  });

  group('provider refresh', () {
    testWidgets('a swapped-in container refreshes before widgets rebuild', (
      tester,
    ) async {
      final controller = AccountSwitchController();
      final refreshedDuringBuild = <bool>[];
      await tester.pumpWidget(
        ContainerSwapHost(
          initialContainer: ProviderContainer(),
          controller: controller,
          child: _RekeyedListener(onRefresh: refreshedDuringBuild.add),
        ),
      );
      final next = ProviderContainer();
      await controller.swapTo(next);
      await tester.pump(Duration.zero);

      next.read(_sourceProvider.notifier).state = 1;
      // No duration: a zero-delay refresh timer must not beat this frame.
      await tester.pump();

      expect(refreshedDuringBuild, equals([false]));
    });

    testWidgets('an outgoing container keeps refreshing until its cleanup '
        'settles', (tester) async {
      final controller = AccountSwitchController();
      final outgoing = ProviderContainer();
      final cleanup = Completer<void>();
      final refreshed = <int>[];
      outgoing.listen(_derivedProvider, (_, value) => refreshed.add(value));
      await tester.pumpWidget(
        ContainerSwapHost(
          initialContainer: outgoing,
          controller: controller,
          child: const _ScreenProviderWatcher(),
        ),
      );

      // Unmounting the watcher queues work on the outgoing container in the
      // very frame that swaps it out.
      await controller.swapTo(
        ProviderContainer(),
        beforePreviousContainerDispose: () => cleanup.future,
      );
      await tester.pump();
      outgoing.read(_sourceProvider.notifier).state = 1;
      await tester.pump();

      expect(refreshed, equals([1]));

      cleanup.complete();
      await tester.pump();
    });

    testWidgets('dropping outgoing containers leaves the live app mounted', (
      tester,
    ) async {
      final controller = AccountSwitchController();
      final firstCleanup = Completer<void>();
      final secondCleanup = Completer<void>();
      var initStateCount = 0;
      await tester.pumpWidget(
        ContainerSwapHost(
          initialContainer: containerWith('A'),
          controller: controller,
          child: _LifecycleProbe(onInitState: () => initStateCount += 1),
        ),
      );
      await controller.swapTo(
        containerWith('B'),
        beforePreviousContainerDispose: () => firstCleanup.future,
      );
      await tester.pump();
      await controller.swapTo(
        containerWith('C'),
        beforePreviousContainerDispose: () => secondCleanup.future,
      );
      await tester.pump();
      expect(initStateCount, equals(3));

      secondCleanup.complete();
      await tester.pump();
      await tester.pump();
      firstCleanup.complete();
      await tester.pump();
      await tester.pump();

      expect(initStateCount, equals(3));
      expect(find.byType(UncontrolledProviderScope), findsOneWidget);
    });
  });

  group('controller lifecycle', () {
    testWidgets(
      'receipt waits for a frame and expires at the next generation',
      (tester) async {
        final controller = AccountSwitchController();
        await tester.pumpWidget(
          ContainerSwapHost(
            initialContainer: containerWith('A'),
            controller: controller,
            child: const _ValueText(),
          ),
        );
        final outgoing = controller.currentCommit!;
        var delivered = false;
        final pending = controller.swapToAndCommit(containerWith('B')).then((
          receipt,
        ) {
          delivered = true;
          return receipt;
        });
        expect(delivered, isFalse);
        expect(outgoing.isCurrent, isFalse);
        expect(controller.currentCommit, isNull);
        await tester.pump();
        final receipt = await pending;
        expect(receipt.isCurrent, isTrue);
        expect(find.text('B'), findsOneWidget);
        await controller.swapTo(containerWith('C'));
        expect(receipt.isCurrent, isFalse);
        await tester.pump();
        expect(controller.currentCommit!.isCurrent, isTrue);
        await tester.pumpWidget(const SizedBox());
        expect(receipt.isCurrent, isFalse);
      },
    );

    testWidgets('retiring the host before its frame rejects the receipt', (
      tester,
    ) async {
      final controller = AccountSwitchController();
      await tester.pumpWidget(
        ContainerSwapHost(
          initialContainer: containerWith('A'),
          controller: controller,
          child: const _ValueText(),
        ),
      );
      final pending = controller.swapToAndCommit(containerWith('B'));
      final assertion = expectLater(pending, throwsStateError);
      await tester.pumpWidget(const SizedBox());
      await assertion;
      expect(controller.currentCommit, isNull);
    });

    testWidgets('runExclusive rejects overlapping switches', (tester) async {
      final controller = AccountSwitchController();
      final completer = Completer<void>();

      final first = controller.runExclusive(() => completer.future);
      await expectLater(
        controller.runExclusive(() async {}),
        throwsA(isA<StateError>()),
      );

      completer.complete();
      await first;

      await controller.runExclusive(() async {});
    });

    testWidgets('swapTo before mount throws', (tester) async {
      final controller = AccountSwitchController();
      expect(controller.isReady, isFalse);
      expect(() => controller.swapTo(containerWith('X')), throwsStateError);
    });

    testWidgets('controller detaches when the host is disposed', (
      tester,
    ) async {
      final controller = AccountSwitchController();
      await tester.pumpWidget(
        ContainerSwapHost(
          initialContainer: containerWith('A'),
          controller: controller,
          child: const _ValueText(),
        ),
      );
      expect(controller.isReady, isTrue);

      await tester.pumpWidget(const SizedBox());

      expect(controller.isReady, isFalse);
    });
  });
}

class _ValueText extends ConsumerWidget {
  const _ValueText();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Text(ref.watch(_valueProvider)),
    );
  }
}

class _LifecycleProbe extends StatefulWidget {
  const _LifecycleProbe({required this.onInitState});

  final VoidCallback onInitState;

  @override
  State<_LifecycleProbe> createState() => _LifecycleProbeState();
}

class _LifecycleProbeState extends State<_LifecycleProbe> {
  @override
  void initState() {
    super.initState();
    widget.onInitState();
  }

  @override
  Widget build(BuildContext context) => const SizedBox();
}

/// Remounts its listener whenever [_sourceProvider] changes, as the app does
/// when the signed-in account changes, and reports whether each refresh reached
/// the listener while the replacement was being built.
class _RekeyedListener extends ConsumerWidget {
  const _RekeyedListener({required this.onRefresh});

  final ValueChanged<bool> onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) => _DerivedListener(
    key: ValueKey(ref.watch(_sourceProvider)),
    onRefresh: onRefresh,
  );
}

class _DerivedListener extends ConsumerStatefulWidget {
  const _DerivedListener({required this.onRefresh, super.key});

  final ValueChanged<bool> onRefresh;

  @override
  ConsumerState<_DerivedListener> createState() => _DerivedListenerState();
}

class _DerivedListenerState extends ConsumerState<_DerivedListener> {
  var _isDeactivated = false;

  @override
  void initState() {
    super.initState();
    ref.read(_derivedProvider);
  }

  @override
  void deactivate() {
    _isDeactivated = true;
    super.deactivate();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(_derivedProvider, (_, _) => widget.onRefresh(_isDeactivated));
    return const SizedBox();
  }
}

class _ScreenProviderWatcher extends ConsumerWidget {
  const _ScreenProviderWatcher();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(_screenProvider);
    return const SizedBox.expand();
  }
}
