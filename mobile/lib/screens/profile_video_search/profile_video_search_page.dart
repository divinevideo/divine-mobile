// ABOUTME: Page that searches the videos of one profile.
// ABOUTME: Wires ProfileVideoSearchBloc and keeps the typed text across it.

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/profile_video_search/profile_video_search_bloc.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/screens/profile_video_search/profile_video_search_view.dart';

/// Searches the videos of the profile with [pubkey], a lowercase hex key.
class ProfileVideoSearchPage extends ConsumerStatefulWidget {
  /// Creates a [ProfileVideoSearchPage].
  const ProfileVideoSearchPage({required this.pubkey, super.key});

  /// Whose videos are searched.
  final String pubkey;

  @override
  ConsumerState<ProfileVideoSearchPage> createState() =>
      _ProfileVideoSearchPageState();
}

class _ProfileVideoSearchPageState
    extends ConsumerState<ProfileVideoSearchPage> {
  /// Above the bloc, so what was typed survives a new repository.
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final videosRepository = ref.watch(videosRepositoryProvider);
    return BlocProvider(
      key: ValueKey((widget.pubkey, videosRepository)),
      create: (_) {
        final bloc = ProfileVideoSearchBloc(
          videosRepository: videosRepository,
          authorPubkey: widget.pubkey,
        )..add(const ProfileVideoSearchStarted());
        final typed = _controller.text;
        if (typed.isNotEmpty) bloc.add(ProfileVideoSearchQueryChanged(typed));
        return bloc;
      },
      child: ProfileVideoSearchView(
        pubkey: widget.pubkey,
        controller: _controller,
      ),
    );
  }
}
