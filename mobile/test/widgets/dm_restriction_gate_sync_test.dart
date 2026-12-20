// ABOUTME: Tests DmRestrictionGateSync (#176): a DM-restriction flip is pumped
// ABOUTME: into the shared inbox gate's changes stream (list + badge re-filter).
// ABOUTME: A flip during a same-frame remount is skipped, not thrown (#10283).

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart' show StateProvider;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/providers/official_accounts_providers.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/services/official_accounts_service.dart';
import 'package:openvine/widgets/dm_restriction_gate_sync.dart';

class _MockOfficials extends Mock implements OfficialAccountsService {}

void main() {
  late _MockOfficials officials;

  setUp(() {
    officials = _MockOfficials();
    when(
      () => officials.onVerdictChanged,
    ).thenAnswer((_) => const Stream<void>.empty());
  });

  group('sync behavior', () {
    testWidgets('a restriction flip ticks the shared inbox gate', (
      tester,
    ) async {
      final restricted = StateProvider<bool>((ref) => false);
      final container = ProviderContainer(
        overrides: [
          isDmRestrictedProvider.overrideWith((ref) => ref.watch(restricted)),
          officialAccountsServiceProvider.overrideWithValue(officials),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const DmRestrictionGateSync(child: SizedBox.shrink()),
        ),
      );

      final gate = container.read(protectedMinorInboxGateProvider);
      final emissions = <void>[];
      final sub = gate.changes.listen(emissions.add);
      addTearDown(sub.cancel);

      // Mid-session flip (e.g. the account-review refresh confirms the account
      // protected). The settled inbox list and unread badge must get a tick.
      container.read(restricted.notifier).state = true;
      await tester.pump();
      expect(emissions, hasLength(1));

      // The flip back (age-up / revocation of protection) ticks again.
      container.read(restricted.notifier).state = false;
      await tester.pump();
      expect(emissions, hasLength(2));
    });

    testWidgets('an unchanged recompute does not tick', (tester) async {
      final restricted = StateProvider<bool>((ref) => true);
      final container = ProviderContainer(
        overrides: [
          isDmRestrictedProvider.overrideWith((ref) => ref.watch(restricted)),
          officialAccountsServiceProvider.overrideWithValue(officials),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const DmRestrictionGateSync(child: SizedBox.shrink()),
        ),
      );

      final gate = container.read(protectedMinorInboxGateProvider);
      final emissions = <void>[];
      final sub = gate.changes.listen(emissions.add);
      addTearDown(sub.cancel);

      container.read(restricted.notifier).state = true; // same value
      await tester.pump();

      expect(emissions, isEmpty);
    });

    testWidgets(
      'deactivating during a same-frame remount does not read a deactivated '
      'ancestor (#10283)',
      (tester) async {
        final guardedErrors = <Object>[];
        final restricted = StateProvider<bool>((ref) => true);
        final scopeKey = StateProvider<String>((ref) => 'account-a');

        ProviderContainer buildGuarded(ProviderContainer Function() build) {
          late ProviderContainer built;
          runZonedGuarded(
            () => built = build(),
            (error, stackTrace) => guardedErrors.add(error),
          );
          addTearDown(built.dispose);
          return built;
        }

        // Swap the scope onto a second container, as ContainerSwapHost does on
        // an account switch, so this container's refreshes wait on a
        // Timer.zero that a plain pump() never fires.
        final bootContainer = buildGuarded(ProviderContainer.new);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: bootContainer,
            child: const SizedBox.shrink(),
          ),
        );

        final container = buildGuarded(
          () => ProviderContainer(
            overrides: [
              isDmRestrictedProvider.overrideWith(
                (ref) => ref.watch(restricted),
              ),
              officialAccountsServiceProvider.overrideWithValue(officials),
            ],
          ),
        );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: Consumer(
              builder: (context, ref, _) {
                final key = ref.watch(scopeKey);
                return KeyedSubtree(
                  key: ValueKey(key),
                  child: DmRestrictionGateSync(
                    child: Builder(
                      builder: (_) {
                        // Mirrors the replacement scope reading a provider
                        // that transitively depends on isDmRestrictedProvider.
                        ref.read(isDmRestrictedProvider);
                        return const SizedBox.shrink();
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        );

        final gate = container.read(protectedMinorInboxGateProvider);
        final emissions = <void>[];
        final sub = gate.changes.listen(emissions.add);
        addTearDown(sub.cancel);

        container.read(scopeKey.notifier).state = 'signed-out';
        container.read(restricted.notifier).state = false;
        // No duration: the refresh timer must not fire before this frame.
        await tester.pump();

        expect(guardedErrors, isEmpty);
        expect(tester.takeException(), isNull);
        // Only the deactivated listener heard this flip, and it skipped it.
        expect(emissions, isEmpty);

        // Subsequent flips while the replacement is active still tick the gate.
        container.read(restricted.notifier).state = true;
        await tester.pump(Duration.zero);

        expect(emissions, hasLength(1));
        expect(guardedErrors, isEmpty);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('renders', () {
    testWidgets('renders its child unchanged', (tester) async {
      final container = ProviderContainer(
        overrides: [
          isDmRestrictedProvider.overrideWithValue(false),
          officialAccountsServiceProvider.overrideWithValue(officials),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const DmRestrictionGateSync(
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Text('child-content'),
            ),
          ),
        ),
      );

      expect(find.text('child-content'), findsOneWidget);
    });
  });
}
