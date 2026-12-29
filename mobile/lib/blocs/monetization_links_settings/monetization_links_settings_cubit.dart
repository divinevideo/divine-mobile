// ABOUTME: Screen-scoped Cubit for profile monetization links settings.
// ABOUTME: Owns validation, changed-provider detection, save lifecycle, and analytics.

import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:openvine/blocs/monetization_links_settings/monetization_links_settings_state.dart';
import 'package:profile_repository/profile_repository.dart';
import 'package:unified_logger/unified_logger.dart';

typedef MonetizationAnalyticsSink = void Function(MonetizationLink link);

typedef MonetizationProfileSaved = FutureOr<void> Function(UserProfile profile);

class MonetizationLinksSettingsCubit
    extends Cubit<MonetizationLinksSettingsState> {
  MonetizationLinksSettingsCubit({
    required ProfileRepository? repository,
    required String? pubkey,
    required List<MonetizationLinkProvider> visibleProviders,
    required MonetizationAnalyticsSink trackConfiguredLink,
    required MonetizationProfileSaved onProfileSaved,
  }) : _pubkey = pubkey,
       _repository = repository,
       _trackConfiguredLink = trackConfiguredLink,
       _onProfileSaved = onProfileSaved,
       super(
         MonetizationLinksSettingsState(
           currentProfile: null,
           visibleProviders: visibleProviders,
         ),
       );

  final String? _pubkey;
  final ProfileRepository? _repository;
  final MonetizationAnalyticsSink _trackConfiguredLink;
  final MonetizationProfileSaved _onProfileSaved;

  /// Loads through the read a settings-only save seeds from: a strict raw
  /// Kind 0, never a cached REST projection that may omit visible and hidden
  /// support links. A state that save would wait in fails the load, so the
  /// form never offers a save that cannot go out yet.
  Future<void> load() async {
    if (isClosed || state.isLoading || state.isReady) return;
    final repository = _repository;
    final pubkey = _pubkey;
    if (repository == null || pubkey == null) return;
    emit(
      state.copyWith(loadStatus: MonetizationLinksSettingsLoadStatus.loading),
    );
    try {
      final read = await repository.readProfileForSettingsSave(
        pubkey: pubkey,
      );
      if (isClosed) return;
      final profile = read.profile;
      if (profile == null || !read.conclusive || profile.pubkey != pubkey) {
        final reason = !read.conclusive
            ? 'the read was inconclusive'
            : profile == null
            ? 'the account has none'
            : 'the answer belonged to another account';
        Log.warning(
          'Could not read the kind 0 for ${pubkeyForLogs(pubkey)}: $reason',
          name: 'MonetizationLinksSettingsCubit',
          category: LogCategory.system,
        );
        emit(
          state.copyWith(
            loadStatus: MonetizationLinksSettingsLoadStatus.failure,
          ),
        );
        return;
      }
      emit(
        _stateFromProfile(
          currentProfile: profile,
          visibleProviders: state.visibleProviders,
        ),
      );
    } on ProfileRelaysUnansweredException catch (error, stackTrace) {
      if (isClosed) return;
      addError(error, stackTrace);
      emit(
        state.copyWith(
          loadStatus: MonetizationLinksSettingsLoadStatus.failure,
          unansweredRelays: error.relays,
        ),
      );
    } catch (error, stackTrace) {
      if (isClosed) return;
      addError(error, stackTrace);
      emit(
        state.copyWith(
          loadStatus: MonetizationLinksSettingsLoadStatus.failure,
        ),
      );
    }
  }

  void setEnabled(MonetizationLinkProvider provider, bool value) {
    if (isClosed || !state.canEdit) return;
    emit(
      state.copyWith(
        enabled: {...state.enabled, provider: value},
        errors: _withoutProvider(state.errors, provider),
        status: MonetizationLinksSettingsSaveStatus.idle,
        clearFailure: true,
        clearSavedProfile: true,
      ),
    );
  }

  void setValue(MonetizationLinkProvider provider, String value) {
    if (isClosed || !state.canEdit) return;
    emit(
      state.copyWith(
        values: {...state.values, provider: value},
        errors: _withoutProvider(state.errors, provider),
        status: MonetizationLinksSettingsSaveStatus.idle,
        clearFailure: true,
        clearSavedProfile: true,
      ),
    );
  }

  Future<void> save() async {
    final currentProfile = state.currentProfile;
    final repository = _repository;
    if (isClosed ||
        !state.canSave ||
        currentProfile == null ||
        repository == null) {
      return;
    }

    final visibleLinks = <MonetizationLink>[];
    final errors =
        <MonetizationLinkProvider, MonetizationLinkInputInvalidReason>{};

    for (final provider in state.visibleProviders) {
      final input = state.valueFor(provider);
      if (!state.isEnabled(provider)) continue;
      final result = normalizeMonetizationLinkInput(
        provider: provider,
        input: input,
        enabled: true,
      );
      switch (result) {
        case MonetizationLinkInputValid(:final link):
          visibleLinks.add(link);
        case MonetizationLinkInputInvalid(:final reason):
          errors[provider] = reason;
      }
    }

    if (errors.isNotEmpty) {
      emit(
        state.copyWith(
          errors: errors,
          status: MonetizationLinksSettingsSaveStatus.idle,
          clearFailure: true,
          clearSavedProfile: true,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        status: MonetizationLinksSettingsSaveStatus.saving,
        errors: const {},
        clearFailure: true,
        clearSavedProfile: true,
      ),
    );

    // The screen speaks only for the providers the user changed. Every other
    // link, and the fields this screen does not edit, are taken from the
    // profile as it is when the save goes out, not as it was when it opened.
    final changedProviders = _changedProviders(currentProfile);
    final links = [
      for (final link in visibleLinks)
        if (changedProviders.contains(link.provider)) link,
    ];

    try {
      Log.info(
        'Saving monetization links: changed=${changedProviders.length}',
        name: 'MonetizationLinksSettingsCubit',
        category: LogCategory.system,
      );
      final saved = await repository.saveProfileEvent(
        displayName: currentProfile.displayName ?? currentProfile.name ?? '',
        about: currentProfile.about,
        website: currentProfile.website,
        picture: currentProfile.picture,
        banner: currentProfile.banner,
        currentProfile: currentProfile,
        monetizationLinks: links,
        replacedMonetizationProviders: changedProviders,
        useLatestProfileFields: true,
      );
      if (isClosed) return;
      await _onProfileSaved(saved);
      if (isClosed) return;
      Log.info(
        'Saved monetization links: count=${saved.enabledMonetizationLinks.length}',
        name: 'MonetizationLinksSettingsCubit',
        category: LogCategory.system,
      );
      // Report what this save published, not the screen's copy: a link another
      // device removed while the screen was open is not on the saved profile.
      final publishedShownLinks = [
        for (final link in saved.enabledMonetizationLinks)
          if (state.visibleProviders.contains(link.provider)) link,
      ];
      publishedShownLinks.forEach(_trackConfiguredLink);
      emit(
        _stateFromProfile(
          currentProfile: saved,
          visibleProviders: state.visibleProviders,
        ).copyWith(
          status: MonetizationLinksSettingsSaveStatus.success,
          savedProfile: saved,
          savedVisibleLinks: publishedShownLinks,
          clearFailure: true,
        ),
      );
    } on NoRelaysConnectedException catch (error, stackTrace) {
      _emitFailure(
        error,
        stackTrace,
        MonetizationLinksSettingsSaveFailure.noRelays,
      );
    } on ProfileRelaysUnansweredException catch (error, stackTrace) {
      _emitFailure(
        error,
        stackTrace,
        MonetizationLinksSettingsSaveFailure.relaysUnanswered,
        unansweredRelays: error.relays,
      );
    } on ProfilePublishFailedException catch (error, stackTrace) {
      _emitFailure(
        error,
        stackTrace,
        MonetizationLinksSettingsSaveFailure.publishFailed,
      );
    }
  }

  /// The shown providers the user turned on or off, or changed the link of
  /// while it is on, compared with the last profile loaded or saved here.
  ///
  /// A value typed into a provider that stays off publishes nothing, so it
  /// does not make that provider the screen's to replace.
  Set<MonetizationLinkProvider> _changedProviders(UserProfile opened) {
    final openedLinks = {
      for (final link in opened.monetizationLinks) link.provider: link,
    };
    return {
      for (final provider in state.visibleProviders)
        if (_isChanged(provider, openedLinks[provider])) provider,
    };
  }

  bool _isChanged(MonetizationLinkProvider provider, MonetizationLink? opened) {
    final enabled = state.isEnabled(provider);
    if (enabled != (opened?.enabled ?? false)) return true;
    return enabled && state.valueFor(provider) != (opened?.url ?? '');
  }

  void _emitFailure(
    Object error,
    StackTrace stackTrace,
    MonetizationLinksSettingsSaveFailure failure, {
    UnansweredProfileRelays? unansweredRelays,
  }) {
    if (isClosed) return;
    addError(error, stackTrace);
    emit(
      state.copyWith(
        status: MonetizationLinksSettingsSaveStatus.failure,
        failure: failure,
        clearSavedProfile: true,
        unansweredRelays: unansweredRelays,
      ),
    );
  }

  static MonetizationLinksSettingsState _stateFromProfile({
    required UserProfile? currentProfile,
    required List<MonetizationLinkProvider> visibleProviders,
  }) {
    final byProvider = {
      for (final link
          in currentProfile?.monetizationLinks ?? const <MonetizationLink>[])
        link.provider: link,
    };
    return MonetizationLinksSettingsState(
      currentProfile: currentProfile,
      visibleProviders: visibleProviders,
      loadStatus: MonetizationLinksSettingsLoadStatus.ready,
      values: {
        for (final provider in MonetizationLinkProvider.values)
          provider: byProvider[provider]?.url ?? '',
      },
      enabled: {
        for (final provider in MonetizationLinkProvider.values)
          provider: byProvider[provider]?.enabled ?? false,
      },
    );
  }

  static Map<MonetizationLinkProvider, MonetizationLinkInputInvalidReason>
  _withoutProvider(
    Map<MonetizationLinkProvider, MonetizationLinkInputInvalidReason> errors,
    MonetizationLinkProvider provider,
  ) {
    if (!errors.containsKey(provider)) return errors;
    return {...errors}..remove(provider);
  }
}
