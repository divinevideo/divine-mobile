// ABOUTME: Arms one people card before a fixed video boundary per feed session.
// ABOUTME: Late suggestions cannot insert a page behind the viewer's position.
import 'package:flutter_bloc/flutter_bloc.dart';

typedef FeedPeopleInterstitialState = ({bool armed, bool boundaryPassed});

class FeedPeopleInterstitialCubit extends Cubit<FeedPeopleInterstitialState> {
  FeedPeopleInterstitialCubit({
    required int initialVideoIndex,
    int boundary = insertBeforeIndex,
  }) : _boundary = boundary,
       super((
         armed: false,
         boundaryPassed: initialVideoIndex >= boundary,
       ));

  static const insertBeforeIndex = 10;
  int _boundary;
  int get boundary => _boundary;

  void availabilityChanged(bool available, {bool cardVisible = false}) {
    if (isClosed) return;
    if (!available) {
      // Disarm before the viewer reaches the card so empty/failed results never
      // leave an empty or error page in the feed. Keep an already-visible or
      // already-passed slot stable during normal exhaustion so the feed does
      // not jump under the viewer's finger.
      if (state.armed && !state.boundaryPassed && !cardVisible) {
        emit((armed: false, boundaryPassed: false));
      }
      return;
    }
    if (state.armed || state.boundaryPassed) return;
    emit((armed: true, boundaryPassed: false));
  }

  /// Immediately removes the Home card when the server refuses policy checks.
  void clearForPolicy() {
    if (isClosed || !state.armed) return;
    emit((armed: false, boundaryPassed: state.boundaryPassed));
  }

  void videoChanged(int index) {
    if (!isClosed && index >= _boundary) {
      emit((armed: state.armed, boundaryPassed: true));
    }
  }

  void boundaryChanged(int boundary, {required int currentVideoIndex}) {
    if (isClosed || _boundary == boundary) return;
    _boundary = boundary;
    if (currentVideoIndex >= _boundary) {
      emit((armed: false, boundaryPassed: true));
    }
  }

  void reset({required int initialVideoIndex, int? boundary}) {
    if (isClosed) return;
    if (boundary != null) _boundary = boundary;
    emit((
      armed: false,
      boundaryPassed: initialVideoIndex >= _boundary,
    ));
  }
}
