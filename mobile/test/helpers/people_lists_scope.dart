// ABOUTME: Provides the app root's PeopleListsBloc to a widget under test.
// ABOUTME: Signed in and loaded, so that creating a people list is offered.

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/features/people_lists/bloc/people_lists_bloc.dart';

class _MockPeopleListsBloc extends MockBloc<PeopleListsEvent, PeopleListsState>
    implements PeopleListsBloc {}

/// Stands in for the app root, whose [PeopleListsBloc] says whether a people
/// list can be created.
class PeopleListsScope extends StatelessWidget {
  const PeopleListsScope({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => BlocProvider<PeopleListsBloc>(
    create: (_) {
      final bloc = _MockPeopleListsBloc();
      whenListen(
        bloc,
        const Stream<PeopleListsState>.empty(),
        initialState: PeopleListsState(
          status: PeopleListsStatus.ready,
          ownerPubkey: 'a' * 64,
        ),
      );
      return bloc;
    },
    child: child,
  );
}
