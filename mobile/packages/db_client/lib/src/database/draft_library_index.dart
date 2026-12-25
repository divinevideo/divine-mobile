// ABOUTME: The index behind the Library's drafts list, and the SQL it shares
// ABOUTME: with the query that reads it.

/// The render version a draft's payload records, or 0 when it has none.
const draftRenderVersionSql =
    r"CASE WHEN json_type(data, '$.finalRenderVersion') = 'integer' "
    r"THEN json_extract(data, '$.finalRenderVersion') ELSE 0 END";

/// Whether a draft's payload holds a time to post at.
const draftHasPostTimeSql = r"json_extract(data, '$.scheduledAt') IS NOT NULL";

/// The name of the series a draft was put into, if any.
const draftSeriesNameSql =
    r"CAST(coalesce(json_extract(data, '$.series.name'), "
    r"json_extract(data, '$.series.newName')) AS TEXT)";

/// The draft a publishing copy was made from, if any.
const draftSourceIdSql = r"json_extract(data, '$.sourceDraftId')";

/// Whether nothing in a draft's payload rules out adding it to a series.
const draftPayloadAllowsSeriesSql =
    r"(json_extract(data, '$.series') IS NULL "
    r"AND json_extract(data, '$.videoReplyContext') IS NULL "
    r"AND json_extract(data, '$.collabRoomId') IS NULL "
    'AND $draftSourceIdSql IS NULL '
    r"AND json_extract(data, '$.publishedVideoEvent') IS NULL)";

/// Holds everything the drafts list shows.
///
/// A draft's payload carries its whole editor history, up to several megabytes,
/// and SQLite reads it in full to answer anything about it, even who owns the
/// draft: `owner_pubkey` is stored behind it. This index answers the list on
/// its own, so its expressions have to stay the ones the query uses; that is
/// why both take them from here.
const createDraftLibraryIndexSql =
    'CREATE INDEX IF NOT EXISTS idx_draft_library '
    'ON drafts (last_modified DESC, owner_pubkey, id, title, publish_status, '
    'custom_thumbnail_path, rendered_file_path, rendered_thumbnail_path, '
    '$draftRenderVersionSql, $draftHasPostTimeSql, $draftSeriesNameSql, '
    '$draftSourceIdSql, $draftPayloadAllowsSeriesSql) '
    'WHERE json_valid(data)';
