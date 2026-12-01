// ABOUTME: The people a crew sticker on a video names, less those the content
// ABOUTME: policy hides from the viewer, in either direction.

import 'package:flutter_bloc/flutter_bloc.dart';

/// The hex pubkeys a crew sticker names, in its order, without anyone the
/// viewer may not see.
///
/// [isHidden] is the content-policy check comments use: true for an account
/// the viewer blocked or muted, or that blocked or muted the viewer. It
/// changes with every block or mute, and the cubit is built again with it.
class CrewStickerPeopleCubit extends Cubit<List<String>> {
  CrewStickerPeopleCubit({
    required List<String> pubkeys,
    required bool Function(String pubkey) isHidden,
  }) : super(
         List.unmodifiable([
           for (final pubkey in pubkeys)
             if (!isHidden(pubkey)) pubkey,
         ]),
       );
}
