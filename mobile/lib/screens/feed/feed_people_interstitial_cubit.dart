// ABOUTME: Arms one people card before a fixed video boundary per feed session.
// ABOUTME: Late suggestions cannot insert a page behind the viewer's position.
import 'package:flutter_bloc/flutter_bloc.dart';

typedef FeedPeopleInterstitialState = ({
  bool armed,
  bool boundaryPassed,
  int boundary,
});

class FeedPeopleInterstitialCubit extends Cubit<FeedPeopleInterstitialState> {
  FeedPeopleInterstitialCubit({
    required int initialVideoIndex,
    int boundary = insertBeforeIndex,
  }) : super((
         armed: false,
         boundaryPassed: initialVideoIndex >= boundary,
         boundary: boundary,
       ));

  static const insertBeforeIndex = 10;
  int get boundary => state.boundary;

  void availabilityChanged(bool available, {bool cardVisible = false}) {
    if (isClosed) return;
    if (!available) {
      // Disarm before the viewer reaches the card so empty/failed results never
      // leave an empty or error page in the feed. Keep an already-visible or
      // already-passed slot stable during normal exhaustion so the feed does
      // not jump under the viewer's finger.
      if (state.armed && !state.boundaryPassed && !cardVisible) {
        emit((armed: false, boundaryPassed: false, boundary: state.boundary));
      }
      return;
    }
    if (state.armed || state.boundaryPassed) return;
    emit((armed: true, boundaryPassed: false, boundary: state.boundary));
  }

  /// Immediately removes the Home card when the server refuses policy checks.
  void clearForPolicy() {
    if (isClosed || !state.armed) return;
    emit((
      armed: false,
      boundaryPassed: state.boundaryPassed,
      boundary: state.boundary,
    ));
  }

  void videoChanged(int index) {
    if (!isClosed && index >= state.boundary) {
      emit((
        armed: state.armed,
        boundaryPassed: true,
        boundary: state.boundary,
      ));
    }
  }

  void boundaryChanged(int boundary, {required int currentVideoIndex}) {
    if (isClosed || state.boundary == boundary || state.boundaryPassed) return;
    if (currentVideoIndex >= boundary) {
      emit((armed: false, boundaryPassed: true, boundary: boundary));
    } else {
      emit((armed: state.armed, boundaryPassed: false, boundary: boundary));
    }
  }

  void reset({required int initialVideoIndex, int? boundary}) {
    if (isClosed) return;
    final nextBoundary = boundary ?? state.boundary;
    emit((
      armed: false,
      boundaryPassed: initialVideoIndex >= nextBoundary,
      boundary: nextBoundary,
    ));
  }
}
