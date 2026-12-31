/// NIP-58 badge repository: parses badge definitions, awards, and profile
/// badges, and drives the badge dashboard (accept, hide, and remove awards;
/// issued-badge recipient acceptance).
library;

export 'src/badge_account_state_closed_exception.dart';
export 'src/badge_account_unavailable_exception.dart';
export 'src/badge_coordinate.dart';
export 'src/badge_definition_draft.dart';
export 'src/badge_dismissal_sync.dart' show BadgeAccountStateFactory;
export 'src/badge_read_incomplete_exception.dart';
export 'src/badge_repository.dart';
export 'src/badge_write_refused_exception.dart';
export 'src/indexed_badge_discovery.dart';
export 'src/nip58_badge_models.dart';
export 'src/nip58_badge_parser.dart';
