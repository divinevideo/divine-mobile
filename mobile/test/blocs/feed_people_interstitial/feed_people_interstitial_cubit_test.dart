import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/screens/feed/feed_people_interstitial_cubit.dart';

void main() {
  group('FeedPeopleInterstitialCubit', () {
    test(
      'arms with available recommendations and disarms before the boundary if lost',
      () async {
        final cubit = FeedPeopleInterstitialCubit(initialVideoIndex: 0);
        expect(cubit.state.armed, isFalse);
        cubit.availabilityChanged(false);
        expect(cubit.state.armed, isFalse);
        cubit.videoChanged(9);
        cubit.availabilityChanged(true);
        expect(cubit.state.armed, isTrue);
        // Losing suggestions before reaching the card disarms it.
        cubit.availabilityChanged(false);
        expect(cubit.state.armed, isFalse);
        // Recovering before the boundary can re-arm it.
        cubit.availabilityChanged(true);
        expect(cubit.state.armed, isTrue);
        // While the card is visible on screen, normal exhaustion keeps it stable.
        cubit.availabilityChanged(false, cardVisible: true);
        expect(cubit.state.armed, isTrue);
        cubit.videoChanged(10);
        expect(cubit.state.boundaryPassed, isTrue);
        cubit.availabilityChanged(false);
        expect(
          cubit.state.armed,
          isTrue,
        ); // Keep the slot stable until session reset.
        // A server policy refusal immediately clears the card regardless of position.
        cubit.clearForPolicy();
        expect(cubit.state.armed, isFalse);
        expect(cubit.state.boundaryPassed, isTrue);
        await cubit.close();
      },
    );

    test(
      'late results and restored positions never insert behind the viewer',
      () async {
        final cubit = FeedPeopleInterstitialCubit(initialVideoIndex: 10);
        cubit.availabilityChanged(true);
        expect(cubit.state.armed, isFalse);
        cubit.reset(initialVideoIndex: 0);
        expect(cubit.state.boundaryPassed, isFalse);
        cubit.videoChanged(10);
        cubit.videoChanged(2);
        cubit.availabilityChanged(true);
        expect(cubit.state.armed, isFalse);
        cubit.reset(initialVideoIndex: 0);
        cubit.availabilityChanged(true);
        expect(cubit.state.armed, isTrue);
        await cubit.close();
      },
    );

    test(
      'boundaryChanged updates the slot without disarming before the viewer',
      () async {
        final cubit = FeedPeopleInterstitialCubit(initialVideoIndex: 0);
        cubit.availabilityChanged(true);
        expect(cubit.state.armed, isTrue);

        cubit.boundaryChanged(5, currentVideoIndex: 0);
        expect(cubit.boundary, 5);
        expect(cubit.state.armed, isTrue);
        expect(cubit.state.boundaryPassed, isFalse);

        cubit.boundaryChanged(3, currentVideoIndex: 3);
        expect(cubit.boundary, 3);
        expect(cubit.state.armed, isFalse);
        expect(cubit.state.boundaryPassed, isTrue);

        // Once passed, boundary changes cannot move or re-arm the slot.
        cubit.boundaryChanged(10, currentVideoIndex: 3);
        expect(cubit.boundary, 3);
        expect(cubit.state.armed, isFalse);
        expect(cubit.state.boundaryPassed, isTrue);

        cubit.reset(initialVideoIndex: 0, boundary: 5);
        cubit.availabilityChanged(true);
        cubit.videoChanged(5);
        expect(cubit.state.armed, isTrue);
        expect(cubit.state.boundaryPassed, isTrue);

        cubit.boundaryChanged(10, currentVideoIndex: 6);
        expect(cubit.boundary, 5);
        expect(cubit.state.armed, isTrue);
        expect(cubit.state.boundaryPassed, isTrue);

        cubit.boundaryChanged(3, currentVideoIndex: 6);
        expect(cubit.boundary, 5);
        expect(cubit.state.armed, isTrue);
        expect(cubit.state.boundaryPassed, isTrue);

        cubit.reset(initialVideoIndex: 0, boundary: 10);
        expect(cubit.boundary, 10);
        expect(cubit.state.boundaryPassed, isFalse);
        await cubit.close();
      },
    );
  });
}
