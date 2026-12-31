// ABOUTME: The effect mixes Divine publishes without an app release (#12855),
// ABOUTME: as styles that go on a video like the ready-made ones of the app.

import 'package:effect_catalog_repository/effect_catalog_repository.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/effect_setting.dart';
import 'package:openvine/models/video_editor/effect_settings_catalog.dart';
import 'package:openvine/models/video_editor/effect_style.dart';
import 'package:openvine/models/video_editor/ready_made_effect_style.dart';
import 'package:openvine/models/video_editor/remote_look.dart';
import 'package:pro_video_editor/pro_video_editor.dart' show VideoEffectType;

/// The name a mix of the catalog calls [type] by.
///
/// Never change one: a published mix that names it would vanish from every
/// app with the new name. `tools/catalog_effects.json` lists them for the
/// check a catalog goes through before it is published. A built-in effect has
/// a name of its own here, so pro_video_editor can rename it; a custom one goes
/// by its id, which drafts store as well.
String catalogEffectName(EditorEffectType type) => switch (type.builtIn) {
  null => type.customId!,
  VideoEffectType.glitch => 'glitch',
  VideoEffectType.rgbSplit => 'rgbSplit',
  VideoEffectType.vhs => 'vhs',
  VideoEffectType.tvStatic => 'tvStatic',
  VideoEffectType.oldFilm => 'oldFilm',
  VideoEffectType.pixelate => 'pixelate',
  VideoEffectType.pixelPulse => 'pixelPulse',
  VideoEffectType.strobe => 'strobe',
  VideoEffectType.negativeFlash => 'negativeFlash',
  VideoEffectType.vignette => 'vignette',
  VideoEffectType.blockGlitch => 'blockGlitch',
  VideoEffectType.filmGrain => 'filmGrain',
  VideoEffectType.signalInterference => 'signalInterference',
  VideoEffectType.crt => 'crt',
  VideoEffectType.shake => 'shake',
  VideoEffectType.zoomPulse => 'zoomPulse',
  VideoEffectType.mirror => 'mirror',
  VideoEffectType.kaleidoscope => 'kaleidoscope',
  VideoEffectType.splitScreen => 'splitScreen',
  VideoEffectType.wave => 'wave',
  VideoEffectType.glow => 'glow',
};

/// Whether a mix can have [type]. The emoji rain draws nothing without the
/// picture of an emoji, and a mix only says how strong an effect is.
bool fitsInMix(EditorEffectType type) =>
    !effectSettingsOf(type).any((setting) => setting is EffectEmojiSetting);

final Map<String, EditorEffectType> _typesByName = {
  for (final type in EditorEffectType.values)
    if (fitsInMix(type)) catalogEffectName(type): type,
};

/// The effects of [mix], to put on a video, or `null` when this build cannot
/// show all of them: it does not have one, one does not fit in a mix, or one is
/// a look [catalog] does not offer any more.
EffectStyle? effectStyleOfMix(CatalogMix mix, EffectCatalog catalog) {
  final effects = <ReadyMadeEffect>[];
  final blocked = catalog.blockedLooks;
  for (final CatalogMixEffect(:name, :strength) in mix.effects) {
    if (blocked.contains(name)) return null;
    final look = catalog.lookById(name);
    if (look != null && look.state != CatalogEntryState.listed) return null;
    final type = look != null
        ? EditorEffectType.custom(look.id)
        : _typesByName[name];
    if (type == null) return null;
    effects.add((
      type: type,
      intensity: strength,
      remoteLook: look == null ? null : RemoteLook.of(look),
    ));
  }
  return readyMadeEffectStyle(mix.id, effects);
}
