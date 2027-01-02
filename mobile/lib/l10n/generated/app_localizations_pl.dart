// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Polish (`pl`).
class AppLocalizationsPl extends AppLocalizations {
  AppLocalizationsPl([String locale = 'pl']) : super(locale);

  @override
  String get creationPromptMorning =>
      'Your morning in six seconds. Film the window, your mug, then the first sip.';

  @override
  String get creationPromptMagic =>
      'A six-second magic trick. Show a coin, cover it, then reveal an empty hand.';

  @override
  String get creationPromptTry => 'Try it';

  @override
  String get creationDraftTomorrow => 'Remind me in Home tomorrow';

  @override
  String get creationDraftCancel => 'Cancel draft reminder';

  @override
  String get creationDraftSaved => 'Look for your draft in Home tomorrow.';

  @override
  String get creationDraftFailed =>
      'Couldn’t update the reminder. Please try again.';

  @override
  String get creationDraftResume => 'Finish your draft?';

  @override
  String get homeNewCreator => 'Nowy twórca';

  @override
  String get crosspostingUnavailable =>
      'Crossposting is unavailable right now.';

  @override
  String crosspostYouTubeChannel(String channel) {
    return 'Choose who can see this video on $channel';
  }

  @override
  String get crosspostPrivate => 'Private';

  @override
  String get crosspostUnlisted => 'Unlisted';

  @override
  String get crosspostPublic => 'Public';

  @override
  String get crosspostAudienceMismatch =>
      'This upload may use an earlier audience. Check visibility in YouTube before sharing.';

  @override
  String get crosspostReviewAgain =>
      'Your account or sharing options changed. Open Crosspost again to review them.';

  @override
  String get crosspostUnknownResult =>
      'Check your account before trying again. This video may already be posted.';

  @override
  String get crosspostProviderBilling =>
      'Posting is paused until Divine resolves a billing issue.';

  @override
  String get tiktokReview => 'Review TikTok post';

  @override
  String get tiktokPreviewError =>
      'Couldn’t load this video and TikTok account. Check your connection and video eligibility, then try again later.';

  @override
  String get tiktokCaption => 'Caption';

  @override
  String get tiktokVisibility => 'Who can view this video?';

  @override
  String get tiktokEveryone => 'Everyone';

  @override
  String get tiktokFriends => 'Friends';

  @override
  String get tiktokFollowers => 'Followers';

  @override
  String get tiktokOnlyMe => 'Only me';

  @override
  String get tiktokComments => 'Allow comments';

  @override
  String get tiktokDuet => 'Allow Duet';

  @override
  String get tiktokStitch => 'Allow Stitch';

  @override
  String get tiktokCommercial => 'Disclose commercial content';

  @override
  String get tiktokDisclosure =>
      'Choose whether you’re promoting your own brand, another brand, or both.';

  @override
  String get tiktokOwnBrand => 'Your brand';

  @override
  String get tiktokOtherBrand => 'Branded content';

  @override
  String get tiktokPromotion =>
      'Your video will be labeled “Promotional content”.';

  @override
  String get tiktokPartnership =>
      'Your video will be labeled “Paid partnership”. Choose Everyone or Friends.';

  @override
  String get tiktokBrandedVisibility =>
      'Branded content can only be shared with Everyone or Friends.';

  @override
  String get tiktokProcessing =>
      'Posting started. TikTok may take a few minutes to process your video and show it on your profile.';

  @override
  String get tiktokMusic => 'Music Usage Confirmation';

  @override
  String get tiktokPolicy => 'Branded Content Policy';

  @override
  String get tiktokAgree =>
      'By posting, I agree to TikTok’s Music Usage Confirmation.';

  @override
  String get tiktokAgreeBranded =>
      'By posting, I agree to TikTok’s Branded Content Policy and Music Usage Confirmation.';

  @override
  String get tiktokSave => 'Save caption on this device';

  @override
  String get tiktokDiscard => 'Discard saved caption';

  @override
  String get tiktokSaved =>
      'Caption saved. Review your settings again before posting.';

  @override
  String get tiktokPost => 'Post to TikTok';

  @override
  String get tiktokPostOthers => 'Post to all selected accounts';

  @override
  String dmNotificationSwitchAccountPrompt(String account) {
    return 'Przełączyć się na konto $account, aby otworzyć tę wiadomość?';
  }

  @override
  String get notificationSettingsDirectMessages => 'Wiadomości prywatne';

  @override
  String get notificationSettingsDirectMessagesSubtitle =>
      'Pokazuj powiadomienie bez nazwy nadawcy i treści wiadomości.';

  @override
  String get dmNotificationMessageUnavailable =>
      'Ta wiadomość jest niedostępna.';

  @override
  String get devOptionsClipRecovery => 'Odzyskiwanie klipów';

  @override
  String get devOptionsClipRecoveryDescription =>
      'Znajduje nagrania zapisane na innym koncie oraz pliki wideo, do których nie odwołuje się już żaden wpis.';

  @override
  String get devOptionsClipRecoveryScan => 'Skanuj';

  @override
  String get devOptionsClipRecoveryFailure =>
      'Odzyskiwanie klipów nie udało się';

  @override
  String devOptionsClipRecoveryVisible(int clips, int drafts) {
    String _temp0 = intl.Intl.pluralLogic(
      clips,
      locale: localeName,
      other: '$clips klipów',
      few: '$clips klipy',
      one: '$clips klip',
    );
    String _temp1 = intl.Intl.pluralLogic(
      drafts,
      locale: localeName,
      other: '$drafts wersji roboczych',
      few: '$drafts wersje robocze',
      one: '$drafts wersja robocza',
    );
    return 'Widoczne teraz: $_temp0, $_temp1';
  }

  @override
  String get devOptionsClipRecoveryOtherAccounts => 'Ukryte na innych kontach';

  @override
  String devOptionsClipRecoveryCounts(int clips, int drafts) {
    String _temp0 = intl.Intl.pluralLogic(
      clips,
      locale: localeName,
      other: '$clips klipów',
      few: '$clips klipy',
      one: '$clips klip',
    );
    String _temp1 = intl.Intl.pluralLogic(
      drafts,
      locale: localeName,
      other: '$drafts wersji roboczych',
      few: '$drafts wersje robocze',
      one: '$drafts wersja robocza',
    );
    return '$_temp0, $_temp1';
  }

  @override
  String get devOptionsClipRecoveryClaim => 'Przenieś na to konto';

  @override
  String devOptionsClipRecoveryOrphanFiles(int count, String size) {
    return 'Pliki bez odwołań: $count ($size)';
  }

  @override
  String get devOptionsClipRecoveryImport => 'Odtwórz w bibliotece';

  @override
  String get devOptionsClipRecoveryEmpty => 'Nie ma czego odzyskiwać';

  @override
  String devOptionsClipRecoveryRecovered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Odzyskano $count klipów',
      few: 'Odzyskano $count klipy',
      one: 'Odzyskano $count klip',
    );
    return '$_temp0';
  }

  @override
  String get devOptionsClipRecoveryCopied => 'Skopiowano raport odzyskiwania';

  @override
  String get devOptionsStorageFootprint => 'Zajętość pamięci';

  @override
  String get devOptionsStorageFootprintDescription =>
      'Każdy katalog, do którego zapisuje aplikacja. Czyszczenie pamięci podręcznej zwalnia tylko część.';

  @override
  String get devOptionsStorageFootprintMeasure => 'Zmierz';

  @override
  String devOptionsStorageFootprintTotal(String size) {
    return 'Łącznie: $size';
  }

  @override
  String get devOptionsStorageFootprintCopied => 'Skopiowano raport pamięci';

  @override
  String get devOptionsStorageFootprintFailure =>
      'Nie udało się zmierzyć pamięci';

  @override
  String get feedTuningMoreLabel => 'Więcej takich';

  @override
  String get feedTuningLessLabel => 'Mniej takich';

  @override
  String get feedTuningUndo => 'Cofnij';

  @override
  String get dmMessageBubbleVideoReplyHint => 'Otwórz przywołane wideo';

  @override
  String get appTitle => 'Divine';

  @override
  String get settingsTitle => 'Ustawienia';

  @override
  String get settingsSecureAccount => 'Zabezpiecz konto';

  @override
  String get settingsSessionExpired => 'Sesja wygasła';

  @override
  String get settingsSessionExpiredSubtitle =>
      'Zaloguj się ponownie, żeby odzyskać pełny dostęp';

  @override
  String get settingsAccountRestoreFailed => 'Nie udało się przywrócić konta';

  @override
  String get settingsAccountRestoreFailedSwitchMessage =>
      'Nie udało nam się odblokować tego konta na tym urządzeniu. Ponowne zalogowanie się do niego oznacza wylogowanie z konta, na którym jesteś teraz.';

  @override
  String get settingsCreatorAnalytics => 'Statystyki twórcy';

  @override
  String get settingsSupportCenter => 'Centrum pomocy';

  @override
  String get settingsNotifications => 'Powiadomienia';

  @override
  String get settingsBlueskyPublishing => 'Publikowanie na Bluesky';

  @override
  String get settingsBlueskyPublishingSubtitle =>
      'Zarządzaj crosspostingiem na Bluesky';

  @override
  String get settingsNostrSettings => 'Ustawienia Nostr';

  @override
  String get settingsIntegratedApps => 'Zintegrowane aplikacje';

  @override
  String get settingsIntegratedAppsSubtitle =>
      'Zatwierdzone aplikacje innych firm działające wewnątrz Divine';

  @override
  String get settingsExperimentalFeatures => 'Funkcje eksperymentalne';

  @override
  String get settingsExperimentalFeaturesSubtitle =>
      'Nowinki, które mogą czkać—wypróbuj je, jeśli jesteś ciekawski.';

  @override
  String get settingsLegal => 'Informacje prawne';

  @override
  String get settingsIntegrationPermissions => 'Uprawnienia integracji';

  @override
  String get settingsIntegrationPermissionsSubtitle =>
      'Przejrzyj i cofnij zapamiętane zgody na integracje';

  @override
  String settingsVersion(String version) {
    return 'Wersja $version';
  }

  @override
  String get settingsVersionEmpty => 'Wersja';

  @override
  String get settingsDeveloperModeAlreadyEnabled =>
      'Tryb dewelopera jest już włączony';

  @override
  String get settingsDeveloperModeEnabled => 'Tryb dewelopera włączony!';

  @override
  String settingsDeveloperModeTapsRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Jeszcze $count dotknięcia, żeby włączyć tryb dewelopera',
      many: 'Jeszcze $count dotknięć, żeby włączyć tryb dewelopera',
      few: 'Jeszcze $count dotknięcia, żeby włączyć tryb dewelopera',
      one: 'Jeszcze 1 dotknięcie, żeby włączyć tryb dewelopera',
    );
    return '$_temp0';
  }

  @override
  String get settingsShareDivine => 'Udostępnij Divine znajomym';

  @override
  String get settingsSwitchAccount => 'Przełącz konto';

  @override
  String get settingsAddAnotherAccount => 'Dodaj kolejne konto';

  @override
  String get settingsAccountSwitchFailed =>
      'Nie udało się przełączyć kont. Spróbuj ponownie.';

  @override
  String get settingsUnsavedDraftsTitle => 'Niezapisane wersje robocze';

  @override
  String get settingsUploadInProgressTitle => 'Trwa przesyłanie';

  @override
  String settingsUploadInProgressMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'filmu',
      many: 'filmów',
      few: 'filmy',
      one: 'film',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'filmy zostaną zapisane jako szkice',
      one: 'film zostanie zapisany jako szkic',
    );
    return 'Masz jeszcze $count $_temp0 w trakcie przesyłania. Zmiana konta przerwie przesyłanie — $_temp1 na tym koncie.';
  }

  @override
  String settingsUnsavedDraftsMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'wersji roboczych',
      one: 'wersji roboczej',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'je',
      one: 'ją',
    );
    return 'Masz $count niezapisanych $_temp0. Przełączenie kont zachowa $_temp1, ale możesz chcieć je najpierw opublikować lub przejrzeć.';
  }

  @override
  String get settingsCancel => 'Anuluj';

  @override
  String get settingsSwitchAnyway => 'Przełącz mimo to';

  @override
  String get settingsSessionExpiredSwitchMessage =>
      'Sesja tego konta wygasła. Ponowne zalogowanie się do niego oznacza wylogowanie z konta, na którym jesteś teraz.';

  @override
  String get settingsAppVersionLabel => 'Wersja aplikacji';

  @override
  String get settingsAppLanguage => 'Język aplikacji';

  @override
  String settingsAppLanguageDeviceDefault(String language) {
    return '$language (domyślny język urządzenia)';
  }

  @override
  String get settingsAppLanguageTitle => 'Język aplikacji';

  @override
  String get settingsAppLanguageDescription =>
      'Wybierz język interfejsu aplikacji';

  @override
  String get settingsAppLanguageUseDeviceLanguage => 'Użyj języka urządzenia';

  @override
  String get settingsGeneralTitle => 'Ustawienia ogólne';

  @override
  String get settingsContentSafetyTitle => 'Treści i bezpieczeństwo';

  @override
  String get settingsPrivacySubtitle =>
      'Wybierz, jakie dane o użyciu udostępniasz';

  @override
  String get privacySettingsAnalyticsSection => 'Statystyki';

  @override
  String get privacySettingsShareUsage => 'Udostępniaj dane o użyciu';

  @override
  String get privacySettingsShareUsageSubtitle =>
      'Pomaga nam zobaczyć, z czego ludzie naprawdę korzystają. Po wyłączeniu dane czekające na tym urządzeniu zostaną usunięte. Raporty o awariach są nadal wysyłane, żebyśmy mogli naprawiać błędy.';

  @override
  String get privacySettingsSaveFailed =>
      'Nie udało się tego zapisać. Dane o użytkowaniu na razie pozostają wyłączone.';

  @override
  String get privacySettingsMessagesSection => 'Wiadomości';

  @override
  String get privacySettingsTypingIndicators => 'Wskaźniki pisania';

  @override
  String get privacySettingsTypingIndicatorsSubtitle =>
      'Zobacz, kiedy ktoś do Ciebie pisze. Gdy aktualizacja pozwoli Divine to udostępniać, inni też zobaczą, kiedy Ty piszesz.';

  @override
  String get privacySettingsTypingSaveFailed =>
      'Nie udało się tego zapisać. Wskaźniki pisania zostają bez zmian.';

  @override
  String get generalSettingsSectionIntegrations => 'Integracje';

  @override
  String get generalSettingsSectionViewing => 'Oglądanie';

  @override
  String get generalSettingsSectionCreating => 'Tworzenie';

  @override
  String get generalSettingsSectionApp => 'Aplikacja';

  @override
  String get appearanceSettingsTitle => 'Wygląd';

  @override
  String get appearanceSettingsSubtitle =>
      'Wybierz, jak Divine ma wyglądać na tym urządzeniu';

  @override
  String get appearanceSettingsSystem => 'Domyślne systemu';

  @override
  String get appearanceSettingsLight => 'Jasny';

  @override
  String get appearanceSettingsDark => 'Ciemny';

  @override
  String get appearanceSettingsTextSize => 'Rozmiar tekstu';

  @override
  String get appearanceSettingsTextSizeSystemSubtitle =>
      'Taki sam jak rozmiar tekstu ustawiony na urządzeniu';

  @override
  String get appearanceSettingsTextSizeSmall => 'Mały';

  @override
  String get appearanceSettingsTextSizeMedium => 'Średni';

  @override
  String get appearanceSettingsTextSizeLarge => 'Duży';

  @override
  String get appearanceSettingsTextSizeExtraLarge => 'Bardzo duży';

  @override
  String get generalSettingsClosedCaptions => 'Napisy';

  @override
  String get generalSettingsClosedCaptionsSubtitle =>
      'Pokazuj napisy, gdy filmy je zawierają';

  @override
  String get generalSettingsVideoShapeSquareOnly => 'Tylko kwadratowe filmy';

  @override
  String get generalSettingsVideoShapeSquareOnlySubtitle =>
      'Trzymaj feedy w klasycznym kwadratowym formacie';

  @override
  String videoOverlayTotalLoops(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'pętli',
      many: 'pętli',
      few: 'pętle',
      one: 'pętla',
    );
    return '$compactCount $_temp0 wszech czasów';
  }

  @override
  String videoOverlayTotalLoopsScope(String compactCount) {
    return '$compactCount wszech czasów';
  }

  @override
  String get generalSettingsShowTotalLoops => 'Pokaż łączną liczbę pętli';

  @override
  String get generalSettingsShowTotalLoopsSubtitle =>
      'Liczba pętli we wszystkich filmach osoby, która je tworzy';

  @override
  String get generalSettingsShowVideoLoops => 'Pokaż pętle filmu';

  @override
  String get generalSettingsShowVideoLoopsSubtitle =>
      'Ile razy powtórzył się film, który oglądasz';

  @override
  String get generalSettingsShowPublishedDate => 'Pokaż datę publikacji';

  @override
  String get generalSettingsShowPublishedDateSubtitle =>
      'Kiedy opublikowano film, który oglądasz';

  @override
  String get contentPreferencesTitle => 'Preferencje treści';

  @override
  String get contentPreferencesContentFilters => 'Filtry treści';

  @override
  String get contentPreferencesContentFiltersSubtitle =>
      'Zarządzaj filtrami ostrzeżeń o treściach';

  @override
  String get contentPreferencesContentLanguage => 'Język treści';

  @override
  String contentPreferencesContentLanguageDeviceDefault(String language) {
    return '$language (domyślny język urządzenia)';
  }

  @override
  String get contentPreferencesTagYourVideos =>
      'Oznaczaj swoje filmy językiem, żeby widzowie mogli filtrować treści.';

  @override
  String get contentPreferencesUseDeviceLanguage =>
      'Użyj języka urządzenia (domyślnie)';

  @override
  String get contentPreferencesSubtitleLanguage => 'Subtitle language';

  @override
  String get contentPreferencesSubtitleLanguageFollowApp =>
      'Same as app language';

  @override
  String get contentPreferencesSubtitleKeepOriginal =>
      'Keep these in the original';

  @override
  String get contentPreferencesSubtitleKeepOriginalNone => 'None';

  @override
  String get contentPreferencesAudioSharing =>
      'Udostępniaj moje audio do ponownego użycia';

  @override
  String get contentPreferencesAudioSharingSubtitle =>
      'Gdy włączone, inni mogą używać dźwięku z twoich filmów';

  @override
  String get contentPreferencesMusicMode => 'Tryb muzyczny';

  @override
  String get contentPreferencesMusicModeSubtitle =>
      'Wyłącza redukcję szumów, która spłaszcza instrumenty. Lepiej dla muzyki, gorzej dla głosu.';

  @override
  String get contentPreferencesAccountLabels => 'Etykiety konta';

  @override
  String get contentPreferencesAccountLabelsEmpty => 'Oznacz swoje treści';

  @override
  String get contentPreferencesAccountContentLabels => 'Etykiety treści konta';

  @override
  String get contentPreferencesClearAll => 'Wyczyść wszystko';

  @override
  String get contentPreferencesSelectAllThatApply =>
      'Zaznacz wszystkie pasujące do twojego konta';

  @override
  String get contentPreferencesDoneNoLabels => 'Gotowe (bez etykiet)';

  @override
  String contentPreferencesDoneCount(int count) {
    return 'Gotowe (wybrano $count)';
  }

  @override
  String get contentFiltersAdultContent => 'Treści dla dorosłych';

  @override
  String get contentFiltersViolenceGore => 'PRZEMOC I DRASTYCZNE SCENY';

  @override
  String get contentFiltersSubstances => 'Substancje';

  @override
  String get contentFiltersOther => 'Inne';

  @override
  String get contentFiltersShow => 'Pokazuj';

  @override
  String get contentFiltersWarn => 'Ostrzegaj';

  @override
  String get contentFiltersFilterOut => 'Filtruj';

  @override
  String get contentFiltersShowDescription => 'Odtwarza się normalnie';

  @override
  String get contentFiltersWarnDescription => 'Najpierw zapyta';

  @override
  String get contentFiltersFilterOutDescription => 'Nigdy się nie pojawia';

  @override
  String get contentFiltersAgeGateTitle =>
      'Potwierdź, że masz co najmniej 18 lat';

  @override
  String get contentFiltersAgeGateBody =>
      'To odblokuje filtry oznaczone kłódką.';

  @override
  String contentFiltersAgeGateOpenSettings(String settingsPage) {
    return 'Otwórz: $settingsPage';
  }

  @override
  String get profileBlockedAccountNotAvailable => 'To konto jest niedostępne';

  @override
  String get profileInvalidId => 'Nieprawidłowy ID profilu';

  @override
  String profileShareSubject(String displayName) {
    return '$displayName na Divine';
  }

  @override
  String get profileShareFailed =>
      'Nie udało się udostępnić profilu. Spróbuj ponownie.';

  @override
  String get profileShowLessForYou =>
      'Pokazuj mniej filmów z tego konta w sekcji Dla ciebie';

  @override
  String get profileRestoreForYou => 'Przywróć to konto w sekcji Dla ciebie';

  @override
  String get profileCopyPublicKey => 'Skopiuj klucz publiczny (npub)';

  @override
  String get profileGetEmbedCode => 'Pobierz kod do osadzenia';

  @override
  String get profilePublicKeyCopied => 'Klucz publiczny skopiowany do schowka';

  @override
  String get profileEmbedCodeCopied => 'Kod do osadzenia skopiowany do schowka';

  @override
  String get profileMoreTooltip => 'Więcej';

  @override
  String get profileMoreSemanticLabel => 'Więcej opcji';

  @override
  String get profileAvatarLightboxBarrierLabel => 'Zamknij awatar';

  @override
  String get profileAvatarLightboxCloseSemanticLabel =>
      'Zamknij podgląd awatara';

  @override
  String get profileFollowingLabel => 'Obserwujesz';

  @override
  String get profileFollowLabel => 'Obserwuj';

  @override
  String get profileBlockedLabel => 'Zablokowany';

  @override
  String get profileFollowersLabel => 'Obserwujących';

  @override
  String get profileFollowingStatLabel => 'Obserwowanych';

  @override
  String get profileVideosLabel => 'Filmy';

  @override
  String get profileCollabsLabel => 'Współprace';

  @override
  String get profileLikedLabel => 'Polubione';

  @override
  String get profileRepostsLabel => 'Reposty';

  @override
  String get profileListsLabel => 'Listy';

  @override
  String get profileCommentsLabel => 'Komentarze';

  @override
  String profileCollaboratorInvitePendingHeadline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count zaproszenia dla współtwórców wciąż czeka na wysłanie',
      many: '$count zaproszeń dla współtwórców wciąż czeka na wysłanie',
      few: '$count zaproszenia dla współtwórców wciąż czekają na wysłanie',
      one: '1 zaproszenie dla współtwórcy wciąż czeka na wysłanie',
    );
    return '$_temp0';
  }

  @override
  String get profileCollaboratorInvitePendingDetail =>
      'Zaproszenie zostało w kolejce. Ponów je tutaj.';

  @override
  String profileCollaboratorInvitePendingDetailWithTitle(String title) {
    return 'Dla „$title”. Ponów je tutaj.';
  }

  @override
  String get profileCollaboratorInviteRetryAction => 'Ponów';

  @override
  String get profileCollaboratorInviteRetryingAction => 'Ponawianie';

  @override
  String get profileSaveFailedTitle =>
      'Zmiany w twoim profilu nie zostały wysłane';

  @override
  String get profileSaveFailedDetail =>
      'Zachowaliśmy je. Ponów, aby wysłać je teraz.';

  @override
  String get profileSaveRetryAction => 'Ponów';

  @override
  String get profileSaveRetryingAction => 'Ponawianie';

  @override
  String profileRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Brak odpowiedzi od $relays, więc nie możemy sprawdzić, czy w twoim profilu są nowsze zmiany. Spróbuj ponownie albo usuń te przekaźniki.',
      many:
          'Brak odpowiedzi od $relays, więc nie możemy sprawdzić, czy w twoim profilu są nowsze zmiany. Spróbuj ponownie albo usuń te przekaźniki.',
      few:
          'Brak odpowiedzi od $relays, więc nie możemy sprawdzić, czy w twoim profilu są nowsze zmiany. Spróbuj ponownie albo usuń te przekaźniki.',
      one:
          'Brak odpowiedzi od $relays, więc nie możemy sprawdzić, czy w twoim profilu są nowsze zmiany. Spróbuj ponownie albo usuń ten przekaźnik.',
    );
    return '$_temp0';
  }

  @override
  String get profileDivineRelayUnanswered =>
      'Przekaźnik Divine nie odpowiedział, więc nie możemy sprawdzić, czy w twoim profilu są nowsze zmiany. Spróbuj za chwilę.';

  @override
  String get profileCollaboratorInviteRetryUnavailable =>
      'Ponawianie zaproszenia dla współtwórcy jest teraz niedostępne.';

  @override
  String profileCollaboratorInviteRetryResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count zaproszenia dla współtwórców wciąż czeka na wysłanie.',
      many: '$count zaproszeń dla współtwórców wciąż czeka na wysłanie.',
      few: '$count zaproszenia dla współtwórców wciąż czekają na wysłanie.',
      one: '1 zaproszenie dla współtwórcy wciąż czeka na wysłanie.',
      zero: 'Zaproszenia dla współtwórców wysłane.',
    );
    return '$_temp0';
  }

  @override
  String profileCollaboratorInviteBlockedResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count współtwórcy nie może otrzymywać zaproszeń.',
      many: '$count współtwórców nie może otrzymywać zaproszeń.',
      few: '$count współtwórcy nie mogą otrzymywać zaproszeń.',
      one: '1 współtwórca nie może otrzymywać zaproszeń.',
    );
    return '$_temp0';
  }

  @override
  String profileFollowerCountUsers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count użytkownika',
      many: '$count użytkowników',
      few: '$count użytkowników',
      one: '1 użytkownik',
    );
    return '$_temp0';
  }

  @override
  String profileBlockTitle(String displayName) {
    return 'Zablokować $displayName?';
  }

  @override
  String get profileBlockExplanation => 'Gdy blokujesz użytkownika:';

  @override
  String get profileBlockBulletHidePosts =>
      'Jego posty nie będą pojawiać się w twoich kanałach.';

  @override
  String get profileBlockBulletCantView =>
      'Nie będzie mógł zobaczyć twojego profilu, obserwować cię ani oglądać twoich postów.';

  @override
  String get profileBlockBulletNoNotify =>
      'Nie zostanie powiadomiony o tej zmianie.';

  @override
  String get profileBlockBulletYouCanView =>
      'Wciąż będziesz mógł zobaczyć jego profil.';

  @override
  String profileBlockConfirmButton(String displayName) {
    return 'Zablokuj $displayName';
  }

  @override
  String get profileCancelButton => 'Anuluj';

  @override
  String get profileLearnMore => 'Dowiedz się więcej';

  @override
  String profileUnblockTitle(String displayName) {
    return 'Odblokować $displayName?';
  }

  @override
  String get profileUnblockExplanation => 'Gdy odblokujesz tego użytkownika:';

  @override
  String get profileUnblockBulletShowPosts =>
      'Jego posty pojawią się w twoich kanałach.';

  @override
  String get profileUnblockBulletCanView =>
      'Będzie mógł zobaczyć twój profil, obserwować cię i oglądać twoje posty.';

  @override
  String get profileUnblockBulletNoNotify =>
      'Nie zostanie powiadomiony o tej zmianie.';

  @override
  String get profileLearnMoreAt => 'Dowiedz się więcej na ';

  @override
  String get profileUnblockButton => 'Odblokuj';

  @override
  String profileUnfollowDisplayName(String displayName) {
    return 'Przestań obserwować $displayName';
  }

  @override
  String profileBlockDisplayName(String displayName) {
    return 'Zablokuj $displayName';
  }

  @override
  String profileUnblockDisplayName(String displayName) {
    return 'Odblokuj $displayName';
  }

  @override
  String profileReportDisplayName(String displayName) {
    return 'Zgłoś $displayName';
  }

  @override
  String get profileCardAwardBadge => 'Przyznaj odznakę';

  @override
  String get profileCardUnwatched => 'Nieobejrzane filmy';

  @override
  String profileAwardBadgeDisplayName(String displayName) {
    return 'Przyznaj odznakę użytkownikowi $displayName';
  }

  @override
  String profileAddToListDisplayName(String displayName) {
    return 'Dodaj $displayName do listy';
  }

  @override
  String get profileNoCollabsTitle => 'Brak współprac';

  @override
  String get profileCollabsOwnEmpty =>
      'Filmy, przy których współpracujesz, pojawią się tutaj';

  @override
  String get profileCollabsOtherEmpty =>
      'Filmy, przy których współpracuje, pojawią się tutaj';

  @override
  String get profileErrorLoadingCollabs =>
      'Błąd wczytywania filmów ze współprac';

  @override
  String get profileNoSavedVideosTitle => 'Nic jeszcze nie zapisano';

  @override
  String get profileSavedOwnEmpty =>
      'Dodawaj filmy do zakładek z menu udostępniania, a pojawią się tutaj.';

  @override
  String get profileErrorLoadingSaved => 'Błąd wczytywania zapisanych filmów';

  @override
  String get profileSavedPrivateItemsLocked =>
      'Nie udało się odblokować twoich prywatnych zakładek, więc niektórych może brakować. Przeciągnij w dół, aby spróbować ponownie.';

  @override
  String get profileNoCommentsOwnTitle => 'Brak komentarzy';

  @override
  String get profileNoCommentsOtherTitle => 'Brak komentarzy';

  @override
  String get profileCommentsOwnEmpty =>
      'Twoje komentarze i odpowiedzi pojawią się tutaj';

  @override
  String get profileCommentsOtherEmpty =>
      'Jego komentarze i odpowiedzi pojawią się tutaj';

  @override
  String get profileErrorLoadingComments => 'Błąd wczytywania komentarzy';

  @override
  String get profileVideoRepliesSection => 'Odpowiedzi wideo';

  @override
  String get profileCommentsSection => 'Komentarze';

  @override
  String get profileEditLabel => 'Edytuj';

  @override
  String get profileLibraryLabel => 'Biblioteka';

  @override
  String get profileNoLikedVideosTitle => 'Brak polubionych filmów';

  @override
  String get profileLikedOwnEmpty =>
      'Polubione przez ciebie filmy pojawią się tutaj';

  @override
  String get profileLikedOtherEmpty =>
      'Polubione przez niego filmy pojawią się tutaj';

  @override
  String get profileErrorLoadingLiked => 'Błąd wczytywania polubionych filmów';

  @override
  String get profileNoRepostsTitle => 'Brak repostów';

  @override
  String get profileRepostsOwnEmpty => 'Twoje reposty pojawią się tutaj';

  @override
  String get profileRepostsOtherEmpty => 'Jego reposty pojawią się tutaj';

  @override
  String get profileErrorLoadingReposts =>
      'Błąd wczytywania repostowanych filmów';

  @override
  String get profileNoVideosTitle => 'Brak filmów';

  @override
  String get profileVideoSearchLabel => 'Szukaj filmów';

  @override
  String get profileVideoSearchOwnTitle => 'Szukaj w swoich filmach';

  @override
  String profileVideoSearchTitle(String name) {
    return 'Szukaj w filmach – $name';
  }

  @override
  String get profileVideoSearchSubtitle =>
      'Znajdź dowolny film po tytule, opisie lub hashtagach.';

  @override
  String get profileNoVideosOwnSubtitle =>
      'Udostępnij swój pierwszy film, żeby go tu zobaczyć';

  @override
  String get profileNoVideosOtherSubtitle =>
      'Ten użytkownik nie udostępnił jeszcze żadnych filmów';

  @override
  String profileVideoThumbnailLabel(int number) {
    return 'Miniatura filmu $number';
  }

  @override
  String get profileVideoPinnedValue => 'Przypięty';

  @override
  String get profilePinSuccess => 'Przypięto na górze Twojego profilu.';

  @override
  String get profileUnpinSuccess =>
      'Odpięto. Film wrócił na swoje zwykłe miejsce.';

  @override
  String profilePinLimitReached(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Możesz przypiąć maksymalnie $count filmu. Odepnij jeden, żeby zrobić miejsce.',
      many:
          'Możesz przypiąć maksymalnie $count filmów. Odepnij jeden, żeby zrobić miejsce.',
      few:
          'Możesz przypiąć maksymalnie $count filmy. Odepnij jeden, żeby zrobić miejsce.',
      one: 'Możesz przypiąć $count film. Odepnij go, żeby zrobić miejsce.',
    );
    return '$_temp0';
  }

  @override
  String get profilePinConnectionFailed =>
      'Nie można połączyć się z siecią. Sprawdź połączenie i spróbuj ponownie.';

  @override
  String get profilePinFailed =>
      'Nie udało się przypiąć tego filmu. Spróbuj ponownie.';

  @override
  String get profileUnpinFailed =>
      'Nie udało się odpiąć tego filmu. Spróbuj ponownie.';

  @override
  String get profilePinReviewUnavailable => 'Review unavailable pins';

  @override
  String get profilePinRecoveryTitle => 'Unavailable pinned videos';

  @override
  String get profilePinRecoveryOwnerOnly =>
      'Only the profile owner can manage pinned videos.';

  @override
  String get profilePinRecoveryLoadFailed =>
      'Couldn\'t check your pinned videos. Try again.';

  @override
  String get profilePinRecoveryEmpty => 'No unavailable pinned videos.';

  @override
  String get profilePinUnavailableLabel => 'Unavailable';

  @override
  String get profilePinUnavailableCoordinate => 'Pinned video coordinate';

  @override
  String get profilePinRemoveUnavailable => 'Remove pin';

  @override
  String get profilePinUnavailableRemoved => 'Unavailable pin removed.';

  @override
  String get profilePinUnavailableConnectionFailed =>
      'Couldn\'t reach the network. Check your connection and try again.';

  @override
  String get profilePinUnavailableRemoveFailed =>
      'Couldn\'t remove that pin. Try again.';

  @override
  String get profileShowMore => 'Pokaż więcej';

  @override
  String get profileShowLess => 'Pokaż mniej';

  @override
  String get dmMessageDisplayLimitReached =>
      'Pozostała część tej wiadomości nie jest wyświetlana.';

  @override
  String get profileCompleteYourProfile => 'Uzupełnij swój profil';

  @override
  String get profileCompleteSubtitle =>
      'Dodaj imię, bio i zdjęcie, żeby zacząć';

  @override
  String get profilePleaseTryAgain => 'Spróbuj ponownie';

  @override
  String get profileSecureYourAccount => 'Zabezpiecz konto';

  @override
  String get profileSecureSubtitle =>
      'Dodaj e-mail i hasło, żeby odzyskać konto na dowolnym urządzeniu';

  @override
  String get profileRetryButton => 'Spróbuj ponownie';

  @override
  String get profileSessionExpired => 'Sesja wygasła';

  @override
  String get profileSignInToRestore =>
      'Zaloguj się ponownie, żeby odzyskać pełny dostęp';

  @override
  String get profileSignInButton => 'Zaloguj się';

  @override
  String get profileMaybeLaterLabel => 'Może później';

  @override
  String get profileSecurePrimaryButton => 'Dodaj e-mail i hasło';

  @override
  String get profileCompletePrimaryButton => 'Uzupełnij swój profil';

  @override
  String get profileLoopsLabel => 'Loopy';

  @override
  String get profileLikesLabel => 'Polubienia';

  @override
  String get profileMyLibraryLabel => 'Moja biblioteka';

  @override
  String get profileMessageLabel => 'Wiadomość';

  @override
  String get profileShareLabel => 'Udostępnij profil';

  @override
  String get profileDeletedAccountName => 'Usunięte konto';

  @override
  String get inboxActionReportVanishedAccount => 'Zgłoś to konto';

  @override
  String get inboxActionBlockVanishedAccount => 'Zablokuj to konto';

  @override
  String get inboxActionUnblockVanishedAccount => 'Odblokuj to konto';

  @override
  String get inboxBlockedVanishedAccount => 'Zablokowano to konto';

  @override
  String get inboxUnblockedVanishedAccount => 'Odblokowano to konto';

  @override
  String get inboxRemoveConfirmBodyVanishedAccount =>
      'To usuwa rozmowę z Twojej skrzynki odbiorczej. Jeśli ta osoba znów do Ciebie napisze, rozpocznie się nowa rozmowa.';

  @override
  String get inboxConversationDeletedAccountSubtitle =>
      'To konto zostało usunięte';

  @override
  String get profileUserFallback => 'użytkownik';

  @override
  String get profileLinkCopied => 'Link do profilu skopiowany';

  @override
  String get profileSetupEditProfileTitle => 'Edytuj profil';

  @override
  String get nostrSettingsNip05ProfileRequired =>
      'Skonfiguruj profil, zanim dodasz adres NIP-05.';

  @override
  String get nostrSettingsNip05CreateProfileAction => 'Utwórz profil';

  @override
  String get profileSetupBackLabel => 'Wstecz';

  @override
  String get profileSetupAboutNostr => 'O Nostr';

  @override
  String get profileSetupProfilePublished => 'Profil opublikowany pomyślnie!';

  @override
  String get profileSetupUnsavedChangesTitle => 'Zapisać zmiany?';

  @override
  String get profileSetupUnsavedChangesSubtitle =>
      'Zapisz zmiany przed wyjściem albo odrzuć je i idź dalej.';

  @override
  String get profileSetupUnsavedChangesSaveButton => 'Zapisz zmiany';

  @override
  String get profileSetupUnsavedChangesDiscardButton => 'Odrzuć zmiany';

  @override
  String get profileSetupUnsavedChangesKeepButton => 'Edytuj dalej';

  @override
  String get profileSetupCreateNewProfile => 'Utworzyć nowy profil?';

  @override
  String get profileSetupNoExistingProfile =>
      'Nie znaleźliśmy istniejącego profilu na twoich przekaźnikach. Publikacja utworzy nowy profil. Kontynuować?';

  @override
  String get profileSetupPublishButton => 'Opublikuj';

  @override
  String get profileSetupUsernameTaken =>
      'Nazwa użytkownika została właśnie zajęta. Wybierz inną.';

  @override
  String get profileSetupClaimFailed =>
      'Nie udało się zarezerwować nazwy użytkownika. Spróbuj ponownie.';

  @override
  String get profileSetupPublishFailed =>
      'Nie udało się opublikować profilu. Spróbuj ponownie.';

  @override
  String get profileSetupNoRelaysConnected =>
      'Nie można połączyć się z siecią. Sprawdź połączenie i spróbuj ponownie.';

  @override
  String get profileSetupDisplayNameLabel => 'Nazwa wyświetlana';

  @override
  String get profileSetupDisplayNameRequired => 'Wprowadź nazwę wyświetlaną';

  @override
  String get profileSetupBioLabel => 'Bio (opcjonalnie)';

  @override
  String get profileSetupWebsiteLabel => 'Strona internetowa (opcjonalnie)';

  @override
  String get profileSetupPublicKeyLabel => 'Klucz publiczny (npub)';

  @override
  String get profileSetupUsernameLabel => 'Nazwa użytkownika (opcjonalnie)';

  @override
  String get profileSetupUsernameHelper =>
      'Trzymaj się liter (a-z), cyfr i myślników: to będzie adres twojej strony, twojanazwa.divine.video. Spacje i symbole możesz wpisać w polu „Nazwa wyświetlana”.';

  @override
  String get profileSetupSaveButton => 'Zapisz';

  @override
  String get profileSetupSavingButton => 'Zapisywanie...';

  @override
  String get profileSetupImageUrlTitle => 'Dodaj URL obrazu';

  @override
  String get profileSetupImageSelectionFailed =>
      'Wybór obrazu nieudany. Wklej URL obrazu poniżej.';

  @override
  String get profileSetupImagesTypeGroup => 'obrazy';

  @override
  String get cameraPickErrorPermissionDenied =>
      'Dostęp do aparatu jest wyłączony. Włącz go w Ustawieniach, żeby zrobić zdjęcie.';

  @override
  String get cameraPickErrorPermissionRestricted =>
      'Dostęp do aparatu nie jest dozwolony na tym urządzeniu.';

  @override
  String get cameraPickErrorBusy =>
      'Selektor jest już otwarty. Zamknij go i spróbuj ponownie.';

  @override
  String get cameraPickErrorGeneric =>
      'Nie udało się otworzyć aparatu. Spróbuj ponownie.';

  @override
  String get profileSetupGotItButton => 'Rozumiem';

  @override
  String get profileSetupUploadFailedGeneric =>
      'Nie udało się przesłać obrazu. Spróbuj ponownie później.';

  @override
  String get profileSetupUploadNetworkError =>
      'Błąd sieci: Sprawdź połączenie z internetem i spróbuj ponownie.';

  @override
  String get profileSetupUploadAuthError =>
      'Błąd uwierzytelnienia: Wyloguj się i zaloguj ponownie.';

  @override
  String get profileSetupUploadFileTooLarge =>
      'Plik za duży: Wybierz mniejszy obraz (maks. 10 MB).';

  @override
  String get profileSetupUploadServerError =>
      'Nie udało się przesłać obrazu. Nasze serwery są tymczasowo niedostępne. Spróbuj ponownie za chwilę.';

  @override
  String get profileSetupBannerClearButton => 'Wyczyść baner';

  @override
  String get profileSetupBannerChangeColor => 'Kolor baneru';

  @override
  String get profileSetupChangeBannerTitle => 'Zmień baner';

  @override
  String get profileSetupBannerColorPickerTitle => 'Zmień kolor banera';

  @override
  String get profileSetupBannerColorCustom => 'Niestandardowy';

  @override
  String get profileSetupBannerColorNone => 'Bez koloru';

  @override
  String get profileSetupBannerColorLime => 'Limonkowy';

  @override
  String get profileSetupBannerColorYellow => 'Żółty';

  @override
  String get profileSetupBannerColorViolet => 'Fioletowy';

  @override
  String get profileSetupBannerColorPink => 'Różowy';

  @override
  String get profileSetupBannerColorOrange => 'Pomarańczowy';

  @override
  String get profileSetupBannerColorPurple => 'Purpurowy';

  @override
  String get profileSetupAvatarClearButton => 'Usuń zdjęcie';

  @override
  String get profileSetupImageTakePhoto => 'Zrób zdjęcie';

  @override
  String get profileSetupImageUploadFromCameraRoll => 'Prześlij z galerii';

  @override
  String get profileSetupImagePasteLink => 'Wklej link do obrazu';

  @override
  String get profileSetupEditAvatarLabel => 'Edytuj zdjęcie profilowe';

  @override
  String get profileSetupEditBannerLabel => 'Edytuj baner';

  @override
  String get profileSetupUsernameChecking => 'Sprawdzanie dostępności...';

  @override
  String get profileSetupUsernameAvailable => 'Nazwa użytkownika dostępna!';

  @override
  String get profileSetupUsernameTakenIndicator =>
      'Nazwa użytkownika już zajęta';

  @override
  String get profileSetupUsernameReserved =>
      'Nazwa użytkownika jest zarezerwowana';

  @override
  String get profileSetupContactSupport => 'Skontaktuj się z pomocą';

  @override
  String get profileSetupCheckAgain => 'Sprawdź ponownie';

  @override
  String get profileSetupUsernameBurned =>
      'Ta nazwa użytkownika nie jest już dostępna';

  @override
  String get profileSetupUsernameInvalidFormat =>
      'Dozwolone są tylko litery (a-z), cyfry i myślniki';

  @override
  String get profileSetupUsernameInvalidHyphenPlacement =>
      'Nazwa użytkownika nie może zaczynać się ani kończyć myślnikiem';

  @override
  String get profileSetupUsernameInvalidLength =>
      'Nazwa użytkownika musi mieć od 3 do 63 znaków';

  @override
  String get profileSetupUsernameNetworkError =>
      'Nie można sprawdzić dostępności. Spróbuj ponownie.';

  @override
  String get profileSetupUsernameInvalidFormatGeneric =>
      'Nieprawidłowy format nazwy użytkownika';

  @override
  String get profileSetupUsernameCheckFailed =>
      'Nie udało się sprawdzić dostępności';

  @override
  String get profileSetupUsernameReservedTitle =>
      'Nazwa użytkownika zarezerwowana';

  @override
  String profileSetupUsernameReservedBody(String username) {
    return 'Nazwa $username jest zarezerwowana. Powiedz nam, dlaczego ma należeć do ciebie.';
  }

  @override
  String get profileSetupUsernameReservedHint =>
      'np. To moja nazwa marki, pseudonim sceniczny itp.';

  @override
  String get profileSetupUsernameReservedCheckHint =>
      'Już kontaktowałeś się z pomocą? Dotknij \"Sprawdź ponownie\", żeby zobaczyć, czy została ci przyznana.';

  @override
  String get profileSetupSupportRequestSent =>
      'Prośba o pomoc wysłana! Odezwiemy się wkrótce.';

  @override
  String get profileSetupCouldntOpenEmail =>
      'Nie można otworzyć e-maila. Wyślij na: names@divine.video';

  @override
  String get profileSetupSendRequest => 'Wyślij prośbę';

  @override
  String get profileSetupUseOwnNip05 => 'Użyj własnego adresu NIP-05';

  @override
  String get profileSetupUseOwnNip05Helper =>
      'Nazwa w stylu ty@twojadomena.pl, która prowadzi do twojego konta Nostr. Nie masz własnej domeny? Pomiń to: twoja nazwa użytkownika divine.video już to załatwia.';

  @override
  String get profileSetupNip05AddressLabel => 'Adres NIP-05';

  @override
  String get profileSetupExternalNip05InvalidFormat =>
      'Nieprawidłowy format NIP-05 (np. nazwa@domena.com)';

  @override
  String get profileSetupExternalNip05DivineDomain =>
      'Użyj pola nazwy użytkownika powyżej dla divine.video';

  @override
  String get nostrSettingsNip05Address => 'Adres NIP-05';

  @override
  String get nostrSettingsNip05AddressSubtitle =>
      'Użyj swojej nazwy użytkownika divine.video albo skieruj swój identyfikator na adres NIP-05 w domenie, którą kontrolujesz.';

  @override
  String get nostrSettingsNip05AddressHint => 'you@example.com';

  @override
  String get nostrSettingsNip05SaveAction => 'Zapisz NIP-05';

  @override
  String get nostrSettingsNip05Saved => 'Zapisano NIP-05';

  @override
  String get nostrSettingsNip05SaveFailed =>
      'Nie udało się zapisać NIP-05. Spróbuj ponownie.';

  @override
  String get profileSetupNip05ConfirmTitle => 'Użyć własnego NIP-05?';

  @override
  String get profileSetupNip05ConfirmBody =>
      'NIP-05 łączy nazwę taką jak ty@twojadomena.pl z twoją tożsamością Nostr. Musisz kontrolować domenę i umieścić plik weryfikacyjny pod właściwą ścieżką. Jeśli coś się nie zgadza, ludzie cię nie znajdą, a zweryfikowany identyfikator zniknie. Kontynuuj tylko wtedy, gdy masz to już skonfigurowane.';

  @override
  String get profileSetupNip05ConfirmContinue => 'Dalej';

  @override
  String get profileSetupNip05ConfirmCancel => 'Anuluj';

  @override
  String get profileSetupProfilePicturePreview => 'Podgląd zdjęcia profilowego';

  @override
  String get nostrInfoIntroBuiltOn => 'Divine jest zbudowane na Nostr,';

  @override
  String get nostrInfoIntroDescription =>
      ' otwartym protokole odpornym na cenzurę, który pozwala ludziom komunikować się online bez polegania na pojedynczej firmie czy platformie. ';

  @override
  String get nostrInfoIntroIdentity =>
      'Gdy rejestrujesz się w Divine, otrzymujesz nową tożsamość Nostr.';

  @override
  String get nostrInfoOwnership =>
      'Nostr pozwala ci posiadać swoje treści, tożsamość i graf społeczny, których możesz używać w wielu aplikacjach. Efekt: więcej wyboru, mniej zamknięcia, zdrowszy i bardziej odporny społecznościowy internet.';

  @override
  String get nostrInfoLingo => 'Słownictwo Nostr:';

  @override
  String get nostrInfoNpubLabel => 'npub:';

  @override
  String get nostrInfoNpubDescription =>
      ' Twój publiczny adres Nostr. Można go bezpiecznie udostępniać i pozwala innym znaleźć, obserwować lub napisać do ciebie w aplikacjach Nostr.';

  @override
  String get nostrInfoNsecLabel => 'nsec:';

  @override
  String get nostrInfoNsecDescription =>
      ' Twój klucz prywatny i dowód własności. Daje pełną kontrolę nad twoją tożsamością Nostr, więc ';

  @override
  String get nostrInfoNsecWarning => 'zawsze trzymaj go w tajemnicy!';

  @override
  String get nostrInfoUsernameLabel =>
      'Nazwa użytkownika Nostr (adres NIP-05):';

  @override
  String get nostrInfoUsernameDescription =>
      ' Czytelna nazwa (jak @imie.divine.video), która linkuje do twojego npub. Ułatwia rozpoznanie i weryfikację twojej tożsamości Nostr, podobnie jak adres e-mail.';

  @override
  String get nostrInfoLearnMoreAt => 'Dowiedz się więcej na ';

  @override
  String get nostrInfoGotIt => 'Rozumiem!';

  @override
  String get videoGridRefreshLabel => 'Szukanie większej liczby filmów';

  @override
  String get videoGridOptionsTitle => 'Opcje filmu';

  @override
  String get videoGridEditVideo => 'Edytuj film';

  @override
  String get videoGridPinVideo => 'Przypnij film';

  @override
  String get videoGridUnpinVideo => 'Odepnij film';

  @override
  String get videoGridDeleteVideo => 'Usuń film';

  @override
  String get videoGridDeletingContent => 'Usuwanie treści...';

  @override
  String get exploreTabFeatured => 'Polecane';

  @override
  String get exploreTabClassics => 'Klasyki';

  @override
  String get exploreTabLatest => 'Najnowsze';

  @override
  String get exploreTabNew => 'Nowe';

  @override
  String get exploreTabNewDiviners => 'Nowi Diviners';

  @override
  String get exploreTabPopular => 'Popularne';

  @override
  String get exploreTabCategories => 'Kategorie';

  @override
  String get exploreTabForYou => 'Dla ciebie';

  @override
  String get exploreTabLists => 'Listy';

  @override
  String get exploreTabIntegratedApps => 'Zintegrowane aplikacje';

  @override
  String exploreFeaturedSponsoredBy(String sponsor) {
    return 'Sponsorowane przez $sponsor';
  }

  @override
  String exploreFeaturedSponsoredPillSemanticLabel(String name) {
    return '$name, sponsorowane';
  }

  @override
  String get featuredTabEmpty => 'Jeszcze nic tu nie ma. Zajrzyj wkrótce.';

  @override
  String get featuredTabLoadFailed => 'Nie udało się wczytać tej kolekcji.';

  @override
  String get featuredTabRetry => 'Spróbuj ponownie';

  @override
  String get exploreNoVideosAvailable => 'Brak dostępnych filmów';

  @override
  String get exploreErrorLoadingLists =>
      'Błąd wczytywania list. Spróbuj ponownie.';

  @override
  String exploreNewVideosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nowego filmu',
      many: '$count nowych filmów',
      few: '$count nowe filmy',
      one: '1 nowy film',
    );
    return '$_temp0';
  }

  @override
  String get videoPlayerPlayVideo => 'Odtwórz film';

  @override
  String get videoPlayerMute => 'Wycisz film';

  @override
  String get videoPlayerUnmute => 'Włącz dźwięk filmu';

  @override
  String get videoPlayerTapHint =>
      'Dotknij, aby odtworzyć lub wstrzymać. Dotknij dwukrotnie, aby polubić.';

  @override
  String get videoSettingsMenuOpen => 'Otwórz ustawienia odtwarzania';

  @override
  String get videoSettingsMenuClose => 'Zamknij ustawienia odtwarzania';

  @override
  String get videoSettingsCaptionsEnable => 'Włącz napisy';

  @override
  String get videoSettingsCaptionsDisable => 'Wyłącz napisy';

  @override
  String get videoSettingsAutoAdvanceOn =>
      'Automatyczne przechodzenie włączone';

  @override
  String get videoSettingsAutoAdvanceOff =>
      'Automatyczne przechodzenie wyłączone';

  @override
  String get videoSettingsCaptionsOn => 'Napisy włączone';

  @override
  String get videoSettingsCaptionsOff => 'Napisy wyłączone';

  @override
  String get videoSettingsReactionsOn => 'Reakcje włączone';

  @override
  String get videoSettingsReactionsOff => 'Reakcje wyłączone';

  @override
  String get videoSettingsReactionsEnable => 'Pokaż reakcje';

  @override
  String get videoSettingsReactionsDisable => 'Ukryj reakcje';

  @override
  String get feedReactionDismiss => 'Ukryj reakcję';

  @override
  String get feedReactionOpenComment => 'Otwórz w komentarzach';

  @override
  String get contentWarningLabel => 'Ostrzeżenie o treści';

  @override
  String get contentWarningNudity => 'Nagość';

  @override
  String get contentWarningSexualContent => 'Treści seksualne';

  @override
  String get contentWarningPornography => 'Pornografia';

  @override
  String get contentWarningGraphicMedia => 'Drastyczne media';

  @override
  String get contentWarningViolence => 'Przemoc';

  @override
  String get contentWarningSelfHarm => 'Samookaleczenie';

  @override
  String get contentWarningDrugUse => 'Narkotyki';

  @override
  String get contentWarningAlcohol => 'Alkohol';

  @override
  String get contentWarningTobacco => 'Tytoń';

  @override
  String get contentWarningGambling => 'Hazard';

  @override
  String get contentWarningProfanity => 'Wulgarny język';

  @override
  String get contentWarningFlashingLights => 'Migające światła';

  @override
  String get contentWarningAiGenerated => 'Wygenerowane przez AI';

  @override
  String get contentWarningSpoiler => 'Spoiler';

  @override
  String get contentWarningSensitiveContent => 'Wrażliwe treści';

  @override
  String get contentWarningDescNudity => 'Zawiera nagość lub częściową nagość';

  @override
  String get contentWarningDescSexual => 'Zawiera treści seksualne';

  @override
  String get contentWarningDescPorn => 'Zawiera jawnie pornograficzne treści';

  @override
  String get contentWarningDescGraphicMedia =>
      'Zawiera drastyczne lub niepokojące obrazy';

  @override
  String get contentWarningDescViolence => 'Zawiera treści z przemocą';

  @override
  String get contentWarningDescSelfHarm =>
      'Zawiera odniesienia do samookaleczenia';

  @override
  String get contentWarningDescDrugs => 'Zawiera treści związane z narkotykami';

  @override
  String get contentWarningDescAlcohol => 'Zawiera treści związane z alkoholem';

  @override
  String get contentWarningDescTobacco => 'Zawiera treści związane z tytoniem';

  @override
  String get contentWarningDescGambling => 'Zawiera treści związane z hazardem';

  @override
  String get contentWarningDescProfanity => 'Zawiera mocny język';

  @override
  String get contentWarningDescFlashingLights =>
      'Zawiera migające światła (ostrzeżenie o fotowrażliwości)';

  @override
  String get contentWarningDescAiGenerated =>
      'Ta treść została wygenerowana przez AI';

  @override
  String get contentWarningDescSpoiler => 'Zawiera spoilery';

  @override
  String get contentWarningDescContentWarning =>
      'Twórca oznaczył to jako wrażliwe';

  @override
  String get contentWarningDescDefault => 'Twórca oflagował tę treść';

  @override
  String get contentWarningDetailsTitle => 'Ostrzeżenia o treściach';

  @override
  String get contentWarningDetailsSubtitle => 'Twórca zastosował te etykiety:';

  @override
  String get contentWarningManageFilters => 'Zarządzaj filtrami treści';

  @override
  String get contentWarningViewAnyway => 'Zobacz mimo to';

  @override
  String get contentWarningReportContentTooltip => 'Zgłoś treść';

  @override
  String get contentWarningBlockUserTooltip => 'Zablokuj użytkownika';

  @override
  String get contentWarningBlockedTitle => 'Treść zablokowana';

  @override
  String get contentWarningBlockedPolicy =>
      'Ta treść została zablokowana z powodu naruszenia zasad.';

  @override
  String get contentWarningNoticeTitle => 'Informacja o treści';

  @override
  String get contentWarningPotentiallyHarmfulTitle =>
      'Potencjalnie szkodliwa treść';

  @override
  String get contentWarningView => 'Zobacz';

  @override
  String get contentWarningReportAction => 'Zgłoś';

  @override
  String get contentWarningHideAllLikeThis => 'Ukrywaj wszystkie takie treści';

  @override
  String get contentWarningNoFilterYet =>
      'Brak zapisanego filtra dla tego ostrzeżenia.';

  @override
  String get contentWarningHiddenConfirmation =>
      'Od teraz będziemy ukrywać takie posty.';

  @override
  String get communitySuggestTitle => 'Pomóż to sklasyfikować';

  @override
  String get communitySuggestSubtitle =>
      'Brakuje ostrzeżenia o treści? Twoja sugestia jest publiczna, podpisana i nie można jej cofnąć.';

  @override
  String get communitySuggestSubmit => 'Zaproponuj';

  @override
  String get communitySuggestSuccess =>
      'Dzięki. Twoja sugestia została wysłana.';

  @override
  String get communitySuggestFailure =>
      'Nie udało się wysłać sugestii. Spróbuj ponownie.';

  @override
  String get communitySuggestAlready => 'Twoja sugestia';

  @override
  String get videoErrorNotFound => 'Nie znaleziono filmu';

  @override
  String get videoErrorPlayback => 'Błąd odtwarzania filmu';

  @override
  String get videoErrorAgeRestricted => 'Treść z ograniczeniem wiekowym';

  @override
  String get videoErrorUnavailable => 'Film niedostępny';

  @override
  String get videoErrorUnavailableBody => 'Ten film nie jest teraz dostępny.';

  @override
  String get videoErrorRetry => 'Spróbuj ponownie';

  @override
  String get videoErrorContentRestricted => 'Treść ograniczona';

  @override
  String get videoErrorContentRestrictedBody =>
      'Ten film został usunięty za złamanie naszych zasad dotyczących treści.';

  @override
  String get videoErrorVerifyAgeBody =>
      'Zweryfikuj swój wiek, żeby zobaczyć ten film.';

  @override
  String get videoErrorSkip => 'Pomiń';

  @override
  String get videoErrorVerifyAgeButton => 'Zweryfikuj wiek';

  @override
  String get videoErrorVerifyAgeFailed =>
      'Nie udało się zweryfikować Twojego wieku. Spróbuj ponownie.';

  @override
  String get videoErrorPlaybackStartFailed =>
      'Nie udało się uruchomić tego filmu. Spróbuj ponownie.';

  @override
  String get videoErrorAdultContentLocked =>
      'Ten film jest dostępny tylko dla dorosłych.';

  @override
  String get videoErrorVerifyAgeSignerUnreachable =>
      'Przekroczono czas weryfikacji. Sprawdź połączenie lub spróbuj ponownie za chwilę.';

  @override
  String get videoErrorAdultContentHiddenTitle =>
      'Treści dla dorosłych są wyłączone';

  @override
  String get videoErrorAdultContentHiddenBody =>
      'Włącz je w filtrach treści, żeby obejrzeć ten film.';

  @override
  String get videoErrorAdultContentHiddenAction => 'Otwórz filtry treści';

  @override
  String get videoDetailLoadError => 'Nie udało się wczytać filmu';

  @override
  String get videoDetailLoadErrorBody =>
      'Coś poszło nie tak po drodze. Spróbuj jeszcze raz.';

  @override
  String get videoDetailNotFoundBody =>
      'Mógł zostać usunięty, być poza zasięgiem albo ukryty przez twoje ustawienia.';

  @override
  String get videoDetailBlockedAuthorTitle => 'You\'ve blocked this user';

  @override
  String get videoDetailBlockedAuthorBody =>
      'Videos from accounts you\'ve blocked are hidden. Unblock them from their profile to watch this.';

  @override
  String get videoDetailBlockedAuthorViewProfile => 'View profile';

  @override
  String get databaseCorruptionTitle => 'Twoje lokalne dane się uszkodziły';

  @override
  String get databaseCorruptionBody =>
      'Zamknij Divine i otwórz ponownie — naprawimy to automatycznie. Zachowamy tyle Twoich szkiców i klipów, ile się da, reszta wczyta się na nowo.';

  @override
  String get databaseCorruptionCloseButton => 'Zamknij Divine';

  @override
  String get videoDetailContextTitle => 'Udostępniony film';

  @override
  String get videoDetailCloseSemanticLabel => 'Zamknij odtwarzacz wideo';

  @override
  String get videoFollowButtonFollow => 'Obserwuj';

  @override
  String get audioAttributionOriginalSound => 'Oryginalny dźwięk';

  @override
  String get audioAttributionUnavailableSound => 'Dźwięk niedostępny';

  @override
  String videoCollaboratorWithOne(String name) {
    return 'z @$name';
  }

  @override
  String videoCollaboratorWithMore(String name, int count) {
    return 'z @$name +$count';
  }

  @override
  String videoCollaboratorCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count współtwórcy',
      many: '$count współtwórców',
      few: '$count współtwórców',
      one: '1 współtwórca',
    );
    return '$_temp0. Dotknij, żeby zobaczyć profil.';
  }

  @override
  String get videoCollaboratorPendingDecoration => 'Oczekuje';

  @override
  String get videoCollaboratorPendingSemanticLabel => 'Oczekujący współtwórca';

  @override
  String videoCollaboratorWithPendingSuffix(String label, int pending) {
    return '$label ($pending oczekuje)';
  }

  @override
  String profileChipTapHint(String name) {
    return '$name. Dotknij, aby zobaczyć profil.';
  }

  @override
  String metadataHashtagChipTapHint(String hashtag) {
    return '#$hashtag. Dotknij, aby zobaczyć filmy z tym hashtagiem.';
  }

  @override
  String get listAttributionFallback => 'Lista';

  @override
  String get shareVideoLabel => 'Udostępnij film';

  @override
  String shareCouldNotSendTo(String recipientName) {
    return 'Nie udało się wysłać do $recipientName';
  }

  @override
  String get shareFailedToSend => 'Nie udało się wysłać filmu';

  @override
  String get shareAddedToBookmarks => 'Dodano do zakładek';

  @override
  String get shareRemovedFromBookmarks => 'Usunięto z zakładek';

  @override
  String get shareFailedToAddBookmark => 'Nie udało się dodać zakładki';

  @override
  String get shareFailedToRemoveBookmark => 'Nie udało się usunąć zakładki';

  @override
  String get shareBookmarkPrivateItemsLocked =>
      'Nie udało się odblokować twoich prywatnych zakładek, więc nic się nie zmieniło. Spróbuj ponownie za chwilę.';

  @override
  String get shareActionFailed => 'Akcja nieudana';

  @override
  String get shareWithTitle => 'Udostępnij z';

  @override
  String get shareFindPeople => 'Znajdź ludzi';

  @override
  String get shareFindPeopleMultiline => 'Znajdź\nludzi';

  @override
  String get shareDeliveryFailed => 'Jeszcze nie udało się wysłać';

  @override
  String shareDeliveryHeld(String name) {
    return 'Wiadomość zostanie wysłana, gdy uda się połączyć z $name';
  }

  @override
  String shareDeliveryForRecipient(String name, String status) {
    return '$name — $status';
  }

  @override
  String get shareSent => 'Wysłano';

  @override
  String shareSelectedRecipientAnnouncement(String name) {
    return 'Wybrano $name';
  }

  @override
  String shareRecipientSendTo(String name) {
    return 'Wyślij do $name';
  }

  @override
  String get shareRecipientGestureHint =>
      'Dotknij, aby wysłać. Przytrzymaj, aby dodać wiadomość.';

  @override
  String get shareMessageHint => 'Dodaj opcjonalną wiadomość...';

  @override
  String get videoActionUnlike => 'Cofnij polubienie';

  @override
  String get videoActionLike => 'Polub film';

  @override
  String get videoActionAutoLabel => 'Auto';

  @override
  String get videoActionLikeLabel => 'Polub';

  @override
  String get videoActionRepostLabel => 'Repostuj';

  @override
  String get videoActionShareLabel => 'Udostępnij';

  @override
  String get videoActionReportLabel => 'Zgłoś';

  @override
  String get videoActionReport => 'Zgłoś wideo';

  @override
  String get videoActionSave => 'Zapisz wideo';

  @override
  String get videoActionEdit => 'Edytuj wideo';

  @override
  String get videoActionAboutLabel => 'O filmie';

  @override
  String get videoActionEnableAutoAdvance =>
      'Włącz automatyczne przechodzenie dalej';

  @override
  String get videoActionDisableAutoAdvance =>
      'Wyłącz automatyczne przechodzenie dalej';

  @override
  String get videoActionRemoveRepost => 'Usuń repost';

  @override
  String get videoActionRepost => 'Repostuj film';

  @override
  String get videoActionViewComments => 'Zobacz komentarze';

  @override
  String get videoActionMoreOptions => 'Więcej opcji';

  @override
  String get videoEngagementLikersTitle => 'Polubione przez';

  @override
  String get videoEngagementRepostersTitle => 'Udostępnione przez';

  @override
  String get videoEngagementLikersEmpty => 'Brak polubień';

  @override
  String get videoEngagementRepostersEmpty => 'Brak udostępnień';

  @override
  String get videoEngagementLoadFailed => 'Nie udało się wczytać listy';

  @override
  String get videoEngagementListIncomplete =>
      'Nie udało się wczytać wszystkich';

  @override
  String get videoOverlayOpenMetadataFromTitle => 'Otwórz szczegóły filmu';

  @override
  String get videoOverlayOpenMetadataFromDescription =>
      'Otwórz szczegóły filmu';

  @override
  String get videoOverlayCommentBarHint => 'Dodaj komentarz...';

  @override
  String get videoOverlayCommentBarSemanticLabel => 'Dodaj komentarz';

  @override
  String get videoOverlayCommentBarSendLabel => 'Wyślij komentarz';

  @override
  String get videoOverlayCommentPostedSnackbar => 'Komentarz opublikowany';

  @override
  String get videoOverlayCommentPostFailedSnackbar =>
      'Nie udało się opublikować komentarza';

  @override
  String videoFeedLoopCountLine(String compactCount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'pętli',
      many: 'pętli',
      few: 'pętle',
      one: 'pętla',
    );
    return '$compactCount $_temp0';
  }

  @override
  String get metadataBadgeNotDivine => 'Nie Divine';

  @override
  String get metadataBadgeHumanMade => 'Zrobione przez człowieka';

  @override
  String get metadataSoundsLabel => 'Dźwięki';

  @override
  String get metadataLinksLabel => 'Linki';

  @override
  String videoStickerLinkSemanticLabel(String url) {
    return 'Naklejka z linkiem, otwiera $url';
  }

  @override
  String videoStickerPlaylistSemanticLabel(String title) {
    return 'Naklejka z playlistą, otwiera $title';
  }

  @override
  String videoStickerChallengeSemanticLabel(String title) {
    return 'Naklejka z wyzwaniem, otwiera $title';
  }

  @override
  String get videoStickerMentionSemanticLabel =>
      'Naklejka ze wzmianką, otwiera profil';

  @override
  String videoStickerHashtagSemanticLabel(String hashtag) {
    return 'Naklejka z hashtagiem, otwiera #$hashtag';
  }

  @override
  String get videoStickerSoundSemanticLabel =>
      'Naklejka z dźwiękiem, otwiera dźwięk';

  @override
  String videoStickerPlaceSemanticLabel(String place) {
    return 'Naklejka z miejscem, otwiera $place na mapie';
  }

  @override
  String get videoStickerCountdownSemanticLabel =>
      'Naklejka z odliczaniem, ustawia przypomnienie';

  @override
  String get videoStickerReplySemanticLabel =>
      'Naklejka z odpowiedzią, otwiera to, na co odpowiada ten film';

  @override
  String get videoStickerCrewSemanticLabel =>
      'Naklejka z ekipą, pokazuje, kto jest w tym filmie';

  @override
  String get videoStickerCrewSheetTitle => 'W tym filmie';

  @override
  String get videoStickerCrewSheetEmpty => 'Nie ma tu nikogo do pokazania.';

  @override
  String videoStickerCountdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dnia',
      many: '$count dni',
      few: '$count dni',
      one: '$count dzień',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerCountdownReminderSet =>
      'Przypomnienie ustawione. Damy znać, gdy nadejdzie czas.';

  @override
  String get videoStickerCountdownReminderRemoved => 'Przypomnienie usunięte.';

  @override
  String get videoStickerCountdownOver => 'To odliczanie już się skończyło.';

  @override
  String get videoStickerCountdownNotificationsOff =>
      'Włącz powiadomienia dla Divine, żeby dostać przypomnienie.';

  @override
  String get videoStickerCountdownReminderBody =>
      'Już czas! Zapisane odliczanie właśnie się skończyło.';

  @override
  String get videoStickerRsvpButton => 'Będę';

  @override
  String get videoStickerRsvpGoingButton => 'Będziesz';

  @override
  String videoStickerRsvpGoing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count osoby będzie',
      many: '$count osób będzie',
      few: '$count osoby będą',
      one: '$count osoba będzie',
      zero: 'Jeszcze nikt',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRsvpGoingAtLeast(String count) {
    return '$count osób będzie';
  }

  @override
  String videoStickerRsvpJoinSemanticLabel(String title) {
    return 'Będę: $title';
  }

  @override
  String get videoStickerRsvpSignIn =>
      'Zaloguj się, żeby dać znać, że będziesz.';

  @override
  String get videoStickerRsvpUnavailable =>
      'Dołączanie do wydarzeń nie jest dostępne na twoim koncie.';

  @override
  String get videoStickerRsvpFailed =>
      'Nie udało się wysłać. Spróbuj ponownie.';

  @override
  String get videoStickerRsvpJoined =>
      'Będziesz! Przypomnimy ci, gdy się zacznie.';

  @override
  String get videoStickerRsvpReminderBody => 'Zaczyna się. Masz to w planach.';

  @override
  String get videoStickerQuizRightAnswer => 'Poprawna odpowiedź';

  @override
  String get videoStickerQuizWrongAnswer => 'Błędna odpowiedź';

  @override
  String get videoStickerPollSignInToVote => 'Zaloguj się, aby głosować.';

  @override
  String get videoStickerPollNotReady =>
      'Wciąż się łączymy. Spróbuj ponownie za chwilę.';

  @override
  String get videoStickerPollVoteFailed =>
      'Twój głos nie dotarł. Spróbuj ponownie.';

  @override
  String get videoStickerPollVotesArePublic =>
      'Głosy są publiczne. Każdy może zobaczyć twój wybór.';

  @override
  String videoStickerPollVoteCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count głosu',
      many: '$count głosów',
      few: '$count głosy',
      one: '1 głos',
    );
    return '$_temp0';
  }

  @override
  String get videoStickerQuestionAnswerHint => 'Stuknij, aby odpowiedzieć';

  @override
  String videoStickerQuestionAnswerSemanticLabel(String question) {
    return 'Odpowiedz: $question';
  }

  @override
  String get videoStickerAddYoursButton => 'Twoja kolej';

  @override
  String get videoStickerAddYoursWatchSeries => 'Obejrzyj serię';

  @override
  String videoStickerAddYoursWatchSeriesSemanticLabel(String prompt) {
    return 'Obejrzyj serię: $prompt';
  }

  @override
  String videoSeriesChipEpisode(String episode, String total) {
    return 'Odc. $episode z $total';
  }

  @override
  String videoSeriesChipSemanticLabel(
    String seriesName,
    String episode,
    String total,
  ) {
    return 'Seria $seriesName, odcinek $episode z $total';
  }

  @override
  String videoSeriesEpisodeBadge(String episode) {
    return 'Odc. $episode';
  }

  @override
  String videoSeriesEpisodeBadgeSemanticLabel(String episode) {
    return 'Odcinek $episode';
  }

  @override
  String get seriesStripLabel => 'Odcinki';

  @override
  String seriesStripEpisodeWatched(String episode) {
    return 'Odcinek $episode, obejrzany';
  }

  @override
  String seriesStripEpisodePlaying(String episode) {
    return 'Odcinek $episode, odtwarzany';
  }

  @override
  String seriesStripEpisodeNotWatched(String episode) {
    return 'Odcinek $episode, jeszcze nieobejrzany';
  }

  @override
  String seriesStripEpisodeNew(String episode) {
    return 'Odcinek $episode, nowy';
  }

  @override
  String seriesStripEpisodeUnavailable(String episode) {
    return 'Odcinek $episode, niedostępny';
  }

  @override
  String seriesSheetEpisodeCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted odcinka',
      many: '$formatted odcinków',
      few: '$formatted odcinki',
      one: '$formatted odcinek',
    );
    return '$_temp0';
  }

  @override
  String seriesSheetSummary(String episodes, String author) {
    return '$episodes · $author';
  }

  @override
  String seriesSheetEpisodeMeta(String date, String loops) {
    return '$date · $loops';
  }

  @override
  String get seriesSheetSeriesPage => 'Strona serii';

  @override
  String get seriesSheetPlaying => 'Odtwarzanie';

  @override
  String get seriesSheetNew => 'Nowy';

  @override
  String get seriesStripShowAllEpisodes => 'Pokaż wszystkie odcinki';

  @override
  String seriesStartNudgeMessage(String episode) {
    return 'Zaczynasz od odcinka $episode?';
  }

  @override
  String seriesStartNudgeAction(String first) {
    return 'Zacznij od odc. $first';
  }

  @override
  String seriesStripNotifyNextEpisode(String episode) {
    return 'Powiadom mnie, gdy wyjdzie odcinek $episode';
  }

  @override
  String get seriesNotifyBellSubscribed =>
      'Damy ci znać, gdy wyjdą nowe odcinki.';

  @override
  String get seriesShelfTitle => 'Serie';

  @override
  String get seriesShelfSeeAll => 'Zobacz wszystkie';

  @override
  String seriesShelfProgress(String episode, String total) {
    return 'Do odc. $episode z $total';
  }

  @override
  String get seriesShelfEmpty => 'Nie ma jeszcze serii';

  @override
  String get exploreTabSeries => 'Serie';

  @override
  String get seriesDiscoveryEmptyTitle => 'Nie ma jeszcze serii';

  @override
  String get seriesDiscoveryEmptyBody =>
      'Gdy twórcy zaczną publikować odcinki, ich serie pojawią się tutaj.';

  @override
  String get seriesDiscoveryErrorTitle => 'Nie udało się wczytać serii';

  @override
  String get seriesDiscoveryErrorBody =>
      'Sprawdź połączenie i spróbuj ponownie.';

  @override
  String get seriesDiscoveryRetry => 'Spróbuj ponownie';

  @override
  String get seriesDiscoveryLoadingLabel => 'Wczytywanie serii';

  @override
  String seriesDiscoveryEpisodeUpNext(String episode) {
    return 'Odcinek $episode, następny';
  }

  @override
  String seriesDiscoveryEpisodeWithTitle(String status, String title) {
    return '$status: $title';
  }

  @override
  String get videoSeriesNotCreated =>
      'Nie udało się utworzyć serii. Sprawdź połączenie i spróbuj ponownie.';

  @override
  String get videoSeriesPartTooShort =>
      'Przed publikacją upewnij się, że każdy odcinek trwa co najmniej pół sekundy.';

  @override
  String get videoSeriesScheduled =>
      'Seria 60s publikuje się od razu, więc nie może mieć godziny publikacji. Ustaw godzinę publikacji na „Teraz”.';

  @override
  String get videoMetadataSeriesLabel => 'Seria';

  @override
  String get videoMetadataSelectSeriesSemanticLabel => 'Wybierz serię';

  @override
  String get videoMetadataSeriesNone => 'Brak';

  @override
  String videoMetadataSeriesValue(String seriesName, String episode) {
    return '$seriesName · publikowany jako odc. $episode';
  }

  @override
  String get videoMetadataSeriesUnnamed => 'Seria bez tytułu';

  @override
  String get videoSeriesPickerTitle => 'Dodaj do serii';

  @override
  String videoSeriesPickerEpisodeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count odcinka',
      many: '$count odcinków',
      few: '$count odcinki',
      one: '$count odcinek',
    );
    return '$_temp0';
  }

  @override
  String videoSeriesPickerBecomesEpisode(String episode) {
    return 'ten film zostanie odc. $episode';
  }

  @override
  String videoSeriesPickerWouldBeEpisode(String episode) {
    return 'byłby odc. $episode';
  }

  @override
  String get videoSeriesPickerNoSeries => 'Bez serii';

  @override
  String get seriesAddEpisodesAction => 'Dodaj odcinki';

  @override
  String get seriesAddEpisodesHint =>
      'Dotykaj filmów w kolejności, w jakiej mają być odtwarzane.';

  @override
  String seriesAddEpisodesButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Dodaj $count odcinka',
      many: 'Dodaj $count odcinków',
      few: 'Dodaj $count odcinki',
      one: 'Dodaj $count odcinek',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesSuccess(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Dodano $count odcinka',
      many: 'Dodano $count odcinków',
      few: 'Dodano $count odcinki',
      one: 'Dodano $count odcinek',
    );
    return '$_temp0';
  }

  @override
  String seriesAddEpisodesFailure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nie udało się dodać $count filmu. Spróbuj ponownie.',
      many: 'Nie udało się dodać $count filmów. Spróbuj ponownie.',
      few: 'Nie udało się dodać $count filmów. Spróbuj ponownie.',
      one: 'Nie udało się dodać $count filmu. Spróbuj ponownie.',
    );
    return '$_temp0';
  }

  @override
  String get seriesAddEpisodesEmpty => 'Nie ma innych filmów do dodania';

  @override
  String get seriesCreateNext => 'Dalej';

  @override
  String get seriesCreateSkip => 'Pomiń';

  @override
  String get seriesCreateEmptyTitle => 'Dodać odcinki później?';

  @override
  String get seriesCreateEmptyBody =>
      'Puste serie nie pojawiają się w sekcji Odkrywaj ani na Twoim publicznym profilu. Każdy, kto ma link, może je otworzyć.';

  @override
  String get seriesManageEpisodesTitle => 'Zarządzaj odcinkami';

  @override
  String get seriesManageEpisodesEmpty => 'Nie ma już odcinków';

  @override
  String get seriesManageEpisodesSuccess => 'Odcinki zaktualizowane';

  @override
  String get seriesManageEpisodesFailure =>
      'Nie udało się zapisać zmian. Spróbuj ponownie.';

  @override
  String seriesEpisodePosted(String date) {
    return 'Opublikowano $date';
  }

  @override
  String seriesRemoveEpisodeSemanticLabel(String episode) {
    return 'Usuń odcinek $episode z serii';
  }

  @override
  String seriesRemoveEpisodeConfirmTitle(String episode) {
    return 'Usunąć odcinek $episode z serii?';
  }

  @override
  String get seriesRemoveEpisodeConfirmBody =>
      'Zniknie z serii, gdy zapiszesz zmiany. Sam film nie zostanie usunięty.';

  @override
  String get seriesRemoveEpisodeConfirmButton => 'Usuń z serii';

  @override
  String get seriesMoveEpisodesTitle => 'Przenieść do tej serii?';

  @override
  String seriesMoveEpisodesBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filmu jest odcinkami innej serii. Znikną z tamtej.',
      many: '$count filmów jest odcinkami innej serii. Znikną z tamtej.',
      few: '$count filmy są odcinkami innej serii. Znikną z tamtej.',
      one: '$count film jest odcinkiem innej serii. Zniknie z tamtej.',
    );
    return '$_temp0';
  }

  @override
  String get seriesMoveEpisodesAction => 'Przenieś';

  @override
  String get videoSeriesNewSeries => 'Nowa seria';

  @override
  String get videoSeriesNameLabel => 'Nazwa serii';

  @override
  String get videoSeriesEpisodeTagsLabel => 'Tagi odcinków';

  @override
  String get videoSeriesEpisodeTagsHelper =>
      'Nowe odcinki zaczynają się z tymi tagami. Możesz je jeszcze zmienić przy każdym poście.';

  @override
  String videoStickerAddYoursJoined(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count osoby dołączyło',
      many: '$count osób dołączyło',
      few: '$count osoby dołączyły',
      one: '$count osoba dołączyła',
      zero: 'Ty zaczynasz',
    );
    return '$_temp0';
  }

  @override
  String videoStickerAddYoursJoinedAtLeast(String count) {
    return '$count osób dołączyło';
  }

  @override
  String get videoStickerAddYoursOpenSemanticLabel =>
      'Zobacz, kto bierze udział';

  @override
  String videoStickerAddYoursJoinSemanticLabel(String prompt) {
    return 'Twoja kolej: $prompt';
  }

  @override
  String videoStickerRepliesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count odpowiedzi',
      many: '$count odpowiedzi',
      few: '$count odpowiedzi',
      one: '$count odpowiedź',
      zero: 'Nie ma jeszcze odpowiedzi',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesCountAtLeast(String count) {
    return '$count odpowiedzi';
  }

  @override
  String videoStickerRepliesSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Obejrzyj $count odpowiedzi wideo',
      many: 'Obejrzyj $count odpowiedzi wideo',
      few: 'Obejrzyj $count odpowiedzi wideo',
      one: 'Obejrzyj $count odpowiedź wideo',
      zero: 'Odpowiedzi wideo, jeszcze żadnej',
    );
    return '$_temp0';
  }

  @override
  String videoStickerRepliesSemanticLabelAtLeast(String count) {
    return 'Obejrzyj $count odpowiedzi wideo';
  }

  @override
  String get videoStickerQuestionSignIn => 'Zaloguj się, aby odpowiedzieć.';

  @override
  String get videoStickerQuestionUnavailable =>
      'Odpowiadanie na pytania nie jest dostępne na twoim koncie.';

  @override
  String get videoStickerQuestionAnswerTitle => 'Odpowiedz';

  @override
  String get videoStickerQuestionAnswerFieldLabel => 'Twoja odpowiedź';

  @override
  String videoStickerQuestionAnswerPrivacyNote(String name) {
    return 'Tylko $name widzi twoją odpowiedź. Może ją pokazać w filmie, bez twojego imienia.';
  }

  @override
  String get videoStickerQuestionAnswerSend => 'Wyślij';

  @override
  String get videoStickerQuestionAnswerSent => 'Odpowiedź wysłana.';

  @override
  String get videoStickerQuestionAnswerTooLong =>
      'Ta odpowiedź jest za długa, żeby ją wysłać.';

  @override
  String get videoStickerQuestionAnswerFailed =>
      'Twoja odpowiedź nie dotarła. Spróbuj ponownie.';

  @override
  String get videoStickerAddYoursSignIn => 'Zaloguj się, aby dołączyć.';

  @override
  String get videoStickerRepliesManageTitle => 'Odpowiedzi wideo';

  @override
  String get videoStickerRepliesEmpty => 'Nie ma jeszcze odpowiedzi wideo.';

  @override
  String get videoStickerRepliesLoadFailed =>
      'Nie udało się wczytać odpowiedzi.';

  @override
  String get videoStickerRepliesRetry => 'Spróbuj ponownie';

  @override
  String get videoStickerRepliesPin => 'Przypnij';

  @override
  String get videoStickerRepliesUnpin => 'Odepnij';

  @override
  String get videoStickerRepliesHide => 'Ukryj';

  @override
  String get videoStickerRepliesShow => 'Pokaż';

  @override
  String get videoStickerRepliesPinned => 'Przypięta';

  @override
  String get videoStickerRepliesHidden => 'Ukryta';

  @override
  String get videoStickerRepliesSaveFailed =>
      'Nie udało się zapisać. Spróbuj ponownie.';

  @override
  String videoStickerRepliesWatchSemanticLabel(String name) {
    return 'Obejrzyj odpowiedź od $name';
  }

  @override
  String get videoStickerLinkSheetBody =>
      'Ten link otwiera się poza Divine. Sprawdź adres, zanim przejdziesz dalej.';

  @override
  String get metadataOriginalSound => 'Oryginalny dźwięk';

  @override
  String get metadataVerificationLabel => 'Weryfikacja';

  @override
  String get metadataDeviceAttestation => 'Atestacja urządzenia';

  @override
  String get metadataPgpSignature => 'Podpis PGP';

  @override
  String get metadataC2paCredentials => 'Poświadczenia treści C2PA';

  @override
  String get metadataProofManifest => 'Manifest dowodowy';

  @override
  String get metadataVerificationInfoTooltip => 'Co oznaczają te sprawdzenia?';

  @override
  String metadataSectionInfoSemanticsLabel(String section, String question) {
    return '$section. $question';
  }

  @override
  String get metadataVerificationInfoTitle => 'Co oznaczają te sprawdzenia';

  @override
  String get metadataVerificationInfoIntro =>
      'Znacznik oznacza, że ta część dowodu przeszła weryfikację.';

  @override
  String get metadataVerificationInfoDeviceAttestation =>
      'Ważna atestacja urządzenia może wykazać, że ten plik został przetworzony przez prawdziwą aplikację Divine. To nie pokazuje, jak nagrano materiał.';

  @override
  String get metadataVerificationInfoPgpSignature =>
      'Ważny podpis PGP pomaga ustalić, że gotowe wideo nie zmieniło się od chwili podpisania.';

  @override
  String get metadataVerificationInfoC2paCredentials =>
      'Zapis pochodzenia w standardzie branżowym, przenoszony wewnątrz pliku – dzięki temu sprawdzą go też aplikacje inne niż Divine.';

  @override
  String get metadataVerificationInfoProofManifest =>
      'Zapis ProofMode opublikowany razem z wideo: odcisk pliku i dołączone do niego dowody.';

  @override
  String get metadataVerificationInfoFootnote =>
      'Brak znacznika oznacza, że nie udało nam się potwierdzić tej części. Nie oznacza to, że film jest fałszywy.';

  @override
  String metadataVerificationInfoLearnMore(String url) {
    return 'Więcej informacji na $url';
  }

  @override
  String metadataVerificationCheckPassedSemanticsLabel(String check) {
    return '$check: weryfikacja zaliczona';
  }

  @override
  String metadataVerificationCheckUnconfirmedSemanticsLabel(String check) {
    return '$check: weryfikacja niepotwierdzona';
  }

  @override
  String get metadataCreatorLabel => 'Twórca';

  @override
  String get metadataCollaboratorsLabel => 'Współtwórcy';

  @override
  String get metadataInspiredByLabel => 'Zainspirowane przez';

  @override
  String get metadataRepostedByLabel => 'Repostowane przez';

  @override
  String get metadataInListsLabel => 'Na listach';

  @override
  String metadataMoreLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count więcej',
      many: '+$count więcej',
      few: '+$count więcej',
      one: '+$count więcej',
    );
    return '$_temp0';
  }

  @override
  String get metadataAllLists => 'Pokaż wszystkie';

  @override
  String get videoListsTitle => 'Listy z tym filmem';

  @override
  String get videoListsEmpty => 'Nie znaleziono list publicznych';

  @override
  String get videoListsIncomplete =>
      'Wyświetlane są ostatnio zaktualizowane listy.';

  @override
  String metadataMoreReposters(int count) {
    return '+$count więcej';
  }

  @override
  String metadataLoopsLabel(int count) {
    return 'Pętle';
  }

  @override
  String get metadataLikesLabel => 'Polubienia';

  @override
  String get metadataCommentsLabel => 'Komentarze';

  @override
  String get metadataRepostsLabel => 'Reposty';

  @override
  String get metadataVineStatsLabel => 'Na Vine';

  @override
  String metadataVineStatsLine(
    String loops,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$loops pętli · $likes polubień · $comments komentarzy · $reposts repostów';
  }

  @override
  String get metadataDivineStatsLabel => 'Na Divine';

  @override
  String metadataDivineStatsLine(
    String views,
    String likes,
    String comments,
    String reposts,
  ) {
    return '$views wyświetleń · $likes polubień · $comments komentarzy · $reposts repostów';
  }

  @override
  String metadataStatsLineWithoutVideoLoops(
    String likes,
    String comments,
    String reposts,
  ) {
    return '$likes polubień · $comments komentarzy · $reposts repostów';
  }

  @override
  String metadataPostedDateSemantics(String date) {
    return 'Opublikowano $date';
  }

  @override
  String get devOptionsTitle => 'Opcje dewelopera';

  @override
  String get devOptionsDisableDeveloperMode => 'Wyłącz tryb dewelopera';

  @override
  String get devOptionsDisableDeveloperModeSubtitle =>
      'Ukryj opcje deweloperskie w ustawieniach';

  @override
  String get devOptionsDisableDeveloperModeToast => 'Tryb dewelopera wyłączony';

  @override
  String get devOptionsShorebirdTitle => 'Poprawki Shorebird';

  @override
  String get devOptionsShorebirdPatchLabel => 'Aktywna poprawka';

  @override
  String get devOptionsShorebirdNoPatch => 'Brak zainstalowanej poprawki';

  @override
  String get devOptionsShorebirdUnavailable => 'Niedostępne w tej kompilacji';

  @override
  String get devOptionsShorebirdUnavailableSubtitle =>
      'Poprawki działają tylko w kompilacji utworzonej przez shorebird release.';

  @override
  String get devOptionsShorebirdLoading => 'Odczytywanie stanu poprawki…';

  @override
  String get devOptionsShorebirdNotChecked =>
      'Kanał testowy nie został jeszcze sprawdzony.';

  @override
  String get devOptionsShorebirdCheck => 'Sprawdź kanał testowy';

  @override
  String get devOptionsShorebirdApply => 'Zastosuj poprawkę testową';

  @override
  String get devOptionsShorebirdUseStable => 'Wróć do stabilnych aktualizacji';

  @override
  String get devOptionsShorebirdChecking => 'Sprawdzanie kanału testowego…';

  @override
  String get devOptionsShorebirdUpdateAvailable =>
      'Poprawka testowa jest gotowa do zastosowania.';

  @override
  String get devOptionsShorebirdUpToDate =>
      'Brak poprawki testowej dla tej wersji.';

  @override
  String get devOptionsShorebirdRestartRequired =>
      'Pobrano. Uruchom aplikację ponownie, aby ją wczytać.';

  @override
  String get devOptionsShorebirdRollbackRequired =>
      'Wycofanie jest gotowe. Uruchom ponownie, aby wrócić do wersji bazowej.';

  @override
  String get devOptionsShorebirdApplying => 'Pobieranie i instalowanie…';

  @override
  String get devOptionsShorebirdApplied =>
      'Zainstalowano. Uruchom aplikację ponownie, aby ją wczytać.';

  @override
  String get devOptionsShorebirdUnchanged =>
      'Nic nie zainstalowano. Sprawdź kanał testowy i spróbuj ponownie.';

  @override
  String get devOptionsShorebirdSelectingStableTrack =>
      'Wybieranie stabilnego kanału…';

  @override
  String get devOptionsShorebirdStableRestored =>
      'Wybrano stabilny kanał. Uruchom aplikację ponownie, aby sprawdzić stabilną poprawkę.';

  @override
  String get devOptionsShorebirdFailure =>
      'Nie udało się. Szczegóły znajdziesz w dziennikach.';

  @override
  String get devOptionsPageLoadTimes => 'Czasy ładowania stron';

  @override
  String get devOptionsNoPageLoads =>
      'Brak zarejestrowanych ładowań stron.\nPorusz się po aplikacji, żeby zobaczyć dane.';

  @override
  String devOptionsPageLoadVisible(String visibleMs, String dataMs) {
    return 'Widoczne: ${visibleMs}ms  |  Dane: ${dataMs}ms';
  }

  @override
  String get devOptionsSlowestScreens => 'Najwolniejsze ekrany';

  @override
  String get devOptionsVideoPlaybackFormat => 'Format odtwarzania wideo';

  @override
  String get devOptionsSwitchEnvironmentTitle => 'Przełączyć środowisko?';

  @override
  String devOptionsSwitchEnvironmentMessage(String envName) {
    return 'Przełączyć na $envName?\n\nTo wyczyści cache wideo i połączy ponownie z nowym przekaźnikiem.';
  }

  @override
  String get devOptionsCancel => 'Anuluj';

  @override
  String get devOptionsSwitch => 'Przełącz';

  @override
  String devOptionsSwitchedTo(String envName) {
    return 'Przełączono na $envName';
  }

  @override
  String devOptionsSwitchedFormat(String formatName) {
    return 'Przełączono na $formatName — cache wyczyszczony';
  }

  @override
  String get featureFlagTitle => 'Flagi funkcji';

  @override
  String get featureFlagResetAllTooltip =>
      'Zresetuj wszystkie flagi do domyślnych';

  @override
  String get featureFlagError => 'Błąd';

  @override
  String get relaySettingsTitle => 'Przekaźniki';

  @override
  String get relaySettingsInfoTitle =>
      'Divine to otwarty system - ty kontrolujesz swoje połączenia';

  @override
  String get relaySettingsInfoDescription =>
      'Te przekaźniki dystrybuują twoje treści w zdecentralizowanej sieci Nostr. Możesz dodawać lub usuwać przekaźniki według uznania.';

  @override
  String get relaySettingsLearnMoreNostr => 'Dowiedz się więcej o Nostr →';

  @override
  String get relaySettingsFindPublicRelays =>
      'Znajdź publiczne przekaźniki na nostr.co.uk →';

  @override
  String get relaySettingsAppNotFunctional => 'Aplikacja niedziałająca';

  @override
  String get relaySettingsRequiresRelay =>
      'Divine wymaga przynajmniej jednego przekaźnika, żeby wczytać filmy, publikować treści i synchronizować dane.';

  @override
  String get relaySettingsRestoreDefaultRelay => 'Przywróć domyślny przekaźnik';

  @override
  String get relaySettingsAddCustomRelay => 'Dodaj własny przekaźnik';

  @override
  String get relaySettingsAddRelay => 'Dodaj przekaźnik';

  @override
  String get relaySettingsRetry => 'Spróbuj ponownie';

  @override
  String get relaySettingsNoStats => 'Brak dostępnych statystyk';

  @override
  String get relaySettingsConnection => 'Połączenie';

  @override
  String get relaySettingsConnected => 'Połączono';

  @override
  String get relaySettingsDisconnected => 'Rozłączono';

  @override
  String get relaySettingsSessionDuration => 'Czas trwania sesji';

  @override
  String get relaySettingsLastConnected => 'Ostatnie połączenie';

  @override
  String get relaySettingsDisconnectedLabel => 'Rozłączono';

  @override
  String get relaySettingsReason => 'Powód';

  @override
  String get relaySettingsActiveSubscriptions => 'Aktywne subskrypcje';

  @override
  String get relaySettingsTotalSubscriptions => 'Łączna liczba subskrypcji';

  @override
  String get relaySettingsEventsReceived => 'Odebrane zdarzenia';

  @override
  String get relaySettingsEventsSent => 'Wysłane zdarzenia';

  @override
  String get relaySettingsRequestsThisSession => 'Żądania w tej sesji';

  @override
  String get relaySettingsFailedRequests => 'Nieudane żądania';

  @override
  String get relaySettingsLoadingRelayInfo =>
      'Wczytywanie informacji o przekaźniku...';

  @override
  String get relaySettingsAboutRelay => 'O przekaźniku';

  @override
  String get relaySettingsSupportedNips => 'Obsługiwane NIP-y';

  @override
  String get relaySettingsSoftware => 'Oprogramowanie';

  @override
  String get relaySettingsViewWebsite => 'Zobacz stronę';

  @override
  String get relaySettingsRemoveRelayTitle => 'Usunąć przekaźnik?';

  @override
  String relaySettingsRemoveRelayMessage(String relayUrl) {
    return 'Na pewno chcesz usunąć ten przekaźnik?\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveDefaultRelayTitle =>
      'Usunąć przekaźnik Divine?';

  @override
  String relaySettingsRemoveDefaultRelayMessage(String relayUrl) {
    return 'Usunięcie przekaźnika Divine pogorszy działanie aplikacji. Filmy, publikowanie i synchronizacja mogą być mniej niezawodne. Rób to tylko, jeśli znasz się na Nostr.\n\n$relayUrl';
  }

  @override
  String get relaySettingsRemoveRelayTooltip => 'Usuń przekaźnik';

  @override
  String get relaySettingsCancel => 'Anuluj';

  @override
  String get relaySettingsRemove => 'Usuń';

  @override
  String relaySettingsRemovedRelay(String relayUrl) {
    return 'Usunięto przekaźnik: $relayUrl';
  }

  @override
  String get relaySettingsFailedToRemoveRelay =>
      'Nie udało się usunąć przekaźnika';

  @override
  String get relaySettingsForcingReconnection =>
      'Wymuszanie ponownego połączenia z przekaźnikiem...';

  @override
  String relaySettingsConnectedToRelays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Połączono z $count przekaźnikami!',
      many: 'Połączono z $count przekaźnikami!',
      few: 'Połączono z $count przekaźnikami!',
      one: 'Połączono z 1 przekaźnikiem!',
    );
    return '$_temp0';
  }

  @override
  String get relaySettingsFailedToConnectCheck =>
      'Nie udało się połączyć z przekaźnikami. Sprawdź połączenie z siecią.';

  @override
  String get relaySettingsStillConnecting =>
      'Wciąż łączymy się z przekaźnikami. Daj nam chwilę.';

  @override
  String get relaySettingsSavedLocallyPublishPending =>
      'Zapisano na tym urządzeniu. Zsynchronizujemy to z Twoim kontem, gdy publikowanie znów zadziała.';

  @override
  String get relaySettingsAddRelayTitle => 'Dodaj przekaźnik';

  @override
  String get relaySettingsAddRelayPrompt =>
      'Wprowadź URL WebSocket przekaźnika, który chcesz dodać:';

  @override
  String get relaySettingsBrowsePublicRelays =>
      'Przeglądaj publiczne przekaźniki na nostr.co.uk';

  @override
  String get relaySettingsAdd => 'Dodaj';

  @override
  String relaySettingsAddedRelay(String relayUrl) {
    return 'Dodano przekaźnik: $relayUrl';
  }

  @override
  String get relaySettingsFailedToAddRelay =>
      'Nie udało się dodać przekaźnika. Sprawdź URL i spróbuj ponownie.';

  @override
  String get relaySettingsInvalidUrl =>
      'URL przekaźnika musi zaczynać się od wss:// lub ws://';

  @override
  String get relaySettingsInsecureUrl =>
      'URL przekaźnika musi używać wss:// (ws:// jest dozwolony tylko dla localhost)';

  @override
  String relaySettingsRestoredDefault(String defaultRelay) {
    return 'Przywrócono domyślny przekaźnik: $defaultRelay';
  }

  @override
  String get relaySettingsFailedToRestoreDefault =>
      'Nie udało się przywrócić domyślnego przekaźnika. Sprawdź połączenie z siecią.';

  @override
  String get relaySettingsCouldNotOpenBrowser =>
      'Nie można otworzyć przeglądarki';

  @override
  String get relaySettingsFailedToOpenLink => 'Nie udało się otworzyć linku';

  @override
  String get relaySettingsExternalRelay => 'Zewnętrzny przekaźnik';

  @override
  String get relaySettingsNotConnected => 'Niepołączony';

  @override
  String relaySettingsDisconnectedAgo(String duration) {
    return 'Rozłączono $duration temu';
  }

  @override
  String relaySettingsSubscriptionsSummary(int count) {
    return '$count sub.';
  }

  @override
  String relaySettingsEventsSummary(int countValue, String count) {
    return '$count zdarzeń';
  }

  @override
  String relaySettingsTimeAgo(String duration) {
    return '$duration temu';
  }

  @override
  String get nostrSettingsIntro =>
      'Divine używa protokołu Nostr do zdecentralizowanego publikowania. Twoje treści żyją na przekaźnikach, które wybierasz, a twoje klucze są twoją tożsamością.';

  @override
  String get nostrSettingsSectionNetwork => 'Sieć';

  @override
  String get nostrSettingsSectionAccount => 'Konto';

  @override
  String get nostrSettingsSectionDangerZone => 'Strefa zagrożenia';

  @override
  String get nostrSettingsRelays => 'Przekaźniki';

  @override
  String get nostrSettingsRelaysSubtitle =>
      'Zarządzaj połączeniami z przekaźnikami Nostr';

  @override
  String get nostrSettingsRelayDiagnostics => 'Diagnostyka przekaźników';

  @override
  String get nostrSettingsRelayDiagnosticsSubtitle =>
      'Debuguj łączność z przekaźnikami i problemy sieciowe';

  @override
  String get nostrSettingsMediaServers => 'Serwery mediów';

  @override
  String get nostrSettingsMediaServersSubtitle =>
      'Skonfiguruj serwery uploadu Blossom';

  @override
  String get settingsDeveloperOptions => 'Opcje deweloperskie';

  @override
  String get settingsDeveloperOptionsSubtitle =>
      'Przełącznik środowiska i ustawienia debugowania';

  @override
  String get nostrSettingsKeyManagement => 'Zarządzanie kluczami';

  @override
  String get nostrSettingsKeyManagementSubtitle =>
      'Eksportuj, twórz kopie zapasowe i przywracaj swoje klucze Nostr';

  @override
  String get nostrSettingsClientAttribution => 'Atrybucja klienta';

  @override
  String get nostrSettingsClientAttributionSubtitle =>
      'Dodawaj tag klienta Divine do publikowanych zdarzeń, aby inne aplikacje Nostr mogły je poprawnie przypisać. Bez niego zgłoszenia, które wysyłasz, mają mniejszą wagę przy przeglądzie przez naszych moderatorów. Listy, które zapisujesz bez niego, nie pojawiają się w sekcji Odkrywaj.';

  @override
  String get nostrSettingsMoveAccount => 'Przenieś swoje konto';

  @override
  String get nostrSettingsMoveAccountSubtitle =>
      'Pobierz swoje archiwum i przenieś posty oraz filmy do innego relaya lub serwera multimediów.';

  @override
  String get nostrSettingsRemoveKeys => 'Usuń klucze z urządzenia';

  @override
  String get nostrSettingsRemoveKeysSubtitle =>
      'Usuń swój klucz prywatny tylko z tego urządzenia. Twoje treści zostają na przekaźnikach, ale do ponownego dostępu do konta potrzebna będzie kopia zapasowa nsec.';

  @override
  String get nostrSettingsCouldNotRemoveKeys =>
      'Nie udało się usunąć tego konta z tego urządzenia. Spróbuj ponownie.';

  @override
  String get nostrSettingsDeleteAccount => 'Usuń konto i dane';

  @override
  String get nostrSettingsDeleteAccountSubtitle =>
      'Wysyła żądania usunięcia twoich treści i wylogowuje cię na tym urządzeniu. Przekaźniki, klienty, indeksy wyszukiwania i inne zalogowane urządzenia mogą zachować kopie.';

  @override
  String get relayDiagnosticTitle => 'Diagnostyka przekaźnika';

  @override
  String get relayDiagnosticRefreshTooltip => 'Odśwież diagnostykę';

  @override
  String relayDiagnosticLastRefresh(String time) {
    return 'Ostatnie odświeżenie: $time';
  }

  @override
  String get relayDiagnosticRelayStatus => 'Status przekaźnika';

  @override
  String get relayDiagnosticInitialized => 'Zainicjalizowany';

  @override
  String get relayDiagnosticReady => 'Gotowy';

  @override
  String get relayDiagnosticNotInitialized => 'Nie zainicjalizowany';

  @override
  String get relayDiagnosticDatabaseEvents => 'Zdarzenia w bazie danych';

  @override
  String get relayDiagnosticActiveSubscriptions => 'Aktywne subskrypcje';

  @override
  String get relayDiagnosticExternalRelays => 'Zewnętrzne przekaźniki';

  @override
  String get relayDiagnosticConfigured => 'Skonfigurowane';

  @override
  String relayDiagnosticRelayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count przekaźnika',
      many: '$count przekaźników',
      few: '$count przekaźniki',
      one: '1 przekaźnik',
    );
    return '$_temp0';
  }

  @override
  String get relayDiagnosticConnectedLabel => 'Połączono';

  @override
  String relayDiagnosticConnectedRatio(int connected, int total) {
    return '$connected/$total';
  }

  @override
  String get relayDiagnosticVideoEvents => 'Zdarzenia wideo';

  @override
  String get relayDiagnosticHomeFeed => 'Kanał główny';

  @override
  String relayDiagnosticVideosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filmu',
      many: '$count filmów',
      few: '$count filmy',
      one: '1 film',
    );
    return '$_temp0';
  }

  @override
  String get relayDiagnosticDiscovery => 'Odkrywanie';

  @override
  String get relayDiagnosticLoading => 'Wczytywanie';

  @override
  String get relayDiagnosticYes => 'Tak';

  @override
  String get relayDiagnosticNo => 'Nie';

  @override
  String get relayDiagnosticTestDirectQuery => 'Testuj bezpośrednie zapytanie';

  @override
  String get relayDiagnosticNetworkConnectivity => 'Łączność sieciowa';

  @override
  String get relayDiagnosticRunNetworkTest => 'Uruchom test sieci';

  @override
  String get relayDiagnosticBlossomServer => 'Serwer Blossom';

  @override
  String get relayDiagnosticTestAllEndpoints => 'Testuj wszystkie endpointy';

  @override
  String get relayDiagnosticStatus => 'Status';

  @override
  String get relayDiagnosticUrl => 'URL';

  @override
  String get relayDiagnosticError => 'Błąd';

  @override
  String get relayDiagnosticFunnelCakeApi => 'FunnelCake API';

  @override
  String get relayDiagnosticBaseUrl => 'Bazowy URL';

  @override
  String get relayDiagnosticSummary => 'Podsumowanie';

  @override
  String relayDiagnosticEndpointSummary(
    int successCount,
    int totalCount,
    int avgMs,
  ) {
    return '$successCount/$totalCount OK (śr. ${avgMs}ms)';
  }

  @override
  String get relayDiagnosticRetestAll => 'Retestuj wszystko';

  @override
  String get relayDiagnosticRetrying => 'Ponawianie...';

  @override
  String get relayDiagnosticRetryConnection => 'Ponów połączenie';

  @override
  String get relayDiagnosticTroubleshooting => 'Rozwiązywanie problemów';

  @override
  String get relayDiagnosticTroubleshootingGuide =>
      '• Zielony status = Połączono i działa\n• Czerwony status = Połączenie nieudane\n• Jeśli test sieci nie powiedzie się, sprawdź połączenie z internetem\n• Jeśli przekaźniki są skonfigurowane, ale nie połączone, dotknij \"Ponów połączenie\"\n• Zrzut ekranu tego ekranu pomoże w debugowaniu';

  @override
  String get relayDiagnosticAllEndpointsHealthy =>
      'Wszystkie endpointy REST działają!';

  @override
  String get relayDiagnosticSomeEndpointsFailed =>
      'Niektóre endpointy REST nie działają - zobacz szczegóły powyżej';

  @override
  String relayDiagnosticFoundVideoEvents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Znaleziono $count zdarzenia wideo w bazie',
      many: 'Znaleziono $count zdarzeń wideo w bazie',
      few: 'Znaleziono $count zdarzenia wideo w bazie',
      one: 'Znaleziono 1 zdarzenie wideo w bazie',
    );
    return '$_temp0';
  }

  @override
  String get relayDiagnosticQueryFailed =>
      'Zapytanie nieudane. Spróbuj ponownie.';

  @override
  String relayDiagnosticConnectedToRelays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Połączono z $count przekaźnikami!',
      many: 'Połączono z $count przekaźnikami!',
      few: 'Połączono z $count przekaźnikami!',
      one: 'Połączono z 1 przekaźnikiem!',
    );
    return '$_temp0';
  }

  @override
  String get relayDiagnosticFailedToConnect =>
      'Nie udało się połączyć z żadnym przekaźnikiem';

  @override
  String get relayDiagnosticConnectionRetryFailed =>
      'Ponowne połączenie nieudane. Spróbuj ponownie.';

  @override
  String get relayDiagnosticConnectedAuthenticated =>
      'Połączono i uwierzytelniono';

  @override
  String get relayDiagnosticConnectedOnly => 'Połączono';

  @override
  String get relayDiagnosticNotConnected => 'Nie połączono';

  @override
  String get relayDiagnosticNoRelaysConfigured =>
      'Brak skonfigurowanych przekaźników';

  @override
  String get relayDiagnosticFailed => 'Nieudane';

  @override
  String get notificationSettingsTitle => 'Powiadomienia';

  @override
  String get notificationSettingsResetTooltip => 'Zresetuj do domyślnych';

  @override
  String get notificationSettingsDelivery => 'Dostarczanie';

  @override
  String get notificationSettingsDeliveryInstant => 'Od razu';

  @override
  String get notificationSettingsDeliveryInstantSubtitle =>
      'Każde powiadomienie w chwili, gdy coś się dzieje';

  @override
  String get notificationSettingsDeliverySummarized => 'Podsumowanie';

  @override
  String get notificationSettingsDeliverySummarizedSubtitle =>
      'Mniej powiadomień: łączymy polubienia i reposty, a w nocy jest cisza';

  @override
  String get notificationSettingsTypes => 'Typy powiadomień';

  @override
  String get notificationSettingsLikes => 'Polubienia';

  @override
  String get notificationSettingsLikesSubtitle => 'Gdy ktoś polubi twoje filmy';

  @override
  String get notificationSettingsComments => 'Komentarze';

  @override
  String get notificationSettingsCommentsSubtitle =>
      'Gdy ktoś skomentuje twoje filmy';

  @override
  String get notificationSettingsFollows => 'Obserwacje';

  @override
  String get notificationSettingsFollowsSubtitle =>
      'Gdy ktoś zacznie cię obserwować';

  @override
  String get notificationSettingsMentions => 'Wzmianki';

  @override
  String get notificationSettingsMentionsSubtitle =>
      'Gdy zostaniesz wspomniany';

  @override
  String get notificationSettingsReposts => 'Reposty';

  @override
  String get notificationSettingsRepostsSubtitle =>
      'Gdy ktoś repostuje twoje filmy';

  @override
  String get notificationSettingsNewPosts => 'Nowe vine\'y';

  @override
  String get notificationSettingsNewPostsSubtitle =>
      'Gdy ktoś, kogo obserwujesz, publikuje';

  @override
  String get notificationSettingsCampaigns => 'Divine updates';

  @override
  String get notificationSettingsCampaignsSubtitle =>
      'Occasional product and community updates';

  @override
  String get notificationSettingsLiveActivityTitle =>
      'Pokazuj aktywność nowego posta na ekranie blokady';

  @override
  String get notificationSettingsLiveActivitySubtitle =>
      'Wyświetlenia, polubienia i komentarze z pierwszej godziny twojego posta';

  @override
  String get notificationSettingsLiveActivityUnavailable =>
      'Aktywności na żywo są wyłączone dla Divine w Ustawieniach iPhone\'a';

  @override
  String get notificationSettingsActions => 'Akcje';

  @override
  String get notificationSettingsMarkAllAsRead =>
      'Oznacz wszystkie jako przeczytane';

  @override
  String get notificationSettingsMarkAllAsReadSubtitle =>
      'Oznacz wszystkie powiadomienia jako przeczytane';

  @override
  String get notificationSettingsAllMarkedAsRead =>
      'Wszystkie powiadomienia oznaczone jako przeczytane';

  @override
  String get notificationSettingsMarkAllAsReadFailed =>
      'Nie udało się oznaczyć wszystkich jako przeczytane';

  @override
  String get notificationSettingsResetToDefaults =>
      'Ustawienia zresetowane do domyślnych';

  @override
  String get notificationSettingsAbout => 'O powiadomieniach';

  @override
  String get notificationSettingsAboutDescription =>
      'Powiadomienia są zasilane przez protokół Nostr. Aktualizacje w czasie rzeczywistym zależą od twojego połączenia z przekaźnikami Nostr. Niektóre powiadomienia mogą mieć opóźnienia.';

  @override
  String get safetySettingsShowDivineHostedOnly =>
      'Pokazuj tylko filmy hostowane na Divine';

  @override
  String get safetySettingsShowDivineHostedOnlySubtitle =>
      'Ukryj filmy serwowane z innych hostów mediów';

  @override
  String get safetySettingsModeration => 'Moderacja';

  @override
  String get safetySettingsBlockedUsers => 'Zablokowani użytkownicy';

  @override
  String get safetySettingsAgeVerification => 'Weryfikacja wieku';

  @override
  String get safetySettingsAgeConfirmation =>
      'Potwierdzam, że mam 18 lat lub więcej';

  @override
  String get safetySettingsAgeRequired =>
      'Wymagane do oglądania treści dla dorosłych';

  @override
  String get safetySettingsAgeRequiredWebNsfw =>
      'Odblokowuje filtry dotyczące alkoholu, tytoniu, narkotyków, wulgaryzmów i hazardu. Ustawienia treści NSFW są zarządzane na divine.video.';

  @override
  String get safetySettingsAgeLockedForMinor => 'Zablokowane dla twojego konta';

  @override
  String get safetySettingsAgeAccountNotConfirmed =>
      'Twoje konto nie zostało jeszcze potwierdzone, więc to ustawienie jest wstrzymane.';

  @override
  String get safetySettingsAgeCheckTryAgain => 'Spróbuj ponownie';

  @override
  String get safetySettingsAgeCheckInProgress => 'Sprawdzanie...';

  @override
  String get safetySettingsAgeCheckFailed =>
      'Nie można teraz sprawdzić Twojego konta. Spróbuj ponownie za chwilę.';

  @override
  String get safetySettingsDivine => 'Divine';

  @override
  String get safetySettingsDivineSubtitle =>
      'Oficjalna usługa moderacji (domyślnie włączona)';

  @override
  String get safetySettingsPeopleIFollow => 'Osoby, które obserwuję';

  @override
  String get safetySettingsPeopleIFollowSubtitle =>
      'Subskrybuj etykiety od osób, które obserwujesz';

  @override
  String get safetySettingsBlurDmVideoPreviews =>
      'Blur video previews in messages';

  @override
  String get safetySettingsBlurDmVideoPreviewsSubtitle =>
      'From people you follow and chats you\'ve replied in. Tap a video to watch it.';

  @override
  String get safetySettingsAddCustomLabeler => 'Dodaj własny etykietę';

  @override
  String get safetySettingsAddCustomLabelerHint => 'Wprowadź npub...';

  @override
  String get safetySettingsAddCustomLabelerListTitle => 'Dodaj własną etykietę';

  @override
  String get safetySettingsRemoveLabeler => 'Usuń etykietę';

  @override
  String get safetySettingsAddCustomLabelerListSubtitle =>
      'Wprowadź adres npub';

  @override
  String get safetySettingsNoBlockedUsers => 'Brak zablokowanych użytkowników';

  @override
  String get safetySettingsUnblock => 'Odblokuj';

  @override
  String get safetySettingsUserUnblocked => 'Użytkownik odblokowany';

  @override
  String get safetySettingsCancel => 'Anuluj';

  @override
  String get safetySettingsAdd => 'Dodaj';

  @override
  String get analyticsTitle => 'Statystyki twórcy';

  @override
  String get analyticsDiagnosticsTooltip => 'Diagnostyka';

  @override
  String get analyticsDiagnosticsSemanticLabel => 'Przełącz diagnostykę';

  @override
  String get analyticsRetry => 'Spróbuj ponownie';

  @override
  String get analyticsUnableToLoad => 'Nie można wczytać statystyk.';

  @override
  String get analyticsServerUnavailable =>
      'Serwer statystyk twórcy ma problemy. Spróbuj ponownie za chwilę.';

  @override
  String get analyticsConnectionIssue =>
      'Nie udało się połączyć ze statystykami twórcy. Sprawdź połączenie i spróbuj ponownie.';

  @override
  String get analyticsSignInRequired =>
      'Zaloguj się, żeby zobaczyć statystyki twórcy.';

  @override
  String get analyticsViewDataUnavailable =>
      'Wyświetlenia są aktualnie niedostępne z przekaźnika dla tych postów. Metryki polubień, komentarzy i repostów są nadal dokładne.';

  @override
  String get analyticsViewDataTitle => 'Dane wyświetleń';

  @override
  String get analyticsOlderVideosMissing =>
      'Liczymy tu tylko twoje najnowsze filmy. Starsze się nie wczytały.';

  @override
  String analyticsUpdatedTimestamp(String time) {
    return 'Zaktualizowano $time • Wyniki używają polubień, komentarzy, repostów i wyświetleń/pętli z Funnelcake, gdy są dostępne.';
  }

  @override
  String get analyticsVideos => 'Filmy';

  @override
  String get analyticsCreatorHighlights => 'Your creator highlights';

  @override
  String analyticsWeekRange(String start, String end) {
    return '$start – $end UTC';
  }

  @override
  String get analyticsWeeklyLoops => 'Loops (including partial plays)';

  @override
  String get analyticsWeeklyReactors => 'People who liked';

  @override
  String get analyticsWeeklyReposters => 'People who reposted';

  @override
  String get analyticsWeeklyCommenters => 'People who commented';

  @override
  String get analyticsWeeklyScope =>
      'Weekly activity can include posts you later removed.';

  @override
  String get analyticsFirstTen => '10 viewers on your earliest public video';

  @override
  String get analyticsHundredLoops => '100 loops last week';

  @override
  String analyticsRemixers(String count) {
    return 'Creators who remixed your latest post · $count';
  }

  @override
  String get analyticsWatchRemix => 'Watch latest remix';

  @override
  String get analyticsWeeklyTip =>
      'Try matching your last frame to your first for a seamless loop.';

  @override
  String get analyticsViews => 'Wyświetlenia';

  @override
  String get analyticsUniqueViewers => 'Unikalni widzowie';

  @override
  String get analyticsInteractions => 'Interakcje';

  @override
  String get analyticsEngagement => 'Zaangażowanie';

  @override
  String get analyticsFollowers => 'Obserwujących';

  @override
  String get analyticsAvgPerPost => 'Śr./post';

  @override
  String get analyticsInteractionMix => 'Miks interakcji';

  @override
  String get analyticsLikes => 'Polubienia';

  @override
  String get analyticsComments => 'Komentarze';

  @override
  String get analyticsReposts => 'Reposty';

  @override
  String get analyticsPerformanceHighlights => 'Najważniejsze wyniki';

  @override
  String get analyticsMostViewed => 'Najczęściej oglądane';

  @override
  String get analyticsMostDiscussed => 'Najczęściej dyskutowane';

  @override
  String get analyticsMostReposted => 'Najczęściej repostowane';

  @override
  String get analyticsNoVideosYet => 'Brak filmów';

  @override
  String get analyticsViewDataUnavailableShort => 'Dane wyświetleń niedostępne';

  @override
  String analyticsViewsCount(int countValue, String count) {
    return '$count wyświetleń';
  }

  @override
  String analyticsCommentsCount(int countValue, String count) {
    return '$count komentarzy';
  }

  @override
  String analyticsRepostsCount(int countValue, String count) {
    return '$count repostów';
  }

  @override
  String get analyticsTopContent => 'Najlepsze treści';

  @override
  String get analyticsPublishPrompt =>
      'Opublikuj kilka filmów, żeby zobaczyć rankingi.';

  @override
  String get analyticsYourSounds => 'Twoje dźwięki';

  @override
  String get analyticsYourSoundsExplainer =>
      'Filmy korzystające z każdego z twoich dźwięków, od początku. Najczęściej używane na górze.';

  @override
  String get analyticsYourSoundsEmpty =>
      'Nie masz jeszcze dźwięków. Prześlij jakiś albo udostępnij swoje audio do ponownego użycia i zobacz, jak daleko zajdzie.';

  @override
  String get analyticsEngagementRateExplainer =>
      'Prawa strona % = Wskaźnik zaangażowania (interakcje podzielone przez wyświetlenia).';

  @override
  String get analyticsEngagementRateNoViews =>
      'Wskaźnik zaangażowania wymaga danych wyświetleń; wartości pokazują się jako N/D, dopóki wyświetlenia nie są dostępne.';

  @override
  String get analyticsEngagementLabel => 'Zaangażowanie';

  @override
  String get analyticsViewsUnavailable => 'wyświetlenia niedostępne';

  @override
  String analyticsInteractionsCount(int countValue, String count) {
    return '$count interakcji';
  }

  @override
  String get analyticsPostAnalytics => 'Statystyki posta';

  @override
  String get analyticsOpenPost => 'Otwórz post';

  @override
  String get analyticsStatsOnTheirWay => 'Statystyki są w drodze';

  @override
  String analyticsNoViewsYet(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Jeszcze bez wyświetleń · online od $minutes min',
      many: 'Jeszcze bez wyświetleń · online od $minutes min',
      few: 'Jeszcze bez wyświetleń · online od $minutes min',
      one: 'Jeszcze bez wyświetleń · online od $minutes min',
    );
    return '$_temp0';
  }

  @override
  String get analyticsCantFindStats =>
      'Nie możemy znaleźć statystyk tego posta';

  @override
  String get analyticsViewPost => 'Zobacz post';

  @override
  String get analyticsStopLiveActivity =>
      'Zatrzymaj aktywność na ekranie blokady';

  @override
  String get analyticsRecentDailyInteractions => 'Niedawne dzienne interakcje';

  @override
  String get analyticsNoActivityYet => 'Brak aktywności w tym zakresie.';

  @override
  String get analyticsDailyInteractionsExplainer =>
      'Interakcje = polubienia + komentarze + reposty według daty posta.';

  @override
  String get analyticsDailyBarExplainer =>
      'Długość paska jest względem twojego największego dnia w tym oknie.';

  @override
  String get analyticsAudienceSnapshot => 'Snapshot widowni';

  @override
  String analyticsFollowersCount(String count) {
    return 'Obserwujących: $count';
  }

  @override
  String analyticsFollowingCount(String count) {
    return 'Obserwowanych: $count';
  }

  @override
  String get analyticsAudiencePlaceholder =>
      'Podziały widowni źródło/geo/czas pojawią się, gdy Funnelcake doda endpointy statystyk widowni.';

  @override
  String get analyticsSocialCountsInfoLabel =>
      'O liczbie osób, które cię obserwują';

  @override
  String get analyticsSocialCountsInfoTitle =>
      'O liczbie osób, które cię obserwują';

  @override
  String get analyticsFollowerCountsBody =>
      'Liczba osób, które cię obserwują, pokazuje, kto obserwuje cię na Divine.';

  @override
  String get analyticsSocialCountsLearnMore => 'Dowiedz się więcej';

  @override
  String analyticsSocialCountsLearnMoreSemantics(String url) {
    return 'Więcej informacji na $url';
  }

  @override
  String get analyticsRetention => 'Retencja';

  @override
  String get analyticsRetentionWithViews =>
      'Krzywa retencji i podział czasu oglądania pojawią się, gdy retencja per-sekundę/per-kubeł przyjdzie z Funnelcake.';

  @override
  String get analyticsRetentionWithoutViews =>
      'Dane retencji niedostępne, dopóki statystyki wyświetleń i czasu oglądania nie zostaną zwrócone przez Funnelcake.';

  @override
  String get analyticsDiagnostics => 'Diagnostyka';

  @override
  String analyticsDiagnosticsTotalVideos(int count) {
    return 'Łącznie filmów: $count';
  }

  @override
  String analyticsDiagnosticsWithViews(int count) {
    return 'Z wyświetleniami: $count';
  }

  @override
  String analyticsDiagnosticsMissingViews(int count) {
    return 'Brakujące wyświetlenia: $count';
  }

  @override
  String analyticsDiagnosticsHydratedBulk(int count) {
    return 'Nawodnione (bulk): $count';
  }

  @override
  String analyticsDiagnosticsHydratedViews(int count) {
    return 'Nawodnione (/views): $count';
  }

  @override
  String analyticsDiagnosticsSources(String sources) {
    return 'Źródła: $sources';
  }

  @override
  String analyticsDiagnosticsFailedSources(String sources) {
    return 'Źródła, które zawiodły: $sources';
  }

  @override
  String get analyticsDiagnosticsUseFixture => 'Użyj danych testowych';

  @override
  String get analyticsNa => 'N/D';

  @override
  String get authCreateNewAccount => 'Utwórz nowe konto Divine';

  @override
  String get authCreateNewAccountShort => 'Utwórz nowe konto';

  @override
  String get authSignInDifferentAccount => 'Zaloguj się na inne konto';

  @override
  String get authRegisteredKeyRecoveryDescription =>
      'Ten klucz jest już powiązany z kontem Divine. Zaloguj się za pomocą swojego adresu e-mail, aby je odzyskać.';

  @override
  String get authUseAnotherAccount => 'Użyj innego konta';

  @override
  String authContinueAs(String displayName) {
    return 'Kontynuuj jako $displayName';
  }

  @override
  String get authRecoveryDraftsOwner =>
      'Twoje szkice i klipy są zapisane dla tego konta';

  @override
  String get authRecoveryOtherAccountWarning =>
      'Zalogowanie się tutaj ukryje te szkice i klipy';

  @override
  String get authWatchClassicsAsGuest => 'Oglądaj klasyki jako gość';

  @override
  String get authTermsAgeConfirmation =>
      'By selecting an option below, you confirm you are at least 16 years old and agree to the ';

  @override
  String get authTermsOfService => 'Regulaminem';

  @override
  String get authPrivacyPolicy => 'Polityką prywatności';

  @override
  String get authTermsAnd => ', oraz ';

  @override
  String get authSafetyStandards => 'Standardami bezpieczeństwa';

  @override
  String get authAmberNotInstalled => 'Aplikacja Amber nie jest zainstalowana';

  @override
  String get authAmberConnectionFailed => 'Nie udało się połączyć z Amber';

  @override
  String get authPasswordResetSent =>
      'Jeśli konto z tym e-mailem istnieje, link do resetu hasła został wysłany.';

  @override
  String get authSignInTitle => 'Zaloguj się';

  @override
  String get authEmailLabel => 'E-mail';

  @override
  String get authPasswordLabel => 'Hasło';

  @override
  String get authConfirmPasswordLabel => 'Potwierdź hasło';

  @override
  String get authEmailRequired => 'E-mail jest wymagany';

  @override
  String get authEmailInvalid => 'Wprowadź prawidłowy e-mail';

  @override
  String get authPasswordRequired => 'Hasło jest wymagane';

  @override
  String get authConfirmPasswordRequired => 'Potwierdź swoje hasło';

  @override
  String get authPasswordsDoNotMatch => 'Hasła nie pasują do siebie';

  @override
  String get authForgotPassword => 'Zapomniałeś hasła?';

  @override
  String get authImportNostrKey => 'Importuj klucz Nostr';

  @override
  String get authConnectSignerApp => 'Połącz z aplikacją do podpisywania';

  @override
  String get authSignInWithAmber => 'Zaloguj się przez Amber';

  @override
  String get authSignInWithBrowserExtension =>
      'Zaloguj się przez rozszerzenie przeglądarki';

  @override
  String get authNip07ConnectionFailed =>
      'Nie udało się połączyć z rozszerzeniem przeglądarki.';

  @override
  String get authNip07ExtensionNotFound =>
      'Nie znaleziono rozszerzenia przeglądarki. Zainstaluj Alby, nos2x lub inne rozszerzenie zgodne z NIP-07.';

  @override
  String get authSignInOptionsTitle => 'Opcje logowania';

  @override
  String get authInfoEmailPasswordTitle => 'E-mail i hasło';

  @override
  String get authInfoEmailPasswordDescription =>
      'Zaloguj się na swoje konto Divine. Jeśli rejestrowałeś się z e-mailem i hasłem, użyj ich tutaj.';

  @override
  String get authInfoImportNostrKeyDescription =>
      'Masz już tożsamość Nostr? Importuj swój klucz prywatny nsec z innego klienta.';

  @override
  String get authInfoSignerAppTitle => 'Aplikacja do podpisywania';

  @override
  String get authInfoSignerAppDescription =>
      'Połącz przez zgodnego z NIP-46 zdalnego sygnatariusza, jak nsecBunker, dla lepszego bezpieczeństwa kluczy.';

  @override
  String get authInfoAmberTitle => 'Amber';

  @override
  String get authInfoAmberDescription =>
      'Użyj aplikacji Amber na Androidzie, żeby bezpiecznie zarządzać kluczami Nostr.';

  @override
  String get authInfoBrowserExtensionTitle => 'Rozszerzenie przeglądarki';

  @override
  String get authInfoBrowserExtensionDescription =>
      'Zaloguj się przez rozszerzenie przeglądarki NIP-07, takie jak Alby lub nos2x. Twoje klucze pozostają w rozszerzeniu — Divine nigdy ich nie widzi.';

  @override
  String get authSignInErrorInvalidCredentials =>
      'Nieprawidłowy e-mail lub hasło. Spróbuj ponownie.';

  @override
  String get authSignInErrorEmailNotVerified =>
      'Zweryfikuj swój e-mail przed zalogowaniem — sprawdź link w skrzynce odbiorczej.';

  @override
  String get authSignInErrorInvalidEmail =>
      'To nie wygląda na prawidłowy adres e-mail.';

  @override
  String get authSignInErrorNetwork =>
      'Nie można połączyć się z serwerem. Sprawdź połączenie i spróbuj ponownie.';

  @override
  String get authSignInErrorGeneric => 'Coś poszło nie tak. Spróbuj ponownie.';

  @override
  String get authContinueWithApple => 'Kontynuuj z Apple';

  @override
  String get authHostedOptions => 'TikTok and other sign-in options';

  @override
  String get authContinueWithGoogleOrApple => 'Kontynuuj z Google lub Apple';

  @override
  String get authContinueWithGoogle => 'Kontynuuj z Google';

  @override
  String get authContinueWithNostr => 'Kontynuuj z Nostr';

  @override
  String get authSocialSignInUnavailable =>
      'Ta metoda logowania nie jest dostępna na tym urządzeniu.';

  @override
  String get authSocialMailboxCodeTitle => 'Sprawdź pocztę';

  @override
  String get authSocialMailboxCodeBody =>
      'Właśnie wysłaliśmy Ci kod, żeby potwierdzić, że ten adres należy do Ciebie. Wpisz go, aby dokończyć logowanie. Jest ważny przez 5 minut.';

  @override
  String get authSocialMailboxCodeLabel => 'Kod';

  @override
  String get authSocialMailboxCodeSubmit => 'Dalej';

  @override
  String get authSocialMailboxCodeInvalid =>
      'Ten kod nie działa albo wygasł. Sprawdź go albo wróć i zacznij od nowa.';

  @override
  String get authSocialSignInAccountLinkRequired =>
      'Konto Divine z tym e-mailem już istnieje. Zaloguj się e-mailem i hasłem.';

  @override
  String get authSocialSignInEmailMissing =>
      'Potrzebujemy e-maila, żeby założyć konto. Udostępnij go przy logowaniu albo użyj e-maila i hasła.';

  @override
  String get authSocialSignInEmailNotVerified =>
      'Ten e-mail nie jest jeszcze zweryfikowany. Najpierw zweryfikuj go w Google lub Apple, a potem spróbuj ponownie.';

  @override
  String get authSignInOptionsHintPrefix =>
      'Nie wiesz, jak zalogowałeś się ostatnim razem? ';

  @override
  String get authSignInOptionsHintCta => 'Zobacz wszystkie opcje logowania';

  @override
  String get authCreateAccountTitle => 'Utwórz konto';

  @override
  String get authCreateAccountMarketingOptIn =>
      'Get Divine app updates and news';

  @override
  String get authSocialMarketingConsentTitle => 'Stay in the loop?';

  @override
  String get authSocialMarketingConsentBody =>
      'Get Divine Weekly highlights and app updates by email. No spam, unsubscribe anytime.';

  @override
  String get authSocialMarketingConsentOptIn => 'Yes, email me updates';

  @override
  String get authSocialMarketingConsentDecline => 'No thanks';

  @override
  String get authContinueWithEmail => 'Kontynuuj przez e-mail';

  @override
  String get authSkipConfirmTitle => 'Konto bez kopii zapasowej';

  @override
  String get authSkipConfirmRecommendEmail =>
      'Jeśli zgubisz to urządzenie lub usuniesz dane aplikacji albo przeglądarki, możesz na zawsze stracić dostęp do konta.';

  @override
  String get authRecoveryReminder =>
      'Póki masz dostęp do tego urządzenia, możesz dodać adres e-mail i hasło w ustawieniach.';

  @override
  String get authAddEmailPassword => 'Dodaj e-mail i hasło';

  @override
  String get authUseThisDeviceOnly => 'Używaj tylko tego urządzenia';

  @override
  String get authCompleteRegistration => 'Dokończ rejestrację';

  @override
  String get authVerifying => 'Weryfikowanie...';

  @override
  String get authVerificationLinkSent => 'Wysłaliśmy link weryfikacyjny do:';

  @override
  String get authClickVerificationLink =>
      'Kliknij link w e-mailu, żeby\ndokończyć rejestrację.';

  @override
  String get authPleaseWaitVerifying => 'Czekaj, weryfikujemy twój e-mail...';

  @override
  String get authWaitingForVerification => 'Czekam na weryfikację';

  @override
  String get authOpenEmailApp => 'Otwórz aplikację e-mail';

  @override
  String get authVerificationPinPrompt => 'Albo wpisz 6-cyfrowy kod z e-maila';

  @override
  String get authVerificationPinFieldLabel => '6-cyfrowy kod';

  @override
  String get authVerificationPinSubmit => 'Zweryfikuj kod';

  @override
  String get authVerificationResendPrompt => 'Nie dotarło?';

  @override
  String get authVerificationResend => 'Wyślij ponownie';

  @override
  String authVerificationResendCooldown(String time) {
    return 'Wyślij ponownie za $time';
  }

  @override
  String get authVerificationResendFailed =>
      'Nie udało się wysłać e-maila ponownie. Spróbuj jeszcze raz.';

  @override
  String get authVerificationResendExpired =>
      'Ta rejestracja wygasła. Zacznij od nowa, aby dostać świeży kod.';

  @override
  String get authVerificationResendUnavailable =>
      'Ponowne wysłanie jest teraz niedostępne. Użyj 6-cyfrowego kodu z e-maila, który już wysłaliśmy.';

  @override
  String get authVerificationPollingStopped =>
      'Przestaliśmy sprawdzać za ciebie. Wpisz 6-cyfrowy kod z e-maila, aby dokończyć logowanie.';

  @override
  String get authWelcomeToDivine => 'Witaj w Divine!';

  @override
  String get authEmailVerified => 'Twój e-mail został zweryfikowany.';

  @override
  String get authSigningYouIn => 'Logujemy cię';

  @override
  String get authErrorTitle => 'O nie.';

  @override
  String get authVerificationFailed =>
      'Nie udało nam się zweryfikować twojego e-maila.\nSpróbuj ponownie.';

  @override
  String get authStartOver => 'Zacznij od nowa';

  @override
  String get authEmailVerifiedLogin =>
      'E-mail zweryfikowany! Zaloguj się, żeby kontynuować.';

  @override
  String get authVerificationLinkExpired =>
      'Ten link weryfikacyjny nie jest już ważny.';

  @override
  String get authVerificationConnectionError =>
      'Nie można zweryfikować e-maila. Sprawdź połączenie i spróbuj ponownie.';

  @override
  String get authTryAgain => 'Spróbuj ponownie';

  @override
  String get authContactSupport => 'Skontaktuj się z pomocą';

  @override
  String authCouldNotOpenEmail(String email) {
    return 'Nie można otworzyć $email';
  }

  @override
  String get authGeneratingConnection => 'Generowanie połączenia...';

  @override
  String get authConnectedAuthenticating => 'Połączono! Uwierzytelnianie...';

  @override
  String get authConnectionTimedOut => 'Przekroczono czas połączenia';

  @override
  String get authApproveConnection =>
      'Upewnij się, że zatwierdziłeś połączenie w aplikacji do podpisywania.';

  @override
  String get authConnectionCancelled => 'Połączenie anulowane';

  @override
  String get authConnectionCancelledMessage => 'Połączenie zostało anulowane.';

  @override
  String get authConnectionFailed => 'Połączenie nieudane';

  @override
  String get authUnknownError => 'Wystąpił nieznany błąd.';

  @override
  String get authNostrConnectStartFailed =>
      'Nie udało się połączyć z aplikacją do podpisywania. Sprawdź połączenie i spróbuj ponownie.';

  @override
  String get authNostrConnectInvalidSession =>
      'Ten link do połączenia jest już nieważny. Utwórz nowy.';

  @override
  String get authNostrConnectSetupFailed =>
      'Prawie gotowe — nie udało się dokończyć logowania. Spróbuj ponownie.';

  @override
  String get authUrlCopied => 'URL skopiowany do schowka';

  @override
  String get authConnectToDivine => 'Połącz z Divine';

  @override
  String get authPasteBunkerUrl => 'Wklej URL bunker://';

  @override
  String get authBunkerUrlHint => 'URL bunker://';

  @override
  String get authInvalidBunkerUrl =>
      'Nieprawidłowy URL bunker. Powinien zaczynać się od bunker://';

  @override
  String get authScanSignerApp =>
      'Zeskanuj aplikacją\ndo podpisywania, żeby połączyć.';

  @override
  String authWaitingForConnection(int seconds) {
    return 'Czekam na połączenie... ${seconds}s';
  }

  @override
  String get authCopyUrl => 'Kopiuj URL';

  @override
  String get authShare => 'Udostępnij';

  @override
  String get authAddBunker => 'Dodaj bunker';

  @override
  String get authCompatibleSignerApps =>
      'Kompatybilne aplikacje do podpisywania';

  @override
  String get authFailedToConnect => 'Nie udało się połączyć';

  @override
  String get authResetPasswordTitle => 'Zresetuj hasło';

  @override
  String get authResetPasswordSubtitle =>
      'Wprowadź nowe hasło. Musi mieć przynajmniej 8 znaków.';

  @override
  String get authNewPasswordLabel => 'Nowe hasło';

  @override
  String get authConfirmNewPasswordLabel => 'Potwierdź nowe hasło';

  @override
  String get authPasswordTooShort => 'Hasło musi mieć przynajmniej 8 znaków';

  @override
  String get authPasswordTooWeak =>
      'To hasło zbyt łatwo odgadnąć. Użyj przynajmniej 8 znaków i unikaj popularnych haseł.';

  @override
  String get authPasswordResetSuccess => 'Reset hasła udany. Zaloguj się.';

  @override
  String get authPasswordResetFailed => 'Reset hasła nieudany';

  @override
  String get authUnexpectedError =>
      'Wystąpił nieoczekiwany błąd. Spróbuj ponownie.';

  @override
  String get authUpdatePassword => 'Zaktualizuj hasło';

  @override
  String get authSecureAccountTitle => 'Zabezpiecz konto';

  @override
  String get authUnableToAccessKeys =>
      'Nie można uzyskać dostępu do twoich kluczy. Spróbuj ponownie.';

  @override
  String get authRegistrationFailed => 'Rejestracja nieudana';

  @override
  String get authRegistrationComplete =>
      'Rejestracja ukończona. Sprawdź e-mail.';

  @override
  String get authSecureAccountAlreadyRegistered =>
      'Looks like an account already exists. Try a different email, or sign in to the existing account with this email address. If neither works, contact support.';

  @override
  String get authFailedToSendResetEmail =>
      'Nie udało się wysłać e-maila z resetem.';

  @override
  String get authSending => 'Wysyłanie...';

  @override
  String get authSignInButton => 'Zaloguj się';

  @override
  String get authVerificationErrorTimeout =>
      'Weryfikacja przekroczyła czas. Spróbuj zarejestrować się ponownie.';

  @override
  String get authVerificationErrorMissingCode =>
      'Weryfikacja nieudana — brak kodu autoryzacyjnego.';

  @override
  String get authVerificationErrorPollFailed =>
      'Weryfikacja nieudana. Spróbuj ponownie.';

  @override
  String get authVerificationErrorNetworkExchange =>
      'Błąd sieci podczas logowania. Spróbuj ponownie.';

  @override
  String get authVerificationErrorOAuthExchange =>
      'Weryfikacja nieudana. Spróbuj zarejestrować się ponownie.';

  @override
  String get authVerificationErrorSignInFailed =>
      'Logowanie nieudane. Spróbuj zalogować się ręcznie.';

  @override
  String get authVerificationEmailAlreadyRegistered =>
      'Ten adres e-mail jest już zarejestrowany. Zaloguj się zamiast tego.';

  @override
  String get authVerificationErrorPinInvalid =>
      'Ten kod nie pasuje. Sprawdź go i spróbuj ponownie.';

  @override
  String get authVerificationErrorPinExpired =>
      'Ten kod wygasł. Dotknij Wyślij ponownie, aby otrzymać nowy.';

  @override
  String get authVerificationErrorPinLocked =>
      'Zbyt wiele prób. Dotknij Wyślij ponownie, aby otrzymać nowy kod.';

  @override
  String get authVerificationErrorPinFailed =>
      'Nie udało się zweryfikować tego kodu. Spróbuj ponownie.';

  @override
  String get authVerificationErrorPinUnavailable =>
      'Wpisywanie kodu jest teraz niedostępne. Dotknij linku w e-mailu albo wyślij ponownie, aby otrzymać nowy.';

  @override
  String get shareSheetSave => 'Zapisz';

  @override
  String get shareSheetRemoveFromSaved => 'Usuń z zapisanych';

  @override
  String get shareSheetSaveToGallery => 'Zapisz w galerii';

  @override
  String get shareSheetSaveWithWatermark => 'Zapisz ze znakiem wodnym';

  @override
  String get dmVideoUnavailable => 'Nie udało się otworzyć tego filmu';

  @override
  String get dmVideoSent => 'Film wysłany';

  @override
  String get dmVideoSendFailed => 'Nie udało się wysłać filmu';

  @override
  String get dmVideoSendConnectionLost =>
      'Połączenie zostało przerwane podczas wysyłania. Spróbuj ponownie.';

  @override
  String get dmDraftSendConnectionLost =>
      'Połączenie zostało przerwane podczas wysyłania szkicu. Spróbuj ponownie.';

  @override
  String get dmVideoSendServerError =>
      'Nasz serwer miał problem. Spróbuj ponownie za chwilę.';

  @override
  String get dmDraftSendServerError =>
      'Nasz serwer miał problem podczas wysyłania szkicu. Spróbuj ponownie za chwilę.';

  @override
  String dmVideoTooLarge(String maxMegabytes) {
    return 'Ten film jest za duży, żeby go wysłać. Wybierz film poniżej $maxMegabytes MB';
  }

  @override
  String get dmAttachClipFromLibrary => 'Klip z twojej biblioteki';

  @override
  String get dmAttachVideoFromGallery => 'Film z twojej galerii';

  @override
  String get dmAttachDraftFromLibrary => 'Wersja robocza z twojej biblioteki';

  @override
  String get dmDraftPickerTitle => 'Dodaj wersję roboczą';

  @override
  String get dmComposerShowEmoji => 'Pokaż emoji';

  @override
  String get dmComposerShowKeyboard => 'Pokaż klawiaturę';

  @override
  String get dmWatchTogether => 'Watch or create together';

  @override
  String get dmShareSix => 'Share Six at Six';

  @override
  String get dmInviteWeekAction => 'Invite to create for seven days';

  @override
  String get dmInviteWeek =>
      'Want to make clips together for seven days? Tap Watch or create together to join. Skip any day or leave whenever you like.';

  @override
  String get dmAcceptWeek => 'I’m in! Let’s make clips together this week.';

  @override
  String get dmExitWeek => 'I’m leaving our clip week.';

  @override
  String get dmDeclineWeek => 'No thanks, I’ll skip this week.';

  @override
  String get dmCancelWeek => 'I’m cancelling my clip week invitation.';

  @override
  String get dmWeekClosed => 'No shared activities are available right now.';

  @override
  String get dmWeekStale =>
      'Clear the current draft and choose an activity again.';

  @override
  String get dmAttachRecordVideo => 'Nagraj wideo';

  @override
  String get dmComposerAttachmentVideo => 'Wideo';

  @override
  String get dmComposerAttachmentDraft => 'Szkic';

  @override
  String get dmAttachSticker => 'Dodaj naklejkę';

  @override
  String get dmSticker => 'Naklejka';

  @override
  String dmStickerLabel(String name) {
    return 'Naklejka: $name';
  }

  @override
  String get dmShareNoticeTitle => 'Druga osoba może użyć tego, co wysyłasz';

  @override
  String get dmClipBadge => 'Klip';

  @override
  String get dmVideoCardTapToLoad => 'Tap to load';

  @override
  String get dmVideoCardMarkedSensitive => 'Marked sensitive by sender';

  @override
  String get dmVideoCardTapToWatch => 'Tap to watch';

  @override
  String get dmVideoCardHiddenSenderBlocked => 'Hidden: sender blocked';

  @override
  String get dmVideoCardHiddenSenderMuted => 'Hidden: sender muted';

  @override
  String get dmClipChecking => 'Sprawdzamy, czy ten klip nagrano w Divine…';

  @override
  String get dmClipNotVerified =>
      'Nie udało się potwierdzić, że nagrano to kamerą Divine, więc nie trafiło do twoich klipów.';

  @override
  String get dmClipCheckUnavailable =>
      'Nie można teraz sprawdzić tego klipu. Spróbuj ponownie za chwilę.';

  @override
  String get dmPendingVideoWaiting => 'Oczekiwanie…';

  @override
  String get dmPendingVideoPreparing => 'Przygotowywanie…';

  @override
  String dmPendingVideoUploading(String percent) {
    return 'Przesyłanie $percent';
  }

  @override
  String get dmPendingVideoSending => 'Wysyłanie…';

  @override
  String get dmPendingVideoRemove => 'Usuń';

  @override
  String dmPendingVideoSemantics(String percent) {
    return 'Wysyłanie filmu, $percent';
  }

  @override
  String get dmPendingVideoFailedSemantics => 'Nie udało się wysłać filmu';

  @override
  String get dmClipNotVerifiedWarning =>
      'Nie udało się potwierdzić, że ten klip nagrano kamerą Divine, więc druga osoba nie doda go do swoich klipów.';

  @override
  String get dmClipSendAnyway => 'Wyślij mimo to';

  @override
  String get dmClipNotVerifiedOutcome =>
      'Nie udało się zweryfikować klipu. Otwórz czat, aby wysłać go mimo to.';

  @override
  String get dmPendingClipNotVerifiedSemantics => 'Klip jeszcze nie wysłany';

  @override
  String get dmAttachReuseNotice =>
      'Druga osoba może dodać to, co wysyłasz, do swoich klipów i to opublikować. Pojawisz się jako źródło.';

  @override
  String dmClipsPartlySent(int sent, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Wysłano $sent z $total klipu. Reszta nie dotarła.',
      many: 'Wysłano $sent z $total klipów. Reszta nie dotarła.',
      few: 'Wysłano $sent z $total klipów. Reszta nie dotarła.',
      one: 'Wysłano $sent z $total klipu. Reszta nie dotarła.',
    );
    return '$_temp0';
  }

  @override
  String get shareSheetSaveVideo => 'Zapisz film';

  @override
  String get shareSheetAddToClips => 'Dodaj do klipów';

  @override
  String get shareSheetNameClipTitle => 'Nazwij ten klip';

  @override
  String get shareSheetNameClipSubtitle =>
      'Wybierz nazwę, którą rozpoznasz w swojej bibliotece.';

  @override
  String get shareSheetClipTitleLabel => 'Tytuł klipu';

  @override
  String get shareSheetSaveClip => 'Zapisz klip';

  @override
  String shareSheetSavedClipToClips(String title) {
    return 'Zapisano „$title” do klipów';
  }

  @override
  String get shareSheetUntitledClip => 'Klip bez tytułu';

  @override
  String get shareSheetAddToClipsFailed => 'Nie można dodać do klipów';

  @override
  String get remixBlockedByCreator => 'Ta osoba nie pozwala na remiksy.';

  @override
  String get remixConsentCheckFailed =>
      'Nie udało się sprawdzić, czy ten film można remiksować. Spróbuj ponownie.';

  @override
  String get remixStartFailed =>
      'Nie udało się rozpocząć remiksu. Spróbuj ponownie.';

  @override
  String get remixNoCameraProofTitle => 'Brak dowodu z kamery';

  @override
  String get remixNoCameraProofBody =>
      'Nie znaleźliśmy dowodu C2PA, że ten film nagrano kamerą Divine. Bez tego dowodu nie możesz zremiksować filmu ani dodać go do swoich klipów.';

  @override
  String get libraryClipNoCameraProof =>
      'Nie znaleźliśmy dowodu C2PA, że ten klip nagrano kamerą Divine. Bez tego dowodu nie możesz go użyć. Klip zostaje w twojej bibliotece.';

  @override
  String get libraryClipsNoCameraProof =>
      'Nie znaleźliśmy dowodu C2PA, że niektóre z tych klipów nagrano kamerą Divine. Usunęliśmy je z twojego wyboru. Zostają w twojej bibliotece.';

  @override
  String get remixSettingSaveFailed =>
      'Nie udało się zaktualizować ustawienia remiksów. Spróbuj ponownie.';

  @override
  String get remixSettingAllowTitle => 'Pozwól innym remiksować moje filmy';

  @override
  String get remixSettingAllowSubtitle =>
      'Inni mogą używać twoich filmów jako klipów we własnych postach.';

  @override
  String videoMetadataClipCreditRow(String name) {
    return 'Używa klipu od $name';
  }

  @override
  String get metadataRemixAction => 'Zremiksuj';

  @override
  String get remixWebAppNudge => 'Remiksy tworzy się w aplikacji Divine.';

  @override
  String get remixWebGetTheApp => 'Pobierz aplikację';

  @override
  String get metadataRemixesLabel => 'Remiksy';

  @override
  String get metadataReportRemix => 'Zgłoś ten remiks';

  @override
  String get shareSheetAddToList => 'Dodaj do listy';

  @override
  String get shareSheetCopy => 'Kopiuj';

  @override
  String get shareSheetShareVia => 'Udostępnij przez';

  @override
  String get shareSheetInstagramStories => 'Instagram Stories';

  @override
  String get shareSheetEventJson => 'JSON zdarzenia';

  @override
  String get shareSheetEventId => 'ID zdarzenia';

  @override
  String get shareSheetMoreActions => 'Więcej akcji';

  @override
  String get shareSheetCrosspost => 'Crosspostuj';

  @override
  String get crosspostSheetTitle => 'Crosspostuj ten film';

  @override
  String get crosspostSheetSubtitle =>
      'Wyślij go na połączone platformy. Publikacja może potrwać kilka minut.';

  @override
  String get crosspostStarted => 'Publikowanie na innych platformach w tle.';

  @override
  String get crosspostSubmit => 'Crosspostuj';

  @override
  String get crosspostStatusQueued => 'W kolejce';

  @override
  String get crosspostStatusUploading => 'Przesyłanie';

  @override
  String get crosspostStatusProcessing => 'Przetwarzanie';

  @override
  String get crosspostStatusPosted => 'Opublikowano';

  @override
  String get crosspostStatusFailed => 'Niepowodzenie';

  @override
  String get crosspostStatusSkipped => 'Pominięto';

  @override
  String get crosspostStatusNeedsReauth => 'Wymaga ponownego połączenia';

  @override
  String get crosspostViewPost => 'Zobacz post';

  @override
  String crosspostReconnectPrompt(String platform) {
    return 'Połącz ponownie $platform w ustawieniach crosspostingu, aby kontynuować publikowanie.';
  }

  @override
  String get crosspostReconnect => 'Połącz ponownie';

  @override
  String get crosspostErrorNotOwner =>
      'Crosspostować można tylko własne filmy.';

  @override
  String get crosspostErrorNotEligible =>
      'Ten film nie kwalifikuje się do crosspostingu.';

  @override
  String get crosspostErrorNotConnected => 'Ta platforma nie jest połączona.';

  @override
  String get crosspostErrorUnauthorized =>
      'Połącz konto ponownie i spróbuj jeszcze raz.';

  @override
  String get crosspostErrorNetwork =>
      'Nie udało się połączyć z usługą crosspostingu. Spróbuj ponownie za chwilę.';

  @override
  String get crosspostFailedGeneric => 'Crossposting nie powiódł się.';

  @override
  String crosspostPlatformFailure(String platform, String reason) {
    return '$platform: $reason';
  }

  @override
  String get crosspostStillWorking =>
      'Wciąż pracujemy. Możesz to zamknąć — publikowanie będzie kontynuowane w tle.';

  @override
  String get crosspostDone => 'Gotowe';

  @override
  String get watermarkDownloadSavedToCameraRoll => 'Zapisano w rolce aparatu';

  @override
  String get watermarkDownloadShare => 'Udostępnij';

  @override
  String get watermarkDownloadDone => 'Gotowe';

  @override
  String get watermarkDownloadPhotosAccessNeeded => 'Potrzebny dostęp do zdjęć';

  @override
  String get watermarkDownloadPhotosAccessDescription =>
      'Aby zapisać filmy, zezwól na dostęp do Zdjęć w Ustawieniach.';

  @override
  String get watermarkDownloadOpenSettings => 'Otwórz Ustawienia';

  @override
  String get watermarkDownloadNotNow => 'Nie teraz';

  @override
  String get watermarkDownloadFailed => 'Pobieranie nieudane';

  @override
  String get watermarkDownloadDismiss => 'Odrzuć';

  @override
  String get watermarkDownloadStageDownloading => 'Pobieranie filmu';

  @override
  String get watermarkDownloadStageWatermarking => 'Dodawanie znaku wodnego';

  @override
  String get watermarkDownloadStageSaving => 'Zapisywanie w rolce aparatu';

  @override
  String get watermarkDownloadStageDownloadingDesc =>
      'Pobieranie filmu z sieci...';

  @override
  String get watermarkDownloadStageWatermarkingDesc =>
      'Nakładanie znaku wodnego Divine...';

  @override
  String get watermarkDownloadStageSavingDesc =>
      'Zapisywanie filmu ze znakiem wodnym w rolce aparatu...';

  @override
  String get instagramStoryShareOpening => 'Otwieranie Instagrama';

  @override
  String get instagramStoryShareFailed =>
      'Nie udało się udostępnić na Instagramie';

  @override
  String get shareMenuBookmarks => 'Zakładki';

  @override
  String shareMenuFollowSetsAvailable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count zestawu obserwowanych dostępne',
      many: '$count zestawów obserwowanych dostępnych',
      few: '$count zestawy obserwowanych dostępne',
      one: '1 zestaw obserwowanych dostępny',
    );
    return '$_temp0';
  }

  @override
  String get peopleListsAddToList => 'Dodaj do listy';

  @override
  String get peopleListsEmptyTitle => 'Brak list';

  @override
  String get peopleListsEmptySubtitle =>
      'Utwórz listę, aby zacząć grupować osoby.';

  @override
  String get peopleListsNewListTitle => 'Nowa lista';

  @override
  String get peopleListsRouteTitle => 'Lista osób';

  @override
  String get peopleListsListNameLabel => 'Nazwa listy';

  @override
  String get peopleListsListNameHint => 'Bliscy znajomi';

  @override
  String get peopleListsCreateButton => 'Utwórz';

  @override
  String get peopleListsAddPeopleTitle => 'Dodaj osoby';

  @override
  String get peopleListsAddPeopleTooltip => 'Dodaj osoby';

  @override
  String get peopleListsAddPeopleSemanticLabel => 'Dodaj osoby do listy';

  @override
  String get peopleListsListNotFoundTitle => 'Lista nie znaleziona';

  @override
  String get peopleListsListNotFoundSubtitle =>
      'Lista nie znaleziona. Mogła zostać usunięta.';

  @override
  String get peopleListsListDeletedSubtitle =>
      'Ta lista mogła zostać usunięta.';

  @override
  String get peopleListsNoPeopleTitle => 'Brak osób na tej liście';

  @override
  String get peopleListsNoPeopleSubtitle => 'Dodaj osoby, aby zacząć';

  @override
  String get peopleListsAllMembersHiddenTitle => 'Everyone here is hidden';

  @override
  String get peopleListsAllMembersHiddenSubtitle =>
      'Blocked and muted accounts don\'t show up in lists.';

  @override
  String get peopleListsNoVideosTitle => 'Brak filmów';

  @override
  String get peopleListsNoVideosSubtitle =>
      'Filmy od członków listy pojawią się tutaj';

  @override
  String get peopleListsFailedToLoadVideos => 'Nie udało się załadować filmów';

  @override
  String get peopleListsVideoNotAvailable => 'Film niedostępny';

  @override
  String get peopleListsErrorLoadingVideos => 'Błąd podczas ładowania filmów';

  @override
  String get peopleListsNoPeopleToAdd => 'Brak osób dostępnych do dodania.';

  @override
  String peopleListsAddToListName(String name) {
    return 'Dodaj do $name';
  }

  @override
  String get peopleListsAddPeopleError =>
      'Nie udało się załadować osób. Spróbuj ponownie.';

  @override
  String get peopleListsAddPeopleRetry => 'Spróbuj ponownie';

  @override
  String peopleListsInNLists(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Na $count listach',
      many: 'Na $count listach',
      few: 'Na $count listach',
      one: 'Na 1 liście',
    );
    return '$_temp0';
  }

  @override
  String peopleListsRemoveConfirmTitle(String name) {
    return 'Usunąć $name?';
  }

  @override
  String get peopleListsRemoveConfirmBody =>
      'Osoba zostanie usunięta z tej listy.';

  @override
  String get peopleListsRemove => 'Usuń';

  @override
  String peopleListsRemovedFromList(String name) {
    return 'Usunięto $name z listy';
  }

  @override
  String get peopleListsUndo => 'Cofnij';

  @override
  String peopleListsProfileLongPressHint(String name) {
    return 'Profil $name. Przytrzymaj, aby usunąć.';
  }

  @override
  String peopleListsViewProfileHint(String name) {
    return 'Zobacz profil $name';
  }

  @override
  String get shareMenuEditVideo => 'Edytuj film';

  @override
  String get shareMenuDeleteVideo => 'Usuń film';

  @override
  String shareMenuVideoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filmu',
      many: '$count filmów',
      few: '$count filmy',
      one: '1 film',
    );
    return '$_temp0';
  }

  @override
  String get shareMenuDeleteConfirmation =>
      'To trwale usunie ten film z Divine. Może nadal pojawiać się w zewnętrznych klientach Nostr, które używają innych przekaźników.';

  @override
  String get shareMenuCancel => 'Anuluj';

  @override
  String get shareMenuDelete => 'Usuń';

  @override
  String get shareMenuDeleteFailedNotInitialized =>
      'Usuwanie nie jest jeszcze gotowe. Spróbuj ponownie za chwilę.';

  @override
  String get shareMenuDeleteFailedNotOwner =>
      'Możesz usuwać tylko własne filmy.';

  @override
  String get shareMenuDeleteFailedNotAuthenticated =>
      'Zaloguj się ponownie i spróbuj usunąć.';

  @override
  String get shareMenuDeleteFailedCouldNotSign =>
      'Nie udało się podpisać żądania usunięcia. Spróbuj ponownie.';

  @override
  String get shareMenuDeleteFailedRelayRejected =>
      'Przekaźnik nie przyjął tego żądania usunięcia. Spróbuj ponownie za chwilę.';

  @override
  String get shareMenuDeleteFailedAccountRestricted =>
      'Your account is restricted, so this delete request couldn\'t be sent. Contact support for help deleting it.';

  @override
  String get shareMenuDeleteFailedRelayNoResponse =>
      'Nie udało się połączyć z przekaźnikiem. Sprawdź połączenie i spróbuj ponownie.';

  @override
  String get shareMenuDeletePartiallyConfirmed =>
      'Usunięto. Nie wszystkie przekaźniki potwierdziły, więc może się jeszcze pojawiać w innych aplikacjach.';

  @override
  String get shareMenuDeleteFailedGeneric =>
      'Nie udało się usunąć tego filmu. Spróbuj ponownie.';

  @override
  String get shareMenuUpdate => 'Zaktualizuj';

  @override
  String get shareMenuChangeCover => 'Zmień okładkę';

  @override
  String get shareMenuVideoUpdated => 'Film zaktualizowany pomyślnie';

  @override
  String shareMenuVideoUpdatedWithInviteFailures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count zaproszeń współpracowników nie zostało wysłanych.',
      one: '1 zaproszenie współpracownika nie zostało wysłane.',
    );
    return 'Film zaktualizowany, ale $_temp0';
  }

  @override
  String get videoUpdateErrorNotAuthenticated =>
      'Zaloguj się ponownie i spróbuj jeszcze raz.';

  @override
  String get videoUpdateErrorNoPlayableVideo =>
      'Ten film nie ma odtwarzalnego źródła, więc nie można go edytować.';

  @override
  String get videoUpdateErrorCouldNotSign =>
      'Nie udało się podpisać zmiany. Spróbuj ponownie.';

  @override
  String get videoUpdateErrorPublishRejected =>
      'Przekaźnik nie przyjął zmiany. Spróbuj za chwilę.';

  @override
  String get videoUpdateErrorConcurrentEditsOverLimit =>
      'Ten film zmienił się na innym urządzeniu i ma teraz za dużo tagów lub osób współtworzących. Otwórz go ponownie i usuń część.';

  @override
  String get videoUpdateErrorGeneric =>
      'Nie udało się zaktualizować tego filmu. Spróbuj ponownie.';

  @override
  String get shareMenuOriginalVideoUnavailable =>
      'Couldn\'t load the original video. Try again in a moment.';

  @override
  String get shareMenuDeleteVideoQuestion => 'Usunąć film?';

  @override
  String get shareMenuDeleteCleanupInProgress => 'Usuwanie filmu…';

  @override
  String get shareMenuDeleteCleanupConfirmed => 'Film usunięty.';

  @override
  String get shareMenuDeleteCleanupDelayed =>
      'Film usunięty. Może minąć trochę czasu, zanim zniknie wszędzie.';

  @override
  String get shareMenuDeleteCleanupFailed =>
      'Film usunięty. Niektóre kopie mogą być nadal dostępne.';

  @override
  String get authSessionExpired => 'Twoja sesja wygasła. Zaloguj się ponownie.';

  @override
  String get authAccountRestoreFailed =>
      'Nie udało nam się odblokować tego konta na tym urządzeniu. Zaloguj się ponownie.';

  @override
  String get authSignInFailed => 'Nie udało się zalogować. Spróbuj ponownie.';

  @override
  String get webAuthNotSupportedSecureMode =>
      'Uwierzytelnianie przez WWW nie jest obsługiwane w trybie bezpiecznym. Użyj aplikacji mobilnej do bezpiecznego zarządzania kluczami.';

  @override
  String get webAuthEnterBunkerUri => 'Wprowadź URI bunker';

  @override
  String get webAuthConnectTitle => 'Połącz z Divine';

  @override
  String get webAuthChooseMethod =>
      'Wybierz preferowaną metodę uwierzytelnienia Nostr';

  @override
  String get webAuthBrowserExtension => 'Rozszerzenie przeglądarki';

  @override
  String get webAuthRecommended => 'ZALECANE';

  @override
  String get webAuthNsecBunker => 'nsec bunker';

  @override
  String get webAuthConnectRemoteSigner => 'Połącz ze zdalnym sygnatariuszem';

  @override
  String get webAuthBunkerHint => 'bunker://pubkey?relay=wss://...';

  @override
  String get webAuthPasteFromClipboard => 'Wklej ze schowka';

  @override
  String get webAuthConnectToBunker => 'Połącz z Bunker';

  @override
  String get webAuthNewToNostr => 'Nowy w Nostr?';

  @override
  String get webAuthNostrHelp =>
      'Zainstaluj rozszerzenie przeglądarki jak Alby lub nos2x dla najprostszego doświadczenia, lub użyj nsec bunker dla bezpiecznego zdalnego podpisywania.';

  @override
  String get soundsTitle => 'Dźwięki';

  @override
  String get soundsSearchHint => 'Szukaj dźwięków...';

  @override
  String get soundsSearchResults => 'Wyniki wyszukiwania';

  @override
  String get soundsNoSoundsFound => 'Nie znaleziono dźwięków';

  @override
  String get soundsNoSoundsFoundDescription => 'Spróbuj innego wyszukiwania';

  @override
  String soundsSearchResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Znaleziono $count dźwięku',
      many: 'Znaleziono $count dźwięków',
      few: 'Znaleziono $count dźwięki',
      one: 'Znaleziono $count dźwięk',
      zero: 'Nie znaleziono dźwięków',
    );
    return '$_temp0';
  }

  @override
  String get soundsSavedToLibrary => 'Zapisano w Dźwiękach';

  @override
  String get soundsAlreadySavedToLibrary => 'Już w Dźwiękach';

  @override
  String get soundsSavedEmptyTitle => 'Brak zapisanych dźwięków';

  @override
  String get soundsSavedEmptyDescription =>
      'Otwórz dźwięk z wideo i stuknij Zapisz, aby zachować go tutaj.';

  @override
  String get soundsAddSound => 'Dodaj dźwięk';

  @override
  String get soundsAddSoundHint => 'Zaimportuj plik lub nagraj własny';

  @override
  String get soundsAddSharePublicly => 'Udostępnij publicznie';

  @override
  String get soundsAddPromptDescription =>
      'Wybierz plik audio albo nagraj dźwięk. Zachowaj go prywatnie w Moich dźwiękach albo udostępnij, żeby każdy na Divine mógł go użyć.';

  @override
  String get soundsRecordAction => 'Nagraj dźwięk';

  @override
  String get soundsRecordAgainAction => 'Nagraj ponownie';

  @override
  String soundsRecordingTitle(String dateTime) {
    return 'Nagranie $dateTime';
  }

  @override
  String get soundsRecordPermissionBody =>
      'Zezwól na dostęp do mikrofonu, aby nagrać dźwięk.';

  @override
  String get soundsRecordFailed => 'Nie udało się nagrać. Spróbuj ponownie.';

  @override
  String get soundsShareTitleRequiredHint =>
      'Nadaj dźwiękowi tytuł, żeby go udostępnić.';

  @override
  String get soundsShareCoverLabel => 'Okładka';

  @override
  String get soundsShareCoverDescription =>
      'Opcjonalnie. Inni widzą ją obok twojego dźwięku, gdy wybierają dźwięk.';

  @override
  String get soundsShareCoverAdd => 'Dodaj okładkę';

  @override
  String get soundsShareCoverReplace => 'Zamień';

  @override
  String get soundsShareCoverRemove => 'Usuń okładkę';

  @override
  String get soundsShareCoverSheetTitle => 'Okładka dźwięku';

  @override
  String get soundsImportUnsupportedFormat =>
      'Ten typ pliku nie jest obsługiwany. Spróbuj MP3, M4A, AAC, WAV lub FLAC.';

  @override
  String get soundsImportUnreadable =>
      'Nie udało się odczytać tego pliku audio.';

  @override
  String get soundsAddSilent =>
      'W tym dźwięku nic nie słychać, więc nie można go dodać.';

  @override
  String get soundsImportAccountChanged =>
      'Konto zostało zmienione, więc ten dźwięk nie został dodany.';

  @override
  String get soundsRemoveSavedSound => 'Usuń dźwięk';

  @override
  String get savedSoundSaveAction => 'Zapisz';

  @override
  String get savedSoundPausePreviewAction => 'Wstrzymaj podgląd';

  @override
  String get savedSoundResumePreviewAction => 'Wznów podgląd';

  @override
  String get savedSoundDetailsSheetTitle => 'Szczegóły dźwięku';

  @override
  String get savedSoundRemoveConfirmTitle => 'Usunąć ten dźwięk?';

  @override
  String get savedSoundRemoveConfirmMessage =>
      'Zniknie z Twojej biblioteki, ale możesz zapisać go ponownie z dowolnego filmu, który go używa.';

  @override
  String get soundsRemovedFromLibrary => 'Usunięto z Dźwięków';

  @override
  String get soundsSaveFailed =>
      'Nie udało się zapisać tego dźwięku. Spróbuj ponownie.';

  @override
  String get soundsRemoveFailed =>
      'Nie udało się usunąć tego dźwięku. Spróbuj ponownie.';

  @override
  String get soundSyncStatusFailed =>
      'Nie udało się zsynchronizować twoich dźwięków. Spróbujemy ponownie.';

  @override
  String get soundSyncStatusLocked =>
      'Nie można odblokować zsynchronizowanej biblioteki na tym urządzeniu.';

  @override
  String get profileTitle => 'Profil';

  @override
  String get profileMoreOptions => 'Więcej opcji';

  @override
  String profileBlockedUser(String name) {
    return 'Zablokowano $name';
  }

  @override
  String profileUnblockedUser(String name) {
    return 'Odblokowano $name';
  }

  @override
  String profileUnfollowedUser(String name) {
    return 'Przestano obserwować $name';
  }

  @override
  String get profileVideosLoadFailedTitle =>
      'Nie udało się wczytać twoich filmów';

  @override
  String get profileVideosLoadFailedOtherTitle =>
      'Nie udało się wczytać filmów';

  @override
  String get profileVideosLoadFailedSubtitle =>
      'Sprawdź połączenie i spróbuj ponownie.';

  @override
  String get profileVideosLoadFailedRetry => 'Spróbuj ponownie';

  @override
  String get profileFeedLoadMoreError =>
      'Nie udało się wczytać kolejnych filmów. Pociągnij, aby odświeżyć.';

  @override
  String get notificationsTabAll => 'Wszystkie';

  @override
  String get notificationsTabLikes => 'Polubienia';

  @override
  String get notificationsTabComments => 'Komentarze';

  @override
  String get notificationsTabFollows => 'Obserwacje';

  @override
  String get notificationsTabReposts => 'Reposty';

  @override
  String get notificationsFailedToLoad => 'Nie udało się wczytać powiadomień';

  @override
  String get notificationsRetry => 'Spróbuj ponownie';

  @override
  String get notificationsRefreshError =>
      'Nie udało się odświeżyć — pokazuję dostępne';

  @override
  String get notificationsUnreadPrefix => 'Nieprzeczytane powiadomienie';

  @override
  String notificationsBadgeUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nieprzeczytanego powiadomienia',
      many: '$count nieprzeczytanych powiadomień',
      few: '$count nieprzeczytane powiadomienia',
      one: '1 nieprzeczytane powiadomienie',
    );
    return '$_temp0';
  }

  @override
  String notificationsViewProfileSemanticLabel(String displayName) {
    return 'Zobacz profil użytkownika $displayName';
  }

  @override
  String get notificationsViewProfilesSemanticLabel => 'Zobacz profile';

  @override
  String notificationsVideoThumbnailFor(String title) {
    return 'Miniatura wideo dla $title';
  }

  @override
  String get notificationsVideoThumbnail => 'Miniatura wideo';

  @override
  String notificationsTabBadges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Badges ($count)',
      zero: 'Badges',
    );
    return '$_temp0';
  }

  @override
  String notificationsPendingBadges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count badges are waiting for you to accept them',
      one: 'A badge is waiting for you to accept it',
    );
    return '$_temp0';
  }

  @override
  String get notificationsBadgesEmpty =>
      'No badges waiting. When someone awards you one, it lands here.';

  @override
  String get notificationsVideoUnavailable => 'Film niedostępny';

  @override
  String get feedFailedToLoadVideos => 'Nie udało się wczytać filmów';

  @override
  String get feedRetry => 'Spróbuj ponownie';

  @override
  String get feedNoFollowedUsers =>
      'Nie obserwujesz nikogo.\nZacznij obserwować, żeby zobaczyć ich filmy tutaj.';

  @override
  String get feedModeForYou => 'Dla ciebie';

  @override
  String get feedModeNew => 'Nowe';

  @override
  String get feedFollowingCatchUp => 'Since your last visit';

  @override
  String get feedFollowingCaughtUp => 'You’re caught up here';

  @override
  String get feedFollowingReset => 'Reset last visit';

  @override
  String feedFollowingCatchUpVideo(String number) {
    return 'Video $number';
  }

  @override
  String get feedModeFollowing => 'Obserwowane';

  @override
  String get feedModeClassics => 'Klasyki';

  @override
  String feedModeSemanticLabel(String label) {
    return 'Tryb kanału: $label';
  }

  @override
  String videoAuthorSemanticLabel(String displayName) {
    return 'Autor filmu: $displayName';
  }

  @override
  String get videoAuthorAvatarSemanticLabel => 'Awatar autora';

  @override
  String get userAvatarLabel => 'Awatar profilu';

  @override
  String userAvatarNamedLabel(String name) {
    return 'Awatar: $name';
  }

  @override
  String get feedFilteredTitle => 'Nie ma już filmów do wyświetlenia';

  @override
  String get feedHiddenCamera =>
      'Twój filtr pokazuje filmy tylko wtedy, gdy możemy potwierdzić, że nagrano je kamerą. W tym przypadku się to nie udało.';

  @override
  String get feedHiddenHost =>
      'Widzisz tylko filmy hostowane na Divine. Te filmy są hostowane gdzie indziej.';

  @override
  String get feedHiddenShape =>
      'Widzisz tylko kwadratowe filmy. Te mają inny format.';

  @override
  String get feedHiddenLabels =>
      'Filtry treści i bezpieczeństwa ukryły tu filmy.';

  @override
  String get feedHiddenBlocked => 'Blokady lub wyciszenia ukryły tu filmy.';

  @override
  String get feedHiddenUnavailable =>
      'Te filmy nie są już dostępne lub nie można ich odtworzyć na tym urządzeniu. Wypróbuj inny kanał.';

  @override
  String get feedReviewSettings => 'Sprawdź ustawienia';

  @override
  String get feedForYouEmpty =>
      'Twój kanał Dla Ciebie jest pusty.\nOdkrywaj filmy i obserwuj twórców, aby go ukształtować.';

  @override
  String get feedFollowingNothingNew =>
      'Nic nowego od osób, które obserwujesz.\nZnajdź więcej twórców, których lubisz, i zacznij ich obserwować.';

  @override
  String get feedFollowingAllSeen =>
      'Jesteś na bieżąco.\nWszystkie filmy od osób, które obserwujesz, są już obejrzane.';

  @override
  String get feedFollowingShowSeen => 'Obejrzyj ponownie';

  @override
  String get feedLatestEmpty => 'Brak nowych filmów.\nWróć tu wkrótce.';

  @override
  String get feedClassicEmpty => 'Brak klasyków.\nWróć tu wkrótce.';

  @override
  String get feedExploreVideos => 'Odkrywaj filmy';

  @override
  String get feedLoadingMore => 'Wczytywanie kolejnych filmów…';

  @override
  String get feedRefreshed => 'Kanał odświeżony';

  @override
  String get uploadUploadingVideo => 'Przesyłanie filmu';

  @override
  String get postPublishConfirmationTitle => 'Opublikowano na twoim profilu';

  @override
  String get postPublishConfirmationView => 'Zobacz';

  @override
  String get postPublishConfirmationShare => 'Udostępnij';

  @override
  String get postPublishConfirmationThumbnailLabel =>
      'Miniatura właśnie opublikowanego filmu';

  @override
  String postPublishCrosspostSuggest(String platforms) {
    return 'Wysłać ten loop także na $platforms?';
  }

  @override
  String postPublishCrosspostSetUp(String platform) {
    return 'Opublikuj raz, pojaw się też na $platform.';
  }

  @override
  String postPublishCrosspostAutomatic(String platforms) {
    return 'Leci automatycznie na $platforms.';
  }

  @override
  String get userSearchNoResults => 'Nie znaleziono użytkowników';

  @override
  String get userPickerFilterByNameHint => 'Filtruj po nazwie...';

  @override
  String get userPickerSearchByNameHint => 'Szukaj po nazwie...';

  @override
  String get userPickerClearSearchSemantics => 'Wyczyść wyszukiwanie';

  @override
  String userPickerAlreadyAddedSemantics(String name) {
    return '$name już dodano';
  }

  @override
  String userPickerSelectSemantics(String name) {
    return 'Wybierz $name';
  }

  @override
  String userPickerRemoveSelectionSemantics(String name) {
    return 'Usuń $name';
  }

  @override
  String get userPickerEmptyFollowListTitle => 'Twoja ekipa czeka';

  @override
  String get userPickerEmptyFollowListBody =>
      'Obserwuj osoby, z którymi nadajesz na tych samych falach. Gdy obserwujecie się wzajemnie, możecie współtworzyć.';

  @override
  String get userPickerGoBack => 'Wróć';

  @override
  String get userPickerTypeNameToSearch => 'Wpisz nazwę, aby wyszukać';

  @override
  String get userPickerUnavailable =>
      'Wyszukiwanie użytkowników jest niedostępne. Spróbuj ponownie później.';

  @override
  String get userPickerSearchFailedTryAgain =>
      'Wyszukiwanie nie powiodło się. Spróbuj ponownie.';

  @override
  String get forgotPasswordTitle => 'Zresetuj hasło';

  @override
  String get forgotPasswordDescription =>
      'Wprowadź swój adres e-mail, a wyślemy ci link do zresetowania hasła.';

  @override
  String get forgotPasswordEmailLabel => 'Adres e-mail';

  @override
  String get forgotPasswordCancel => 'Anuluj';

  @override
  String get forgotPasswordSendLink => 'Wyślij link resetujący';

  @override
  String get ageVerificationContentWarning => 'Ostrzeżenie o treści';

  @override
  String get ageVerificationTitle => 'Weryfikacja wieku';

  @override
  String get ageVerificationAdultDescription =>
      'Ta treść została oznaczona jako potencjalnie zawierająca materiały dla dorosłych. Musisz mieć 18 lat lub więcej, żeby ją oglądać.';

  @override
  String get ageVerificationCreationDescription =>
      'Żeby używać aparatu i tworzyć treści, musisz mieć przynajmniej 16 lat.';

  @override
  String get ageVerificationAdultQuestion => 'Masz 18 lat lub więcej?';

  @override
  String get ageVerificationCreationQuestion => 'Masz 16 lat lub więcej?';

  @override
  String get ageVerificationNo => 'Nie';

  @override
  String get ageVerificationYes => 'Tak';

  @override
  String get navHome => 'Główna';

  @override
  String get navExplore => 'Odkrywaj';

  @override
  String get navInbox => 'Skrzynka';

  @override
  String get navProfile => 'Profil';

  @override
  String get navProfileLongPressHint => 'zgłosić błąd';

  @override
  String get navMyProfile => 'Mój profil';

  @override
  String get navNotifications => 'Powiadomienia';

  @override
  String get navOpenCamera => 'Otwórz aparat';

  @override
  String get navExploreClassics => 'Klasyki';

  @override
  String get navExploreTrending => 'Na topie';

  @override
  String get navExploreForYou => 'Dla ciebie';

  @override
  String get navExploreLists => 'Listy';

  @override
  String get routeErrorTitle => 'Błąd';

  @override
  String get routeInvalidHashtag => 'Nieprawidłowy hashtag';

  @override
  String get routeInvalidConversationId => 'Nieprawidłowy ID rozmowy';

  @override
  String get routeInvalidRequestId => 'Nieprawidłowy ID żądania';

  @override
  String get routeInvalidListId => 'Nieprawidłowy ID listy';

  @override
  String get routeInvalidUserId => 'Nieprawidłowy ID użytkownika';

  @override
  String get routeInvalidVideoId => 'Nieprawidłowy ID filmu';

  @override
  String get routeInvalidSoundId => 'Nieprawidłowy ID dźwięku';

  @override
  String get routeInvalidQuestion => 'Nieprawidłowy link do pytania';

  @override
  String get routeInvalidCategory => 'Nieprawidłowa kategoria';

  @override
  String get routeNoVideosToDisplay => 'Brak filmów do wyświetlenia';

  @override
  String get routeGoHome => 'Przejdź do strony głównej';

  @override
  String get routeInvalidProfileId => 'Nieprawidłowy ID profilu';

  @override
  String get routeUnknownPath => 'Tej strony nie ma w aplikacji.';

  @override
  String get routeDefaultListName => 'Lista';

  @override
  String get supportTitle => 'Centrum pomocy';

  @override
  String get supportContactSupport => 'Skontaktuj się z pomocą';

  @override
  String get supportAppealEmailSubject => 'Odwołanie w sprawie konta';

  @override
  String get supportAppealEmailBody =>
      'Proszę o ponowne rozpatrzenie decyzji dotyczącej mojego konta.\n\nMoja nazwa użytkownika (opcjonalnie)\n\nCo się stało';

  @override
  String get supportContactSupportSubtitle =>
      'Zacznij rozmowę lub zobacz poprzednie wiadomości';

  @override
  String get supportReportBug => 'Zgłoś błąd';

  @override
  String get supportReportBugSubtitle => 'Problemy techniczne z aplikacją';

  @override
  String get supportRequestFeature => 'Poproś o funkcję';

  @override
  String get supportRequestFeatureSubtitle =>
      'Zasugeruj usprawnienie lub nową funkcję';

  @override
  String get supportSaveLogs => 'Zapisz logi';

  @override
  String get supportSaveLogsSubtitle =>
      'Eksportuj logi do pliku do ręcznego wysłania';

  @override
  String get supportClearLogs => 'Wyczyść logi';

  @override
  String get supportClearLogsSubtitle =>
      'Wyczyść zebrane logi i zacznij od nowa';

  @override
  String get supportClearLogsConfirmTitle => 'Wyczyścić zebrane logi?';

  @override
  String get supportClearLogsConfirmButton => 'Wyczyść';

  @override
  String get supportLogsCleared => 'Logi wyczyszczone';

  @override
  String get supportFaq => 'FAQ';

  @override
  String get supportFaqSubtitle => 'Częste pytania i odpowiedzi';

  @override
  String get supportFamily => 'Divine Family';

  @override
  String get supportFamilySubtitle =>
      'Pomagamy rodzicom i nastolatkom budować zdrowe nawyki online';

  @override
  String get supportKids => 'Divine Kids';

  @override
  String get supportKidsSubtitle =>
      'Jak zarządzamy kontami w zależności od wieku';

  @override
  String get supportProofMode => 'ProofMode';

  @override
  String get supportProofModeSubtitle =>
      'Dowiedz się o weryfikacji i autentyczności';

  @override
  String get supportLoginRequired =>
      'Zaloguj się, żeby skontaktować się z pomocą';

  @override
  String get supportExportingLogs => 'Eksportowanie logów...';

  @override
  String get supportExportLogsFailed => 'Nie udało się wyeksportować logów';

  @override
  String get supportNoLogsToExport =>
      'Nie ma jeszcze logów — przy każdym uruchomieniu aplikacji zaczynają się od nowa. Odtwórz problem, a potem wróć bez ponownego uruchamiania aplikacji.';

  @override
  String get supportExportLogsUnconfirmed =>
      'Logi przekazane. Sprawdź aplikację wybraną do ich udostępnienia.';

  @override
  String supportLogsSavedTo(String path) {
    return 'Logi zapisano w $path';
  }

  @override
  String get supportRevealLogsAction => 'Pokaż w folderze';

  @override
  String get supportCouldNotOpenMessages =>
      'Nie można otworzyć wiadomości pomocy';

  @override
  String get supportChatNotAvailable => 'Support chat not available';

  @override
  String supportCouldNotOpenPage(String pageName) {
    return 'Nie można otworzyć $pageName';
  }

  @override
  String get reportWhyReporting => 'Dlaczego zgłaszasz tę treść?';

  @override
  String get reportWhyReportingComment => 'Why are you reporting this comment?';

  @override
  String get reportPolicyNotice =>
      'Divine zareaguje na zgłoszenia treści w ciągu 24 godzin, usuwając treść i wyrzucając użytkownika, który dostarczył obraźliwą treść.';

  @override
  String get reportPrivateNotice =>
      'To zgłoszenie trafi prywatnie do zespołu moderacji Divine. Nie zostanie opublikowane.';

  @override
  String get reportIncludeMessageTitle => 'Dołącz tę wiadomość';

  @override
  String get reportIncludeMessageDescription =>
      'Zobaczy ją zespół moderacji Divine. Pozostanie prywatna i nie zostanie opublikowana.';

  @override
  String reportMessageTooLong(String optionTitle) {
    return 'Ta wiadomość jest za długa, żeby ją dołączyć. Odznacz „$optionTitle” i spróbuj ponownie.';
  }

  @override
  String get reportDetailsTooLong =>
      'Szczegóły są za długie, żeby je wysłać. Skróć je i spróbuj ponownie.';

  @override
  String get reportBlockUser => 'Zablokuj tego użytkownika';

  @override
  String get reportCancel => 'Anuluj';

  @override
  String get reportSubmit => 'Zgłoś';

  @override
  String get reportSelectReason => 'Wybierz powód zgłoszenia tej treści';

  @override
  String get reportOtherRequiresDetails => 'Przy wyborze „Inne” opisz problem';

  @override
  String get reportDetailsRequired => 'Opisz problem';

  @override
  String get reportDetailsOptional => 'Add details (optional)';

  @override
  String get reportDetailsTextOnly =>
      'Tylko tekst — nie można tu dołączać zdjęć ani plików GIF.';

  @override
  String get reportDetailsImageNotAttached =>
      'That wasn’t attached. Reports are text only, so describe it in words.';

  @override
  String get bugReportImageInsertionRejected =>
      'That image wasn’t added. You can attach up to 3 images below.';

  @override
  String get featureRequestImageInsertionRejected =>
      'That image wasn’t attached. Describe it in words instead.';

  @override
  String get reportReasonSpam => 'Spam lub niechciana treść';

  @override
  String get reportReasonSpamSubtitle =>
      'Niechciane lub powtarzające się treści';

  @override
  String get reportReasonImpersonation => 'Podszywanie się';

  @override
  String get reportReasonImpersonationSubtitle => 'Udawanie kogoś innego';

  @override
  String get reportReasonHarassment => 'Nagabywanie, zniesławianie lub groźby';

  @override
  String get reportReasonHarassmentSubtitle =>
      'Szkodliwe i niechciane odpowiedzi lub wzmianki';

  @override
  String get reportReasonViolence => 'Treści brutalne lub ekstremistyczne';

  @override
  String get reportReasonViolenceSubtitle =>
      'Treści brutalne, ekstremistyczne lub szkodliwe';

  @override
  String get reportReasonSexualContent => 'Treści seksualne lub dla dorosłych';

  @override
  String get reportReasonSexualContentSubtitle =>
      'Nagość, pornografia lub treści jednoznaczne';

  @override
  String get reportReasonCopyright => 'Naruszenie praw autorskich';

  @override
  String get reportReasonCopyrightSubtitle =>
      'Nieuprawnione użycie własności intelektualnej';

  @override
  String get reportReasonFalseInfo => 'Fałszywe informacje';

  @override
  String get reportReasonFalseInfoSubtitle =>
      'Wprowadzające w błąd lub fałszywe twierdzenia';

  @override
  String get reportReasonChildSafety => 'Naruszenie bezpieczeństwa dzieci';

  @override
  String get reportReasonChildSafetySubtitle =>
      'Ogólne obawy o bezpieczeństwo nieletnich';

  @override
  String get reportReasonCsam => 'Wykorzystywanie seksualne dzieci';

  @override
  String get reportReasonCsamSubtitle =>
      'Treści przedstawiające wykorzystywanie seksualne nieletnich';

  @override
  String get reportReasonUnderageUser =>
      'Użytkownik wygląda na osobę poniżej 16 lat';

  @override
  String get reportReasonUnderageUserSubtitle =>
      'Właściciel konta wygląda na osobę niepełnoletnią';

  @override
  String get reportReasonAiGenerated => 'Treść wygenerowana przez AI';

  @override
  String get reportReasonAiGeneratedSubtitle =>
      'Treści podejrzane o wygenerowanie przez AI';

  @override
  String get reportReasonOther => 'Inne naruszenie regulaminu';

  @override
  String get reportReasonOtherSubtitle => 'Naruszenia niewymienione powyżej';

  @override
  String get reportFailed => 'Nie udało się zgłosić treści. Spróbuj ponownie.';

  @override
  String get reportReceivedTitle => 'Zgłoszenie zapisane';

  @override
  String get reportReceivedThankYou =>
      'Dziękujemy za pomoc w utrzymaniu Divine bezpiecznym.';

  @override
  String get reportReceivedReviewNotice =>
      'Wyślemy je automatycznie, gdy połączysz się z internetem. Nasz zespół przejrzy twoje zgłoszenie i podejmie odpowiednie działania. Możesz otrzymać aktualizacje przez wiadomość bezpośrednią.';

  @override
  String get reportContactModeration => 'Napisz do zespołu moderacji';

  @override
  String get reportLearnMoreAt => 'Dowiedz się więcej na';

  @override
  String get reportSafetyUrl => 'divine.video/safety';

  @override
  String get reportClose => 'Zamknij';

  @override
  String listVideoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filmu',
      many: '$count filmów',
      few: '$count filmy',
      one: '1 film',
    );
    return '$_temp0';
  }

  @override
  String listByAuthor(String name) {
    return 'autor: $name';
  }

  @override
  String get listDone => 'Gotowe';

  @override
  String get listErrorLoading => 'Błąd wczytywania list';

  @override
  String get listCreateNewList => 'Utwórz nową listę';

  @override
  String get listTypeSheetTitle => 'Nowa lista';

  @override
  String get listTypeVideoList => 'Lista filmów';

  @override
  String get listTypePeopleList => 'Lista osób';

  @override
  String get listNewPeopleList => 'Nowa lista osób';

  @override
  String get listNameLabel => 'Nazwa listy';

  @override
  String get listDescriptionLabel => 'Opis (opcjonalnie)';

  @override
  String get listPrivateListSubtitle =>
      'Filmy zostają prywatne. Nazwa, opis, tagi i okładka pozostają widoczne.';

  @override
  String get listVisibilityPublic => 'Publiczna';

  @override
  String get listVisibilityPrivate => 'Prywatna';

  @override
  String get profileListsEmpty =>
      'Nie masz jeszcze list. Stwórz jedną dla pętli, które chcesz trzymać razem.';

  @override
  String get seriesCoverLabel => 'Okładka';

  @override
  String get seriesCoverPickerTitle => 'Wybierz okładkę';

  @override
  String get seriesEditInfoAction => 'Edytuj informacje o serii';

  @override
  String get seriesNameLabel => 'Nazwa serii';

  @override
  String get seriesMakePublicSubtitle => 'Pozwól innym zobaczyć tę serię';

  @override
  String get seriesSaveVideoAction => 'Zapisz jako jeden film';

  @override
  String get seriesSaveVideoBody =>
      'Wszystkie Twoje odcinki po kolei, w jednym filmie.';

  @override
  String seriesSaveVideoMissingEpisodes(String available, String total) {
    return 'Dostępne teraz odcinki: $available z $total. Pozostałych nie będzie w filmie.';
  }

  @override
  String seriesSaveVideoDownloading(String done, String total) {
    return 'Pobieranie odcinków: $done z $total';
  }

  @override
  String get seriesSaveVideoJoining => 'Łączenie Twoich odcinków';

  @override
  String get seriesSaveVideoKeepOpen =>
      'Nie zamykaj Divine, dopóki się nie skończy.';

  @override
  String get seriesSaveVideoDownloadFailed =>
      'Nie udało się pobrać wszystkich odcinków. Sprawdź połączenie i spróbuj ponownie.';

  @override
  String get seriesSaveVideoFailed =>
      'Nie udało się zapisać serii jako jednego filmu. Spróbuj ponownie.';

  @override
  String get seriesEditVideoAction => 'Edytuj przed zapisaniem';

  @override
  String get seriesEditVideoPreparing => 'Przygotowywanie Twoich odcinków';

  @override
  String get seriesEditVideoFailed =>
      'Nie udało się otworzyć serii w edytorze. Spróbuj ponownie.';

  @override
  String get seriesDeleteAction => 'Usuń serię';

  @override
  String get seriesDeleteConfirmTitle => 'Usunąć serię?';

  @override
  String get seriesDeleteConfirmBody =>
      'To usunie serię z przekaźników. Filmy z serii nie zostaną usunięte.';

  @override
  String get seriesDeleteFailed => 'Nie udało się usunąć serii';

  @override
  String get seriesPrivateDropsCoverSubtitle =>
      'Zapisanie zmian usunie wybraną okładkę. Tylko ty widzisz listę odcinków. Nazwa, opis i tagi pozostają widoczne.';

  @override
  String get seriesMakePrivateDropsCoverWarning =>
      'Zapisanie zmian usunie wybraną okładkę. Lista odcinków zostanie zaszyfrowana, więc zobaczysz ją tylko ty. Nazwa, opis i tagi pozostają widoczne, a już udostępnione kopie mogą się zachować.';

  @override
  String get seriesEditTitle => 'Edytuj serię';

  @override
  String get listEditTitle => 'Edytuj listę';

  @override
  String get listEditInfoAction => 'Edit list info';

  @override
  String get listManageVideosAction => 'Manage videos';

  @override
  String get listFollowButton => 'Follow';

  @override
  String get listFollowingButton => 'Following';

  @override
  String listRemoveVideosButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Remove $count videos',
      one: 'Remove video',
      zero: 'Remove video',
    );
    return '$_temp0';
  }

  @override
  String listRemoveVideosSuccess(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Removed $count videos',
      one: 'Removed 1 video',
    );
    return '$_temp0';
  }

  @override
  String listRemoveVideosFailure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Couldn\'t remove $count videos. Try again.',
      one: 'Couldn\'t remove 1 video. Try again.',
    );
    return '$_temp0';
  }

  @override
  String get listShareButton => 'Udostępnij';

  @override
  String get listManageButton => 'Zarządzaj';

  @override
  String get peopleListsManagePeopleButton => 'Zarządzaj osobami';

  @override
  String get listShareFailed =>
      'Nie udało się udostępnić tej listy. Spróbuj ponownie.';

  @override
  String get listSave => 'Zapisz';

  @override
  String get listContinue => 'Dalej';

  @override
  String get listPrivateFull =>
      'This private list is full. Remove something to add more.';

  @override
  String get listUpdateFailed =>
      'Nie udało się zaktualizować tej listy. Spróbuj ponownie.';

  @override
  String get listMakePrivateTitle => 'Ustawić tę listę jako prywatną?';

  @override
  String get listMakePrivateWarning =>
      'Filmy zostaną zaszyfrowane, więc zobaczysz je tylko ty. Nazwa, opis, tagi i okładka pozostają widoczne, a już udostępnione kopie mogą się zachować.';

  @override
  String get listMakePublicTitle => 'Ustawić tę listę jako publiczną?';

  @override
  String get listMakePublicWarning =>
      'Każdy, kto ma link, zobaczy tę listę i jej filmy.';

  @override
  String listShareSubject(String name) {
    return '$name na Divine';
  }

  @override
  String get listCreate => 'Utwórz';

  @override
  String get listCreateFailed => 'Nie udało się utworzyć listy';

  @override
  String get keyManagementTitle => 'Klucze Nostr';

  @override
  String get keyManagementWhatAreKeys => 'Czym są klucze Nostr?';

  @override
  String get keyManagementExplanation =>
      'Twoja tożsamość Nostr to kryptograficzna para kluczy:\n\n• Twój klucz publiczny (npub) jest jak nazwa użytkownika - udostępniaj go swobodnie\n• Twój klucz prywatny (nsec) jest jak hasło - trzymaj w tajemnicy!\n\nTwój nsec pozwala ci uzyskać dostęp do konta w dowolnej aplikacji Nostr.';

  @override
  String get keyManagementImportTitle => 'Importuj istniejący klucz';

  @override
  String get keyManagementImportSubtitle =>
      'Masz już konto Nostr? Wklej swój klucz prywatny (nsec), żeby uzyskać tutaj dostęp.';

  @override
  String get keyManagementImportButton => 'Importuj klucz';

  @override
  String get keyManagementImportWarning => 'To zastąpi twój aktualny klucz!';

  @override
  String get keyManagementBackupTitle => 'Zrób kopię zapasową klucza';

  @override
  String get keyManagementBackupSubtitle =>
      'Zapisz swój klucz prywatny (nsec), żeby używać konta w innych aplikacjach Nostr.';

  @override
  String get keyManagementCopyNsec => 'Kopiuj mój klucz prywatny (nsec)';

  @override
  String get keyManagementNeverShare =>
      'Nigdy nie udostępniaj swojego nsec nikomu!';

  @override
  String get keyManagementKeycastRemoteSigning =>
      'Twój klucz jest przechowywany przez serwis logowania Divine, a nie na tym urządzeniu. Potwierdź hasło, a go pobierzemy.';

  @override
  String get keyManagementKeycastPasswordPrompt =>
      'Twój klucz przechowuje serwis logowania Divine. Podaj hasło do konta, a go pobierzemy.';

  @override
  String get keyManagementKeycastCopyKey => 'Kopiuj klucz';

  @override
  String get keyManagementKeycastCopyBlocked =>
      'Twoje urządzenie zablokowało kopiowanie, więc klucz nie trafił do schowka.';

  @override
  String get keyManagementKeycastWrongPassword =>
      'To hasło się nie zgadza. Spróbuj ponownie.';

  @override
  String get keyManagementKeycastTooManyAttempts =>
      'Za dużo prób. Zamknij to i zacznij od nowa.';

  @override
  String get keyManagementKeycastRateLimited =>
      'Za dużo próśb o klucz. Odczekaj kilka minut i spróbuj ponownie.';

  @override
  String get keyManagementKeycastSignInAgain =>
      'Twoja sesja wygasła. Zaloguj się ponownie, aby skopiować klucz.';

  @override
  String get keyManagementKeycastEmailUnverified =>
      'Potwierdź swój adres e-mail, zanim skopiujesz klucz.';

  @override
  String get keyManagementKeycastDenied =>
      'Divine zarządza kluczami tego konta, więc nie można ich tutaj skopiować.';

  @override
  String get keyManagementKeycastNoKey =>
      'Dla tego konta nie ma zapisanego klucza.';

  @override
  String get keyManagementKeycastGenericFailure =>
      'Nie udało się połączyć z serwisem logowania. Spróbuj ponownie.';

  @override
  String get keyManagementRestrictedTitle => 'Twoimi kluczami zarządza Divine';

  @override
  String get keyManagementRestrictedBody =>
      'Aby zapewnić bezpieczeństwo konta, kopia zapasowa klucza i import innego klucza nie są tutaj dostępne.';

  @override
  String get keyManagementPasteKey => 'Wklej swój klucz prywatny';

  @override
  String get keyManagementInvalidFormat =>
      'Nieprawidłowy format klucza. Musi zaczynać się od \"nsec1\"';

  @override
  String get keyManagementConfirmImportTitle => 'Importować ten klucz?';

  @override
  String get keyManagementConfirmImportBody =>
      'To zastąpi twoją aktualną tożsamość importowaną.\n\nTwój aktualny klucz zostanie utracony, chyba że zrobiłeś najpierw kopię zapasową.';

  @override
  String get keyManagementImportConfirm => 'Importuj';

  @override
  String get keyManagementImportSuccess => 'Klucz zaimportowany pomyślnie!';

  @override
  String get keyManagementImportFailed =>
      'Nie udało się zaimportować klucza. Spróbuj ponownie.';

  @override
  String get keyManagementExportSuccess =>
      'Klucz prywatny skopiowany do schowka!\n\nPrzechowuj go w bezpiecznym miejscu.';

  @override
  String get keyManagementExportFailed =>
      'Nie udało się wyeksportować klucza. Spróbuj ponownie.';

  @override
  String get keyManagementExportAuthReason =>
      'Authenticate to copy your private key.';

  @override
  String get keyManagementExportAuthDenied =>
      'We couldn\'t verify it\'s you. Your private key wasn\'t copied.';

  @override
  String get keyManagementExportAuthUnavailable =>
      'Device authentication isn\'t available here. Your private key wasn\'t copied.';

  @override
  String get keyManagementYourPublicKeyLabel => 'Twój klucz publiczny (npub)';

  @override
  String get keyManagementCopyPublicKeyTooltip => 'Kopiuj klucz publiczny';

  @override
  String get keyManagementPublicKeyCopied => 'Skopiowano klucz publiczny';

  @override
  String get saveOriginalSavedToCameraRoll => 'Zapisano w rolce aparatu';

  @override
  String get saveOriginalShare => 'Udostępnij';

  @override
  String get saveOriginalDone => 'Gotowe';

  @override
  String get saveOriginalPhotosAccessNeeded => 'Potrzebny dostęp do zdjęć';

  @override
  String get saveOriginalPhotosAccessMessage =>
      'Aby zapisać filmy, zezwól na dostęp do Zdjęć w Ustawieniach.';

  @override
  String get saveOriginalOpenSettings => 'Otwórz Ustawienia';

  @override
  String get saveOriginalNotNow => 'Nie teraz';

  @override
  String get saveOriginalDownloadFailed => 'Pobieranie nieudane';

  @override
  String get saveOriginalDismiss => 'Odrzuć';

  @override
  String get saveOriginalDownloadingVideo => 'Pobieranie filmu';

  @override
  String get saveOriginalSavingToCameraRoll => 'Zapisywanie w rolce aparatu';

  @override
  String get saveOriginalFetchingVideo => 'Pobieranie filmu z sieci...';

  @override
  String get saveOriginalSavingVideo =>
      'Zapisywanie oryginalnego filmu w rolce aparatu...';

  @override
  String get soundTitle => 'Dźwięk';

  @override
  String get soundOriginalSound => 'Oryginalny dźwięk';

  @override
  String get soundSourceVideo => 'Film źródłowy';

  @override
  String get soundNoVideosYet => 'Brak filmów';

  @override
  String get soundBeFirstToUse => 'Bądź pierwszy, który użyje tego dźwięku!';

  @override
  String get soundFailedToLoadVideos => 'Nie udało się wczytać filmów';

  @override
  String get soundRetry => 'Spróbuj ponownie';

  @override
  String get soundVideosUnavailable => 'Filmy niedostępne';

  @override
  String get soundCouldNotLoadDetails => 'Nie można wczytać szczegółów filmu';

  @override
  String get soundPreview => 'Podgląd';

  @override
  String get soundStop => 'Zatrzymaj';

  @override
  String get soundUseSound => 'Użyj dźwięku';

  @override
  String get soundNoVideoCount => 'Brak filmów';

  @override
  String get soundOneVideo => '1 film';

  @override
  String soundVideoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filmu',
      many: '$count filmów',
      few: '$count filmy',
      one: '1 film',
    );
    return '$_temp0';
  }

  @override
  String get soundUnableToPreview =>
      'Nie można odtworzyć podglądu dźwięku - brak dostępnego audio';

  @override
  String get soundPreviewFailed =>
      'Nie udało się odtworzyć podglądu. Spróbuj ponownie.';

  @override
  String get soundViewSource => 'Zobacz źródło';

  @override
  String get soundCreditEdited => 'edytowano';

  @override
  String get soundCloseTooltip => 'Zamknij';

  @override
  String get legalTitle => 'Informacje prawne';

  @override
  String get legalTermsOfService => 'Regulamin';

  @override
  String get legalTermsOfServiceSubtitle => 'Warunki i zasady użytkowania';

  @override
  String get legalPrivacyPolicy => 'Polityka prywatności';

  @override
  String get legalPrivacyPolicySubtitle => 'Jak obchodzimy się z twoimi danymi';

  @override
  String get legalSafetyStandards => 'Standardy bezpieczeństwa';

  @override
  String get legalSafetyStandardsSubtitle =>
      'Wytyczne społeczności i bezpieczeństwo';

  @override
  String get legalDmca => 'DMCA';

  @override
  String get legalDmcaSubtitle => 'Polityka praw autorskich i usuwania';

  @override
  String get legalOpenSourceLicenses => 'Licencje open source';

  @override
  String get legalOpenSourceLicensesSubtitle =>
      'Atrybucje pakietów stron trzecich';

  @override
  String get legalAppName => 'Divine';

  @override
  String legalCouldNotOpenPage(String pageName) {
    return 'Nie można otworzyć $pageName';
  }

  @override
  String get categoryAction => 'Akcja';

  @override
  String get categoryAdventure => 'Przygoda';

  @override
  String get categoryAnimals => 'Zwierzęta';

  @override
  String get categoryAnimation => 'Animacja';

  @override
  String get categoryArchitecture => 'Architektura';

  @override
  String get categoryArt => 'Sztuka';

  @override
  String get categoryAutomotive => 'Motoryzacja';

  @override
  String get categoryAwardShow => 'Gala nagród';

  @override
  String get categoryAwards => 'Nagrody';

  @override
  String get categoryBaseball => 'Baseball';

  @override
  String get categoryBasketball => 'Koszykówka';

  @override
  String get categoryBeauty => 'Uroda';

  @override
  String get categoryBeverage => 'Napoje';

  @override
  String get categoryCars => 'Samochody';

  @override
  String get categoryCelebration => 'Święto';

  @override
  String get categoryCelebrities => 'Celebryci';

  @override
  String get categoryCelebrity => 'Celebryta';

  @override
  String get categoryCityscape => 'Pejzaż miejski';

  @override
  String get categoryComedy => 'Komedia';

  @override
  String get categoryConcert => 'Koncert';

  @override
  String get categoryCooking => 'Gotowanie';

  @override
  String get categoryCostume => 'Kostium';

  @override
  String get categoryCrafts => 'Rękodzieło';

  @override
  String get categoryCrime => 'Kryminał';

  @override
  String get categoryCulture => 'Kultura';

  @override
  String get categoryDance => 'Taniec';

  @override
  String get categoryDiy => 'Zrób to sam';

  @override
  String get categoryDrama => 'Dramat';

  @override
  String get categoryEducation => 'Edukacja';

  @override
  String get categoryEmotional => 'Emocjonalne';

  @override
  String get categoryEmotions => 'Emocje';

  @override
  String get categoryEntertainment => 'Rozrywka';

  @override
  String get categoryEvent => 'Wydarzenie';

  @override
  String get categoryFamily => 'Rodzina';

  @override
  String get categoryFans => 'Fani';

  @override
  String get categoryFantasy => 'Fantasy';

  @override
  String get categoryFashion => 'Moda';

  @override
  String get categoryFestival => 'Festiwal';

  @override
  String get categoryFilm => 'Film';

  @override
  String get categoryFitness => 'Fitness';

  @override
  String get categoryFood => 'Jedzenie';

  @override
  String get categoryFootball => 'Futbol';

  @override
  String get categoryFurniture => 'Meble';

  @override
  String get categoryGaming => 'Gry';

  @override
  String get categoryGolf => 'Golf';

  @override
  String get categoryGrooming => 'Pielęgnacja';

  @override
  String get categoryGuitar => 'Gitara';

  @override
  String get categoryHalloween => 'Halloween';

  @override
  String get categoryHealth => 'Zdrowie';

  @override
  String get categoryHockey => 'Hokej';

  @override
  String get categoryHoliday => 'Wakacje';

  @override
  String get categoryHome => 'Dom';

  @override
  String get categoryHomeImprovement => 'Remont';

  @override
  String get categoryHorror => 'Horror';

  @override
  String get categoryHospital => 'Szpital';

  @override
  String get categoryHumor => 'Humor';

  @override
  String get categoryInteriorDesign => 'Wnętrza';

  @override
  String get categoryInterview => 'Wywiad';

  @override
  String get categoryKids => 'Dzieci';

  @override
  String get categoryLifestyle => 'Styl życia';

  @override
  String get categoryMagic => 'Magia';

  @override
  String get categoryMakeup => 'Makijaż';

  @override
  String get categoryMedical => 'Medycyna';

  @override
  String get categoryMusic => 'Muzyka';

  @override
  String get categoryMystery => 'Tajemnica';

  @override
  String get categoryNature => 'Natura';

  @override
  String get categoryNews => 'Wiadomości';

  @override
  String get categoryOutdoor => 'Na świeżym powietrzu';

  @override
  String get categoryParty => 'Impreza';

  @override
  String get categoryPeople => 'Ludzie';

  @override
  String get categoryPerformance => 'Występ';

  @override
  String get categoryPets => 'Zwierzaki';

  @override
  String get categoryPolitics => 'Polityka';

  @override
  String get categoryPrank => 'Psikus';

  @override
  String get categoryPranks => 'Psikusy';

  @override
  String get categoryRealityShow => 'Reality show';

  @override
  String get categoryRelationship => 'Związek';

  @override
  String get categoryRelationships => 'Związki';

  @override
  String get categoryRomance => 'Romans';

  @override
  String get categorySchool => 'Szkoła';

  @override
  String get categoryScienceFiction => 'Science fiction';

  @override
  String get categorySelfie => 'Selfie';

  @override
  String get categoryShopping => 'Zakupy';

  @override
  String get categorySkateboarding => 'Skateboarding';

  @override
  String get categorySkincare => 'Pielęgnacja skóry';

  @override
  String get categorySoccer => 'Piłka nożna';

  @override
  String get categorySocialGathering => 'Spotkanie';

  @override
  String get categorySocialMedia => 'Media społecznościowe';

  @override
  String get categorySports => 'Sport';

  @override
  String get categoryTalkShow => 'Talk show';

  @override
  String get categoryTech => 'Tech';

  @override
  String get categoryTechnology => 'Technologia';

  @override
  String get categoryTelevision => 'Telewizja';

  @override
  String get categoryToys => 'Zabawki';

  @override
  String get categoryTransportation => 'Transport';

  @override
  String get categoryTravel => 'Podróże';

  @override
  String get categoryUrban => 'Miejskie';

  @override
  String get categoryViolence => 'Przemoc';

  @override
  String get categoryVlog => 'Vlog';

  @override
  String get categoryVlogging => 'Vlogowanie';

  @override
  String get categoryWrestling => 'Wrestling';

  @override
  String get profileSetupUploadStaged =>
      'Przesłano — dotknij Zapisz, aby zastosować';

  @override
  String inboxBlockedUser(String displayName) {
    return 'Zablokowano $displayName';
  }

  @override
  String inboxUnblockedUser(String displayName) {
    return 'Odblokowano $displayName';
  }

  @override
  String get inboxRemovedConversation => 'Usunięto rozmowę';

  @override
  String get inboxRestorePausedTitle =>
      'Część czatów nie została w pełni odzyskana';

  @override
  String get conversationRestorePausedTitle =>
      'Ten czat nie został jeszcze w pełni odzyskany';

  @override
  String get inboxRestoreRetryAction => 'Spróbuj ponownie';

  @override
  String get inboxRestoringMessages => 'Odzyskiwanie wiadomości…';

  @override
  String get inboxEmptyTitle => 'Brak wiadomości';

  @override
  String get inboxEmptySubtitle => 'Ten przycisk + nie gryzie.';

  @override
  String get inboxLoadErrorTitle => 'Wiadomości się nie wczytały';

  @override
  String get inboxLoadErrorSubtitle => 'Sprawdź połączenie i spróbuj ponownie.';

  @override
  String get inboxFilterAll => 'Wszystkie';

  @override
  String get inboxFilterUnread => 'Nieprzeczytane';

  @override
  String get dmBlockedThreadTitle => 'Zablokowano to konto';

  @override
  String get dmBlockedThreadBody =>
      'Wiadomości pozostają tutaj, żebyś mógł je przeczytać lub zrobić zrzut ekranu. Odblokuj, aby odpowiedzieć.';

  @override
  String dmBlockedGroupMemberTitle(String name) {
    return 'Zablokowano $name';
  }

  @override
  String dmBlockedGroupMembersTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zablokowano tu $count osoby',
      many: 'Zablokowano tu $count osób',
      few: 'Zablokowano tu $count osoby',
      one: 'Zablokowano tu $count osobę',
    );
    return '$_temp0';
  }

  @override
  String get dmBlockedGroupThreadBody =>
      'Wiadomości zostają tutaj, więc możesz je przeczytać lub zrobić zrzut ekranu. Aby odpowiedzieć, odblokuj w profilu.';

  @override
  String dmBlockedGroupMembersBannerBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ich wiadomości są tu ukryte. Nadal widzą to, co wysyłasz.',
      many: 'Ich wiadomości są tu ukryte. Nadal widzą to, co wysyłasz.',
      few: 'Ich wiadomości są tu ukryte. Nadal widzą to, co wysyłasz.',
      one: 'Wiadomości tej osoby są tu ukryte. Nadal widzi to, co wysyłasz.',
    );
    return '$_temp0';
  }

  @override
  String dmStartChatWithoutBlockedAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Rozpocznij nowy czat bez nich',
      many: 'Rozpocznij nowy czat bez nich',
      few: 'Rozpocznij nowy czat bez nich',
      one: 'Rozpocznij nowy czat bez tej osoby',
    );
    return '$_temp0';
  }

  @override
  String get dmHiddenMessageLabel => 'Ukryta wiadomość';

  @override
  String get dmHiddenMessageShowAction => 'Pokaż';

  @override
  String get dmUnresolvedThreadTitle => 'Nie udało się wczytać tej rozmowy';

  @override
  String get dmUnresolvedThreadBody =>
      'Wróć i otwórz ją ponownie. Będzie można odpowiedzieć, gdy się wczyta.';

  @override
  String get inboxFilterBlocked => 'Zablokowane';

  @override
  String get inboxBlockedEmptyTitle => 'Brak zablokowanych czatów';

  @override
  String get inboxBlockedEmptySubtitle =>
      'Konta, które zablokujesz, pojawią się tutaj.';

  @override
  String get inboxBlockedNoMessages => 'Brak wiadomości';

  @override
  String get inboxUnreadEmptyTitle => 'Wszystko nadrobione';

  @override
  String get inboxUnreadEmptySubtitle => 'Brak nieprzeczytanych wiadomości.';

  @override
  String get inboxSearchHint => 'Szukaj wiadomości';

  @override
  String get inboxSupportRowTitle => 'Moderacja Divine';

  @override
  String get inboxSupportRowSubtitle =>
      'Błędy, moderacja, sprawy konta — słuchamy.';

  @override
  String get inboxSearchEmptyTitle => 'Brak wyników';

  @override
  String get inboxSearchEmptySubtitle => 'Spróbuj innego imienia lub słowa.';

  @override
  String inboxActionReport(String displayName) {
    return 'Zgłoś $displayName';
  }

  @override
  String inboxActionBlock(String displayName) {
    return 'Zablokuj $displayName';
  }

  @override
  String inboxActionUnblock(String displayName) {
    return 'Odblokuj $displayName';
  }

  @override
  String get inboxActionRemove => 'Usuń rozmowę';

  @override
  String get inboxRemoveConfirmTitle => 'Usunąć rozmowę?';

  @override
  String inboxRemoveConfirmBody(String displayName) {
    return 'To usuwa rozmowę z $displayName z Twojej skrzynki odbiorczej. Jeśli ta osoba znów do Ciebie napisze, rozpocznie się nowa rozmowa.';
  }

  @override
  String get inboxRemoveConfirmConfirm => 'Usuń';

  @override
  String get inboxCollabInviteCardTitle => 'Zaproszenie do współpracy';

  @override
  String get inboxCollabInviteCardUntitledVideo => 'Film bez tytułu';

  @override
  String get clickableTextViewVideoLink => 'Zobacz wideo';

  @override
  String get messageExternalLinkDialogTitle => 'Otworzyć link zewnętrzny?';

  @override
  String messageExternalLinkDialogBody(String url) {
    return 'Ten link prowadzi do zewnętrznej strony i może nie być bezpieczny:\n\n$url';
  }

  @override
  String get messageExternalLinkDialogOpen => 'Otwórz';

  @override
  String get inboxCollabInviteCoPostButton => 'Współopublikuj';

  @override
  String get inboxCollabInviteNotMineButton => 'Nie moje';

  @override
  String get inboxCollabInvitePreviewTitle =>
      'Zaproszenie do współopublikowania';

  @override
  String inboxCollabInvitePreviewTitleFrom(String displayName) {
    return 'Zaproszenie do współopublikowania od $displayName';
  }

  @override
  String get inboxCollabInviteTimelineConsequence =>
      'Współopublikowanie doda ten film do Twojej osi czasu jako współpracę.';

  @override
  String get inboxCollabInviteAcceptedStatus => 'Zaakceptowano';

  @override
  String get inboxCollabInviteIgnoredStatus => 'Zignorowano';

  @override
  String get inboxCollabInviteAcceptError =>
      'Nie udało się zaakceptować. Spróbuj ponownie.';

  @override
  String get inboxCollabInviteSentStatus => 'Zaproszenie wysłane';

  @override
  String get inboxSharedVideoPreview => 'Udostępniono film';

  @override
  String get inboxFileMessageFile => 'Plik';

  @override
  String get inboxFileMessagePhoto => 'Zdjęcie';

  @override
  String get inboxFileMessageUnopenable =>
      'Divine nie może jeszcze tego otworzyć.';

  @override
  String get inboxFilePreviewFile => 'Wysłano plik';

  @override
  String get inboxFilePreviewPhoto => 'Wysłano zdjęcie';

  @override
  String get inboxFilePreviewVideo => 'Wysłano film';

  @override
  String get inboxFilePreviewAudio => 'Wysłano wiadomość audio';

  @override
  String get inboxVoiceMessageLabel => 'Wiadomość głosowa';

  @override
  String get inboxVoiceMessagePlay => 'Odtwórz wiadomość głosową';

  @override
  String get inboxVoiceMessagePause => 'Wstrzymaj wiadomość głosową';

  @override
  String get inboxVoiceMessageLoading => 'Wczytywanie wiadomości głosowej';

  @override
  String get inboxVoiceMessagePosition => 'Pozycja w wiadomości głosowej';

  @override
  String inboxVoiceMessagePositionValue(String position, String duration) {
    return '$position z $duration';
  }

  @override
  String get inboxVoiceMessageFailed =>
      'Nie udało się wczytać tej wiadomości głosowej. Stuknij odtwarzanie, aby spróbować ponownie.';

  @override
  String get inboxVoiceMessageGone =>
      'Ta wiadomość głosowa nie jest już dostępna.';

  @override
  String get inboxVoiceMessageUnplayable =>
      'Tej wiadomości głosowej nie można tu odtworzyć.';

  @override
  String get inboxConversationCollabInvitePreview =>
      'Zaproszenie do współpracy';

  @override
  String inboxConversationPreviewSenderPrefix(String sender) {
    return '$sender: ';
  }

  @override
  String collaboratorInviteDmBody(String title, String url) {
    return 'Zaproszono Cię do współpracy nad $title: $url\n\nOpen Divine to review and accept.';
  }

  @override
  String collaboratorInviteDmBodyUntitled(String url) {
    return 'Zaproszono Cię do współpracy nad filmem: $url\n\nOpen Divine to review and accept.';
  }

  @override
  String videoPublishCollaboratorInviteWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count zaproszenia dla współtwórców nie zostało wysłanych.',
      many: '$count zaproszeń dla współtwórców nie zostało wysłanych.',
      few: '$count zaproszenia dla współtwórców nie zostały wysłane.',
      one: '1 zaproszenie dla współtwórcy nie zostało wysłane.',
    );
    return 'Film opublikowany, ale $_temp0';
  }

  @override
  String get dmSendNoRecipientMessage =>
      'Nie udało się ustalić, z kim jest ta rozmowa. Otwórz ją ponownie ze skrzynki odbiorczej.';

  @override
  String get dmSendBlockedMessage =>
      'Możesz pisać tylko do oficjalnych kont Divine';

  @override
  String get dmSendBlockedRetiredMessage =>
      'Nikt nie czyta tej rozmowy. Napisz do Divine Moderation.';

  @override
  String get dmDeleteRefusedMessage => 'Nie udało się usunąć dla wszystkich.';

  @override
  String get dmDeleteRefusedDetails =>
      'Niektóre osoby mogą nadal widzieć tę wiadomość.';

  @override
  String get dmRetiredThreadClosedTitle => 'Ta rozmowa jest zamknięta.';

  @override
  String get dmFormerModerationAccountName => 'Poprzednie konto moderacji';

  @override
  String get dmNoteToSelfName => 'Ja';

  @override
  String get messageRequestModerationNoticeCannotBeRemoved =>
      'Tego powiadomienia od Divine Moderation nie można usunąć.';

  @override
  String get dmRetiredThreadClosedBody =>
      'Przenieśliśmy Divine Moderation na nowe konto. Tego nikt już nie czyta.';

  @override
  String get dmRetiredThreadOpenSupport => 'Napisz do Divine Moderation';

  @override
  String get dmSendTooLongMessage =>
      'That message is too long to send. Shorten it and try again.';

  @override
  String get dmSendFailedMessage => 'Nie udało się wysłać wiadomości';

  @override
  String get dmResendFailedMessage => 'Nadal nie udało się wysłać';

  @override
  String get dmSendFailedSubtitle =>
      'Wyślij ją ponownie teraz albo przestań próbować.';

  @override
  String get dmSendFailedRetry => 'Spróbuj ponownie';

  @override
  String get dmSendPartialMessage =>
      'Wysłano, ale nie zsynchronizowano z twoimi innymi urządzeniami';

  @override
  String get dmConversationLoadError => 'Nie udało się wczytać wiadomości';

  @override
  String get dmConversationTyping => 'Pisze…';

  @override
  String get dmMessageInputHint => 'Napisz coś…';

  @override
  String get dmMessageBubbleSentHint => 'Wysłana wiadomość';

  @override
  String get dmMessageBubbleReceivedHint => 'Otrzymana wiadomość';

  @override
  String get dmMessageBubbleLongPressHint => 'Akcje wiadomości';

  @override
  String get dmMessageBubbleFailedTapHint =>
      'Wyślij ponownie lub usuń tę wiadomość';

  @override
  String get dmMessageActionCopyText => 'Kopiuj tekst';

  @override
  String get dmMessageActionCopyVideoUrl => 'Kopiuj URL filmu';

  @override
  String get dmMessageActionDeleteForEveryone => 'Usuń dla wszystkich';

  @override
  String get dmMessageActionReport => 'Zgłoś';

  @override
  String get dmMessageActionRetrySend => 'Wyślij ponownie';

  @override
  String get dmMessageActionCancelSend => 'Przestań próbować';

  @override
  String get dmReactionAddCustomA11yLabel => 'Dodaj własną reakcję emoji';

  @override
  String dmReelReplyComposerHint(String name) {
    return 'Wyślij wiadomość do $name…';
  }

  @override
  String get dmReelReplyComposerHintSelf => 'Odpowiedz sobie…';

  @override
  String get dmReelReplyComposerSemanticLabel => 'Odpowiedz na ten reel';

  @override
  String dmQuestionAnswerReceivedLabel(String question) {
    return 'Odpowiedź na twoje pytanie: $question';
  }

  @override
  String dmQuestionAnswerSentLabel(String question) {
    return 'Twoja odpowiedź na: $question';
  }

  @override
  String get dmQuestionAnswerWithVideo => 'Odpowiedz filmem';

  @override
  String get dmReelReplyViewChat => 'Zobacz czat';

  @override
  String get dmReelReplySentAnnouncement => 'Odpowiedź wysłana';

  @override
  String dmReelReactionSentAnnouncement(String emoji) {
    return 'Zareagowano $emoji';
  }

  @override
  String get dmReelReplyFailed => 'Nie udało się wysłać';

  @override
  String get dmReelReplyUnverified => 'Nie udało się potwierdzić wysłania';

  @override
  String dmReactionChipOwnA11yLabel(String emoji) {
    return 'Twoja reakcja: $emoji';
  }

  @override
  String dmReactionChipOtherA11yLabel(String name, String emoji) {
    return '$name zareagował(a) emoji $emoji';
  }

  @override
  String dmReactionChipPendingA11yLabel(String emoji) {
    return 'Wysyłanie reakcji: $emoji';
  }

  @override
  String dmReactionChipUnconfirmedA11yLabel(String emoji) {
    return 'Nie udało się wysłać twojej reakcji $emoji. Dotknij dwukrotnie, aby ponowić';
  }

  @override
  String get dmReactionChipRetryAnnouncement => 'Ponawianie reakcji';

  @override
  String dmReactionRemovalRefusedA11yLabel(String emoji) {
    return 'Couldn\'t remove your $emoji reaction. Double tap to try again';
  }

  @override
  String get dmReactionRemovalRefusedTitle => 'Couldn\'t remove your reaction.';

  @override
  String get dmReactionAddBlockedByRemoval =>
      'Dokończ usuwanie poprzedniej reakcji, zanim dodasz kolejną.';

  @override
  String get dmReactionRemovalRefusedDetails =>
      'Some people may still be able to see this reaction.';

  @override
  String get dmReactionsSheetTitle => 'Reakcje';

  @override
  String get dmReactionsViewA11yLabel => 'Zobacz, kto zareagował';

  @override
  String get dmReactionRemoveAction => 'Usuń';

  @override
  String get dmReactionRetryAction => 'Spróbuj ponownie';

  @override
  String get dmFormatBold => 'Pogrubienie';

  @override
  String get dmFormatItalic => 'Kursywa';

  @override
  String get dmFormatStrikethrough => 'Przekreślenie';

  @override
  String get dmFormatCode => 'Kod';

  @override
  String get dmStatusFailed => 'Nie udało się wysłać';

  @override
  String get dmStatusNotSentToEveryone => 'Nie wysłano do wszystkich';

  @override
  String get dmStatusNotSent => 'Nie wysłano';

  @override
  String get inboxConversationActionsSheetLabel => 'Akcje rozmowy';

  @override
  String inboxConversationTileLabel(String displayName) {
    return 'Rozmowa z $displayName';
  }

  @override
  String inboxConversationTileLabelUnread(String displayName) {
    return 'Nieprzeczytana, rozmowa z $displayName';
  }

  @override
  String get inboxConversationTileLongPressHint => 'Pokaż akcje rozmowy';

  @override
  String get exploreSearchHint => 'Szukaj...';

  @override
  String categoryVideoCount(int countValue, String count) {
    return '$count filmów';
  }

  @override
  String get discoverListsFailedToUpdateSubscription =>
      'Nie udało się zaktualizować subskrypcji. Spróbuj ponownie.';

  @override
  String get curatedListEmptyTitle => 'Brak filmów na tej liście';

  @override
  String get curatedListEmptySubtitle => 'Dodaj kilka filmów, żeby zacząć';

  @override
  String get curatedListLoadingVideos => 'Wczytywanie filmów...';

  @override
  String get curatedListFailedToLoad => 'Nie udało się wczytać listy';

  @override
  String get curatedListVideoNotAvailable => 'Film niedostępny';

  @override
  String get curatedListActionsTooltip => 'Akcje listy';

  @override
  String get curatedListDeleteConfirmTitle => 'Usunąć listę?';

  @override
  String get curatedListDeleteConfirmBody =>
      'To usunie listę z przekaźników. Filmy z listy nie zostaną usunięte.';

  @override
  String get curatedListDeletedSnack => 'Lista usunięta';

  @override
  String get curatedListDeleteFailed => 'Nie udało się usunąć listy';

  @override
  String get peopleListsActionsTooltip => 'Akcje listy';

  @override
  String get listDeleteAction => 'Usuń listę';

  @override
  String get listReportAction => 'Report list';

  @override
  String get peopleListsDeleteConfirmTitle => 'Usunąć listę?';

  @override
  String get peopleListsDeleteConfirmBody =>
      'To usunie listę dla wszystkich. Osoby z listy nie przestaną być obserwowane.';

  @override
  String get peopleListsDeleteFailed => 'Nie udało się usunąć listy';

  @override
  String get commonRetry => 'Ponów';

  @override
  String get commonSomethingWentWrong => 'Coś poszło nie tak';

  @override
  String get commonDelete => 'Usuń';

  @override
  String get commonCancel => 'Anuluj';

  @override
  String get commonBack => 'Wstecz';

  @override
  String get commonReload => 'Wczytaj ponownie';

  @override
  String get commonClose => 'Zamknij';

  @override
  String get commonNotNow => 'Nie teraz';

  @override
  String get commonLoading => 'Ładowanie';

  @override
  String get videoMetadataEditCoverFailedSnackbar =>
      'Nie udało się zaktualizować okładki. Spróbuj ponownie.';

  @override
  String get videoMetadataEditCoverSuccessAnnouncement =>
      'Zaktualizowano okładkę';

  @override
  String get videoMetadataC2paMissingTitle =>
      'Opublikować bez poświadczeń treści?';

  @override
  String get videoMetadataC2paMissingBody =>
      'Nie udało się dodać poświadczeń treści do tego filmu. Wygeneruj ponownie, aby spróbować jeszcze raz, lub opublikuj bez zmian.';

  @override
  String get videoMetadataC2paMissingNote =>
      'Poświadczenia treści wymagają połączenia z internetem.';

  @override
  String get videoMetadataC2paMissingNoteServiceUnavailable =>
      'Usługa poświadczeń treści nie odpowiedziała. To nie wina twojego połączenia.';

  @override
  String get videoMetadataC2paMissingRegenerate => 'Wygeneruj ponownie';

  @override
  String get videoMetadataC2paMissingSkip => 'Pomiń';

  @override
  String get videoMetadataC2paUnavailableTitle =>
      'Brak poświadczeń treści w tej wersji';

  @override
  String get videoMetadataC2paUnavailableBody =>
      'Ta wersja Divine nie może osadzać poświadczeń treści w twoich filmach. Nadal możesz je normalnie publikować.';

  @override
  String get videoMetadataC2paUnavailableNoteAndroid =>
      'Zainstaluj Divine z Zapstore lub Google Play, aby dodawać poświadczenia treści.';

  @override
  String get videoMetadataC2paUnavailableNoteIos =>
      'Zainstaluj Divine z App Store, aby dodawać poświadczenia treści.';

  @override
  String get videoMetadataAnimatedStickersMissingTitle =>
      'Nie pobrano animacji';

  @override
  String videoMetadataAnimatedStickersMissingBody(String names) {
    return 'Nie udało się pobrać animacji: $names. Spróbuj ponownie albo kontynuuj z wersją statyczną.';
  }

  @override
  String get videoMetadataAnimatedStickersMissingUseStill =>
      'Użyj wersji statycznej';

  @override
  String get videoMetadataLooksMissingTitle => 'Nie pobrano efektu';

  @override
  String get videoMetadataLooksMissingBody =>
      'Nie udało się pobrać efektu z tego filmu. Spróbuj ponownie albo kontynuuj bez niego.';

  @override
  String get videoMetadataLooksMissingLeaveOut => 'Kontynuuj bez efektu';

  @override
  String get videoMetadataGenerationFailed => 'Generowanie nie powiodło się';

  @override
  String get videoMetadataTags => 'Tagi';

  @override
  String get videoMetadataExpiration => 'Wygaśnięcie';

  @override
  String get videoMetadataExpirationNotExpire => 'Nie wygasa';

  @override
  String get videoMetadataExpirationOneDay => '1 dzień';

  @override
  String get videoMetadataExpirationOneWeek => '1 tydzień';

  @override
  String get videoMetadataExpirationOneMonth => '1 miesiąc';

  @override
  String get videoMetadataExpirationOneYear => '1 rok';

  @override
  String get videoMetadataExpirationOneDecade => '1 dekada';

  @override
  String get videoMetadataContentWarnings => 'Ostrzeżenia o treści';

  @override
  String get videoEditorStickers => 'Naklejki';

  @override
  String get trendingTitle => 'Na czasie';

  @override
  String get libraryDeleteConfirm => 'Usuń';

  @override
  String get libraryWebUnavailableHeadline =>
      'Biblioteka jest w aplikacji mobilnej';

  @override
  String get libraryWebUnavailableDescription =>
      'Wersje robocze i klipy są na urządzeniu — otwórz Divine w telefonie, żeby nimi zarządzać.';

  @override
  String get librarySeriesGuideTitle => 'Jak działają serie';

  @override
  String get librarySeriesIntro =>
      'Seria to zbiór twoich filmów, które inni mogą oglądać po kolei.';

  @override
  String get librarySeriesVisibility =>
      'Nazwa i opis twojej serii są publiczne, zanim jeszcze dodasz pierwszy odcinek.';

  @override
  String get librarySeriesAddHelp =>
      'Wybierz swoje opublikowane filmy w kolejności, w jakiej mają być odtwarzane. Gdy przeniesiesz film do innej serii, zniknie z poprzedniej.';

  @override
  String get librarySeriesPostHelp =>
      'Wybierz serię w sekcji „Szczegóły posta”. Wersja robocza staje się odcinkiem dopiero po opublikowaniu.';

  @override
  String get librarySeriesManageHelp =>
      'Dotknij serii, aby edytować jej szczegóły. Jeśli usuniesz odcinek z serii, film pozostanie na twoim profilu.';

  @override
  String get librarySeriesOrderHelp =>
      'Przeciągnij sześć kropek obok odcinka, aby go przenieść, a następnie dotknij znacznika wyboru, aby zapisać zmiany. Pierwszy film to odcinek 1.';

  @override
  String get librarySeriesSignIn =>
      'Zaloguj się, żeby tworzyć serie i nimi zarządzać.';

  @override
  String get librarySeriesEdit => 'Edytuj serię';

  @override
  String get libraryNoDraftsForSeries => 'Brak wersji roboczych do dodania';

  @override
  String get librarySeriesAddDrafts => 'Dodaj wersje robocze';

  @override
  String get libraryTabDrafts => 'Wersje robocze';

  @override
  String get libraryTabClips => 'Klify';

  @override
  String get libraryRecordReaction => 'Record reaction';

  @override
  String get libraryTabFromOthers => 'Od innych';

  @override
  String get libraryScheduledSectionTitle => 'Zaplanowane';

  @override
  String libraryScheduledGoesOutAt(String time) {
    return 'Wyjdzie $time';
  }

  @override
  String get libraryScheduledBadgeWaitingForServer => 'Czeka na serwer';

  @override
  String get libraryScheduledBadgeFailed => 'Nie wyszedł';

  @override
  String get libraryScheduledBadgeUploading => 'Przesyłanie';

  @override
  String get libraryScheduledRemoteTitle => 'Zaplanowany na innym urządzeniu';

  @override
  String libraryScheduledMoreActionsSemanticLabel(String title) {
    return 'Więcej akcji dla $title';
  }

  @override
  String get libraryScheduledActionReschedule => 'Zmień godzinę';

  @override
  String get libraryScheduledActionPublishNow => 'Opublikuj teraz';

  @override
  String get libraryScheduledActionRetry => 'Spróbuj ponownie';

  @override
  String get libraryScheduledActionCancel => 'Anuluj publikację';

  @override
  String get libraryScheduledCancelTitle => 'Anulować tę publikację?';

  @override
  String get libraryScheduledCancelMessage =>
      'Wróci do Twoich wersji roboczych. Nic nie zostanie opublikowane.';

  @override
  String get libraryScheduledCancelConfirm => 'Tak, anuluj';

  @override
  String get libraryScheduledCancelKeep => 'Zostaw';

  @override
  String get libraryScheduledCancelledSnackbar =>
      'Anulowano. Wrócił do wersji roboczych.';

  @override
  String get libraryScheduledRescheduledSnackbar =>
      'Przeniesiono na nową godzinę.';

  @override
  String get libraryScheduledPublishedNowSnackbar => 'Opublikowano.';

  @override
  String get libraryScheduledRetryQueuedSnackbar => 'Próbujemy ponownie.';

  @override
  String get libraryScheduledAlreadyPublishedSnackbar =>
      'Za późno — ten już wyszedł.';

  @override
  String get libraryScheduledUnavailableSnackbar =>
      'Nie udało się połączyć z przekaźnikiem. Spróbuj za chwilę.';

  @override
  String get libraryScheduledActionFailedSnackbar =>
      'Nie udało się. Spróbuj ponownie.';

  @override
  String get libraryDeleteSelectedClipsTooltip => 'Usuń wybrane klipy';

  @override
  String get libraryCloseSemanticLabel => 'Zamknij bibliotekę';

  @override
  String get libraryStopSelectingClipsSemanticLabel =>
      'Zakończ wybieranie klipów';

  @override
  String get librarySelectClipsSemanticLabel => 'Wybierz klipy';

  @override
  String get libraryGridSizeLabel => 'Rozmiar siatki';

  @override
  String get libraryDisplayOptionsLabel => 'Sortowanie i rozmiar siatki';

  @override
  String get libraryMoreActionsSemanticLabel => 'Więcej akcji biblioteki';

  @override
  String libraryGridSizeColumns(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kolumny',
      many: '$count kolumn',
      few: '$count kolumny',
      one: '1 kolumna',
    );
    return '$_temp0';
  }

  @override
  String get librarySelect => 'Wybierz';

  @override
  String get librarySortNewestCreation => 'Najnowsze utworzone';

  @override
  String get librarySortOldestCreation => 'Najstarsze utworzone';

  @override
  String get librarySortLongestClip => 'Najdłuższy klip';

  @override
  String get librarySortShortestClip => 'Najkrótszy klip';

  @override
  String get librarySortSquareFirst => 'Najpierw kwadratowe';

  @override
  String get librarySortVerticalFirst => 'Najpierw pionowe';

  @override
  String get libraryDeleteClipsWarning => 'Tego nie cofniesz.';

  @override
  String get libraryPreparingVideo => 'Przygotowywanie wideo...';

  @override
  String libraryCreateVideo(int count) {
    return 'Utwórz wideo ($count)';
  }

  @override
  String libraryClipsSavedToDestination(int count, String destination) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zapisano $count klipów',
      many: 'Zapisano $count klipów',
      few: 'Zapisano $count klipy',
      one: 'Zapisano 1 klip',
    );
    return '$_temp0 w $destination';
  }

  @override
  String libraryClipsSavePartialResult(int successCount, int failureCount) {
    return 'Zapisano $successCount, niepowodzeń: $failureCount';
  }

  @override
  String libraryClipsSaveFailed(String destination) {
    return 'Nie udało się zapisać do $destination';
  }

  @override
  String libraryGalleryPermissionDenied(String destination) {
    return 'Odmowa uprawnień: $destination';
  }

  @override
  String get libraryGalleryImportLabel => 'Dodaj klipy z galerii';

  @override
  String get libraryGalleryImportExplainerTitle => 'Przywróć swoje klipy';

  @override
  String get libraryGalleryImportExplainerSubtitle =>
      'Możesz przywrócić tylko klipy nagrane kamerą Divine. Najpierw sprawdzamy każdy z nich przez C2PA, żeby nic innego nie trafiło do twoich klipów.';

  @override
  String get libraryGalleryImportExplainerButton => 'Wybierz klipy';

  @override
  String get libraryGalleryImportTitle => 'Dodaj z galerii';

  @override
  String get libraryGalleryImportItemWaiting => 'Czeka…';

  @override
  String get libraryGalleryImportItemChecking => 'Sprawdzanie…';

  @override
  String get libraryGalleryImportItemAdded => 'Dodano do twoich klipów';

  @override
  String get libraryGalleryImportItemAlreadyInLibrary =>
      'Już jest w twoich klipach';

  @override
  String get libraryGalleryImportItemNotVerified =>
      'Nie udało się potwierdzić, że nagrano go w Divine';

  @override
  String get libraryGalleryImportItemCheckUnavailable =>
      'Nie można teraz sprawdzić. Spróbuj ponownie później.';

  @override
  String get libraryGalleryImportDone => 'Gotowe';

  @override
  String get librarySaveSelectedClipsTooltip =>
      'Zapisz wybrane klipy w galerii';

  @override
  String libraryClipsSavedWithoutProof(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Zapisano $count klipów bez ich dowodu, więc nie mogą wrócić do twoich klipów.',
      many:
          'Zapisano $count klipów bez ich dowodu, więc nie mogą wrócić do twoich klipów.',
      few:
          'Zapisano $count klipy bez ich dowodu, więc nie mogą wrócić do twoich klipów.',
      one: 'Zapisano 1 klip bez jego dowodu, więc nie może wrócić do twoich klipów.',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsSavedWithoutProofDetails => 'Szczegóły';

  @override
  String get libraryGallerySaveWarningTitle => 'Zapisane bez dowodu';

  @override
  String get libraryGallerySaveWarningIntro =>
      'Z galerii mogą wrócić tylko klipy z dowodem, że nagrano je w Divine. Kopie tych klipów zapisano bez niego.';

  @override
  String get libraryGallerySaveWarningSigningUnavailable =>
      'Nie udało się teraz dodać dowodu, może dlatego, że nie było połączenia. Spróbuj ponownie, żeby zapisać kopię z dowodem.';

  @override
  String get libraryGallerySaveWarningStopMotion =>
      'Klipy poklatkowe składają się ze zdjęć, które nie mogą mieć dowodu.';

  @override
  String get libraryGallerySaveWarningSigningUnsupported =>
      'Ta wersja Divine nie może dodawać dowodu do klipów.';

  @override
  String get libraryGallerySaveWarningNoProof =>
      'Ten klip nie ma dowodu, a Divine nie może go dodać później.';

  @override
  String get libraryGallerySaveWarningSavedWithProof => 'Zapisano z dowodem';

  @override
  String get libraryGallerySaveSigning => 'Dodawanie dowodu do twoich klipów…';

  @override
  String libraryGallerySaveProgress(int current, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'Zapisywanie klipu $current z $total…',
      many: 'Zapisywanie klipu $current z $total…',
      few: 'Zapisywanie klipu $current z $total…',
      one: 'Zapisywanie klipu…',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Usunięto $count klipów',
      many: 'Usunięto $count klipów',
      few: 'Usunięto $count klipy',
      one: 'Usunięto 1 klip',
    );
    return '$_temp0';
  }

  @override
  String get libraryClipsDeletedUndoLabel => 'Cofnij';

  @override
  String libraryTrashAutoDeletes(int daysLeft) {
    String _temp0 = intl.Intl.pluralLogic(
      daysLeft,
      locale: localeName,
      other: 'Zostanie automatycznie usunięty za $daysLeft dni',
      one: 'Zostanie automatycznie usunięty jutro',
      zero: 'Zostanie automatycznie usunięty dzisiaj',
    );
    return '$_temp0';
  }

  @override
  String get libraryCouldNotLoadDrafts =>
      'Nie udało się wczytać wersji roboczych';

  @override
  String get libraryCouldNotLoadClips => 'Nie udało się wczytać klipów';

  @override
  String get libraryOpenErrorDescription =>
      'Coś poszło nie tak przy otwieraniu biblioteki. Możesz spróbować ponownie.';

  @override
  String get libraryNoDraftsYetTitle => 'Brak wersji roboczych';

  @override
  String get libraryNoDraftsYetSubtitle =>
      'Wideo zapisane jako wersja robocza pojawi się tutaj';

  @override
  String get libraryNoSavedClipsTitle => 'Nie masz jeszcze zapisanych klipów';

  @override
  String get libraryNoSavedClipsSubtitle =>
      'Tutaj pojawią się klipy innych osób, które zapiszesz.';

  @override
  String get libraryNoClipsYetTitle => 'Brak klipów';

  @override
  String get libraryNoClipsYetSubtitle =>
      'Nagrane klipy wideo pojawią się tutaj';

  @override
  String get libraryDraftDeletedSnackbar => 'Usunięto wersję roboczą';

  @override
  String get libraryDraftDeleteFailedSnackbar =>
      'Nie udało się usunąć wersji roboczej';

  @override
  String get libraryDraftDuplicatedSnackbar => 'Zduplikowano wersję roboczą';

  @override
  String get libraryDraftDuplicateFailedSnackbar =>
      'Nie udało się zduplikować wersji roboczej';

  @override
  String get libraryDraftInProgressBadge => 'W toku';

  @override
  String get libraryDraftActionPost => 'Opublikuj';

  @override
  String get libraryDraftActionEdit => 'Edytuj';

  @override
  String get libraryDraftActionDuplicate => 'Duplikuj';

  @override
  String get libraryDraftActionConvertToClip => 'Zamień w klip';

  @override
  String get libraryDraftConvertingToClip => 'Zamienianie w klip...';

  @override
  String get libraryDraftConvertedToClipSnackbar =>
      'Zamieniono wersję roboczą w klip';

  @override
  String get libraryDraftConvertToClipFailedSnackbar =>
      'Nie udało się zamienić wersji roboczej';

  @override
  String get libraryDraftConvertOverlaysUnavailable =>
      'Nie udało się przygotować tekstu i naklejek z tej wersji roboczej. Otwórz ją w edytorze i spróbuj ponownie.';

  @override
  String get libraryDraftActionShare => 'Udostępnij szkic';

  @override
  String libraryDraftShareConfirm(String name) {
    return 'Wysłać edytowalny szkic do $name?';
  }

  @override
  String get libraryDraftShareNotice =>
      'Udostępniasz oryginalne klipy i historię edycji. Osoba, która je otrzyma, zobaczy też wycięte fragmenty. Może edytować swoją kopię, opublikować ją lub odesłać.';

  @override
  String get libraryDraftShareFailed => 'Nie udało się wysłać szkicu.';

  @override
  String get libraryDraftShareTooLarge => 'Szkic jest za duży, żeby go wysłać.';

  @override
  String get dmSharedDraft => 'Udostępniony szkic';

  @override
  String get dmOpenDraft => 'Importuj i edytuj';

  @override
  String get dmDraftImportFailed => 'Nie udało się zaimportować szkicu.';

  @override
  String get libraryDraftSent => 'Wysłano szkic';

  @override
  String get libraryDraftActionDelete => 'Usuń wersję roboczą';

  @override
  String libraryDraftCopyTitle(String title, int number) {
    return '$title (kopia $number)';
  }

  @override
  String get libraryDeleteDraftTitle => 'Usuń wersję roboczą';

  @override
  String libraryDeleteDraftMessage(String title) {
    return 'Na pewno usunąć „$title”?';
  }

  @override
  String get libraryDeleteClipTitle => 'Usuń klip';

  @override
  String get libraryDeleteClipMessage => 'Na pewno usunąć ten klip?';

  @override
  String get libraryDeleteClipTrashNote =>
      'Klip najpierw trafia do kosza, więc wciąż możesz go przywrócić.';

  @override
  String libraryClipDuration(String seconds) {
    return '$seconds s';
  }

  @override
  String get libraryRecordVideo => 'Nagraj wideo';

  @override
  String videoClipSemanticLabel(String duration) {
    return 'Klip wideo, $duration sekund';
  }

  @override
  String videoClipArchivedSemanticLabel(String label) {
    return 'Zarchiwizowano. $label';
  }

  @override
  String videoClipBackupPendingSemanticLabel(String label) {
    return 'Jeszcze nie ma w twojej galerii. $label';
  }

  @override
  String videoClipBackupUnsignedSemanticLabel(String label) {
    return 'W twojej galerii bez poświadczeń treści. $label';
  }

  @override
  String videoClipStopMotionSemanticLabel(String frames) {
    return 'Klip poklatkowy, $frames';
  }

  @override
  String videoClipSemanticValueSelectedAtPosition(int position) {
    return 'Zaznaczono, numer $position';
  }

  @override
  String get videoClipSemanticValueNotSelected => 'Niezaznaczono';

  @override
  String get videoClipSemanticHintDisabled => 'Wyłączono';

  @override
  String get videoClipSemanticHintSelect => 'Dotknij, aby wybrać';

  @override
  String get videoClipSemanticHintDeselect => 'Dotknij, aby odznaczyć';

  @override
  String get videoClipSemanticHintPreview => 'Dotknij, aby podejrzeć';

  @override
  String get routerInvalidCreator => 'Nieprawidłowy twórca';

  @override
  String get routerInvalidHashtagRoute => 'Nieprawidłowa ścieżka hashtagu';

  @override
  String get categoryGalleryCouldNotLoadVideos =>
      'Nie udało się załadować filmów';

  @override
  String get categoryGalleryNoVideosInCategory => 'Brak filmów w tej kategorii';

  @override
  String get categoryGallerySortOptionsLabel => 'Opcje sortowania kategorii';

  @override
  String get categoryGallerySortHot => 'Na czasie';

  @override
  String get categoryGallerySortNew => 'Nowe';

  @override
  String get categoryGallerySortClassic => 'Klasyki';

  @override
  String get categoryGallerySortForYou => 'Dla ciebie';

  @override
  String get categoriesCouldNotLoadCategories =>
      'Nie udało się załadować kategorii';

  @override
  String get categoriesNoCategoriesAvailable => 'Brak dostępnych kategorii';

  @override
  String get notificationsEmptyTitle => 'Brak aktywności';

  @override
  String get notificationsEmptySubtitle =>
      'Gdy ludzie zaczną wchodzić w interakcję z twoimi treściami, zobaczysz to tutaj';

  @override
  String get appsPermissionsTitle => 'Uprawnienia integracji';

  @override
  String get appsPermissionsRevoke => 'Cofnij';

  @override
  String get appsPermissionsEmptyTitle =>
      'Brak zapamiętanych uprawnień integracji';

  @override
  String get appsPermissionsEmptySubtitle =>
      'Zatwierdzone integracje pojawią się tutaj, gdy zapamiętasz zgodę na dostęp.';

  @override
  String nostrAppPermissionTitle(String appName) {
    return '$appName prosi o twoją zgodę';
  }

  @override
  String get nostrAppPermissionDescription =>
      'Ta aplikacja prosi o dostęp przez sprawdzoną piaskownicę Divine.';

  @override
  String get nostrAppPermissionOrigin => 'Źródło';

  @override
  String get nostrAppPermissionMethod => 'Metoda';

  @override
  String get nostrAppPermissionCapability => 'Uprawnienie';

  @override
  String get nostrAppPermissionEventKind => 'Typ zdarzenia';

  @override
  String get nostrAppPermissionAllow => 'Zezwól';

  @override
  String get appsDetailDefaultTitle => 'Zintegrowana aplikacja';

  @override
  String get appsDetailNotFoundTitle => 'Nie znaleziono integracji';

  @override
  String get appsDetailNotFoundSubtitle =>
      'Ta zatwierdzona integracja nie jest już dostępna w Divine.';

  @override
  String get appsDetailHowItWorksTitle => 'Jak to działa';

  @override
  String get appsDetailHowItWorksBody =>
      'To zatwierdzona aplikacja innej firmy, która działa wewnątrz Divine. Divine przyznaje tylko sprawdzone uprawnienia dla tej integracji i blokuje nawigację poza jej zatwierdzone źródła.';

  @override
  String get appsDetailAboutTitle => 'O aplikacji';

  @override
  String get appsDetailPrimaryOriginTitle => 'Główne źródło';

  @override
  String get appsDetailApprovedOriginsTitle => 'Zatwierdzone źródła';

  @override
  String get appsDetailCapabilitiesTitle => 'Dostępne uprawnienia';

  @override
  String get appsDetailAskBeforeTitle => 'Pytaj przed';

  @override
  String get appsDetailOpenButton => 'Otwórz integrację';

  @override
  String get appsDetailNoneDeclared => 'Nic jeszcze nie zadeklarowano';

  @override
  String get appsDirectoryTitle => 'Zintegrowane aplikacje';

  @override
  String get appsDirectoryIntroTitle => 'Zatwierdzone aplikacje innych firm';

  @override
  String get appsDirectoryIntroBody =>
      'Zatwierdzone aplikacje innych firm działające wewnątrz Divine';

  @override
  String get appsDirectoryErrorTitle =>
      'Nie udało się wczytać zintegrowanych aplikacji';

  @override
  String get appsDirectoryErrorSubtitle =>
      'Pociągnij, aby ponownie spróbować zatwierdzonych integracji.';

  @override
  String get appsDirectoryEmptyTitle => 'Brak zatwierdzonych integracji';

  @override
  String get appsDirectoryEmptySubtitle =>
      'Zatwierdzone aplikacje innych firm pojawią się tutaj, gdy Divine je doda.';

  @override
  String get appsDirectoryRefresh => 'Odśwież';

  @override
  String get appsDirectoryUnsupportedTitle =>
      'Zintegrowane aplikacje działają w Divine na urządzeniach mobilnych';

  @override
  String get appsDirectoryUnsupportedSubtitle =>
      'Zatwierdzone integracje są na razie dostępne tylko na urządzeniach mobilnych.';

  @override
  String get appsSandboxUnavailableTitle => 'Integracja niedostępna';

  @override
  String get appsSandboxUnavailableBody =>
      'Otwieraj zatwierdzone integracje z zakładki Zintegrowane aplikacje, aby Divine mogło zastosować właściwą politykę dostępu.';

  @override
  String get appsSandboxLoadingTitle => 'Wczytywanie integracji';

  @override
  String get appsSandboxLoadingSubtitle =>
      'Sprawdzanie zatwierdzonej integracji przed uruchomieniem.';

  @override
  String get appsSandboxBlockedTitle => 'Zablokowane dla bezpieczeństwa';

  @override
  String appsSandboxBlockedSubtitle(String uri) {
    return 'Ta integracja próbowała opuścić swoje zatwierdzone źródło.\n\n$uri';
  }

  @override
  String get shareCopiedPostLink => 'Link do posta skopiowany do schowka';

  @override
  String get shareCopiedEventJson =>
      'JSON zdarzenia Nostr skopiowany do schowka';

  @override
  String get shareCopiedEventId => 'ID zdarzenia Nostr skopiowane do schowka';

  @override
  String get authHeroTaglineAuthentic => 'Autentyczne chwile.';

  @override
  String get authHeroTaglineHuman => 'Ludzka kreatywność.';

  @override
  String get keyImportFailedToImport =>
      'Nie udało się zaimportować klucza ani połączyć z bunkrem';

  @override
  String get keyImportInvalidBunkerUrl => 'Nieprawidłowy URL bunkra';

  @override
  String get keyImportInvalidFormat =>
      'Nieprawidłowy format. Użyj nsec..., hex, ncryptsec1... lub bunker://...';

  @override
  String get keyImportInvalidNsecFormat =>
      'Nieprawidłowy format nsec. Powinien mieć 63 znaki';

  @override
  String get keyImportKeyFieldLabel => 'Klucz prywatny lub URL bunkra';

  @override
  String get keyImportKeyRequired =>
      'Wprowadź swój klucz prywatny lub URL bunkra';

  @override
  String get keyImportPasswordRequired =>
      'Wprowadź hasło do tego zaszyfrowanego klucza';

  @override
  String get keyImportSecurityWarningBody =>
      'Nigdy nie udostępniaj nikomu swojego klucza prywatnego. Ten klucz daje pełny dostęp do twojej tożsamości Nostr.';

  @override
  String get keyImportSecurityWarningTitle =>
      'Trzymaj swój klucz prywatny w bezpiecznym miejscu!';

  @override
  String get keyImportSubtitle =>
      'Zaimportuj swoją istniejącą tożsamość Nostr za pomocą klucza prywatnego lub URL bunkra.';

  @override
  String get keyImportTitle => 'Zaimportuj swoją\ntożsamość Nostr';

  @override
  String get commentAuthorYouIndicator => 'Ty';

  @override
  String commentAuthorAvatarSemanticLabel(String name) {
    return 'Zobacz profil użytkownika $name';
  }

  @override
  String get commentOptionsDeleteSemanticLabel => 'Usuń komentarz';

  @override
  String get commentOptionsEditSemanticLabel => 'Edytuj komentarz';

  @override
  String get commentOptionsFlagContentLabel => 'Zgłoś treść';

  @override
  String get commentOptionsFlagContentSemanticLabel => 'Zgłoś tę treść';

  @override
  String get commentOptionsTitle => 'Opcje';

  @override
  String get commentsEmptyClassicVineMessage =>
      'Wciąż pracujemy nad importem starych komentarzy z archiwum. Nie są jeszcze gotowe.';

  @override
  String get commentsEmptyClassicVineTitle => 'Klasyczny Vine';

  @override
  String get commentsInputEditingLabel => 'Edytowanie';

  @override
  String get commentsInputSemanticHint => 'Dodaj komentarz';

  @override
  String get commentsInputSemanticHintEdit => 'Edytuj komentarz';

  @override
  String get commentsInputSemanticHintReply => 'Dodaj odpowiedź';

  @override
  String get commentsInputSemanticLabel => 'Pole komentarza';

  @override
  String get commentsInputSemanticLabelEdit => 'Pole edycji';

  @override
  String get commentsInputSemanticLabelReply => 'Pole odpowiedzi';

  @override
  String classicVinersViewProfileSemanticLabel(String displayName) {
    return 'Zobacz profil użytkownika $displayName';
  }

  @override
  String get classicsEmptyDescription => 'Archiwum Klasyków jest wczytywane';

  @override
  String get classicsEmptyTitle => 'Nie znaleziono Klasyków';

  @override
  String get classicsErrorTitle => 'Nie udało się wczytać Klasyków';

  @override
  String get classicsUnavailableDescription =>
      'Klasyki są dostępne tylko po połączeniu z przekaźnikami Funnelcake.';

  @override
  String get classicsUnavailableSettingsHint =>
      'Przełącz się na przekaźnik obsługujący Funnelcake w Ustawieniach, aby uzyskać dostęp do archiwum Klasyków.';

  @override
  String get classicsUnavailableTitle => 'Klasyki niedostępne';

  @override
  String get hashtagFeedEmptySubtitle =>
      'Bądź pierwszą osobą, która opublikuje film z tym hashtagiem!';

  @override
  String hashtagFeedEmptyTitle(String hashtag) {
    return 'Nie znaleziono filmów dla #$hashtag';
  }

  @override
  String get hashtagFeedLoadingSubtitle => 'To może chwilę potrwać';

  @override
  String hashtagFeedLoadingTitle(String hashtag) {
    return 'Wczytywanie filmów o #$hashtag...';
  }

  @override
  String get hashtagInputHint => 'Dodaj hashtagi... #vine #nostr';

  @override
  String get newVideosTabEmptySubtitle => 'Zajrzyj później po nowe treści';

  @override
  String get newDivinersTabEmptyTitle => 'Brak filmów w Nowych Diviners';

  @override
  String get latestVideosTabEmptyTitle => 'Brak filmów w Najnowszych';

  @override
  String get popularVideosContextTitle => 'Popularne filmy';

  @override
  String get popularVideosEmptySubtitle => 'Zajrzyj później po nowe treści';

  @override
  String get popularVideosEmptyTitle => 'Brak filmów w Popularnych filmach';

  @override
  String get popularVideosErrorTitle =>
      'Nie udało się wczytać popularnych filmów';

  @override
  String get popularVideosFeedSourceLabel => 'Źródło popularnego kanału';

  @override
  String get trendingHashtagsLoading => 'Wczytywanie hashtagów...';

  @override
  String trendingHashtagsViewVideosTagged(String hashtag) {
    return 'Zobacz filmy oznaczone $hashtag';
  }

  @override
  String videoGridAuthorSemanticLabel(String name) {
    return 'Autor filmu: $name';
  }

  @override
  String videoGridDescriptionSemanticLabel(String description) {
    return 'Opis filmu: $description';
  }

  @override
  String get forYouAlgorithmChoiceBody =>
      'Wizją Divine jest dać ci prawdziwy wybór algorytmu. Zamiast być zamkniętym w jednym algorytmie działającym jak czarna skrzynka, będziesz mieć możliwość wyboru spośród wielu podejść do rekomendacji:';

  @override
  String get forYouAlgorithmChoiceChronological =>
      'Chronologiczna oś czasu od obserwowanych twórców';

  @override
  String get forYouAlgorithmChoiceClosing =>
      'To daje ci kontrolę nad twoją uwagą, zamiast zostawiać ją platformie. Powinieneś wiedzieć, jak twój kanał jest kuratorowany, i mieć możliwość zmiany tego, kiedy tylko chcesz.';

  @override
  String get forYouAlgorithmChoiceCustomFeeds =>
      'Tworzone przez społeczność niestandardowe kanały na tematy takie jak muzyka, komedia czy sztuka';

  @override
  String get forYouAlgorithmChoicePersonalizedFeed =>
      'Spersonalizowany kanał „Dla Ciebie”';

  @override
  String get forYouAlgorithmChoiceTitle => 'Twój algorytm, twój wybór';

  @override
  String get forYouAlgorithmChoiceTrending => 'Popularne i modne treści';

  @override
  String get forYouAlgorithmCommentsDescription =>
      'Silny sygnał — byłeś na tyle zaangażowany, by odpowiedzieć';

  @override
  String get forYouAlgorithmHowItWorksBody =>
      'Divine zwraca uwagę na to, jak wchodzisz w interakcję z treściami, aby zrozumieć, co lubisz. Za każdym razem, gdy oglądasz film, reagujesz na niego, zostawiasz komentarz lub go repostujesz, system to odnotowuje.';

  @override
  String get forYouAlgorithmHowItWorksTitle => 'Jak to działa';

  @override
  String get forYouAlgorithmInteractionsIntro =>
      'Różne działania sygnalizują różny poziom zainteresowania:';

  @override
  String get forYouAlgorithmNewToDivineBody1 =>
      'Jeśli nie masz jeszcze historii oglądania, pokazujemy mieszankę tego, co obecnie popularne i modne, wraz z najnowszymi wgraniami. To daje ci świetny punkt wyjścia do odkrywania.';

  @override
  String get forYouAlgorithmNewToDivineBody2 =>
      'W miarę jak oglądasz, lubisz i angażujesz się w treści, rekomendacje stopniowo stają się bardziej spersonalizowane. Z czasem twój kanał Dla Ciebie wyławia filmy od twórców, których być może nigdy nie odkryłbyś samodzielnie.';

  @override
  String get forYouAlgorithmNewToDivineTitle => 'Jesteś nowy w Divine?';

  @override
  String get forYouAlgorithmOpenSourceBody =>
      'Budujemy otwarty system, w którym deweloperzy mogą wdrażać własne algorytmy, a ty możesz wybrać, których używać — albo zrezygnować z nich całkowicie.';

  @override
  String get forYouAlgorithmOpenSourceTitle => 'Otwarte źródło i przejrzystość';

  @override
  String get forYouAlgorithmReactionsDescription =>
      'Średni sygnał — szybki sposób na okazanie uznania';

  @override
  String get forYouAlgorithmReactionsTitle => 'Reakcje';

  @override
  String get forYouAlgorithmRepostsDescription =>
      'Najsilniejszy sygnał — udostępnienie obserwującym to potężna rekomendacja';

  @override
  String get forYouAlgorithmSubtitle =>
      'Napędzany przez Gorse, silnik rekomendacji o otwartym kodzie źródłowym';

  @override
  String get forYouAlgorithmTitle => 'Algorytm Divine';

  @override
  String get forYouAlgorithmViewsDescription =>
      'Lekki sygnał — wskazuje podstawowe zainteresowanie';

  @override
  String get forYouEmptyDescription =>
      'Obejrzyj i polub kilka filmów, aby otrzymać spersonalizowane rekomendacje.';

  @override
  String get forYouEmptyTitle => 'Brak rekomendacji';

  @override
  String get forYouErrorTitle => 'Nie udało się wczytać rekomendacji';

  @override
  String get forYouUnavailableDescription =>
      'Spersonalizowane rekomendacje wymagają połączenia z Funnelcake.';

  @override
  String get forYouUnavailableTitle => 'Dla Ciebie niedostępne';

  @override
  String get inboxConversationOptionsLabel => 'Opcje';

  @override
  String get inboxConversationViewProfileButton => 'Zobacz profil';

  @override
  String get inboxMessageRequestsEmpty => 'Brak próśb o wiadomość';

  @override
  String inboxMessageRequestsUnreadSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Prośby o wiadomość, $count nieprzeczytanej',
      many: 'Prośby o wiadomość, $count nieprzeczytanych',
      few: 'Prośby o wiadomość, $count nieprzeczytane',
      one: 'Prośby o wiadomość, $count nieprzeczytana',
      zero: 'Prośby o wiadomość',
    );
    return '$_temp0';
  }

  @override
  String get inboxMessageRequestsTitle => 'Prośby o wiadomość';

  @override
  String get inboxMessagesTab => 'Wiadomości';

  @override
  String inboxRequestTileLabel(String displayName) {
    return 'Prośba o wiadomość od $displayName';
  }

  @override
  String get inboxRequestTileSubtitle => 'Wysłał prośbę o wiadomość';

  @override
  String get inboxRequestsMarkAllRead =>
      'Oznacz wszystkie prośby jako przeczytane';

  @override
  String get inboxRequestsRemoveAll => 'Usuń wszystkie prośby';

  @override
  String get messageRequestDeclineAndRemoveButton => 'Odrzuć i usuń';

  @override
  String messageRequestDeclinedSnackbar(String displayName) {
    return 'Odrzucono prośbę od $displayName';
  }

  @override
  String get messageRequestLoadFailed => 'Nie udało się wczytać tej prośby.';

  @override
  String messageRequestFollowersCount(int countValue, String count) {
    return '$count obserwujących';
  }

  @override
  String messageRequestVideosCount(int countValue, String count) {
    return '$count filmów';
  }

  @override
  String messageRequestMessageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wiadomości',
      many: '$count wiadomości',
      few: '$count wiadomości',
      one: '1 wiadomość',
    );
    return '$_temp0';
  }

  @override
  String get messageRequestViewMessagesButton => 'Zobacz wiadomości';

  @override
  String get messageRequestViewProfileButton => 'Zobacz profil';

  @override
  String messageRequestWantsToMessageYou(
    String displayName,
    String messageText,
  ) {
    return '$displayName chce do ciebie napisać, wysłał $messageText.';
  }

  @override
  String messageRequestGroupWantsToMessageYou(String messageText) {
    return 'Ta grupa chce do ciebie napisać, wysłali $messageText.';
  }

  @override
  String get messageRequestGroupMembersHeading => 'W tej grupie';

  @override
  String get deleteAccountAccountChanged =>
      'Przełączono konto, więc nic nie zostało usunięte. Otwórz ponownie usuwanie dla konta, które chcesz usunąć.';

  @override
  String get deleteAccountConfirmDeletePrompt => 'Aby potwierdzić, wpisz:';

  @override
  String get deleteAccountConfirmUsernamePrompt =>
      'Aby potwierdzić, wpisz swoją nazwę użytkownika:';

  @override
  String get deleteAccountConfirmationHint => 'Wpisz DELETE';

  @override
  String get deleteAccountConfirmationHintUsername =>
      'Wpisz swoją nazwę użytkownika';

  @override
  String get deleteAccountDeleteAllContentButton => 'Usuń wszystkie treści';

  @override
  String get accountDeletionRecoveryTitle => 'Usuwanie konta';

  @override
  String get accountDeletionRecoveryBody =>
      'Nie udało się dokończyć usuwania konta. Twoja nazwa użytkownika jest dla ciebie zarezerwowana i wciąż można ją odzyskać.';

  @override
  String accountDeletionRecoveryBodyWithExpiry(String expiryDate) {
    return 'We couldn\'t finish deleting your account. Your username is reserved for you until $expiryDate and can still be restored.';
  }

  @override
  String get accountDeletionRestoreUsername =>
      'Odzyskaj moją nazwę użytkownika';

  @override
  String get accountDeletionProcessingBody =>
      'Usunięcie konta może potrwać do jednego dnia. W tym czasie możesz zamknąć aplikację lub korzystać z innego konta.';

  @override
  String get accountDeletionOverdueBody =>
      'Usuwanie Twojego konta trwa dłużej, niż powinno. Skontaktuj się z pomocą techniczną, a my je dokończymy.';

  @override
  String get accountDeletionOtherAccountPending =>
      'Usuwanie innego konta jest nadal przetwarzane na tym urządzeniu. Zaczekaj na zakończenie, zanim usuniesz to konto.';

  @override
  String get accountDeletionCancellingBody =>
      'Anulujemy usuwanie twojego konta. Sprawdź ponownie, zanim opuścisz ten ekran.';

  @override
  String get accountDeletionRecoveryFailed =>
      'Nie udało się jeszcze odzyskać twojej nazwy użytkownika. Sprawdź połączenie i spróbuj ponownie.';

  @override
  String get accountDeletionUsernameRestored =>
      'Twoja nazwa użytkownika została odzyskana. Twoje konto nie zostało usunięte.';

  @override
  String get accountDeletionRecoveryStatusFailed =>
      'Nie udało się sprawdzić stanu usuwania. Sprawdź połączenie i spróbuj ponownie.';

  @override
  String get accountDeletionCancelAttemptBody =>
      'We couldn\'t finish deleting your account. You can cancel this attempt and keep your account.';

  @override
  String get accountDeletionCancelAttempt => 'Keep my account';

  @override
  String get accountDeletionAttemptCancelled =>
      'Account deletion cancelled. Your account was not deleted.';

  @override
  String get accountDeletionTerminalFailureBody =>
      'We couldn\'t delete your account. Contact support for help or sign out to leave this screen.';

  @override
  String get accountDeletionSignOut => 'Sign out';

  @override
  String get deleteAccountDeletionUnavailable =>
      'Usuwanie konta jest teraz niedostępne. Nic nie zostało usunięte.';

  @override
  String get deleteAccountDeletionIncomplete =>
      'Nie udało się dokończyć usuwania konta. Spróbuj ponownie.';

  @override
  String get deleteAccountDeletionNotStarted =>
      'We couldn\'t start deleting your account. Nothing was deleted. Try again.';

  @override
  String get deleteAccountFinalConfirmationTitle =>
      '⚠️ Ostateczne potwierdzenie';

  @override
  String get deleteAccountKeyDeletionWarning =>
      'Żądania usunięcia wysłane, ale twoje klucze mogły nie zostać w pełni usunięte z tego urządzenia. Przejdź do Ustawienia → Klucze Nostr → Usuń klucze, aby spróbować ponownie.';

  @override
  String get deleteAccountLocalDataDeletionFailed =>
      'Żądania usunięcia wysłane i wylogowano cię, ale niektórych danych lokalnych nie udało się usunąć z tego urządzenia.';

  @override
  String get deleteAccountPreparingDeletion => 'Przygotowywanie usuwania...';

  @override
  String deleteAccountProgressEvents(int current, int total) {
    return '$current / $total zdarzeń';
  }

  @override
  String get deleteAccountRemoveKeysBody =>
      'To usuwa lokalne logowanie do tego konta z tego urządzenia. Nie usunie to twojego konta Divine ani tożsamości Nostr.\n\nTwoje wersje robocze i klipy pozostaną zapisane na tym urządzeniu dla tego konta. Jeśli to twoje ostatnie lokalne konto, wrócisz do ekranu logowania.';

  @override
  String get deleteAccountRemoveKeysConfirm => 'Usuń z urządzenia';

  @override
  String get deleteAccountRemoveKeysTitle =>
      'Usunąć to konto z tego urządzenia?';

  @override
  String get deleteAccountReauthRequired =>
      'Zaloguj się ponownie, aby usunąć konto. Nic jeszcze nie zostało usunięte.';

  @override
  String get deleteAccountServerDeletionFailed =>
      'Prośby o usunięcie twoich postów zostały wysłane, ale nie udało się dokończyć usuwania twojego konta. Spróbuj ponownie za chwilę.';

  @override
  String get deleteAccountSuccess =>
      'Twoje konto Divine zostało usunięte. Wysłano żądania usunięcia twoich postów w Nostr, ale niektóre przekaźniki, klienty lub pamięci podręczne mogą zachować kopie.';

  @override
  String get deleteAccountSuccessContentUnverified =>
      'Wysłano żądanie usunięcia konta. Usunięcia niektórych istniejących postów nie udało się potwierdzić osobno.';

  @override
  String get deleteAccountWarningBody =>
      'To wysyła żądania usunięcia twojego konta i treści, usuwa twoje konto Divine, gdy to możliwe, i wylogowuje cię na tym urządzeniu. Niektóre przekaźniki, klienty i indeksy wyszukiwania mogą zachować kopie. Inne zalogowane urządzenia pozostają aktywne, dopóki nie usuniesz na nich kluczy. Wersje robocze i klipy zapisane na tym urządzeniu dla tego konta zostaną usunięte.';

  @override
  String get findPeopleNoContacts =>
      'Nie znaleziono kontaktów.\nZacznij obserwować ludzi, aby zobaczyć ich tutaj.';

  @override
  String get geoBlockedCityLabel => 'Miasto';

  @override
  String get geoBlockedCountryLabel => 'Kraj';

  @override
  String get geoBlockedDefaultReason =>
      'Ta usługa jest niedostępna w twoim regionie z powodu lokalnych przepisów.';

  @override
  String get geoBlockedLegalNotice =>
      'Szanujemy twoje lokalne prawa i przepisy. To ograniczenie opiera się na lokalizacji twojego adresu IP.';

  @override
  String get geoBlockedRegionLabel => 'Region';

  @override
  String get geoBlockedTitle => 'Usługa niedostępna';

  @override
  String get uploadFailureSheetRetryingSnackbar => 'Ponawianie przesyłania…';

  @override
  String get uploadFailureSheetSaveToDraftsButton =>
      'Zapisz do wersji roboczych';

  @override
  String get uploadFailureSheetSavedToDraftsSnackbar =>
      'Zapisano do wersji roboczych';

  @override
  String get uploadFailureSheetTitle => 'Przesyłanie nie powiodło się';

  @override
  String get uploadFailureSheetTryAgainButton => 'Spróbuj ponownie';

  @override
  String get videoEditorAudioImportAudio => 'Zaimportuj dźwięk';

  @override
  String get videoEditorAudioImportFailed => 'Import dźwięku nie powiódł się.';

  @override
  String get publishErrorNotSignedIn => 'Zaloguj się, aby publikować filmy.';

  @override
  String get publishErrorNoRetry => 'Brak przesyłania do ponowienia.';

  @override
  String get publishErrorNoInternet =>
      'Brak połączenia z internetem. Sprawdź Wi-Fi lub dane komórkowe i spróbuj ponownie.';

  @override
  String get publishErrorServerUnreachable =>
      'Nie udało się połączyć z serwerem. Spróbuj ponownie za chwilę.';

  @override
  String get publishErrorTimeout =>
      'Przesyłanie przekroczyło limit czasu. Spróbuj użyć lepszego połączenia lub mniejszego filmu.';

  @override
  String get publishErrorTls =>
      'Bezpieczne połączenie nie powiodło się. Sprawdź swoją sieć — publiczne Wi-Fi może blokować przesyłanie.';

  @override
  String publishErrorServerNotFound(String serverName) {
    return 'Serwer multimediów ($serverName) jest niedostępny. Możesz wybrać inny w ustawieniach.';
  }

  @override
  String get publishErrorFileTooLarge =>
      'Plik wideo jest za duży dla serwera. Spróbuj go przyciąć lub obniżyć jakość.';

  @override
  String publishErrorServerInternalError(String serverName) {
    return 'Serwer multimediów ($serverName) napotkał błąd wewnętrzny. Możesz wybrać inny w ustawieniach.';
  }

  @override
  String publishErrorServerDown(String serverName) {
    return 'Serwer multimediów ($serverName) jest chwilowo niedostępny. Spróbuj ponownie za moment lub wybierz inny w ustawieniach.';
  }

  @override
  String get publishErrorForbidden =>
      'Nie masz uprawnień, aby przesyłać na ten serwer.';

  @override
  String get publishErrorFileNotFound =>
      'Nie znaleziono pliku wideo. Mógł zostać usunięty. Nagraj ponownie i spróbuj jeszcze raz.';

  @override
  String get publishErrorLowStorage =>
      'Za mało miejsca w pamięci urządzenia. Zwolnij trochę miejsca i spróbuj ponownie.';

  @override
  String get publishErrorThumbnailFailed =>
      'Film został przesłany, ale nie udało się przygotować miniatury. Spróbuj ponownie.';

  @override
  String get publishErrorNostrPublishFailed =>
      'Film został przesłany, ale nie udało się opublikować posta. Sprawdź ustawienia przekaźników i spróbuj ponownie.';

  @override
  String get publishErrorAccountRestricted =>
      'Your account is restricted, so this post couldn’t be published.';

  @override
  String get uploadFailureSheetAccountStatusButton => 'View Account Status';

  @override
  String get publishErrorAudioReuseNotPermitted =>
      'Film został przesłany, ale ten dźwięk nie jest dopuszczony do ponownego użycia. Wybierz inny dźwięk, żeby opublikować.';

  @override
  String get publishErrorInterrupted =>
      'Przesyłanie zostało przerwane. Chcesz spróbować ponownie?';

  @override
  String get publishErrorAccountChanged =>
      'Ten film należy do innego konta. Wróć na tamto konto, żeby go opublikować.';

  @override
  String get publishErrorScheduleRejected =>
      'Przekaźnik nie mógł zatrzymać tej publikacji na później. Wybierz inną godzinę albo opublikuj teraz.';

  @override
  String get publishErrorGeneric => 'Coś poszło nie tak. Spróbuj ponownie.';

  @override
  String get publishErrorSeriesEpisodeNotAdded =>
      'Ten odcinek jest już opublikowany, ale jeszcze nie ma go w twojej serii. Spróbuj ponownie, żeby go dodać.';

  @override
  String get publishErrorRateLimited =>
      'Zbyt wiele przesyłań w tej chwili. Poczekaj chwilę i spróbuj ponownie.';

  @override
  String get publishErrorUploadSessionExpired =>
      'Sesja przesyłania wygasła. Spróbuj ponownie.';

  @override
  String get publishErrorPermissionDenied =>
      'Divine nie ma uprawnień do przesyłania. Sprawdź uprawnienia aplikacji w ustawieniach i spróbuj ponownie.';

  @override
  String get publishErrorOutOfMemory =>
      'Za mało pamięci operacyjnej urządzenia. Zamknij kilka aplikacji i spróbuj ponownie.';

  @override
  String get publishErrorOverlaysUnavailable =>
      'Nie udało się przygotować tekstu i naklejek z tej wersji roboczej. Otwórz ją w edytorze i opublikuj ponownie.';

  @override
  String get publishErrorQuestionStickerRestricted =>
      'Twoje konto nie może opublikować naklejki z pytaniem, bo odpowiedzi przychodzą jako prywatne wiadomości. Usuń ją i opublikuj ponownie.';

  @override
  String get publishErrorRsvpStickerRestricted =>
      'Twoje konto nie może opublikować naklejki wydarzenia. Usuń ją i opublikuj ponownie.';

  @override
  String get publishErrorTooManyDetachedClips =>
      'Twoje urządzenie nie może wyeksportować naraz tylu odłączonych klipów. Przywróć kilka na oś czasu i spróbuj ponownie.';

  @override
  String get publishErrorDraftTooManyDetachedClips =>
      'Twoje urządzenie nie może wyeksportować naraz tylu odłączonych klipów. Otwórz wersję roboczą w edytorze, przywróć kilka na oś czasu i opublikuj ponownie.';

  @override
  String get publishErrorUnknownServer => 'Nieznany serwer';

  @override
  String searchFilterPillSemanticLabel(String filter) {
    return 'Filtr: $filter';
  }

  @override
  String searchNoResultsFound(String query) {
    return 'Brak wyników dla „$query”';
  }

  @override
  String searchTagChipViewVideosTaggedLabel(String tag) {
    return 'Zobacz filmy oznaczone $tag';
  }

  @override
  String audioAttributionRowSemanticLabel(
    String soundName,
    String creatorName,
  ) {
    return 'Dźwięk: $soundName od $creatorName. Dotknij, aby zobaczyć szczegóły dźwięku.';
  }

  @override
  String metadataSoundsOriginalSoundSemantics(String creatorName) {
    return 'Oryginalny dźwięk od $creatorName. Dotknij, aby użyć tego dźwięku.';
  }

  @override
  String metadataSoundsSharedSoundSemantics(
    String soundName,
    String creatorName,
  ) {
    return 'Dźwięk: $soundName od $creatorName. Dotknij, aby zobaczyć szczegóły.';
  }

  @override
  String get soundDetailLoadError =>
      'Nie udało się wczytać dźwięku. Spróbuj ponownie.';

  @override
  String get soundDetailNotFoundMessage => 'Nie udało się znaleźć tego dźwięku';

  @override
  String get soundDetailNotFoundTitle => 'Nie znaleziono dźwięku';

  @override
  String videoFeedLoopCountLabel(int count) {
    return '🔁 $count pętli';
  }

  @override
  String get originalSoundUnavailableBody =>
      'Dźwięk z tego filmu nie jest dostępny osobno.';

  @override
  String originalSoundByCreator(String creatorName) {
    return 'Oryginalny dźwięk - $creatorName';
  }

  @override
  String get ogVinerBadgeLabel => 'OG Viner';

  @override
  String get profileBadgeOgVinerBody =>
      'Ta osoba opublikowała oryginalnego Vine\'a, którego Divine znalazło w archiwum. To nie jest odznaka weryfikacji konta.';

  @override
  String get ogBetaTesterBadgeLabel => 'OG Beta Tester';

  @override
  String get profileBadgeOgBetaTesterBody =>
      'This person was testing Divine during the beta, before it opened to everyone. It is not an account verification badge.';

  @override
  String get profileBadgeCheckmarkTitle => 'Znacznik profilu';

  @override
  String get profileBadgeCheckmarkBody =>
      'Divine przyznaje ten znacznik kontom zespołu. To coś innego niż NIP-05, zweryfikowane linki konta i status OG Viner.';

  @override
  String get unfollowConfirmButton => 'Przestań obserwować';

  @override
  String get videoClipSaveFailed => 'Nie udało się zapisać klipu';

  @override
  String videoClipSaveTo(String destination) {
    return 'Zapisz do $destination';
  }

  @override
  String get videoClipDelete => 'Usuń klip';

  @override
  String get bugReportSendReport => 'Wyślij zgłoszenie';

  @override
  String get supportSubjectRequiredLabel => 'Temat *';

  @override
  String get supportPublicSubmissionTitle => 'Publiczny wpis na GitHubie';

  @override
  String get supportPublicSubmissionMessage =>
      'To, co tu napiszesz, razem z podstawowymi informacjami o urządzeniu, takimi jak model telefonu i wersja aplikacji, zostanie opublikowane na GitHubie, aby zespół mógł pracować nad zgłoszeniami w naszych publicznych repozytoriach. Twoje konto i logi diagnostyczne aplikacji pozostają prywatne u naszego zespołu wsparcia. Nie umieszczaj niczego, czego nie chcesz upublicznić.';

  @override
  String get supportRequiredHelper => 'Wymagane';

  @override
  String get supportFieldLimitReached =>
      'To maksymalna długość. Wszystko powyżej nie zostało dodane.';

  @override
  String get bugReportSubjectHint => 'Krótkie podsumowanie problemu';

  @override
  String get bugReportDescriptionRequiredLabel => 'Co się stało? *';

  @override
  String get bugReportDescriptionHint => 'Opisz problem, na który natrafiłeś';

  @override
  String get bugReportStepsLabel => 'Kroki do odtworzenia';

  @override
  String get bugReportStepsHint =>
      '1. Przejdź do...\n2. Stuknij w...\n3. Zobacz błąd';

  @override
  String get bugReportExpectedBehaviorLabel => 'Oczekiwane zachowanie';

  @override
  String get bugReportExpectedBehaviorHint =>
      'Co powinno się stać zamiast tego?';

  @override
  String get bugReportDiagnosticsNotice =>
      'Informacje o urządzeniu i logi zostaną dołączone automatycznie.';

  @override
  String get bugReportProfileHoldTip =>
      'Skrót: gdy widać dolny pasek, przytrzymaj swoje zdjęcie profilowe, żeby zgłosić błąd z dowolnego ekranu.';

  @override
  String get bugReportSuccessMessage =>
      'Dzięki! Dostaliśmy twoje zgłoszenie i wykorzystamy je, żeby ulepszyć Divine.';

  @override
  String get bugReportAttachImages => 'Dołącz zdjęcia';

  @override
  String bugReportImagesCount(int count, int max) {
    return 'Wybrano $count z $max zdjęć';
  }

  @override
  String get bugReportRemoveImage => 'Usuń zdjęcie';

  @override
  String get bugReportUploadFailed =>
      'Nie udało się przesłać wybranego zdjęcia. Spróbuj ponownie albo wyślij zgłoszenie bez niego.';

  @override
  String get bugReportSendFailed =>
      'Nie udało się wysłać zgłoszenia błędu. Spróbuj ponownie później.';

  @override
  String get featureRequestSendRequest => 'Wyślij prośbę';

  @override
  String get featureRequestSubjectHint =>
      'Krótkie podsumowanie twojego pomysłu';

  @override
  String get featureRequestDescriptionRequiredLabel => 'Czego byś chciał? *';

  @override
  String get featureRequestDescriptionHint => 'Opisz funkcję, której chcesz';

  @override
  String get featureRequestUsefulnessLabel => 'Jak by to było przydatne?';

  @override
  String get featureRequestUsefulnessHint =>
      'Wyjaśnij, jaką korzyść dałaby ta funkcja';

  @override
  String get featureRequestWhenLabel => 'Kiedy byś tego użył?';

  @override
  String get featureRequestWhenHint =>
      'Opisz sytuacje, w których to by pomogło';

  @override
  String get featureRequestSuccessMessage =>
      'Dzięki! Dostaliśmy twoją prośbę i ją przejrzymy.';

  @override
  String get featureRequestSendFailed =>
      'Nie udało się wysłać prośby o funkcję. Spróbuj ponownie później.';

  @override
  String get notificationFollowBack => 'Zaobserwuj';

  @override
  String get followingTitle => 'Obserwowani';

  @override
  String followingTitleForName(String displayName) {
    return 'Kogo obserwuje $displayName';
  }

  @override
  String get followingFailedToLoadList =>
      'Nie udało się załadować listy obserwowanych';

  @override
  String get followingEmptyTitle => 'Jeszcze nikogo nie obserwujesz';

  @override
  String get followersTitle => 'Obserwujący';

  @override
  String followersTitleForName(String displayName) {
    return 'Obserwujący $displayName';
  }

  @override
  String get followersFailedToLoadList =>
      'Nie udało się załadować listy obserwujących';

  @override
  String get followersEmptyTitle => 'Jeszcze brak obserwujących';

  @override
  String get followersUpdateFollowFailed =>
      'Nie udało się zaktualizować statusu obserwowania. Spróbuj ponownie.';

  @override
  String get followersSortSemanticLabel => 'Sortuj obserwujących';

  @override
  String get followingSortSemanticLabel => 'Sortuj obserwowanych';

  @override
  String get followSortTitle => 'Sortuj według';

  @override
  String get followSortSmart => 'Inteligentnie';

  @override
  String get followSortNewest => 'Najpierw najnowsi';

  @override
  String get followSortOldest => 'Najpierw najstarsi';

  @override
  String get newMessageTitle => 'Nowa wiadomość';

  @override
  String get newMessageFindPeople => 'Znajdź ludzi';

  @override
  String get newMessageNoContacts =>
      'Brak kontaktów.\nObserwuj ludzi, żeby tu się pojawili.';

  @override
  String get newMessageNoUsersFound => 'Nie znaleziono użytkowników';

  @override
  String get newMessageNewGroup => 'Nowa grupa';

  @override
  String get newMessageStartChat => 'Rozpocznij czat';

  @override
  String newMessageGroupFull(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'To już maksimum: $count osoby, łącznie z tobą.',
      many: 'To już maksimum: $count osób, łącznie z tobą.',
      few: 'To już maksimum: $count osoby, łącznie z tobą.',
      one: 'To już maksimum: $count osoba, łącznie z tobą.',
    );
    return '$_temp0';
  }

  @override
  String get userNotAvailableTitle => 'Konto niedostępne';

  @override
  String get userNotAvailableBody => 'To konto jest teraz niedostępne.';

  @override
  String get classicVinersTitle => 'OG Viners';

  @override
  String get blossomFailedToSaveSettings =>
      'Nie udało się zapisać ustawień. Spróbuj ponownie.';

  @override
  String get blossomValidServerUrl =>
      'Wprowadź prawidłowy URL serwera (np. https://blossom.band)';

  @override
  String get blossomSettingsSaved => 'Zapisano ustawienia Blossom';

  @override
  String get blossomSaveTooltip => 'Zapisz';

  @override
  String get blossomAboutTitle => 'O Blossom';

  @override
  String get blossomAboutDescription =>
      'Blossom to zdecentralizowany protokół przechowywania mediów, który pozwala uploadować filmy na dowolny kompatybilny serwer. Domyślnie filmy są uploadowane na serwer Blossom Divine. Włącz opcję poniżej, żeby zamiast tego użyć własnego serwera.';

  @override
  String get blossomUseCustomServer => 'Użyj własnego serwera Blossom';

  @override
  String get blossomCustomServerEnabledSubtitle =>
      'Filmy będą uploadowane na twój własny serwer Blossom';

  @override
  String get blossomCustomServerDisabledSubtitle =>
      'Twoje filmy są aktualnie uploadowane na serwer Blossom Divine';

  @override
  String get blossomCustomServerUrl => 'URL własnego serwera Blossom';

  @override
  String get blossomCustomServerHelper =>
      'Wprowadź URL swojego własnego serwera Blossom';

  @override
  String get blossomPopularServers => 'Popularne serwery Blossom';

  @override
  String get blossomServerUrlMustUseHttps =>
      'URL serwera Blossom musi używać https://';

  @override
  String get blueskyFailedToUpdateCrosspost =>
      'Nie udało się zaktualizować ustawienia crosspostu';

  @override
  String get blueskySignInRequired =>
      'Zaloguj się, żeby zarządzać ustawieniami Bluesky';

  @override
  String get blueskyPublishVideos => 'Publikuj filmy na Bluesky';

  @override
  String get blueskyEnabledSubtitle =>
      'Twoje filmy będą publikowane na Bluesky';

  @override
  String get blueskyDisabledSubtitle =>
      'Twoje filmy nie będą publikowane na Bluesky';

  @override
  String get blueskyBackfillDisclosureTitle =>
      'Twoje wcześniejsze filmy też zostaną opublikowane';

  @override
  String get blueskyBackfillDisclosureSubtitle =>
      'Gdy to włączysz, Divine zacznie wysyłać Twoje starsze filmy do Bluesky, od najstarszych, bez pośpiechu z dziennym limitem.';

  @override
  String get blueskyHandle => 'Nazwa Bluesky';

  @override
  String get blueskyDid => 'DID Bluesky';

  @override
  String get blueskyStatus => 'Status';

  @override
  String get blueskyStatusReady => 'Konto przygotowane i gotowe';

  @override
  String get blueskyStatusPending => 'Trwa przygotowywanie konta...';

  @override
  String get blueskyStatusFailed => 'Przygotowywanie konta nieudane';

  @override
  String get blueskyStatusDisabled => 'Konto wyłączone';

  @override
  String get blueskyStatusNotLinked => 'Brak powiązanego konta Bluesky';

  @override
  String get blueskyUsernameRequired =>
      'Skonfiguruj identyfikator divine.video przed publikacją na Bluesky';

  @override
  String get blueskyUsernameRequiredSubtitle =>
      'Publikowanie na Bluesky wymaga zarezerwowanego identyfikatora nazwa.divine.video.';

  @override
  String get blueskyUsernameSyncPending =>
      'Twój identyfikator Divine jest zarezerwowany. Łączymy go z Bluesky – spróbuj ponownie za chwilę.';

  @override
  String get blueskyStatusUnavailableRetry =>
      'Nie udało nam się sprawdzić twojego identyfikatora Divine. Spróbuj ponownie.';

  @override
  String get blueskySetUpHandle => 'Skonfiguruj';

  @override
  String get blueskyTemporarilyUnavailable =>
      'Publikowanie na Bluesky jest chwilowo niedostępne. Spróbuj ponownie.';

  @override
  String get searchSomethingWentWrong => 'Coś poszło nie tak';

  @override
  String get searchTryAgain => 'Spróbuj ponownie';

  @override
  String get searchForLists => 'Szukaj list';

  @override
  String get searchFindCuratedVideoLists =>
      'Znajdź wyselekcjonowane listy filmów';

  @override
  String get searchEnterQuery => 'Wpisz zapytanie';

  @override
  String get searchDiscoverSomethingInteresting => 'Odkryj coś ciekawego';

  @override
  String get searchPrivateKeyWarning =>
      'That looks like a private key, so we didn\'t search for it. Never paste or share it.';

  @override
  String get searchPeopleSectionHeader => 'Osoby';

  @override
  String get searchPeopleLoadingLabel => 'Wczytywanie wyników wśród osób';

  @override
  String get searchTagsSectionHeader => 'Tagi';

  @override
  String get searchTagsLoadingLabel => 'Wczytywanie wyników wśród tagów';

  @override
  String get searchVideosSectionHeader => 'Filmy';

  @override
  String get searchVideosLoadingLabel => 'Wczytywanie wyników wśród filmów';

  @override
  String get searchVideosSortOptionsLabel => 'Sortuj wyniki filmów';

  @override
  String get searchVideosSortTrending => 'Na czasie';

  @override
  String get searchVideosSortLoops => 'Najwięcej pętli';

  @override
  String get searchVideosSortEngagement => 'Najbardziej angażujące';

  @override
  String get searchVideosSortRecent => 'Najnowsze';

  @override
  String get searchListsSectionHeader => 'Listy';

  @override
  String get searchListsLoadingLabel => 'Ładowanie wyników list';

  @override
  String get cameraAgeRestriction =>
      'Musisz mieć co najmniej 16 lat, aby tworzyć treści';

  @override
  String get keyImportInsecureBunkerRelay =>
      'Przekaźnik bunker musi używać wss:// (ws:// jest dozwolony tylko dla localhost)';

  @override
  String get timeNow => 'teraz';

  @override
  String timeShortMinutes(int count) {
    return '${count}min';
  }

  @override
  String timeShortHours(int count) {
    return '${count}g';
  }

  @override
  String timeShortDays(int count) {
    return '${count}d';
  }

  @override
  String timeShortWeeks(int count) {
    return '${count}tyg';
  }

  @override
  String timeShortMonths(int count) {
    return '${count}mie';
  }

  @override
  String timeShortYears(int count) {
    return '${count}r';
  }

  @override
  String get timeVerboseNow => 'Teraz';

  @override
  String timeAgo(String time) {
    return '$time temu';
  }

  @override
  String get timeToday => 'Dzisiaj';

  @override
  String get timeYesterday => 'Wczoraj';

  @override
  String get timeJustNow => 'przed chwilą';

  @override
  String timeMinutesAgo(int count) {
    return '${count}min temu';
  }

  @override
  String timeHoursAgo(int count) {
    return '${count}g temu';
  }

  @override
  String timeDaysAgo(int count) {
    return '${count}d temu';
  }

  @override
  String get draftTimeJustNow => 'Przed chwilą';

  @override
  String get contentLabelNudity => 'Nagość';

  @override
  String get contentLabelSexualContent => 'Treści seksualne';

  @override
  String get contentLabelPornography => 'Pornografia';

  @override
  String get contentLabelGraphicMedia => 'Drastyczne treści';

  @override
  String get contentLabelViolence => 'Przemoc';

  @override
  String get contentLabelSelfHarm => 'Samookaleczenie/Samobójstwo';

  @override
  String get contentLabelDrugUse => 'Używanie narkotyków';

  @override
  String get contentLabelAlcohol => 'Alkohol';

  @override
  String get contentLabelTobacco => 'Tytoń/Palenie';

  @override
  String get contentLabelGambling => 'Hazard';

  @override
  String get contentLabelProfanity => 'Wulgaryzmy';

  @override
  String get contentLabelHateSpeech => 'Mowa nienawiści';

  @override
  String get contentLabelHarassment => 'Nękanie';

  @override
  String get contentLabelFlashingLights => 'Migające światła';

  @override
  String get contentLabelAiGenerated => 'Wygenerowane przez AI';

  @override
  String get contentLabelDeepfake => 'Deepfake';

  @override
  String get contentLabelSpam => 'Spam';

  @override
  String get contentLabelScam => 'Oszustwo';

  @override
  String get contentLabelSpoiler => 'Spoiler';

  @override
  String get contentLabelMisleading => 'Wprowadzające w błąd';

  @override
  String get contentLabelSensitiveContent => 'Wrażliwe treści';

  @override
  String notificationLikedYourVideo(String actorName) {
    return '$actorName polubił(a) Twoje wideo';
  }

  @override
  String notificationLikedTaggedVideo(String actorName) {
    return '$actorName polubił(a) wideo, na którym Cię oznaczono';
  }

  @override
  String notificationGroupLikedYourComment(String actorName) {
    return '$actorName polubili Twój komentarz';
  }

  @override
  String notificationLikedYourComment(String actorName) {
    return '$actorName polubił(a) Twój komentarz';
  }

  @override
  String notificationCommentedOnYourVideo(String actorName) {
    return '$actorName skomentował(a) Twoje wideo';
  }

  @override
  String notificationStartedFollowing(String actorName) {
    return '$actorName zaczął/zaczęła Cię obserwować';
  }

  @override
  String notificationMentionedYou(String actorName) {
    return '$actorName wspomniał(a) o Tobie';
  }

  @override
  String notificationRepostedYourVideo(String actorName) {
    return '$actorName udostępnił(a) Twoje wideo';
  }

  @override
  String notificationReturnedWithVine(String actorName) {
    return '$actorName is back with a new vine';
  }

  @override
  String notificationPostedNewVine(String actorName) {
    return '$actorName opublikował nowy vine';
  }

  @override
  String notificationAddedYourVideosToList(
    String actorName,
    int count,
    String listName,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count twoich vine\'ów',
      many: '$count twoich vine\'ów',
      few: '$count twoje vine\'y',
      one: 'twojego vine\'a',
    );
    return '$actorName dodał(a) $_temp0 do $listName';
  }

  @override
  String notificationRepliedToYourComment(String actorName) {
    return '$actorName odpowiedział(a) na Twój komentarz';
  }

  @override
  String get notificationAndConnector => 'i';

  @override
  String notificationOthersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count innych osób',
      one: '1 inna osoba',
    );
    return '$_temp0';
  }

  @override
  String get notificationSystemUpdate => 'Masz nową aktualizację';

  @override
  String get commentReplyToPrefix => 'Odp.:';

  @override
  String get commentsErrorLoadFailed => 'Nie udało się wczytać komentarzy';

  @override
  String get commentsErrorNotAuthenticatedComment =>
      'Zaloguj się, aby komentować';

  @override
  String get commentsErrorPostCommentFailed => 'Nie udało się dodać komentarza';

  @override
  String get commentsErrorPostReplyFailed => 'Nie udało się dodać odpowiedzi';

  @override
  String get commentsErrorEditFailed => 'Nie udało się edytować komentarza';

  @override
  String get commentsErrorNotAuthenticatedInteract =>
      'Zaloguj się, aby brać udział';

  @override
  String get commentsErrorVoteFailed => 'Nie udało się zagłosować na komentarz';

  @override
  String get commentsErrorBlockFailed => 'Nie udało się zablokować użytkownika';

  @override
  String get commentsErrorDeleteFailed => 'Nie udało się usunąć komentarza';

  @override
  String commentsHeaderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count komentarza',
      many: '$count komentarzy',
      few: '$count komentarze',
      one: '$count komentarz',
    );
    return '$_temp0';
  }

  @override
  String commentsNewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nowego',
      many: '$count nowych',
      few: '$count nowe',
      one: '$count nowy',
    );
    return '$_temp0';
  }

  @override
  String get commentsVideoReplyPending => 'Publikowanie…';

  @override
  String get commentsVideoReplyPendingSemanticLabel =>
      'Twoja odpowiedź wideo jest publikowana';

  @override
  String get commentsSortRecent => 'Najnowsze';

  @override
  String get commentsSortTop => 'Najlepsze';

  @override
  String get commentsSortSemanticLabel => 'Sortowanie komentarzy';

  @override
  String get commentsHiddenToggleSemanticLabel => 'Pokaż ukryte komentarze';

  @override
  String get commentsHiddenNotice =>
      'Te komentarze zostały celowo ukryte przez twórcę.';

  @override
  String get commentsHiddenNoticeOwner =>
      'Te komentarze ukrywasz w Divine. Inne aplikacje i strony mogą je nadal pokazywać, więc zgłoś wszystko, co szkodliwe.';

  @override
  String get commentHiddenReportPrompt => 'Chcesz też zgłosić ten komentarz?';

  @override
  String get commentHiddenReportAction => 'Zgłoś';

  @override
  String get commentHiddenByCreator => 'Ukryty przez twórcę';

  @override
  String get commentHiddenByYou => 'Ukryty przez ciebie';

  @override
  String get commentOptionsHideLabel => 'Ukryj komentarz';

  @override
  String get commentOptionsHideSemanticLabel =>
      'Ukryj ten komentarz w swoim filmie';

  @override
  String get commentOptionsShowLabel => 'Pokaż komentarz';

  @override
  String get commentOptionsShowSemanticLabel =>
      'Pokaż ponownie ten komentarz w swoim filmie';

  @override
  String get commentsErrorModerationFailed =>
      'Nie udało się zaktualizować ukrytych komentarzy. Spróbuj ponownie.';

  @override
  String get commentReply => 'Odpowiedz';

  @override
  String get commentReplySemanticLabel => 'Odpowiedz na komentarz';

  @override
  String get commentUpvoteLabel => 'Zagłosuj za komentarzem';

  @override
  String get commentRemoveUpvoteLabel => 'Usuń głos za';

  @override
  String get commentDownvoteLabel => 'Zagłosuj przeciw komentarzowi';

  @override
  String get commentRemoveDownvoteLabel => 'Usuń głos przeciw';

  @override
  String get commentsInputHint => 'Dodaj komentarz...';

  @override
  String get commentsInputHintEdit => 'Edytuj komentarz...';

  @override
  String get commentsEmptyTitle => 'Jeszcze nie ma komentarzy';

  @override
  String get commentsEmptySubtitle => 'Zacznij imprezę!';

  @override
  String get draftUntitled => 'Bez tytułu';

  @override
  String get contentWarningNone => 'Brak';

  @override
  String get textBackgroundNone => 'Brak';

  @override
  String get textBackgroundSolid => 'Pełne';

  @override
  String get textBackgroundHighlight => 'Wyróżnienie';

  @override
  String get textBackgroundTransparent => 'Przezroczyste';

  @override
  String get textAlignLeft => 'Lewo';

  @override
  String get textAlignRight => 'Prawo';

  @override
  String get textAlignCenter => 'Środek';

  @override
  String get cameraPermissionWebUnsupportedTitle =>
      'Aparat nie jest jeszcze obsługiwany w wersji webowej';

  @override
  String get cameraPermissionWebUnsupportedDescription =>
      'Robienie zdjęć i nagrywanie kamerą nie są jeszcze dostępne w wersji webowej.';

  @override
  String get cameraPermissionBackToFeed => 'Wróć do feedu';

  @override
  String get cameraCouldNotStart => 'Nie udało się uruchomić aparatu';

  @override
  String get cameraNotAllowedOnMac =>
      'Divine nagrywa tylko kamerą Twojego Maca lub iPhone’em.\nJeśli masz MacBooka, otwórz go. Jeśli nie, przysuń iPhone’a bliżej i spróbuj ponownie.';

  @override
  String get cameraUnsupportedPlatform =>
      'Aparat nie jest jeszcze dostępny na tej platformie.\nNadal możesz przeglądać i oglądać filmy.';

  @override
  String get cameraPermissionErrorTitle => 'Błąd uprawnień';

  @override
  String get cameraPermissionErrorDescription =>
      'Wystąpił błąd podczas sprawdzania uprawnień.';

  @override
  String get cameraPermissionRetry => 'Spróbuj ponownie';

  @override
  String get cameraPermissionAllowAccessTitle =>
      'Zezwól na dostęp do aparatu i mikrofonu';

  @override
  String get cameraPermissionAllowAccessDescription =>
      'To pozwala nagrywać i edytować filmy bezpośrednio w aplikacji i nic więcej.';

  @override
  String get cameraPermissionGoToSettings => 'Przejdź do ustawień';

  @override
  String get videoRecorderWhySixSecondsTitle => 'Dlaczego sześć sekund?';

  @override
  String get videoRecorderWhySixSecondsSubtitle =>
      'Krótkie klipy dają przestrzeń na spontaniczność. Format 6 sekund pomaga uchwycić autentyczne chwile w momencie, gdy się dzieją.';

  @override
  String get videoRecorderWhySixSecondsButton => 'Rozumiem!';

  @override
  String get videoRecorderUploadTitle => 'Dlaczego nie ma uploadu?';

  @override
  String get videoRecorderUploadBody =>
      'To, co widzisz na Divine, zostało stworzone przez ludzi: surowe i uchwycone w danej chwili. W przeciwieństwie do platform, które zezwalają na mocno wyprodukowane lub generowane przez AI uploady, stawiamy na autentyczność doświadczenia bezpośrednio z kamery.';

  @override
  String get videoRecorderUploadBodyDetail =>
      'Trzymając tworzenie wewnątrz aplikacji, możemy lepiej zagwarantować, że treści są prawdziwe i niezmienione. Nie otwieramy obecnie uploadów z zewnętrznej galerii, aby chronić tę autentyczność i utrzymać naszą społeczność wolną od syntetycznych treści w jak największym stopniu.';

  @override
  String get videoRecorderUploadBodyCta =>
      'Przełącz na Capture lub Classic, żeby nakręcić coś prawdziwego.';

  @override
  String get videoRecorderUploadLearnMore =>
      'Dowiedz się, jak działa weryfikacja';

  @override
  String get videoRecorderAutosaveFoundTitle =>
      'Znaleźliśmy niedokończoną pracę';

  @override
  String get videoRecorderAutosaveFoundSubtitle =>
      'Czy chcesz kontynuować od miejsca, w którym skończyłeś?';

  @override
  String get videoRecorderAutosaveContinueButton => 'Tak, kontynuuj';

  @override
  String get videoRecorderAutosaveDiscardButton => 'Nie, rozpocznij nowy film';

  @override
  String get videoRecorderAutosaveRestoreFailure =>
      'Nie udało się przywrócić wersji roboczej';

  @override
  String get videoRecorderStopRecordingTooltip => 'Zatrzymaj nagrywanie';

  @override
  String get videoRecorderStartRecordingTooltip => 'Rozpocznij nagrywanie';

  @override
  String get videoRecorderRecordingTapToStopLabel =>
      'Nagrywanie. Dotknij dowolnego miejsca, aby zatrzymać';

  @override
  String get videoRecorderTapToStartLabel =>
      'Dotknij dowolnego miejsca, aby rozpocząć nagrywanie';

  @override
  String get videoRecorderDeleteLastClipLabel => 'Usuń ostatni klip';

  @override
  String get videoRecorderSwitchCameraLabel => 'Przełącz aparat';

  @override
  String get videoRecorderToggleDualCameraLabel => 'Nagrywaj oboma aparatami';

  @override
  String get videoRecorderDualCameraSwapLabel => 'Zamień aparaty';

  @override
  String get videoRecorderDualCameraShapeHint =>
      'Przełącz między pionowym a kwadratowym';

  @override
  String videoRecorderZoomLevelLabel(String zoom) {
    return 'Powiększ do $zoom×';
  }

  @override
  String get videoRecorderToggleGridLabel => 'Przełącz siatkę';

  @override
  String get videoRecorderSoundLockedHint =>
      'Twoje klipy są zsynchronizowane z tym dźwiękiem. Usuń je, aby wybrać inny.';

  @override
  String get videoRecorderClipDeletedMessage => 'Klip przeniesiony do kosza';

  @override
  String get videoRecorderClipUndoLabel => 'Cofnij';

  @override
  String get libraryTrashEmptyTitle => 'Kosz jest pusty';

  @override
  String get libraryTrashEmptySubtitle =>
      'Usunięte klipy pozostają tutaj przez 30 dni, zanim zostaną trwale usunięte.';

  @override
  String get libraryTrashRestoreLabel => 'Przywróć';

  @override
  String get libraryTrashDeleteNowLabel => 'Usuń teraz';

  @override
  String get libraryTrashEmptyAllLabel => 'Opróżnij kosz';

  @override
  String get libraryTrashDeleteConfirmTitle => 'Usunąć klip teraz?';

  @override
  String get libraryTrashDeleteConfirmMessage =>
      'To od razu usunie klip z kosza.';

  @override
  String get libraryTrashEmptyConfirmTitle => 'Opróżnić kosz?';

  @override
  String libraryTrashEmptyConfirmMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klipów',
      one: '1 klip',
    );
    return 'To od razu trwale usunie z kosza $_temp0.';
  }

  @override
  String libraryTrashClipsRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Przywrócono $count klipu',
      many: 'Przywrócono $count klipów',
      few: 'Przywrócono $count klipy',
      one: 'Przywrócono klip',
    );
    return '$_temp0';
  }

  @override
  String libraryTrashClipsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Trwale usunięto $count klipu',
      many: 'Trwale usunięto $count klipów',
      few: 'Trwale usunięto $count klipy',
      one: 'Trwale usunięto klip',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderCloseLabel => 'Zamknij rejestrator wideo';

  @override
  String get videoRecorderContinueToEditorLabel => 'Przejdź do edytora wideo';

  @override
  String get videoRecorderCameraPreviewLabel => 'Podgląd aparatu';

  @override
  String get videoRecorderCameraPreviewFocusHint => 'Ustaw ostrość aparatu';

  @override
  String videoRecorderSwitchToModeLabel(String mode) {
    return 'Przełącz na tryb $mode';
  }

  @override
  String get videoRecorderStopMotionAssembleFailed =>
      'Nie udało się utworzyć filmu. Spróbuj ponownie.';

  @override
  String videoRecorderStopMotionShotsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zostało $count ujęcia',
      many: 'Zostało $count ujęć',
      few: 'Zostały $count ujęcia',
      one: 'Zostało 1 ujęcie',
      zero: 'Brak wolnych ujęć',
    );
    return '$_temp0';
  }

  @override
  String get videoRecorderToggleFlashLabel => 'Przełącz lampę błyskową';

  @override
  String get videoRecorderCycleTimerLabel => 'Zmień timer';

  @override
  String get videoRecorderToggleAspectRatioLabel => 'Przełącz proporcje';

  @override
  String get videoRecorderRailFlashLabel => 'Lampa błyskowa';

  @override
  String get videoRecorderRailFlipLabel => 'Odwróć';

  @override
  String get videoRecorderRailAspectRatioLabel => 'Proporcje';

  @override
  String get videoRecorderRailTimerLabel => 'Timer';

  @override
  String get videoRecorderRailGhostFrameLabel => 'Klatka odniesienia';

  @override
  String get videoRecorderGhostFrameOff => 'Wyłączona';

  @override
  String get videoRecorderGhostFrameLastTake => 'Ostatnie ujęcie';

  @override
  String get videoRecorderGhostFrameLastTakeDescription =>
      'Zobacz, gdzie skończyło się ostatnie ujęcie, i kontynuuj dokładnie stamtąd.';

  @override
  String get videoRecorderGhostFrameLoopStart => 'Początek pętli';

  @override
  String get videoRecorderGhostFrameLoopStartDescription =>
      'Zobacz pierwszą klatkę filmu i zakończ na niej, żeby pętla była płynna.';

  @override
  String get videoRecorderRailDualCameraLabel => 'Dwa aparaty';

  @override
  String get videoRecorderRailShowOptionsLabel => 'Pokaż opcje aparatu';

  @override
  String get videoRecorderRailHideOptionsLabel => 'Ukryj opcje aparatu';

  @override
  String get videoRecorderOpenCameraSettingsLabel =>
      'Otwórz ustawienia aparatu';

  @override
  String get videoRecorderRailCameraSettingsLabel => 'Ustawienia';

  @override
  String get videoRecorderCameraSettingsTitle => 'Ustawienia aparatu';

  @override
  String get videoRecorderCameraSettingsViewfinderSection => 'Wizjer';

  @override
  String get videoRecorderCameraSettingsGridLabel => 'Siatka';

  @override
  String get videoRecorderCameraSettingsGridHint =>
      'Pokazuje linie, które dzielą obraz na trzy części';

  @override
  String get videoRecorderCameraSettingsGridThirds => 'Na trzy';

  @override
  String get videoRecorderCameraSettingsGridHalves => 'Na pół';

  @override
  String get videoRecorderCameraSettingsGridHalvesHint =>
      'Pokazuje linie przez środek do podzielonego ekranu';

  @override
  String get videoRecorderCameraSettingsGridQuarters => 'Na cztery';

  @override
  String get videoRecorderCameraSettingsGridQuartersHint =>
      'Pokazuje linie, które dzielą obraz na cztery części';

  @override
  String get videoRecorderCameraSettingsGridSquares => 'Kratka';

  @override
  String get videoRecorderCameraSettingsGridSquaresHint =>
      'Pokazuje gęstą siatkę małych kratek';

  @override
  String get videoRecorderCameraSettingsLevelLabel => 'Poziomica';

  @override
  String get videoRecorderCameraSettingsLevelHint =>
      'Pokazuje linię, która zmienia kolor na zielony, gdy aparat jest prosto';

  @override
  String get videoRecorderCameraSettingsExposureSection => 'Ekspozycja';

  @override
  String get videoRecorderCameraSettingsBrightnessLabel => 'Jasność';

  @override
  String get videoRecorderCameraSettingsExposureLockLabel =>
      'Zablokuj ekspozycję';

  @override
  String get videoRecorderCameraSettingsExposureLockHint =>
      'Utrzymuje tę samą jasność w każdym klipie';

  @override
  String get videoRecorderCameraSettingsLowLightLabel =>
      'Wzmocnienie przy słabym świetle';

  @override
  String get videoRecorderCameraSettingsLowLightHint =>
      'Rozjaśnia ciemne sceny, ale wideo może się w nich przycinać';

  @override
  String get videoRecorderCameraSettingsSlowMotionSection => 'Zwolnione tempo';

  @override
  String get videoRecorderCameraSettingsSlowMotionNormal => 'Normalna prędkość';

  @override
  String get videoRecorderCameraSettingsSlowMotionHalf => 'Połowa prędkości';

  @override
  String get videoRecorderCameraSettingsSlowMotionQuarter => 'Ćwierć prędkości';

  @override
  String get videoRecorderCameraSettingsSlowMotionEighth =>
      'Jedna ósma prędkości';

  @override
  String videoRecorderCameraSettingsSlowMotionRateHint(
    String speed,
    String fps,
  ) {
    return '$speed przy $fps kl./s, bez dźwięku';
  }

  @override
  String get videoRecorderCameraSettingsSlowMotionSoundHint =>
      'Niedostępne, gdy dodano audio';

  @override
  String get videoRecorderCameraSettingsModeAuto => 'Auto';

  @override
  String get videoRecorderCameraSettingsModeManual => 'Ręcznie';

  @override
  String get videoRecorderCameraSettingsManualExposureLabel =>
      'Ręczna ekspozycja';

  @override
  String get videoRecorderCameraSettingsManualExposureHint =>
      'Ustaw samodzielnie ISO i czas naświetlania. Jasność, wzmocnienie przy słabym świetle i automatyczna lampa błyskowa się wyłączają.';

  @override
  String get videoRecorderCameraSettingsIsoLabel => 'ISO';

  @override
  String get videoRecorderCameraSettingsShutterLabel => 'Czas naświetlania';

  @override
  String videoRecorderCameraSettingsShutterSemanticValue(String denominator) {
    return '1/$denominator sekundy';
  }

  @override
  String get videoRecorderCameraSettingsFocusSection => 'Ostrość';

  @override
  String get videoRecorderCameraSettingsFocusLockLabel => 'Zablokuj ostrość';

  @override
  String get videoRecorderCameraSettingsFocusLockHint =>
      'Utrzymuje ostrość na obecnej odległości';

  @override
  String get videoRecorderCameraSettingsManualFocusLabel => 'Ręczna ostrość';

  @override
  String get videoRecorderCameraSettingsManualFocusHint =>
      'Ustaw ostrość samodzielnie. Ostre krawędzie podświetlają się na czerwono, gdy przeciągasz.';

  @override
  String get videoRecorderCameraSettingsFocusDistanceLabel => 'Odległość';

  @override
  String get videoRecorderCameraSettingsFocusNear => 'Blisko';

  @override
  String get videoRecorderCameraSettingsFocusFar => 'Daleko';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceSection => 'Balans bieli';

  @override
  String get videoRecorderCameraSettingsLightLabel => 'Światło';

  @override
  String get videoRecorderWhiteBalanceAuto => 'Auto';

  @override
  String get videoRecorderWhiteBalanceIncandescent => 'Żarówka';

  @override
  String get videoRecorderWhiteBalanceFluorescent => 'Świetlówka';

  @override
  String get videoRecorderWhiteBalanceDaylight => 'Światło dzienne';

  @override
  String get videoRecorderWhiteBalanceCloudy => 'Pochmurno';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockLabel =>
      'Zablokuj balans bieli';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockHint =>
      'Utrzymuje te same kolory w każdym klipie';

  @override
  String get videoRecorderCameraSettingsWhiteBalanceLockAutoOnlyHint =>
      'Tylko w trybie Auto';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceLabel =>
      'Ręczny balans bieli';

  @override
  String get videoRecorderCameraSettingsManualWhiteBalanceHint =>
      'Ustaw samodzielnie temperaturę barwową i zabarwienie.';

  @override
  String videoRecorderCameraSettingsTemperatureValue(String kelvin) {
    return '$kelvin K';
  }

  @override
  String get videoRecorderCameraSettingsLookSection => 'Styl';

  @override
  String get videoRecorderCameraSettingsSharpenHint =>
      'Widać to w edytorze, nie w wizjerze';

  @override
  String get videoRecorderFilterOriginal => 'Oryginał';

  @override
  String get videoRecorderCameraSettingsFiltersLabel => 'Pokaż filtry';

  @override
  String get videoRecorderCameraSettingsFilterHint =>
      'Wybierz filtr obok przycisku nagrywania albo przesuń po wizjerze';

  @override
  String get videoRecorderNextFilterAction => 'Następny filtr';

  @override
  String get videoRecorderPreviousFilterAction => 'Poprzedni filtr';

  @override
  String videoRecorderFilterChangedAnnouncement(String name) {
    return 'Filtr: $name';
  }

  @override
  String get videoRecorderCameraSettingsMicrophoneSection => 'Mikrofon';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomatic => 'Automatycznie';

  @override
  String get videoRecorderCameraSettingsMicrophoneAutomaticHint =>
      'Aparat sam wybiera mikrofon';

  @override
  String get videoRecorderMicrophoneBuiltIn => 'Mikrofon telefonu';

  @override
  String get videoRecorderMicrophoneWired => 'Przewodowy';

  @override
  String get videoRecorderMicrophoneUsb => 'USB';

  @override
  String get videoRecorderMicrophoneBluetooth => 'Bluetooth';

  @override
  String get videoRecorderMicrophoneBluetoothHint =>
      'Bluetooth, nagrywa w niższej jakości';

  @override
  String get videoRecorderCameraSettingsResetLabel => 'Resetuj wszystko';

  @override
  String get videoRecorderCameraSettingsPictureFootnote =>
      'Ekspozycja, ostrość i balans bieli wracają do auto, gdy odwrócisz aparat lub go zamkniesz.';

  @override
  String get videoRecorderStabilizationLabel => 'Stabilizacja';

  @override
  String get videoRecorderStabilizationModeOff => 'Wyłączona';

  @override
  String get videoRecorderStabilizationModeStandard => 'Standardowa';

  @override
  String get videoRecorderStabilizationModeCinematic => 'Filmowa';

  @override
  String get videoRecorderStabilizationModeCinematicExtended =>
      'Filmowa rozszerzona';

  @override
  String get videoRecorderStabilizationModePreviewOptimized =>
      'Zoptymalizowana pod podgląd';

  @override
  String get videoRecorderStabilizationModeLowLatency => 'Niskie opóźnienie';

  @override
  String get videoRecorderStabilizationModeAuto => 'Automatyczna';

  @override
  String get videoRecorderFlashValueOff => 'Wyłączona';

  @override
  String get videoRecorderFlashValueOn => 'Włączona';

  @override
  String get videoRecorderFlashValueAuto => 'Automatyczna';

  @override
  String get videoRecorderTimerValueOff => 'Wyłączony';

  @override
  String get videoRecorderTimerValueThreeSeconds => '3 sekundy';

  @override
  String get videoRecorderTimerValueFiveSeconds => '5 sekund';

  @override
  String get videoRecorderTimerValueTenSeconds => '10 sekund';

  @override
  String get videoRecorderAspectRatioValueSquare => 'Kwadratowy';

  @override
  String get videoRecorderAspectRatioValueVertical => 'Pionowy';

  @override
  String get videoRecorderCameraValueFront => 'Aparat przedni';

  @override
  String get videoRecorderCameraValueBack => 'Aparat tylny';

  @override
  String get videoRecorderLibraryEmptyLabel => 'Biblioteka klipów, brak klipów';

  @override
  String videoRecorderLibraryOpenLabel(int clipCount) {
    String _temp0 = intl.Intl.pluralLogic(
      clipCount,
      locale: localeName,
      other: 'Otwórz bibliotekę klipów, $clipCount klipów',
      one: 'Otwórz bibliotekę klipów, 1 klip',
    );
    return '$_temp0';
  }

  @override
  String videoRecorderLibraryOpenStopMotionLabel(int frameCount) {
    String _temp0 = intl.Intl.pluralLogic(
      frameCount,
      locale: localeName,
      other: 'Otwórz bibliotekę poklatkową, $frameCount klatki',
      many: 'Otwórz bibliotekę poklatkową, $frameCount klatek',
      few: 'Otwórz bibliotekę poklatkową, $frameCount klatki',
      one: 'Otwórz bibliotekę poklatkową, 1 klatka',
      zero: 'Otwórz bibliotekę poklatkową',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCameraLabel => 'Kamera';

  @override
  String get videoEditorOpenCameraSemanticLabel => 'Otwórz kamerę';

  @override
  String get videoEditorLibraryLabel => 'Biblioteka';

  @override
  String get videoEditorTextLabel => 'Tekst';

  @override
  String get videoEditorDrawLabel => 'Rysuj';

  @override
  String get videoEditorCensorLabel => 'Cenzura';

  @override
  String get videoEditorBlurLabel => 'Rozmycie';

  @override
  String get videoEditorFilterLabel => 'Filtr';

  @override
  String get videoEditorTuneLabel => 'Dostosuj';

  @override
  String get videoEditorEffectsLabel => 'Efekty';

  @override
  String get videoEditorOpenEffectsSemanticLabel => 'Otwórz edytor efektów';

  @override
  String get videoEditorEffectNone => 'Brak';

  @override
  String get videoEditorEffectGlitch => 'Glitch';

  @override
  String get videoEditorEffectVhs => 'VHS';

  @override
  String get videoEditorEffectPixelate => 'Pikselizacja';

  @override
  String get videoEditorEffectRgbSplit => 'Rozszczepienie RGB';

  @override
  String get videoEditorEffectTvStatic => 'Szum';

  @override
  String get videoEditorEffectPixelPulse => 'Puls pikseli';

  @override
  String get videoEditorEffectOldFilm => 'Stary film';

  @override
  String get videoEditorEffectStrobe => 'Stroboskop';

  @override
  String get videoEditorEffectNegativeFlash => 'Błysk negatywu';

  @override
  String get videoEditorEffectVignette => 'Winieta';

  @override
  String get videoEditorEffectBlockGlitch => 'Glitch blokowy';

  @override
  String get videoEditorEffectFilmGrain => 'Ziarno filmu';

  @override
  String get videoEditorEffectSignalInterference => 'Zakłócenia';

  @override
  String get videoEditorEffectCrt => 'CRT';

  @override
  String get videoEditorEffectShake => 'Wstrząs';

  @override
  String get videoEditorEffectZoomPulse => 'Pulsujący zoom';

  @override
  String get videoEditorEffectMirror => 'Lustro';

  @override
  String get videoEditorEffectKaleidoscope => 'Kalejdoskop';

  @override
  String get videoEditorEffectSplitScreen => 'Podzielony ekran';

  @override
  String get videoEditorEffectWave => 'Fala';

  @override
  String get videoEditorEffectGlow => 'Poświata';

  @override
  String get videoEditorEffectEcho => 'Echo';

  @override
  String get videoEditorEffectTimeSplit => 'Rozszczepiony czas';

  @override
  String get videoEditorEffectTimeMirror => 'Lustro czasu';

  @override
  String get videoEditorEffectLenticular => 'Pocztówka soczewkowa';

  @override
  String get videoEditorEffectLongExposure => 'Długa ekspozycja';

  @override
  String get videoEditorEffectMotionOnly => 'Tylko ruch';

  @override
  String get videoEditorEffectStutter => 'Klatkowanie';

  @override
  String get videoEditorEffectTimeWarp => 'Zakrzywienie czasu';

  @override
  String get videoEditorEffectCloneTrail => 'Smuga klonów';

  @override
  String get videoEditorEffectTapeRewind => 'Przewijanie taśmy';

  @override
  String get videoEditorEffectDatamosh => 'Datamosh';

  @override
  String get videoEditorEffectPixelSort => 'Sortowanie pikseli';

  @override
  String get videoEditorEffectDeepFried => 'Deep Fried';

  @override
  String get videoEditorEffectPixelStretch => 'Rozciąganie pikseli';

  @override
  String get videoEditorEffectFisheye => 'Rybie oko';

  @override
  String get videoEditorEffectPinch => 'Szczypnięcie';

  @override
  String get videoEditorEffectDrops => 'Krople';

  @override
  String get videoEditorEffectLightLeak => 'Wyciek światła';

  @override
  String get videoEditorEffectLightRays => 'Promienie światła';

  @override
  String get videoEditorEffectAnamorphic => 'Anamorficzny';

  @override
  String get videoEditorEffectPrism => 'Pryzmat';

  @override
  String get videoEditorEffectWindowLight => 'Światło z okna';

  @override
  String get videoEditorEffectSpotlight => 'Reflektor';

  @override
  String get videoEditorEffectDisco => 'Disco';

  @override
  String get videoEditorEffectLaser => 'Laser';

  @override
  String get videoEditorEffectLightning => 'Błyskawica';

  @override
  String get videoEditorEffectLensFlare => 'Flara obiektywu';

  @override
  String get videoEditorEffectPoliceLights => 'Światła policyjne';

  @override
  String get videoEditorEffectAurora => 'Zorza polarna';

  @override
  String get videoEditorEffectFirelight => 'Blask ognia';

  @override
  String get videoEditorEffectBlackLight => 'Światło UV';

  @override
  String get videoEditorEffectInstantPhoto => 'Zdjęcie natychmiastowe';

  @override
  String get videoEditorEffectWebcam => 'Kamerka 2005';

  @override
  String get videoEditorEffectBrokenScreen => 'Pęknięty ekran';

  @override
  String get videoEditorEffectDigitalRain => 'Cyfrowy deszcz';

  @override
  String get videoEditorEffectChalkboard => 'Tablica szkolna';

  @override
  String get videoEditorEffectUnderwater => 'Pod wodą';

  @override
  String get videoEditorEffectBlackHole => 'Czarna dziura';

  @override
  String get videoEditorEffectInsectEye => 'Oko owada';

  @override
  String get videoEditorEffectStarGlint => 'Gwiezdny błysk';

  @override
  String get videoEditorEffectTilt3d => 'Przechył 3D';

  @override
  String get videoEditorEffectFrozenWindow => 'Zawieszone okno';

  @override
  String get videoEditorEffectPixelDust => 'Pikselowy pył';

  @override
  String get videoEditorEffectRobotVision => 'Wzrok robota';

  @override
  String get videoEditorEffectKnitted => 'Dzianina';

  @override
  String get videoEditorEffectLineRelief => 'Relief z linii';

  @override
  String get videoEditorEffectFunhouseMirror => 'Krzywe zwierciadło';

  @override
  String get videoEditorEffectMirrorLake => 'Lustrzane jezioro';

  @override
  String get videoEditorEffectFrost => 'Szron';

  @override
  String get videoEditorEffectNeonFrame => 'Neonowa ramka';

  @override
  String get videoEditorEffectPassingCar => 'Przejeżdżające auto';

  @override
  String get videoEditorEffectPhotoRain => 'Deszcz zdjęć';

  @override
  String get videoEditorEffectScratchArt => 'Wydrapywanka';

  @override
  String get videoEditorEffectVinyl => 'Płyta winylowa';

  @override
  String get videoEditorEffectSandstorm => 'Burza piaskowa';

  @override
  String get videoEditorEffectSnow => 'Śnieg';

  @override
  String get videoEditorEffectConfetti => 'Konfetti';

  @override
  String get videoEditorEffectHearts => 'Serca';

  @override
  String get videoEditorEffectSparkles => 'Iskierki';

  @override
  String get videoEditorEffectRain => 'Deszcz';

  @override
  String get videoEditorEffectLeaves => 'Liście';

  @override
  String get videoEditorEffectBlossoms => 'Płatki wiśni';

  @override
  String get videoEditorEffectBubbles => 'Bańki';

  @override
  String get videoEditorEffectBokeh => 'Bokeh';

  @override
  String get videoEditorEffectMusicNotes => 'Nuty';

  @override
  String get videoEditorEffectStars => 'Gwiazdy';

  @override
  String get videoEditorEffectFireflies => 'Świetliki';

  @override
  String get videoEditorEffectEmbers => 'Żar';

  @override
  String get videoEditorEffectMoney => 'Pieniądze';

  @override
  String get videoEditorEffectBalloons => 'Balony';

  @override
  String get videoEditorEffectEmojiRain => 'Deszcz emoji';

  @override
  String get videoEditorEffectFireworks => 'Fajerwerki';

  @override
  String get videoEditorEffectFog => 'Mgła';

  @override
  String get videoEditorEffectButterflies => 'Motyle';

  @override
  String get videoEditorEffectFlames => 'Płomienie';

  @override
  String get videoEditorEffectShootingStars => 'Spadające gwiazdy';

  @override
  String get videoEditorEffectPaperPlanes => 'Papierowe samolociki';

  @override
  String get videoEditorEffectStreamers => 'Serpentyny';

  @override
  String get videoEditorEffectDandelions => 'Dmuchawce';

  @override
  String get videoEditorEffectBats => 'Nietoperze';

  @override
  String get videoEditorEffectStarFlight => 'Lot wśród gwiazd';

  @override
  String get videoEditorEffectColorPowder => 'Kolorowy proszek';

  @override
  String get videoEditorEffectTiltShift => 'Tilt-shift';

  @override
  String get videoEditorEffectZoomBlur => 'Rozmycie zoomu';

  @override
  String get videoEditorEffectSpinBlur => 'Rozmycie obrotowe';

  @override
  String get videoEditorEffectHandheldSway => 'Kamera z ręki';

  @override
  String get videoEditorEffectSpeedLines => 'Linie szybkości';

  @override
  String get videoEditorEffectShockwave => 'Fala uderzeniowa';

  @override
  String get videoEditorEffectSubwoofer => 'Subwoofer';

  @override
  String get videoEditorEffectHeartbeat => 'Bicie serca';

  @override
  String get videoEditorEffectSlowZoom => 'Powolny zoom';

  @override
  String get videoEditorEffectPlasma => 'Plazma';

  @override
  String get videoEditorEffectEnergyWave => 'Fala energii';

  @override
  String get videoEditorEffectSmokeBurst => 'Wybuch dymu';

  @override
  String get videoEditorEffectComic => 'Komiks';

  @override
  String get videoEditorEffectSwirl => 'Wir';

  @override
  String get videoEditorEffectRipple => 'Zmarszczki';

  @override
  String get videoEditorEffectFlutedGlass => 'Szkło ryflowane';

  @override
  String get videoEditorEffectFrostedGlass => 'Szkło matowe';

  @override
  String get videoEditorEffectTunnel => 'Tunel';

  @override
  String get videoEditorEffectSpiralTunnel => 'Spiralny tunel';

  @override
  String get videoEditorEffectHeatHaze => 'Falujące powietrze';

  @override
  String get videoEditorEffectShatteredGlass => 'Rozbite szkło';

  @override
  String get videoEditorEffectTinyPlanet => 'Mała planeta';

  @override
  String get videoEditorEffectEightBit => '8-bit';

  @override
  String get videoEditorEffectAnaglyph => 'Okulary 3D';

  @override
  String get videoEditorEffectCamcorder => 'Kamera wideo';

  @override
  String get videoEditorEffectHandheld => 'Ekran konsoli przenośnej';

  @override
  String get videoEditorEffectFilmBurn => 'Przepalona taśma';

  @override
  String get videoEditorEffectLedWall => 'Ściana LED';

  @override
  String get videoEditorEffectCctv => 'Kamera monitoringu';

  @override
  String get videoEditorEffectRiso => 'Risograf';

  @override
  String get videoEditorEffectPopArt => 'Pop-art';

  @override
  String get videoEditorEffectPaperCut => 'Wycinanka';

  @override
  String get videoEditorEffectCrossStitch => 'Haft krzyżykowy';

  @override
  String get videoEditorEffectBricks => 'Klocki';

  @override
  String get videoEditorEffectWatercolor => 'Akwarela';

  @override
  String get videoEditorEffectOilPaint => 'Obraz olejny';

  @override
  String get videoEditorEffectPencilSketch => 'Szkic ołówkiem';

  @override
  String get videoEditorEffectNeonEdges => 'Neonowe krawędzie';

  @override
  String get videoEditorEffectAscii => 'ASCII';

  @override
  String get videoEditorEffectStainedGlass => 'Witraż';

  @override
  String get videoEditorEffectThermal => 'Termowizja';

  @override
  String get videoEditorEffectNightVision => 'Noktowizja';

  @override
  String get videoEditorEffectXRay => 'Rentgen';

  @override
  String get videoEditorEffectHologram => 'Hologram';

  @override
  String get videoEditorEffectEmboss => 'Płaskorzeźba';

  @override
  String get videoEditorEffectBlueprint => 'Rysunek techniczny';

  @override
  String get videoEditorEffectTealOrange => 'Teal & Orange';

  @override
  String get videoEditorEffectWarmFilm => 'Ciepły film';

  @override
  String get videoEditorEffectSlideFilm => 'Diapozytyw';

  @override
  String get videoEditorEffectCoolFilm => 'Chłodny film';

  @override
  String get videoEditorEffectMatte => 'Mat';

  @override
  String get videoEditorEffectBleachBypass => 'Bleach bypass';

  @override
  String get videoEditorEffectCrossProcess => 'Cross process';

  @override
  String get videoEditorEffectGoldenHour => 'Złota godzina';

  @override
  String get videoEditorEffectMoonlight => 'Światło księżyca';

  @override
  String get videoEditorEffectSilver => 'Srebro';

  @override
  String get videoEditorEffectInfrared => 'Podczerwień';

  @override
  String get videoEditorEffectHorror => 'Horror';

  @override
  String get videoEditorEffectColorSplash => 'Akcent koloru';

  @override
  String get videoEditorEffectCyberpunk => 'Cyberpunk';

  @override
  String get videoEditorEffectVaporwave => 'Vaporwave';

  @override
  String get videoEditorEffectRainbowCycle => 'Tęczowy cykl';

  @override
  String get videoEditorEffectCategoryRetro => 'Retro';

  @override
  String get videoEditorEffectCategoryArt => 'Sztuka';

  @override
  String get videoEditorEffectCategoryGlitch => 'Glitch';

  @override
  String get videoEditorEffectCategoryDistort => 'Zniekształcenia';

  @override
  String get videoEditorEffectCategoryLight => 'Światło';

  @override
  String get videoEditorEffectCategoryMotion => 'Ruch';

  @override
  String get videoEditorEffectCategoryTime => 'Czas';

  @override
  String get videoEditorEffectCategoryParticles => 'Cząsteczki';

  @override
  String get videoEditorEffectCategoryLooks => 'Looki';

  @override
  String get videoEditorEffectCategoryIntro => 'Intro';

  @override
  String get videoEditorEffectCategoryOutro => 'Outro';

  @override
  String get videoEditorEffectCategoryFavorites => 'Ulubione';

  @override
  String get videoEditorEffectCategoryOnVideo => 'W tym filmie';

  @override
  String get videoEditorEffectCategoryRecent => 'Ostatnie';

  @override
  String videoEditorEffectAddToFavorites(String effect) {
    return 'Dodaj $effect do ulubionych';
  }

  @override
  String videoEditorEffectRemoveFromFavorites(String effect) {
    return 'Usuń $effect z ulubionych';
  }

  @override
  String videoEditorEffectAddedToFavorites(String effect) {
    return 'Dodano $effect do ulubionych';
  }

  @override
  String videoEditorEffectRemovedFromFavorites(String effect) {
    return 'Usunięto $effect z ulubionych';
  }

  @override
  String get videoEditorEffectFavoriteFailed =>
      'Nie udało się zaktualizować ulubionych. Spróbuj ponownie.';

  @override
  String get videoEditorEffectShapeFadeColor =>
      'Kolor przejścia, od czerni do bieli';

  @override
  String get videoEditorEffectShapeCircleSoftness => 'Miękkość krawędzi';

  @override
  String get videoEditorEffectShapeCinemaBars => 'Liczba pasów';

  @override
  String get videoEditorEffectShapeCurtainFolds => 'Liczba fałd';

  @override
  String get videoEditorEffectShapeFocusBlur => 'Siła rozmycia';

  @override
  String get videoEditorEffectShapeTvGlow => 'Rozmiar poświaty';

  @override
  String get videoEditorEffectShapeCountdownWear => 'Zużycie taśmy';

  @override
  String get videoEditorEffectShapeGlitchBlocks =>
      'Kształt bloków, od kwadratów do pasków';

  @override
  String get videoEditorEffectShapePixelateSize => 'Rozmiar pikseli';

  @override
  String get videoEditorEffectShapeShutterBlades => 'Liczba listków';

  @override
  String get videoEditorEffectShapeBlindsSlats => 'Liczba lamel';

  @override
  String get videoEditorEffectShapeInkDrops => 'Liczba kropel atramentu';

  @override
  String get videoEditorEffectShapeZipperTeeth => 'Rozmiar ząbków';

  @override
  String get videoEditorEffectShapeFogDensity => 'Gęstość zaparowania';

  @override
  String get videoEditorEffectShapeWipes => 'Liczba przetarć';

  @override
  String get videoEditorEffectShapeFlakeSize => 'Rozmiar płatków';

  @override
  String get videoEditorEffectShapeCoinSize => 'Rozmiar monety';

  @override
  String get videoEditorEffectShapeBalloonSize => 'Rozmiar balonów';

  @override
  String get videoEditorEffectShapeCloudSize => 'Rozmiar chmur';

  @override
  String get videoEditorEffectShapePetalSize => 'Rozmiar płatków';

  @override
  String get videoEditorEffectFadeIn => 'Pojawianie się';

  @override
  String get videoEditorEffectFadeOut => 'Zanikanie';

  @override
  String get videoEditorEffectCircleOpen => 'Otwarcie koła';

  @override
  String get videoEditorEffectCircleClose => 'Zamknięcie koła';

  @override
  String get videoEditorEffectCinemaOpen => 'Otwarcie kinowe';

  @override
  String get videoEditorEffectCinemaClose => 'Zamknięcie kinowe';

  @override
  String get videoEditorEffectCurtainOpen => 'Odsłonięcie kurtyny';

  @override
  String get videoEditorEffectCurtainClose => 'Zasłonięcie kurtyny';

  @override
  String get videoEditorEffectFocusIn => 'Wyostrzenie';

  @override
  String get videoEditorEffectFocusOut => 'Rozmycie';

  @override
  String get videoEditorEffectTvOn => 'Włączenie TV';

  @override
  String get videoEditorEffectTvOff => 'Wyłączenie TV';

  @override
  String get videoEditorEffectCountdown => 'Odliczanie';

  @override
  String get videoEditorEffectGlitchIn => 'Wejście z glitchem';

  @override
  String get videoEditorEffectGlitchOut => 'Wyjście z glitchem';

  @override
  String get videoEditorEffectPixelateIn => 'Wejście z pikseli';

  @override
  String get videoEditorEffectPixelateOut => 'Rozpad na piksele';

  @override
  String get videoEditorEffectShutterOpen => 'Otwarcie migawki';

  @override
  String get videoEditorEffectShutterClose => 'Zamknięcie migawki';

  @override
  String get videoEditorEffectBlindsOpen => 'Odsłonięcie żaluzji';

  @override
  String get videoEditorEffectBlindsClose => 'Zasłonięcie żaluzji';

  @override
  String get videoEditorEffectEyesOpen => 'Otwarcie oczu';

  @override
  String get videoEditorEffectEyesClose => 'Zamknięcie oczu';

  @override
  String get videoEditorEffectInkIn => 'Wejście z atramentem';

  @override
  String get videoEditorEffectInkOut => 'Wyjście z atramentem';

  @override
  String get videoEditorEffectZipperOpen => 'Rozpięcie zamka';

  @override
  String get videoEditorEffectZipperClose => 'Zapięcie zamka';

  @override
  String get videoEditorEffectBurnIn => 'Wypalenie na wejście';

  @override
  String get videoEditorEffectBurnOut => 'Wypalenie na wyjście';

  @override
  String get videoEditorEffectFoggyGlass => 'Zaparowana szyba';

  @override
  String get videoEditorEffectFoggedUp => 'Szyba paruje';

  @override
  String get videoEditorEffectSnowWiper => 'Wycieraczka';

  @override
  String get videoEditorEffectSnowedIn => 'Zasypane śniegiem';

  @override
  String get videoEditorEffectDayNight => 'Dzień i noc';

  @override
  String get videoEditorEffectFourSeasons => 'Cztery pory roku';

  @override
  String get videoEditorEffectCube => 'Sześcian';

  @override
  String get videoEditorEffectBurningMotion => 'Płonący ruch';

  @override
  String get videoEditorEffectEmojiMosaic => 'Mozaika emoji';

  @override
  String get videoEditorEffectSandDrawing => 'Rysunek na piasku';

  @override
  String get videoEditorEffectSnowCover => 'Pokrywa śnieżna';

  @override
  String get videoEditorEffectSparkler => 'Zimny ogień';

  @override
  String get videoEditorEffectGhosts => 'Duchy';

  @override
  String get videoEditorEffectEndlessZoom => 'Niekończący się zoom';

  @override
  String get videoEditorEffectZoetrope => 'Zoetrop';

  @override
  String get videoEditorEffectDoodleNotebook => 'Zeszyt z bazgrołami';

  @override
  String get videoEditorEffectHeartBokeh => 'Bokeh z serc';

  @override
  String get videoEditorEffectConfettiCannon => 'Armatka konfetti';

  @override
  String get videoEditorEffectScratchOff => 'Zdrapywanie';

  @override
  String get videoEditorEffectScratchCard => 'Zdrapka';

  @override
  String get videoEditorEffectBalloonsAway => 'Odlatujące balony';

  @override
  String get videoEditorEffectBalloonWall => 'Ściana balonów';

  @override
  String get videoEditorEffectCloudsPart => 'Chmury się rozchodzą';

  @override
  String get videoEditorEffectCloudsClose => 'Chmury się zamykają';

  @override
  String get videoEditorEffectPetalsAway => 'Odlatujące płatki';

  @override
  String get videoEditorEffectRosePetals => 'Płatki róż';

  @override
  String get videoEditorFilterCategoryNatural => 'Naturalne';

  @override
  String get videoEditorFilterCategoryVibrant => 'Żywe';

  @override
  String get videoEditorFilterCategoryWarm => 'Ciepłe';

  @override
  String get videoEditorFilterCategoryCool => 'Zimne';

  @override
  String get videoEditorFilterCategoryVintage => 'Vintage';

  @override
  String get videoEditorFilterCategoryBlackAndWhite => 'Czarno-białe';

  @override
  String get videoEditorFilterCategoryTints => 'Odcienie';

  @override
  String get videoEditorEffectSearchHint => 'Szukaj efektów';

  @override
  String get videoEditorEffectSearchNoResults =>
      'Nie znaleziono efektów. Spróbuj innego słowa.';

  @override
  String get videoEditorFilterSearchHint => 'Szukaj filtrów';

  @override
  String get videoEditorFilterSearchNoResults =>
      'Nie znaleziono filtrów. Spróbuj innego słowa.';

  @override
  String get videoEditorPickerSearchClose => 'Zamknij wyszukiwanie';

  @override
  String get videoEditorFilterSettingsOpen => 'Ustawienia filtra';

  @override
  String get videoEditorFilterLightTitle => 'Światło';

  @override
  String get videoEditorFilterLightReset => 'Resetuj światło';

  @override
  String get videoEditorFilterColorReset => 'Resetuj kolor';

  @override
  String get videoEditorFilterOverlayTitle => 'Nakładka';

  @override
  String get videoEditorFilterOverlayReset => 'Resetuj nakładkę';

  @override
  String get videoEditorFilterCastTitle => 'Zafarb';

  @override
  String get videoEditorFilterCastReset => 'Resetuj zafarb';

  @override
  String get videoEditorFilterBalanceTitle => 'Balans kolorów';

  @override
  String get videoEditorFilterBalanceReset => 'Resetuj balans kolorów';

  @override
  String videoEditorFilterSettingsNumberedTitle(String title, String number) {
    return '$title $number';
  }

  @override
  String get videoEditorDropsCountLabel => 'Liczba';

  @override
  String get videoEditorDropsSizeLabel => 'Rozmiar';

  @override
  String get videoEditorDropsSpeedLabel => 'Prędkość';

  @override
  String get videoEditorDropsFrostLabel => 'Szron';

  @override
  String get videoEditorDropsFringesLabel => 'Kolorowe obwódki';

  @override
  String get videoEditorDropsShuffle => 'Wymieszaj';

  @override
  String get videoEditorEffectsTimeReplaced =>
      'Tylko jeden efekt z grupy Czas lub Datamosh naraz. Dwa razem wyglądałyby inaczej po eksporcie, więc zastąpiliśmy tutaj ten drugi.';

  @override
  String get videoEditorEffectsTimeNotDuplicated =>
      'Tylko jeden efekt z grupy Czas lub Datamosh naraz. Dwa razem wyglądałyby inaczej po eksporcie.';

  @override
  String get videoEditorEffectsOnBeat => 'W rytm';

  @override
  String get videoEditorEffectsOnBeatFinding => 'Szukam rytmu…';

  @override
  String get videoEditorEffectsOnBeatNoBeat =>
      'Ten dźwięk nie ma równego rytmu';

  @override
  String get videoEditorEffectsOnBeatNoSound =>
      'Dodaj muzykę albo włącz dźwięk klipu';

  @override
  String get videoEditorEffectsFollowSound => 'Podążaj za dźwiękiem';

  @override
  String get videoEditorEffectsFollowSoundOff => 'Wyłączone';

  @override
  String get videoEditorEffectsFollowSoundWhole => 'Wszystko';

  @override
  String get videoEditorEffectsFollowSoundBass => 'Basy';

  @override
  String get videoEditorEffectsFollowSoundMids => 'Średnie';

  @override
  String get videoEditorEffectsFollowSoundHighs => 'Wysokie';

  @override
  String get videoEditorEffectsFollowSoundListening => 'Słucham dźwięku…';

  @override
  String get videoEditorEffectsFollowSoundFailed =>
      'Nie udało się odczytać dźwięku, więc efekt zostaje bez zmian';

  @override
  String get videoEditorEffectSettingsOpen => 'Ustawienia efektu';

  @override
  String videoEditorEffectSettingsTitle(String effect) {
    return 'Ustawienia: $effect';
  }

  @override
  String videoEditorEffectSeconds(String seconds) {
    return '$seconds s';
  }

  @override
  String get videoEditorEffectHitDuration => 'Czas trwania';

  @override
  String get videoEditorEffectHitRepeat => 'Powtarzaj';

  @override
  String get videoEditorEffectHitOnce =>
      'Raz, tam gdzie efekt zaczyna się na osi czasu';

  @override
  String get videoEditorEffectHitInterval => 'Odstęp';

  @override
  String get videoEditorEffectLookTitle => 'Wygląd';

  @override
  String get videoEditorEffectHitHorizontal => 'Pozycja pozioma';

  @override
  String get videoEditorEffectHitVertical => 'Pozycja pionowa';

  @override
  String get videoEditorEffectHitReach => 'Zasięg';

  @override
  String get videoEditorEffectHitShake => 'Wstrząs';

  @override
  String get videoEditorEffectHitPunch => 'Uderzenie zoomu';

  @override
  String get videoEditorEffectLookReset => 'Resetuj wygląd';

  @override
  String get videoEditorEffectTimingTitle => 'Czas';

  @override
  String get videoEditorEffectTimingReset => 'Resetuj czas';

  @override
  String get videoEditorEffectMotionTitle => 'Ruch';

  @override
  String get videoEditorEffectMotionReset => 'Resetuj ruch';

  @override
  String get videoEditorEffectSettingFocus => 'Ostrość';

  @override
  String get videoEditorEffectSettingWidth => 'Szerokość';

  @override
  String get videoEditorEffectSettingDirection => 'Kierunek';

  @override
  String get videoEditorEffectSettingHorizontal => 'Poziomo';

  @override
  String get videoEditorEffectSettingVertical => 'Pionowo';

  @override
  String get videoEditorEffectSettingClockwise => 'Zgodnie z zegarem';

  @override
  String get videoEditorEffectSettingAnticlockwise => 'Przeciwnie do zegara';

  @override
  String get videoEditorEffectSettingZoomIn => 'Przybliż';

  @override
  String get videoEditorEffectSettingZoomOut => 'Oddal';

  @override
  String get videoEditorEffectSettingSpacing => 'Odstęp';

  @override
  String get videoEditorEffectSettingAngle => 'Kąt';

  @override
  String get videoEditorEffectSettingHue => 'Odcień';

  @override
  String get videoEditorEffectSettingLength => 'Długość';

  @override
  String get videoEditorEffectSettingSensitivity => 'Czułość';

  @override
  String get videoEditorEffectSettingPosition => 'Położenie';

  @override
  String get videoEditorEffectSettingWind => 'Wiatr';

  @override
  String get videoEditorEffectSettingDotSize => 'Rozmiar kropek';

  @override
  String get videoEditorEffectSettingOutline => 'Kontur';

  @override
  String get videoEditorEffectSettingDepth => 'Głębokość';

  @override
  String get videoEditorEffectSettingLevels => 'Poziomy';

  @override
  String get videoEditorEffectSettingPixelSize => 'Rozmiar pikseli';

  @override
  String get videoEditorEffectSettingOffset => 'Przesunięcie';

  @override
  String get videoEditorEffectSettingBrushSize => 'Rozmiar pędzla';

  @override
  String get videoEditorEffectSettingDensity => 'Gęstość';

  @override
  String get videoEditorEffectSettingGrain => 'Ziarno';

  @override
  String get videoEditorEffectSettingGrid => 'Siatka';

  @override
  String get videoEditorEffectSettingLayers => 'Warstwy';

  @override
  String get videoEditorEffectSettingShadow => 'Cień';

  @override
  String get videoEditorEffectSettingFirstInk => 'Pierwszy tusz';

  @override
  String get videoEditorEffectSettingSecondInk => 'Drugi tusz';

  @override
  String get videoEditorEffectSettingLeftLight => 'Lewe światło';

  @override
  String get videoEditorEffectSettingRightLight => 'Prawe światło';

  @override
  String get videoEditorEffectSettingColors => 'Kolory';

  @override
  String get videoEditorEffectSettingOriginalColors => 'Oryginalne';

  @override
  String get videoEditorEffectSettingSingleColor => 'Jeden kolor';

  @override
  String get videoEditorEffectSettingDelay => 'Opóźnienie';

  @override
  String get videoEditorEffectSettingDown => 'W dół';

  @override
  String get videoEditorEffectSettingUp => 'W górę';

  @override
  String get videoEditorEffectSettingRight => 'W prawo';

  @override
  String get videoEditorEffectSettingLeft => 'W lewo';

  @override
  String get videoEditorEffectSettingFrequency => 'Częstotliwość';

  @override
  String get videoEditorEffectSettingDistance => 'Odległość';

  @override
  String get videoEditorEffectSettingScanlines => 'Linie skanowania';

  @override
  String get videoEditorEffectSettingGrainSize => 'Rozmiar ziarna';

  @override
  String get videoEditorEffectSettingSepia => 'Sepia';

  @override
  String get videoEditorEffectSettingFlicker => 'Migotanie';

  @override
  String get videoEditorEffectSettingGlow => 'Poświata';

  @override
  String get videoEditorEffectSettingVignette => 'Winieta';

  @override
  String get videoEditorEffectSettingTempo => 'Tempo';

  @override
  String get videoEditorEffectSettingWavelength => 'Długość fali';

  @override
  String get videoEditorEffectSettingRecLight => 'Migające REC';

  @override
  String get videoEditorEffectSettingDateStamp => 'Znacznik daty';

  @override
  String get videoEditorEffectSettingDate => 'Data';

  @override
  String get videoEditorEffectSettingDateFormat => 'Format';

  @override
  String get videoEditorEffectSettingTime => 'Godzina';

  @override
  String get videoEditorEffectSettingLightShade => 'Jasny odcień';

  @override
  String get videoEditorEffectSettingDarkShade => 'Ciemny odcień';

  @override
  String get videoEditorEffectSettingRange => 'Zakres';

  @override
  String get videoEditorEffectSettingSoftness => 'Miękkość';

  @override
  String get videoEditorEffectSettingShape => 'Kształt';

  @override
  String get videoEditorEffectSettingLoop => 'Nieskończoność';

  @override
  String get videoEditorEffectSettingEmoji => 'Emoji';

  @override
  String get videoEditorEffectSettingMoreEmoji => 'Więcej emoji';

  @override
  String get videoEditorEffectSettingRoll => 'Przechył';

  @override
  String get videoEditorEffectSettingStrength => 'Siła';

  @override
  String videoEditorEffectOnBeatLabel(String effect) {
    return '$effect w rytm';
  }

  @override
  String get videoEditorOpenTuneSemanticLabel => 'Otwórz edytor korekt';

  @override
  String get videoEditorTuneBrightness => 'Jasność';

  @override
  String get videoEditorTuneContrast => 'Kontrast';

  @override
  String get videoEditorTuneSaturation => 'Nasycenie';

  @override
  String get videoEditorTuneExposure => 'Ekspozycja';

  @override
  String get videoEditorTuneHue => 'Odcień';

  @override
  String get videoEditorTuneTemperature => 'Temperatura';

  @override
  String get videoEditorTuneTint => 'Zabarwienie';

  @override
  String get videoEditorTuneFade => 'Zanikanie';

  @override
  String get videoEditorTuneHighlights => 'Światła';

  @override
  String get videoEditorTuneShadows => 'Cienie';

  @override
  String get videoEditorTuneVibrance => 'Jaskrawość';

  @override
  String get videoEditorTuneSharpen => 'Ostrość';

  @override
  String get videoEditorTuneColor => 'Kolor';

  @override
  String get videoEditorTuneCurve => 'Krzywa';

  @override
  String get videoEditorTuneLightness => 'Luminancja';

  @override
  String get videoEditorTuneColorRed => 'Czerwony';

  @override
  String get videoEditorTuneColorOrange => 'Pomarańczowy';

  @override
  String get videoEditorTuneColorYellow => 'Żółty';

  @override
  String get videoEditorTuneColorGreen => 'Zielony';

  @override
  String get videoEditorTuneColorAqua => 'Akwamaryna';

  @override
  String get videoEditorTuneColorBlue => 'Niebieski';

  @override
  String get videoEditorTuneColorPurple => 'Fioletowy';

  @override
  String get videoEditorTuneColorMagenta => 'Magenta';

  @override
  String get videoEditorTuneCurveRgb => 'RGB';

  @override
  String get videoEditorTuneCurveBlacks => 'Czernie';

  @override
  String get videoEditorTuneCurveMidtones => 'Półtony';

  @override
  String get videoEditorTuneCurveWhites => 'Biele';

  @override
  String get videoEditorTuneChanged => 'Zmieniono';

  @override
  String get videoEditorAudioLabel => 'Audio';

  @override
  String get videoEditorAddTitle => 'Dodaj';

  @override
  String get videoEditorOpenLibrarySemanticLabel => 'Otwórz bibliotekę';

  @override
  String get videoEditorOpenAudioSemanticLabel => 'Otwórz edytor audio';

  @override
  String get videoEditorCaptionsLabel => 'Napisy';

  @override
  String get videoEditorOpenCaptionsSemanticLabel => 'Otwórz edytor napisów';

  @override
  String get videoEditorCaptionsStyleTab => 'Styl';

  @override
  String get videoEditorCaptionsCcOnly => 'Tylko CC';

  @override
  String get videoEditorCaptionsCcOnlyHint =>
      'Widzowie mogą włączać i wyłączać napisy.';

  @override
  String get videoEditorCaptionsBurnedInHint =>
      'Napisy są częścią wideo i zawsze widoczne.';

  @override
  String get videoEditorCaptionsCueStart => 'Początek';

  @override
  String get videoEditorCaptionsCueEnd => 'Koniec';

  @override
  String get videoEditorCaptionsTimelineSemanticLabel => 'Pozycja w wideo';

  @override
  String get videoEditorCaptionsPresetCustom => 'Własny';

  @override
  String get videoEditorCaptionsCustomStyleTitle => 'Własny styl';

  @override
  String get videoEditorCaptionsCustomApply => 'Zastosuj';

  @override
  String get videoEditorCaptionsCustomFont => 'Czcionka';

  @override
  String get videoEditorCaptionsCustomTextColor => 'Kolor tekstu';

  @override
  String get videoEditorCaptionsCustomBackground => 'Tło';

  @override
  String get videoEditorCaptionsCustomBackgroundColor => 'Kolor tła';

  @override
  String get videoEditorCaptionsCustomHighlightColor => 'Kolor wyróżnienia';

  @override
  String get videoEditorCaptionsCustomAnimation => 'Animacja';

  @override
  String get videoEditorCaptionsAnimationNone => 'Brak';

  @override
  String get videoEditorCaptionsAnimationFade => 'Zanikanie';

  @override
  String get videoEditorCaptionsAnimationPop => 'Pop';

  @override
  String get videoEditorCaptionsAnimationSpring => 'Sprężyna';

  @override
  String get videoEditorCaptionsAnimationKaraoke => 'Karaoke';

  @override
  String get videoEditorCaptionsEditTitle => 'Napisy';

  @override
  String get videoEditorCaptionsGeneratingTitle => 'Słuchamy…';

  @override
  String get videoEditorCaptionsGeneratingSubtitle =>
      'Zamieniamy Twoje audio w propozycje napisów.';

  @override
  String get videoEditorCaptionsReadyAnnouncement => 'Napisy są gotowe';

  @override
  String get videoEditorCaptionsNoSpeechTitle => 'Nie usłyszeliśmy żadnej mowy';

  @override
  String get videoEditorCaptionsNoSpeechSubtitle =>
      'Nadal możesz napisać napisy samodzielnie.';

  @override
  String get videoEditorCaptionsUnavailableTitle =>
      'Rozpoznawanie mowy nie jest dostępne na tym urządzeniu';

  @override
  String get videoEditorCaptionsUnavailableSubtitle =>
      'Możesz napisać napisy samodzielnie.';

  @override
  String get videoEditorCaptionsNotAuthorizedTitle =>
      'Rozpoznawanie mowy nie jest dozwolone';

  @override
  String get videoEditorCaptionsNotAuthorizedSubtitle =>
      'Włącz je w Ustawieniach albo napisz napisy samodzielnie.';

  @override
  String get videoEditorCaptionsFailedTitle =>
      'Transkrypcja tym razem się nie udała';

  @override
  String get videoEditorCaptionsFailedSubtitle =>
      'Możesz napisać napisy samodzielnie.';

  @override
  String get videoEditorCaptionsStartEmptyButton =>
      'Napiszę napisy samodzielnie';

  @override
  String get videoEditorCaptionsAddCue => 'Dodaj napis';

  @override
  String get videoEditorCaptionsCueTextHint => 'Tekst napisu';

  @override
  String get videoEditorCaptionsDeleteTrack => 'Usuń wszystkie napisy';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmTitle => 'Usunąć napisy?';

  @override
  String get videoEditorCaptionsDeleteTrackConfirmSubtitle =>
      'Cały tekst i czasy zostaną utracone.';

  @override
  String get videoEditorCaptionsCloseSemanticLabel => 'Zamknij edytor napisów';

  @override
  String get videoEditorCaptionsDoneSemanticLabel => 'Zatwierdź napisy';

  @override
  String get videoEditorCaptionsPresetTitle => 'Styl napisów';

  @override
  String get videoEditorCaptionsPresetSaved => 'Zapisane';

  @override
  String get videoEditorCaptionsSavedStylesTitle => 'Zapisane style';

  @override
  String get videoEditorCaptionsSavedStylesSaveCurrent => 'Zapisz bieżący styl';

  @override
  String get videoEditorCaptionsSavedStylesEmpty =>
      'Nic jeszcze nie zapisano. Skomponuj własny styl, zapisz go tutaj i użyj tego wyglądu w następnym filmie.';

  @override
  String get videoEditorCaptionsSavedStylesLoadFailed =>
      'Nie udało się wczytać zapisanych stylów.';

  @override
  String get videoEditorCaptionsSavedStyleNameLabel => 'Nazwa stylu';

  @override
  String get videoEditorCaptionsSavedStyleSaveTitle => 'Zapisz styl';

  @override
  String get videoEditorCaptionsSavedStyleSaveAction => 'Zapisz';

  @override
  String get videoEditorCaptionsSavedStyleRenameTitle => 'Zmień nazwę stylu';

  @override
  String get videoEditorCaptionsSavedStyleRenameAction => 'Zmień nazwę';

  @override
  String videoEditorCaptionsSavedStyleDeleteConfirmTitle(String name) {
    return 'Usunąć „$name”?';
  }

  @override
  String get videoEditorCaptionsSavedStyleDeleteConfirmMessage =>
      'Napisy, które już używają tego stylu, zachowają swój wygląd.';

  @override
  String videoEditorCaptionsSavedStyleApplySemanticLabel(String name) {
    return 'Zastosuj $name';
  }

  @override
  String videoEditorCaptionsSavedStyleOptionsSemanticLabel(String name) {
    return 'Więcej opcji dla $name';
  }

  @override
  String videoEditorCaptionsSavedStyleReorderSemanticLabel(String name) {
    return 'Przeciągnij, aby zmienić kolejność $name';
  }

  @override
  String videoEditorCaptionsSavedStyleSaved(String name) {
    return 'Zapisano jako „$name”';
  }

  @override
  String get videoEditorCaptionsSavedStyleSaveFailed =>
      'Nie udało się zapisać stylu.';

  @override
  String get videoEditorTitleStylesLabel => 'Style';

  @override
  String get videoEditorTitleStylesButtonSemanticLabel =>
      'Zapisane style dla tego tekstu';

  @override
  String get videoEditorTitleSavedStylesEmpty =>
      'Nic jeszcze nie zapisano. Nadaj tekstowi wygląd, który ci się podoba, zapisz go tutaj i użyj w następnym filmie.';

  @override
  String get videoEditorTitleSavedStyleDeleteConfirmMessage =>
      'Tekst, który już używa tego stylu, zachowa swój wygląd.';

  @override
  String get videoEditorEffectStylesTitle => 'Style efektów';

  @override
  String get videoEditorEffectStylesReadyMade => 'Gotowe';

  @override
  String get videoEditorEffectStyleHomeVideo => 'Domowe wideo';

  @override
  String get videoEditorEffectStyleSilentMovie => 'Nieme kino';

  @override
  String get videoEditorEffectStyleDaydream => 'Marzenie';

  @override
  String get videoEditorEffectStyleSummerEvening => 'Letni wieczór';

  @override
  String get videoEditorEffectStyleClubNight => 'Noc w klubie';

  @override
  String get videoEditorEffectStyleNeonRain => 'Neonowy deszcz';

  @override
  String get videoEditorEffectStyleHauntedNight => 'Noc duchów';

  @override
  String get videoEditorEffectStyleComicAction => 'Komiksowa akcja';

  @override
  String get videoEditorEffectStylesSaveCurrent => 'Zapisz efekty tego filmu';

  @override
  String get videoEditorEffectStylesApplyReplaces =>
      'Zastosowanie stylu zastępuje efekty tego filmu. Możesz je przywrócić przyciskiem Cofnij.';

  @override
  String get videoEditorEffectStylesNothingToSave =>
      'Najpierw dodaj efekt do tego filmu, a potem zapisz wygląd tutaj.';

  @override
  String get videoEditorEffectStylesEmpty =>
      'Nic jeszcze nie zapisano. Zapisz tu swój zestaw efektów i jednym dotknięciem nadaj następnemu filmowi ten sam wygląd.';

  @override
  String get videoEditorEffectStyleDeleteConfirmMessage =>
      'Filmy, które już używają tego stylu, zachowają swoje efekty.';

  @override
  String get videoEditorCaptionsPresetClassic => 'Klasyczny';

  @override
  String get videoEditorCaptionsPresetKaraoke => 'Karaoke';

  @override
  String get videoEditorCaptionsPresetPop => 'Pop';

  @override
  String get videoEditorCaptionsPresetZoom => 'Zoom';

  @override
  String get videoEditorCaptionsPresetSpring => 'Spring';

  @override
  String get videoEditorCaptionsPresetMono => 'Mono';

  @override
  String get videoEditorCaptionsPresetHeadline => 'Nagłówek';

  @override
  String get videoEditorCaptionsPresetTypewriter => 'Maszyna do pisania';

  @override
  String get videoEditorCaptionsPresetMarker => 'Marker';

  @override
  String get videoEditorCaptionsPresetScript => 'Kaligrafia';

  @override
  String get videoEditorCaptionsPresetRetro => 'Retro';

  @override
  String get videoEditorCaptionsPresetElegant => 'Elegancki';

  @override
  String get videoEditorCaptionsPresetBubble => 'Bąbelek';

  @override
  String get videoEditorCaptionsPresetNeon => 'Neon';

  @override
  String get videoEditorCaptionsPresetBold => 'Pogrubiony';

  @override
  String get videoEditorCaptionsPresetDreamy => 'Marzycielski';

  @override
  String get videoEditorCaptionsPresetOcean => 'Ocean';

  @override
  String get videoEditorCaptionsPresetSunny => 'Słoneczny';

  @override
  String get videoEditorCaptionsPresetHandwritten => 'Odręczny';

  @override
  String get videoEditorCaptionsPresetSerif => 'Szeryfowy';

  @override
  String get videoEditorCaptionsPresetStamp => 'Stempel';

  @override
  String get videoEditorCaptionsPresetOutline => 'Kontur';

  @override
  String get videoEditorCaptionsPresetSpotlight => 'Reflektor';

  @override
  String get videoEditorCaptionsPresetHype => 'Hype';

  @override
  String get videoEditorCaptionsPresetMinimal => 'Minimalny';

  @override
  String get videoEditorCaptionsPresetHighlighter => 'Zakreślacz';

  @override
  String get videoEditorCaptionsPresetGlow => 'Poświata';

  @override
  String get videoEditorCaptionsPresetComic => 'Komiks';

  @override
  String get videoEditorCaptionsPresetCandy => 'Cukierek';

  @override
  String get videoEditorCaptionsPresetArcade => 'Arcade';

  @override
  String get videoEditorCaptionsPresetCinema => 'Kino';

  @override
  String get videoEditorCaptionsPresetWordBox => 'Słowo w ramce';

  @override
  String get videoEditorCaptionsPresetWordPop => 'Wyskakujące słowo';

  @override
  String get videoEditorCaptionsPresetSingAlong => 'Śpiewaj razem';

  @override
  String get videoEditorCaptionsPresetTeleprompter => 'Teleprompter';

  @override
  String get videoEditorCaptionsPresetOneWord => 'Jedno słowo';

  @override
  String get videoEditorCaptionsPresetTyping => 'Pisanie';

  @override
  String get videoEditorCaptionsPresetCinemaYellow => 'Kinowy żółty';

  @override
  String get videoEditorCaptionsPresetTerminal => 'Terminal';

  @override
  String get videoEditorOpenTextSemanticLabel => 'Otwórz edytor tekstu';

  @override
  String get videoEditorOpenDrawSemanticLabel => 'Otwórz edytor rysowania';

  @override
  String get videoEditorOpenBlurSemanticLabel =>
      'Rozmyj lub spikselizuj część filmu';

  @override
  String get videoEditorOpenFilterSemanticLabel => 'Otwórz edytor filtrów';

  @override
  String get videoEditorOpenStickerSemanticLabel => 'Otwórz edytor naklejek';

  @override
  String get videoEditorAudioVisualizerLabel => 'Wizualizator';

  @override
  String get videoEditorOpenAudioVisualizerSemanticLabel =>
      'Dodaj wizualizator, który porusza się z dźwiękiem';

  @override
  String get videoEditorAudioVisualizerColorLabel => 'Kolor wizualizatora';

  @override
  String get videoEditorAudioVisualizerStyleBars => 'Słupki';

  @override
  String get videoEditorAudioVisualizerStyleMirrored => 'Lustro';

  @override
  String get videoEditorAudioVisualizerStyleWave => 'Fala';

  @override
  String get videoEditorAudioVisualizerStyleCircle => 'Koło';

  @override
  String get videoEditorAudioVisualizerStyleVoice => 'Głos';

  @override
  String get videoEditorAudioVisualizerStyleBlocks => 'Bloki';

  @override
  String get videoEditorAudioVisualizerStyleBlob => 'Bąbel';

  @override
  String get videoEditorAudioVisualizerAdd => 'Dodaj wizualizator';

  @override
  String get videoEditorAudioVisualizerDensityLabel => 'Gęstość';

  @override
  String get videoEditorAudioVisualizerDensityFewer => 'Mniej';

  @override
  String get videoEditorAudioVisualizerDensityMore => 'Więcej';

  @override
  String get videoEditorAudioVisualizerReactionLabel => 'Reakcja';

  @override
  String get videoEditorAudioVisualizerReactionCalm => 'Spokojna';

  @override
  String get videoEditorAudioVisualizerReactionLively => 'Żywa';

  @override
  String get videoEditorAudioVisualizerBarWidthLabel => 'Szerokość słupków';

  @override
  String get videoEditorAudioVisualizerBarWidthThin => 'Wąskie';

  @override
  String get videoEditorAudioVisualizerBarWidthWide => 'Szerokie';

  @override
  String get videoEditorAudioVisualizerPreviewSampleBeat => 'Przykładowy rytm';

  @override
  String get videoEditorSaveDraftTitle => 'Zapisać wersję roboczą?';

  @override
  String get videoEditorSaveDraftSubtitle =>
      'Zachowaj edycje na później albo odrzuć je i opuść edytor.';

  @override
  String get videoEditorSaveDraftButton => 'Zapisz wersję roboczą';

  @override
  String get videoEditorDiscardChangesButton => 'Odrzuć zmiany';

  @override
  String get videoEditorKeepEditingButton => 'Kontynuuj edycję';

  @override
  String get videoEditorDeleteLayerDropZone =>
      'Strefa upuszczania do usuwania warstwy';

  @override
  String get videoEditorReleaseToDeleteLayer => 'Puść, aby usunąć warstwę';

  @override
  String get videoEditorDoneLabel => 'Gotowe';

  @override
  String get videoEditorPlayPauseSemanticLabel => 'Odtwórz lub wstrzymaj wideo';

  @override
  String videoEditorSplitPositionInvalid(int minDurationMs) {
    return 'Nieprawidłowa pozycja podziału. Oba klipy muszą mieć co najmniej $minDurationMs ms.';
  }

  @override
  String get videoEditorSaveSelectedClip => 'Zapisz wybrany klip';

  @override
  String get videoEditorSaveClip => 'Zapisz klip';

  @override
  String get videoEditorClipSavedSuccess => 'Klip zapisany w bibliotece';

  @override
  String get videoEditorClipSaveFailed => 'Nie udało się zapisać klipu';

  @override
  String get videoEditorColorPickerSemanticLabel => 'Wybór koloru';

  @override
  String get videoEditorUndoSemanticLabel => 'Cofnij';

  @override
  String get videoEditorRedoSemanticLabel => 'Ponów';

  @override
  String get videoEditorTextColorSemanticLabel => 'Kolor tekstu';

  @override
  String get videoEditorTextAlignmentSemanticLabel => 'Wyrównanie tekstu';

  @override
  String get videoEditorTextBackgroundSemanticLabel => 'Tło tekstu';

  @override
  String get videoEditorTextDontWrap => 'Nie zawijaj';

  @override
  String get videoEditorTextWrapAtEdges => 'Zawijaj przy krawędziach';

  @override
  String get videoEditorTextEffectsSemanticLabel => 'Styl tekstu';

  @override
  String get videoEditorTextOutline => 'Obrys';

  @override
  String get videoEditorTextOutlineThickness => 'Grubość obrysu';

  @override
  String get videoEditorTextOutlineColor => 'Kolor obrysu';

  @override
  String get videoEditorTextShadow => 'Cień';

  @override
  String get videoEditorTextShadowStrength => 'Intensywność cienia';

  @override
  String get videoEditorTextShadowColor => 'Kolor cienia';

  @override
  String get videoEditorTextLook => 'Efekt';

  @override
  String get videoEditorTextLookBlock => '3D';

  @override
  String get videoEditorTextLookShine => 'Połysk';

  @override
  String get videoEditorTextLookHollow => 'Pusty';

  @override
  String get videoEditorTextLookChrome => 'Chrom';

  @override
  String get videoEditorTextLookBreathe => 'Oddech';

  @override
  String get videoEditorTextLookEclipse => 'Zaćmienie';

  @override
  String get videoEditorTextLookOnFire => 'Płomienie';

  @override
  String get videoEditorTextLookGold => 'Złoto';

  @override
  String get videoEditorTextLookFillUp => 'Napełnianie';

  @override
  String get videoEditorTextLookDrip => 'Ociekanie';

  @override
  String get videoEditorTextLookPixel => 'Piksele';

  @override
  String get videoEditorTextLookJelly => 'Galaretka';

  @override
  String get videoEditorTextLookZoomTrail => 'Smuga';

  @override
  String get videoEditorTextLookSnowedIn => 'Ośnieżony';

  @override
  String get videoEditorTextLookDancing => 'Taniec';

  @override
  String get videoEditorTextLookScramble => 'Szyfr';

  @override
  String get videoEditorTextLookLava => 'Lawa';

  @override
  String get videoEditorTextLookCodeRain => 'Kod';

  @override
  String get videoEditorTextLookSplitFlap => 'Tablica';

  @override
  String get videoEditorTextLookEarthquake => 'Wstrząs';

  @override
  String get videoEditorTextLookShatter => 'Odłamki';

  @override
  String get videoEditorTextLookCoinFlip => 'Moneta';

  @override
  String get videoEditorTextLookDomino => 'Domino';

  @override
  String get videoEditorTextLookOnStrings => 'Na nitkach';

  @override
  String get videoEditorTextLookRansomNote => 'Wycinanki';

  @override
  String get videoEditorTextLookMagnifier => 'Lupa';

  @override
  String get videoEditorTextLookLeopard => 'Lampart';

  @override
  String get videoEditorTextLookDiscoBall => 'Kula disco';

  @override
  String get videoEditorTextLookSprayPaint => 'Sprej';

  @override
  String get videoEditorTextLookSynthwave => 'Synthwave';

  @override
  String get videoEditorTextLookTumble => 'Spadanie';

  @override
  String get videoEditorTextLookBlownAway => 'Rozwiane';

  @override
  String get videoEditorTextLookGooglyEyes => 'Ruchome oczka';

  @override
  String get videoEditorTextLookLittleLegs => 'Nóżki';

  @override
  String get videoEditorTextLookRedacted => 'Ocenzurowane';

  @override
  String get videoEditorTextLookClouds => 'Chmury';

  @override
  String get videoEditorTextLookWordTiles => 'Płytki z literami';

  @override
  String get videoEditorTextLookSparkler => 'Zimny ogień';

  @override
  String get videoEditorTextLookContourLines => 'Poziomice';

  @override
  String get videoEditorTextLookSlotMachine => 'Automat do gier';

  @override
  String get videoEditorTextLookPopcorn => 'Popcorn';

  @override
  String get videoEditorTextLookWhirlwind => 'Trąba powietrzna';

  @override
  String get videoEditorTextLookParachutes => 'Spadochrony';

  @override
  String get videoEditorTextLookStrength => 'Intensywność efektu';

  @override
  String get videoEditorTextLineHeight => 'Wysokość wiersza';

  @override
  String get videoEditorTextLetterSpacing => 'Odstęp między literami';

  @override
  String get videoEditorTextBold => 'Pogrubienie';

  @override
  String get videoEditorTextItalic => 'Kursywa';

  @override
  String get videoEditorTextUnderline => 'Podkreślenie';

  @override
  String get videoEditorTextStrikethrough => 'Przekreślenie';

  @override
  String get videoEditorTextUppercase => 'Wielkie litery';

  @override
  String get videoEditorTextCurve => 'Wygięcie';

  @override
  String get videoEditorTextStyleFormat => 'Format';

  @override
  String get videoEditorTextThickness => 'Grubość';

  @override
  String get videoEditorTextStrength => 'Intensywność';

  @override
  String get videoEditorTextStyleInUse => 'W użyciu';

  @override
  String get videoEditorTextFillSolid => 'Jednolity';

  @override
  String get videoEditorTextFillGradient => 'Gradient';

  @override
  String get videoEditorTextGradientPresets => 'Szablony';

  @override
  String get videoEditorTextGradientColors => 'Kolory';

  @override
  String get videoEditorTextGradientAddColor => 'Dodaj kolor';

  @override
  String get videoEditorTextGradientRemoveColor => 'Usuń ostatni kolor';

  @override
  String get videoEditorTextGradientSunset => 'Zachód słońca';

  @override
  String get videoEditorTextGradientOcean => 'Ocean';

  @override
  String get videoEditorTextGradientRainbow => 'Tęcza';

  @override
  String get videoEditorTextGradientMint => 'Mięta';

  @override
  String get videoEditorTextGradientCandy => 'Cukierek';

  @override
  String get videoEditorTextGradientAurora => 'Zorza';

  @override
  String get videoEditorTextGradientLeftToRight => 'Od lewej do prawej';

  @override
  String get videoEditorTextGradientTopLeftToBottomRight =>
      'Od lewego górnego do prawego dolnego rogu';

  @override
  String get videoEditorTextGradientTopToBottom => 'Od góry do dołu';

  @override
  String get videoEditorTextGradientTopRightToBottomLeft =>
      'Od prawego górnego do lewego dolnego rogu';

  @override
  String get videoEditorTextGradientRightToLeft => 'Od prawej do lewej';

  @override
  String get videoEditorTextGradientBottomRightToTopLeft =>
      'Od prawego dolnego do lewego górnego rogu';

  @override
  String get videoEditorTextGradientBottomToTop => 'Od dołu do góry';

  @override
  String get videoEditorTextGradientBottomLeftToTopRight =>
      'Od lewego dolnego do prawego górnego rogu';

  @override
  String get videoEditorFontSemanticLabel => 'Czcionka';

  @override
  String get videoEditorFontCategorySans => 'Bezszeryfowe';

  @override
  String get videoEditorFontCategoryHeadline => 'Nagłówki';

  @override
  String get videoEditorFontCategoryScript => 'Pisane i odręczne';

  @override
  String get videoEditorFontCategorySerif => 'Szeryfowe';

  @override
  String get videoEditorFontCategoryEffect => 'Kontur i efekty';

  @override
  String get videoEditorFontCategoryMono => 'Mono i tech';

  @override
  String get videoEditorFontCategoryThemed => 'Tematyczne';

  @override
  String get videoEditorFontCategoryOtherScripts => 'Inne alfabety';

  @override
  String get videoEditorStickerCategoryParty => 'Impreza i muzyka';

  @override
  String get videoEditorStickerCategoryHands => 'Dłonie i twarze';

  @override
  String get videoEditorStickerCategoryRetro => 'Retro i technika';

  @override
  String get videoEditorStickerCategoryTravel => 'Sport i podróże';

  @override
  String get videoEditorStickerCategorySigns => 'Znaki';

  @override
  String get videoEditorStickerCategoryEveryday => 'Codzienność i uroda';

  @override
  String get videoEditorNoStickersFound => 'Nie znaleziono naklejek';

  @override
  String get videoEditorNoStickersAvailable => 'Brak dostępnych naklejek';

  @override
  String get videoEditorFailedLoadStickers => 'Nie udało się wczytać naklejek';

  @override
  String get videoEditorVoiceOverLabel => 'Narracja';

  @override
  String videoEditorVoiceOverTakeName(int number) {
    return 'Nagranie $number';
  }

  @override
  String get videoEditorOpenVoiceOverSemanticLabel => 'Nagraj narrację';

  @override
  String get videoEditorVoiceOverRecordSemanticLabel => 'Rozpocznij nagrywanie';

  @override
  String get videoEditorVoiceOverStopSemanticLabel => 'Zatrzymaj nagrywanie';

  @override
  String get videoEditorVoiceOverHint =>
      'Dotknij, aby nagrać. Dodaj dowolną liczbę ujęć.';

  @override
  String get videoEditorCensorHint => 'Przeciągnij po tym, co chcesz ukryć.';

  @override
  String videoEditorVoiceOverRecordingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nagrań',
      one: '1 nagranie',
      zero: 'Brak nagrań',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorVoiceOverDeleteLast => 'Usuń ostatnie nagranie';

  @override
  String get videoEditorVoiceOverPermissionTitle =>
      'Wymagany dostęp do mikrofonu';

  @override
  String get videoEditorVoiceOverPermissionBody =>
      'Zezwól na dostęp do mikrofonu, aby nagrać narrację.';

  @override
  String get videoEditorVoiceOverOpenSettings => 'Otwórz ustawienia';

  @override
  String get videoEditorVoiceOverRecordingStarted => 'Rozpoczęto nagrywanie';

  @override
  String get videoEditorVoiceOverRecordingSaved => 'Zapisano nagranie';

  @override
  String get videoEditorVoiceOverTooLong =>
      'Nagranie jest dłuższe niż Twój film';

  @override
  String get videoEditorPlaySemanticLabel => 'Odtwórz';

  @override
  String get videoEditorPauseSemanticLabel => 'Wstrzymaj';

  @override
  String get videoEditorVolumeSemanticLabel => 'Dostosuj głośność';

  @override
  String videoEditorTimelineVolumePreview(int percent) {
    return 'Głośność $percent%';
  }

  @override
  String get videoEditorTimelineSlideToAdjust => 'Przesuń, aby dostosować';

  @override
  String get videoEditorDetachLabel => 'Odłącz';

  @override
  String get videoEditorDetachSemanticLabel =>
      'Odłącz wybrany klip od osi czasu';

  @override
  String get videoEditorDetachTitle => 'Odłącz klip';

  @override
  String get videoEditorDetachDescription =>
      'Klip trafia na płótno, gdzie możesz go umieścić gdziekolwiek. Co zajmie jego miejsce na osi czasu?';

  @override
  String get videoEditorDetachReplaceRemove => 'Nic';

  @override
  String get videoEditorDetachReplaceRemoveDetail =>
      'Zamknij lukę – wszystko dalej zacznie się wcześniej.';

  @override
  String get videoEditorDetachReplaceColor => 'Kolor';

  @override
  String get videoEditorDetachReplaceColorDetail =>
      'Trzyma jednolity kolor tak długo, jak trwał klip.';

  @override
  String get videoEditorDetachReplaceImage => 'Zdjęcie';

  @override
  String get videoEditorDetachReplaceImageDetail =>
      'Zrób zdjęcie, które zajmie jego miejsce.';

  @override
  String get videoEditorDetachedClipLabel => 'Odłączony klip';

  @override
  String get videoEditorDetachProgressLabel => 'Odłączanie klipu…';

  @override
  String get videoEditorDetachFailed =>
      'Nie udało się odłączyć tego klipu. Twoja oś czasu pozostaje bez zmian.';

  @override
  String get videoEditorFreezeFrameLabel => 'Zamroź';

  @override
  String get videoEditorFreezeFrameSemanticLabel =>
      'Zamroź klatkę pod głowicą odtwarzania';

  @override
  String get videoEditorFreezeFrameProgressLabel => 'Zamrażanie klatki…';

  @override
  String get videoEditorFreezeFrameFailed =>
      'Nie udało się zamrozić tej klatki. Twoja oś czasu pozostaje bez zmian.';

  @override
  String get videoEditorFreezeFramePlayheadOutsideClip =>
      'Aby zamrozić klatkę, ustaw głowicę odtwarzania w wybranym klipie.';

  @override
  String get videoEditorDetachImagePickFailed =>
      'Nie udało się wczytać tego zdjęcia.';

  @override
  String get videoEditorReattachLabel => 'Przywróć';

  @override
  String get videoEditorReattachSemanticLabel =>
      'Przywróć wybrany klip na oś czasu';

  @override
  String get videoEditorBackdropLabel => 'Tło';

  @override
  String get videoEditorBackdropSemanticLabel =>
      'Zmień tło, które trzyma to miejsce';

  @override
  String get videoEditorBackdropTitle => 'Zmień tło';

  @override
  String get videoEditorBackdropDescription =>
      'To miejsce trzyma nieruchomy kadr tak długo, jak trwał odłączony klip. Co ma pokazywać?';

  @override
  String get videoEditorBackdropColorDetail =>
      'Wybierz jednolity kolor albo popraw ten, który jest.';

  @override
  String get videoEditorBackdropImageDetail =>
      'Zrób nowe zdjęcie, które zajmie to miejsce.';

  @override
  String get videoEditorBackdropProgressLabel => 'Zmienianie tła…';

  @override
  String get videoEditorBackdropFailed =>
      'Nie udało się zmienić tła. Miejsce zostaje z poprzednim.';

  @override
  String get videoEditorChromaKeyLabel => 'Maska koloru';

  @override
  String get videoEditorChromaKeyTitle => 'Maska koloru';

  @override
  String get videoEditorChromaKeySemanticLabel =>
      'Skonfiguruj maskę koloru dla tego klipu';

  @override
  String get videoEditorChromaKeyCloseSemanticLabel =>
      'Odrzuć zmiany maski koloru';

  @override
  String get videoEditorChromaKeyDoneSemanticLabel => 'Zastosuj maskę koloru';

  @override
  String get videoEditorOpacityLabel => 'Krycie';

  @override
  String get videoEditorOpacitySemanticLabel =>
      'Ustaw, jak bardzo przezroczysta ma być wybrana warstwa';

  @override
  String get videoEditorBlendLabel => 'Mieszanie';

  @override
  String get videoEditorBlendSemanticLabel =>
      'Zmieszaj wybraną warstwę z filmem pod nią';

  @override
  String get videoEditorBlendModeNormal => 'Zwykły';

  @override
  String get videoEditorBlendModeMultiply => 'Mnożenie';

  @override
  String get videoEditorBlendModeScreen => 'Ekran';

  @override
  String get videoEditorBlendModeOverlay => 'Nakładka';

  @override
  String get videoEditorBlendModeSoftLight => 'Łagodne światło';

  @override
  String get videoEditorBlendModeDarken => 'Ciemniej';

  @override
  String get videoEditorBlendModeLighten => 'Jaśniej';

  @override
  String get videoEditorBlendModeAdd => 'Dodaj';

  @override
  String get videoEditorBlendModeDifference => 'Różnica';

  @override
  String get videoEditorShapeMaskLabel => 'Maska kształtu';

  @override
  String get videoEditorShapeMaskSemanticLabel =>
      'Pokaż zaznaczony element w kształcie';

  @override
  String get videoEditorShapeMaskHint =>
      'Przeciągnij, aby przesunąć kształt. Uszczypnij, aby zmienić jego rozmiar lub go obrócić, albo przeciągnij uchwyt, aby go rozciągnąć.';

  @override
  String get videoEditorShapeMaskNone => 'Brak';

  @override
  String get videoEditorShapeMaskCustom => 'Własny';

  @override
  String get videoEditorShapeMaskDrawHint =>
      'Dotknij, aby umieścić punkty wokół obszaru.';

  @override
  String get videoEditorShapeMaskCloseHint =>
      'Dotknij pierwszego punktu, aby zamknąć kształt.';

  @override
  String get videoEditorShapeMaskPointsHint =>
      'Przeciągnij punkt, aby go przesunąć. Przeciągnij małe kółko, aby dodać punkt.';

  @override
  String get videoEditorShapeMaskDeletePoint => 'Usuń punkt';

  @override
  String get videoEditorShapeMaskCircle => 'Koło';

  @override
  String get videoEditorShapeMaskRectangle => 'Prostokąt';

  @override
  String get videoEditorShapeMaskHeart => 'Serce';

  @override
  String get videoEditorShapeMaskStar => 'Gwiazda';

  @override
  String get videoEditorShapeMaskTriangle => 'Trójkąt';

  @override
  String get videoEditorShapeMaskDiamond => 'Romb';

  @override
  String get videoEditorShapeMaskHexagon => 'Sześciokąt';

  @override
  String get videoEditorShapeMaskSpeechBubble => 'Dymek';

  @override
  String get videoEditorShapeMaskLinear => 'Liniowa';

  @override
  String get videoEditorShapeMaskInvert => 'Odwróć';

  @override
  String get videoEditorShapeMaskSoftnessLabel => 'Miękkość';

  @override
  String get videoEditorShapeMaskSoftnessSharp => 'Ostra';

  @override
  String get videoEditorShapeMaskSoftnessSoft => 'Miękka';

  @override
  String get videoEditorShapeMaskCornersLabel => 'Rogi';

  @override
  String get videoEditorShapeMaskCornersSquare => 'Proste';

  @override
  String get videoEditorShapeMaskCornersRound => 'Zaokrąglone';

  @override
  String get videoEditorShapeMaskKeyframesHint =>
      'Dodaj klatkę kluczową, przesuń głowicę odtwarzania, a potem otwórz maskę ponownie, aby przesunąć, przeskalować, obrócić lub zmiękczyć kształt. Kształt płynnie przechodzi między klatkami kluczowymi.';

  @override
  String get videoEditorShapeMaskKeyframesSemanticLabel =>
      'Edytuj klatki kluczowe maski kształtu';

  @override
  String get videoEditorShapeMaskBackgroundLabel => 'Tło';

  @override
  String get videoEditorChromaKeyAutoDetect => 'Wykryj automatycznie';

  @override
  String get videoEditorChromaKeyPresetGreen => 'Zielony';

  @override
  String get videoEditorChromaKeyPresetBlue => 'Niebieski';

  @override
  String get videoEditorChromaKeyScreenColorLabel => 'Kolor do zamaskowania';

  @override
  String get videoEditorChromaKeyAmountLabel => 'Siła';

  @override
  String get videoEditorChromaKeyAmountHint => 'Ile maskowanego koloru znika';

  @override
  String get videoEditorChromaKeyEdgeLabel => 'Miękka krawędź';

  @override
  String get videoEditorChromaKeyEdgeHint =>
      'Zmiękcza wycięcie, żeby włosy nie były poszarpane';

  @override
  String get videoEditorChromaKeySpillLabel => 'Usuń odcień';

  @override
  String get videoEditorChromaKeySpillHint =>
      'Ściąga odcień maskowanego koloru z twojego obiektu';

  @override
  String get videoEditorChromaKeyFineTune => 'Dostrajanie';

  @override
  String get videoEditorChromaKeyBackgroundLabel => 'Zastąp przez';

  @override
  String get videoEditorChromaKeyBackgroundNone => 'Nic';

  @override
  String get videoEditorChromaKeyBackgroundBlack => 'Czarny';

  @override
  String get videoEditorChromaKeyBackgroundColor => 'Kolor';

  @override
  String get videoEditorChromaKeyBackgroundImage => 'Zdjęcie';

  @override
  String get videoEditorChromaKeyBackgroundVideo => 'Klip';

  @override
  String get videoEditorChromaKeyCanvasTransparentHint =>
      'To, co jest za klipem, prześwituje.';

  @override
  String get videoEditorChromaKeySurfaceHint =>
      'Chcesz podmienić tło? Sprawdzi się wyrazisty kolor albo równo oświetlona biała ściana, o ile wypełnia cały kadr i nie masz tego koloru na sobie.';

  @override
  String get videoEditorChromaKeyDetectFailed =>
      'Nie znaleziono jednolitego koloru przy krawędziach kadru. Wybierz kolor ręcznie.';

  @override
  String get videoEditorChromaKeyDetectTimedOut =>
      'Odczyt klipu trwał za długo. Spróbuj ponownie „Wykryj automatycznie” albo wybierz kolor ręcznie.';

  @override
  String get videoEditorChromaKeyTapToPick =>
      'Dotknij koloru, który chcesz usunąć';

  @override
  String get videoEditorChromaKeyDetecting => 'Szukam koloru do usunięcia…';

  @override
  String get videoEditorChromaKeyPickClipTitle => 'Wybierz klip';

  @override
  String get videoEditorChromaKeyNoLibraryClips =>
      'Twoja biblioteka jest pusta. Zapisz najpierw klip, a potem użyj go jako tła.';

  @override
  String get videoEditorChromaKeyImagePickFailed =>
      'Nie udało się wczytać tego obrazu.';

  @override
  String get videoEditorChromaKeyRemove => 'Usuń maskę koloru';

  @override
  String get videoEditorChromaKeyFailed =>
      'Nie udało się zastosować maski koloru. Twój klip pozostaje bez zmian.';

  @override
  String get videoEditorChromaKeyRemoveFailed =>
      'Nie udało się usunąć maski koloru. Twój klip pozostaje bez zmian.';

  @override
  String get videoEditorChromaKeyApplying => 'Stosowanie maski koloru…';

  @override
  String get videoEditorChromaKeyPreviewUnavailable =>
      'To urządzenie nie pokaże podglądu na żywo. Twoje ustawienia i tak zadziałają przy eksporcie.';

  @override
  String videoEditorClipVolumeLabel(int index) {
    return 'Klip $index';
  }

  @override
  String get videoEditorDeleteLabel => 'Usuń';

  @override
  String get videoEditorDeleteSelectedItemSemanticLabel =>
      'Usuń wybrany element';

  @override
  String get videoEditorStopMotionFramesPerImageLabel => 'Klatki na obraz';

  @override
  String videoEditorStopMotionFramesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klatki',
      many: '$count klatek',
      few: '$count klatki',
      one: '1 klatka',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStopMotionFramesPerImageButtonLabel => 'Klatki';

  @override
  String videoEditorStopMotionFramesPerImageValueSemanticLabel(int count) {
    return '$count klatek na obraz';
  }

  @override
  String videoEditorStopMotionFrameSemanticLabel(int position, int total) {
    return 'Klatka poklatkowa $position z $total';
  }

  @override
  String get videoEditorEditLabel => 'Edytuj';

  @override
  String get videoEditorEditSelectedItemSemanticLabel =>
      'Edytuj wybrany element';

  @override
  String get videoEditorDuplicateLabel => 'Duplikuj';

  @override
  String get videoEditorDuplicateSelectedItemSemanticLabel =>
      'Duplikuj wybrany element';

  @override
  String get videoEditorCombineLabel => 'Połącz';

  @override
  String get videoEditorSeparateLabel => 'Rozdziel';

  @override
  String get videoEditorSeparateDrawingSemanticLabel =>
      'Rozdziel rysunek na pojedyncze pociągnięcia';

  @override
  String get videoEditorCombineDrawLayersSemanticLabel =>
      'Połącz wybrane rysunki w jedną warstwę';

  @override
  String get videoEditorSplitLabel => 'Podziel';

  @override
  String get videoEditorSplitSelectedClipSemanticLabel =>
      'Podziel wybrany klip';

  @override
  String get videoEditorExtractAudioLabel => 'Wyodrębnij dźwięk';

  @override
  String get videoEditorClipAudioTitle => 'Dźwięk klipu';

  @override
  String get videoEditorExtractAudioFromClipSemanticLabel =>
      'Wyodrębnij dźwięk z klipu i wycisz oryginał';

  @override
  String get videoEditorExtractAudioNoLocalFile =>
      'Nie można wyodrębnić audio: klip nie jest dostępny lokalnie.';

  @override
  String get videoEditorExtractAudioFailed =>
      'Nie udało się wyodrębnić audio. Spróbuj ponownie.';

  @override
  String get videoEditorSpeedLabel => 'Prędkość';

  @override
  String get videoEditorSetClipSpeedSemanticLabel =>
      'Ustaw prędkość odtwarzania dla wybranego klipu';

  @override
  String get videoEditorSetSoundSpeedSemanticLabel =>
      'Ustaw prędkość odtwarzania dla wybranego dźwięku';

  @override
  String get videoEditorReverseLabel => 'Odwróć';

  @override
  String get videoEditorReverseClipSemanticLabel =>
      'Włącz lub wyłącz odwrotne odtwarzanie dla wybranego klipu';

  @override
  String get videoEditorReverseProgressLabel =>
      'Chwileczkę, odwracamy Twój klip';

  @override
  String get videoEditorTransformLabel => 'Przekształć';

  @override
  String get videoEditorTransformSelectedClipSemanticLabel =>
      'Przytnij, obróć lub odbij wybrany klip';

  @override
  String get videoEditorTransformProgressLabel =>
      'Chwila, przekształcamy Twój klip';

  @override
  String get videoEditorTransformFailed =>
      'Nie udało się przekształcić klipu. Spróbuj ponownie.';

  @override
  String get videoEditorTransformNoLocalFile =>
      'Nie można przekształcić: klip nie jest dostępny lokalnie.';

  @override
  String get videoEditorTransformSelectedFrameSemanticLabel =>
      'Przytnij, obróć lub odbij zaznaczoną klatkę';

  @override
  String get videoEditorTransformFrameProgressLabel =>
      'Chwileczkę, przekształcamy twoją klatkę';

  @override
  String get videoEditorTransformFrameFailed =>
      'Nie udało się przekształcić klatki. Spróbuj ponownie.';

  @override
  String get videoEditorTransformRotateLabel => 'Obróć';

  @override
  String get videoEditorTransformFlipLabel => 'Odbij';

  @override
  String get videoEditorTransformResetLabel => 'Resetuj';

  @override
  String get videoEditorTransformApplySemanticLabel =>
      'Zastosuj przekształcenie';

  @override
  String get videoEditorTransformCancelSemanticLabel =>
      'Anuluj przekształcenie';

  @override
  String get videoEditorTransformPlayLabel => 'Odtwórz';

  @override
  String get videoEditorTransformPauseLabel => 'Pauza';

  @override
  String get videoEditorReverseNoLocalFile =>
      'Nie można odwrócić: klip nie jest dostępny lokalnie.';

  @override
  String get videoEditorReverseFailed =>
      'Nie udało się odwrócić klipu. Spróbuj ponownie.';

  @override
  String get videoEditorBoomerangLabel => 'Bumerang';

  @override
  String get videoEditorBoomerangClipSemanticLabel =>
      'Włącz lub wyłącz bumerang dla wybranego klipu';

  @override
  String get videoEditorBoomerangSelectedClipsSemanticLabel =>
      'Zrób z zaznaczonych klipów jeden bumerang';

  @override
  String get videoEditorBoomerangProgressLabel =>
      'Chwileczkę, tworzymy Twój bumerang';

  @override
  String videoEditorBoomerangTooLong(String seconds) {
    return 'Bumerang odtwarza nagranie dwa razy. Najpierw przytnij je do $seconds s lub mniej.';
  }

  @override
  String get videoEditorBoomerangNoLocalFile =>
      'Nie można utworzyć bumerangu: klip nie jest dostępny lokalnie.';

  @override
  String get videoEditorBoomerangOriginalMissing =>
      'Oryginalnego nagrania już nie ma, więc ten klip pozostaje bumerangiem.';

  @override
  String get videoEditorBoomerangFailed =>
      'Nie udało się utworzyć bumerangu. Spróbuj ponownie.';

  @override
  String get videoEditorStabilizeLabel => 'Stabilizuj';

  @override
  String get videoEditorStabilizeSemanticLabel =>
      'Włącz lub wyłącz stabilizację dla wybranego klipu';

  @override
  String get videoEditorStabilizeProgressLabel =>
      'Chwileczkę, stabilizujemy Twój klip';

  @override
  String get videoEditorStabilizeZoomHint =>
      'Lekko przybliża obraz, żeby ustabilizować ujęcie.';

  @override
  String get videoEditorUnstabilizeProgressLabel =>
      'Chwileczkę, przywracamy oryginał';

  @override
  String get videoEditorStabilizeNoLocalFile =>
      'Nie można ustabilizować: klip nie jest dostępny lokalnie.';

  @override
  String get videoEditorStabilizeFailed =>
      'Nie udało się ustabilizować klipu. Spróbuj ponownie.';

  @override
  String get videoEditorUnstabilizeOriginalMissing =>
      'Oryginalnego nagrania już nie ma, więc ten klip pozostaje ustabilizowany.';

  @override
  String get videoEditorUnstabilizeFailed =>
      'Nie udało się wyłączyć stabilizacji. Spróbuj ponownie.';

  @override
  String get videoEditorSpeedSheetTitle => 'Prędkość klipu';

  @override
  String get videoEditorSoundSpeedSheetTitle => 'Prędkość dźwięku';

  @override
  String videoEditorSpeedPresetSemanticLabel(String speed) {
    return 'Prędkość $speed×';
  }

  @override
  String get videoEditorSpeedModeConstant => 'Stała';

  @override
  String get videoEditorSpeedModeCurve => 'Krzywa';

  @override
  String get videoEditorSpeedSmoothTitle => 'Płynne zwolnienie';

  @override
  String get videoEditorSpeedSmoothDescription =>
      'Łączy klatki, żeby zwolnienie płynęło. Szybki ruch może zostawić duchy.';

  @override
  String get videoEditorSpeedSmoothUnavailable =>
      'Zwolnij klip poniżej 1×, żeby go wygładzić.';

  @override
  String get videoEditorSpeedCurveCustom => 'Własna';

  @override
  String get videoEditorSpeedCurveMontage => 'Montaż';

  @override
  String get videoEditorSpeedCurveHero => 'Bohater';

  @override
  String get videoEditorSpeedCurveBullet => 'Bullet time';

  @override
  String get videoEditorSpeedCurveFlashIn => 'Szybkie wejście';

  @override
  String get videoEditorSpeedCurveFlashOut => 'Szybkie wyjście';

  @override
  String get videoEditorSpeedCurveHint =>
      'Przeciągnij punkt w górę, by przyspieszyć, w dół, by zwolnić';

  @override
  String videoEditorSpeedCurvePointSemanticLabel(String index, String total) {
    return 'Punkt prędkości $index z $total';
  }

  @override
  String videoEditorSpeedResultingLength(String seconds) {
    return 'Trwa $seconds s';
  }

  @override
  String get videoEditorFadeLabel => 'Zanikanie';

  @override
  String get videoEditorFadeSoundSemanticLabel =>
      'Ustaw zgłaśnianie i wyciszanie wybranego dźwięku';

  @override
  String get videoEditorFadeEffectSemanticLabel =>
      'Ustaw płynne pojawianie się i znikanie wybranego efektu';

  @override
  String get videoEditorFadeSheetTitle => 'Zgłaśnianie i wyciszanie';

  @override
  String get videoEditorFadeInLabel => 'Zgłaśnianie';

  @override
  String get videoEditorFadeOutLabel => 'Wyciszanie';

  @override
  String get videoEditorDuckingLabel => 'Wyciszanie';

  @override
  String get videoEditorDuckingSemanticLabel =>
      'Ścisz wybrany dźwięk, gdy ktoś mówi';

  @override
  String get videoEditorFitClipsLabel => 'Dopasuj klipy';

  @override
  String get videoEditorFitClipsSemanticLabel =>
      'Dopasuj klipy do tego dźwięku';

  @override
  String get videoEditorUnlockClipsSemanticLabel =>
      'Odepnij klipy od tego dźwięku';

  @override
  String get videoEditorClipsFitToSound =>
      'Klipy pasują do dźwięku. Gdy przytniesz jeden, pozostałe się dopasują.';

  @override
  String get videoEditorClipsUnlockedFromSound => 'Klipy odpięte od dźwięku.';

  @override
  String get videoEditorClipsCannotFitSound => 'Za dużo klipów na ten dźwięk.';

  @override
  String get videoEditorSoundLockedSemanticLabel =>
      'Klipy przypięte do tego dźwięku';

  @override
  String get videoEditorDuckingSheetTitle => 'Miejsce dla głosu';

  @override
  String get videoEditorDuckingSwitchLabel => 'Ściszaj, gdy ktoś mówi';

  @override
  String get videoEditorDuckingDescription =>
      'Cichnie za każdym razem, gdy mówi narracja, a potem wraca.';

  @override
  String get videoEditorDuckingNoVoiceOverHint =>
      'Nagraj narrację, a ten dźwięk będzie cichnąć za każdym razem, gdy mówisz.';

  @override
  String get videoEditorDuckingStrengthLabel => 'O ile ciszej';

  @override
  String get videoEditorVoiceEffectLabel => 'Głos';

  @override
  String get videoEditorVoiceEffectSemanticLabel =>
      'Dodaj efekt głosu do wybranego dźwięku';

  @override
  String get videoEditorVoiceEffectSheetTitle => 'Efekty głosu';

  @override
  String get videoEditorVoiceEffectOriginal => 'Oryginał';

  @override
  String get videoEditorVoiceEffectHighPitch => 'Wiewiórka';

  @override
  String get videoEditorVoiceEffectLowPitch => 'Niski';

  @override
  String get videoEditorVoiceEffectRobot => 'Robot';

  @override
  String get videoEditorVoiceEffectEcho => 'Echo';

  @override
  String get videoEditorVoiceEffectReverb => 'Pogłos';

  @override
  String get videoEditorVoiceEffectTelephone => 'Telefon';

  @override
  String get videoEditorVoiceEffectMegaphone => 'Megafon';

  @override
  String get videoEditorVoiceEffectUnderwater => 'Pod wodą';

  @override
  String get videoEditorVoiceEffectSlowedReverb => 'Slowed + reverb';

  @override
  String get videoEditorVoiceEffectPitch => 'Wysokość';

  @override
  String get videoEditorVoiceEffectOriginalDescription =>
      'Dokładnie tak, jak nagrano';

  @override
  String get videoEditorVoiceEffectHighPitchDescription => 'Wysoki i piskliwy';

  @override
  String get videoEditorVoiceEffectLowPitchDescription => 'Niski i potężny';

  @override
  String get videoEditorVoiceEffectRobotDescription => 'Monotonny i metaliczny';

  @override
  String get videoEditorVoiceEffectEchoDescription => 'Odbija się raz za razem';

  @override
  String get videoEditorVoiceEffectReverbDescription =>
      'Brzmi jak w wielkiej sali';

  @override
  String get videoEditorVoiceEffectTelephoneDescription =>
      'Cienki, jak w starym telefonie';

  @override
  String get videoEditorVoiceEffectMegaphoneDescription => 'Głośny i chrypiący';

  @override
  String get videoEditorVoiceEffectUnderwaterDescription =>
      'Stłumiony i falujący';

  @override
  String get videoEditorVoiceEffectSlowedReverbDescription =>
      'Wolny, niski i rozmarzony';

  @override
  String get videoEditorVoiceEffectLessNoise => 'Mniej szumu';

  @override
  String get videoEditorVoiceEffectNoiseReductionSubtitle =>
      'Usuwa szum, wentylatory i hałas pomieszczenia';

  @override
  String get videoEditorVoiceEffectApplying => 'Nakładanie efektu głosu';

  @override
  String get videoEditorVoiceEffectFailed =>
      'Nie udało się zmienić głosu. Spróbuj ponownie.';

  @override
  String get videoEditorEqualizerLabel => 'EQ';

  @override
  String get videoEditorEqualizerClipSemanticLabel =>
      'Zmień basy, średnie i soprany wybranego klipu';

  @override
  String get videoEditorEqualizerSoundSemanticLabel =>
      'Zmień basy, średnie i soprany wybranego dźwięku';

  @override
  String get videoEditorEqualizerSheetTitle => 'Korektor';

  @override
  String get videoEditorEqualizerVoice => 'Wyraźny głos';

  @override
  String get videoEditorEqualizerBassy => 'Więcej basu';

  @override
  String get videoEditorEqualizerBright => 'Jaśniej';

  @override
  String videoEditorEqualizerGainValue(String gain) {
    return '$gain dB';
  }

  @override
  String videoEditorEqualizerHertz(String frequency) {
    return '$frequency Hz';
  }

  @override
  String videoEditorEqualizerKilohertz(String frequency) {
    return '$frequency kHz';
  }

  @override
  String videoEditorEqualizerKilohertzShort(String frequency) {
    return '${frequency}k';
  }

  @override
  String get videoEditorEqualizerCurveHint =>
      'Przeciągnij punkt w górę lub w dół';

  @override
  String videoEditorEqualizerLowerBand(String frequency) {
    return 'Obniż $frequency';
  }

  @override
  String videoEditorEqualizerRaiseBand(String frequency) {
    return 'Podnieś $frequency';
  }

  @override
  String get videoEditorTransitionSheetTitle => 'Przejście';

  @override
  String get videoEditorTransitionNone => 'Brak';

  @override
  String get videoEditorTransitionDissolve => 'Przenikanie';

  @override
  String get videoEditorTransitionFadeToBlack => 'Ściemnienie do czerni';

  @override
  String get videoEditorTransitionFadeToWhite => 'Rozjaśnienie do bieli';

  @override
  String get videoEditorTransitionSlide => 'Wsuwanie';

  @override
  String get videoEditorTransitionPush => 'Wypychanie';

  @override
  String get videoEditorTransitionWipe => 'Wycieranie';

  @override
  String get videoEditorTransitionZoomIn => 'Przybliżanie';

  @override
  String get videoEditorTransitionZoomOut => 'Oddalanie';

  @override
  String get videoEditorTransitionSpin => 'Obracanie';

  @override
  String get videoEditorTransitionWhipPan => 'Szybka panorama';

  @override
  String get videoEditorTransitionBlur => 'Rozmycie';

  @override
  String get videoEditorTransitionGlitch => 'Glitch';

  @override
  String get videoEditorTransitionFlash => 'Błysk';

  @override
  String get videoEditorTransitionIris => 'Irys';

  @override
  String get videoEditorTransitionStretch => 'Rozciąganie';

  @override
  String get videoEditorTransitionLightLeak => 'Wyciek światła';

  @override
  String get videoEditorTransitionClockWipe => 'Wycieranie zegarowe';

  @override
  String get videoEditorTransitionDiagonalWipe => 'Wycieranie po przekątnej';

  @override
  String get videoEditorTransitionFlip => 'Odwrócenie';

  @override
  String get videoEditorTransitionCube => 'Sześcian';

  @override
  String get videoEditorTransitionInk => 'Atrament';

  @override
  String get videoEditorTransitionGlass => 'Rozbite szkło';

  @override
  String get videoEditorTransitionWave => 'Fala wody';

  @override
  String get videoEditorTransitionSmoke => 'Dym';

  @override
  String get videoEditorTransitionButtonSemanticLabel => 'Edytuj przejście';

  @override
  String get videoEditorLoopTransitionSheetTitle => 'Przejście pętli';

  @override
  String get videoEditorLoopTransitionButtonSemanticLabel =>
      'Edytuj przejście pętli';

  @override
  String get videoEditorTransitionDuration => 'Czas trwania';

  @override
  String get videoEditorTransitionDurationLimitedHint =>
      'Skrócono, aby nie nakładała się na sąsiednie przejście.';

  @override
  String get videoEditorTransitionCurve => 'Krzywa';

  @override
  String get videoEditorTransitionDirection => 'Kierunek';

  @override
  String get videoEditorTransitionDirectionLeft => 'Lewo';

  @override
  String get videoEditorTransitionDirectionRight => 'Prawo';

  @override
  String get videoEditorTransitionDirectionUp => 'Góra';

  @override
  String get videoEditorTransitionDirectionDown => 'Dół';

  @override
  String get videoEditorTransitionDirectionUpLeft => 'W górę i w lewo';

  @override
  String get videoEditorTransitionDirectionUpRight => 'W górę i w prawo';

  @override
  String get videoEditorTransitionDirectionDownLeft => 'W dół i w lewo';

  @override
  String get videoEditorTransitionDirectionDownRight => 'W dół i w prawo';

  @override
  String videoEditorTransitionCurveOptionSemanticLabel(int number) {
    return 'Krzywa animacji $number';
  }

  @override
  String get videoEditorLayerAnimationLabel => 'Animacja';

  @override
  String get videoEditorLayerAnimationButtonSemanticLabel =>
      'Edytuj animację warstwy';

  @override
  String get videoEditorKeyframeAdd => 'Dodaj klatkę kluczową';

  @override
  String get videoEditorKeyframeRemove => 'Usuń klatkę kluczową';

  @override
  String videoEditorKeyframeMarkerSemanticLabel(String time) {
    return 'Przejdź do klatki kluczowej w $time';
  }

  @override
  String get videoEditorKeyframesLabel => 'Klatki kluczowe';

  @override
  String get videoEditorKeyframesButtonSemanticLabel =>
      'Edytuj klatki kluczowe warstwy';

  @override
  String get videoEditorKeyframesHint =>
      'Dodaj klatkę kluczową, przesuń głowicę odtwarzania, a potem przesuń, przeskaluj lub obróć warstwę. Warstwa płynnie przechodzi między klatkami kluczowymi.';

  @override
  String get videoEditorClipKeyframesHint =>
      'Dodaj klatkę kluczową, przesuń głowicę odtwarzania, a potem przeciągnij, przybliż lub obróć wideo. Wideo płynnie przechodzi między klatkami kluczowymi.';

  @override
  String get videoEditorClipKeyframesSemanticLabel =>
      'Przesuwaj, przybliżaj i obracaj klip';

  @override
  String get videoEditorClipKeyframesScrubberSemanticLabel =>
      'Głowica odtwarzania w klipie';

  @override
  String get videoEditorTrackLabel => 'Śledź';

  @override
  String get videoEditorTrackButtonSemanticLabel =>
      'Niech warstwa podąża za czymś, co się porusza';

  @override
  String get videoEditorTrackRegionHint => 'Obramuj to, za czym ma podążać';

  @override
  String get videoEditorTrackRegionResizeSemanticLabel => 'Zmień rozmiar ramki';

  @override
  String get videoEditorTrackStartSemanticLabel => 'Zacznij śledzić';

  @override
  String get videoEditorTrackProgressLabel => 'Śledzę to w klipie…';

  @override
  String get videoEditorTrackUnavailable =>
      'Śledzenie nie działa na tym klipie.';

  @override
  String get videoEditorTrackNotFollowed =>
      'Nie udało się tego śledzić. Obramuj coś z większą liczbą szczegółów.';

  @override
  String get videoEditorTrackFailed =>
      'Śledzenie się nie udało. Spróbuj ponownie.';

  @override
  String get videoEditorTrackLostPartway =>
      'Zgubione po drodze. Od tego miejsca warstwa stoi w miejscu.';

  @override
  String get videoEditorTrackEffectButtonSemanticLabel =>
      'Niech efekt podąża za czymś, co się porusza';

  @override
  String get videoEditorTrackEffectLostPartway =>
      'Zgubione po drodze. Od tego miejsca efekt stoi w miejscu.';

  @override
  String get videoEditorEffectFollowsFramed => 'Podąża za tym, co obramowano';

  @override
  String get videoEditorEffectStopFollowing => 'Przestań podążać';

  @override
  String get videoEditorLoopLabel => 'Wyrównaj pętlę';

  @override
  String get videoEditorLoopSemanticLabel => 'Wyrównaj pętlę';

  @override
  String get videoEditorLoopAlreadySmooth => 'To już płynnie się zapętla.';

  @override
  String get videoEditorLoopFailed =>
      'Nie udało się sprawdzić pętli. Spróbuj ponownie.';

  @override
  String get videoEditorLoopUnavailableTitle => 'Tej pętli nie da się wyrównać';

  @override
  String get videoEditorLoopUnavailableBody =>
      'Wyrównaj pętlę dopasowuje koniec filmu do początku, żeby powtarzał się bez widocznego przeskoku.';

  @override
  String get videoEditorLoopUnavailableNoMatch =>
      'Tutaj ostatni obraz za bardzo różni się od pierwszego. Najlepiej działa, gdy film kończy się tak, jak się zaczął.';

  @override
  String get videoEditorLoopUnavailableUnsupported =>
      'Potrzebne są zwykłe klipy wideo, bez przejść, krzywych prędkości, masek, klatek kluczowych, zdjęć i animacji poklatkowej.';

  @override
  String videoEditorLoopUnavailableTooLong(String seconds) {
    return 'Działa tylko z filmami do $seconds sekundy.';
  }

  @override
  String get videoEditorLoopUnavailableBusy =>
      'Ostatnia zmiana jest jeszcze przetwarzana. Spróbuj ponownie za chwilę.';

  @override
  String get videoEditorKeyframeEffect => 'Efekt';

  @override
  String videoEditorKeyframeCurveSegment(String from, String to) {
    return 'Ruch od klatki kluczowej $from do $to';
  }

  @override
  String get videoEditorLayerAnimationEnter => 'Wejście';

  @override
  String get videoEditorLayerAnimationLeave => 'Wyjście';

  @override
  String get videoEditorLayerAnimationFade => 'Zanikanie';

  @override
  String get videoEditorLayerAnimationScale => 'Skala';

  @override
  String get videoEditorLayerAnimationScaleFrom => 'Skaluj od';

  @override
  String get videoEditorLayerAnimationZoom => 'Zoom';

  @override
  String get videoEditorLayerAnimationLoop => 'Pętla';

  @override
  String get videoEditorLayerAnimationWiggle => 'Kołysanie';

  @override
  String get videoEditorLayerAnimationBounce => 'Odbijanie';

  @override
  String get videoEditorLayerAnimationTypewriter => 'Maszyna do pisania';

  @override
  String get videoEditorLayerAnimationWordByWord => 'Słowo po słowie';

  @override
  String get videoEditorLayerAnimationDrawOn => 'Kreska po kresce';

  @override
  String get videoEditorLayerAnimationPulse => 'Pulsowanie';

  @override
  String get videoEditorLayerAnimationPulseTo => 'Zmniejsz do';

  @override
  String get videoEditorLayerAnimationWiggleAngle => 'Nachylenie';

  @override
  String get videoEditorLayerAnimationBounceHeight => 'Wysokość';

  @override
  String get videoEditorLayerAnimationFlipSideways => 'Na boki';

  @override
  String get videoEditorLayerAnimationFlipOver => 'Z góry na dół';

  @override
  String get videoEditorLayerAnimationCustomPoint => 'Własny punkt';

  @override
  String get videoEditorLayerAnimationPointEnterHint =>
      'Dotknij wideo w miejscu, z którego ma wjechać';

  @override
  String get videoEditorLayerAnimationPointLeaveHint =>
      'Dotknij wideo w miejscu, do którego ma wyjechać';

  @override
  String get videoEditorFinishTimelineEditingSemanticLabel =>
      'Zakończ edycję osi czasu';

  @override
  String get videoEditorAudioPlayPreviewSemanticLabel => 'Odtwórz podgląd';

  @override
  String get videoEditorAudioPausePreviewSemanticLabel => 'Wstrzymaj podgląd';

  @override
  String get videoEditorAudioUntitledSound => 'Nienazwany dźwięk';

  @override
  String get videoEditorAudioUseSound => 'Użyj';

  @override
  String get videoEditorAudioOpenSoundDetails => 'Otwórz szczegóły dźwięku';

  @override
  String get videoEditorAudioFileMissing =>
      'Pliku audio już nie ma na tym urządzeniu';

  @override
  String get videoEditorAudioUntitled => 'Bez tytułu';

  @override
  String get videoEditorAudioAddAudio => 'Dodaj audio';

  @override
  String get videoEditorAudioNoSoundsAvailableTitle =>
      'Brak dostępnych dźwięków';

  @override
  String get videoEditorAudioNoSoundsAvailableSubtitle =>
      'Dźwięki pojawią się tutaj, gdy twórcy udostępnią audio';

  @override
  String get videoEditorAudioFailedToLoadTitle =>
      'Nie udało się wczytać dźwięków';

  @override
  String get videoEditorAudioSegmentInstruction =>
      'Wybierz fragment audio dla swojego filmu';

  @override
  String get videoEditorAudioSnapToBeat => 'Przyciągaj do rytmu';

  @override
  String videoEditorAudioLoopLengthBeats(String seconds, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count uderzenia',
      many: '$count uderzeń',
      few: '$count uderzenia',
      one: '1 uderzenie',
    );
    return '$seconds s · $_temp0';
  }

  @override
  String get videoEditorAudioLoopLengthSemanticLabel => 'Długość pętli';

  @override
  String get videoEditorAudioCategoryCommunity => 'Społeczność';

  @override
  String get videoEditorAudioCategoryMySounds => 'Moje dźwięki';

  @override
  String get videoEditorAudioCategorySongs => 'Songs';

  @override
  String get videoEditorAudioFilterEffects => 'Efekty';

  @override
  String get videoEditorDrawToolEraserSemanticLabel => 'Narzędzie gumki';

  @override
  String get videoEditorDrawToolMarkerSemanticLabel => 'Narzędzie markera';

  @override
  String get videoEditorDrawToolPencilSemanticLabel => 'Narzędzie ołówka';

  @override
  String get videoEditorDrawToolNeonSemanticLabel => 'Narzędzie neonu';

  @override
  String get videoEditorDrawToolRainbowSemanticLabel => 'Narzędzie tęczy';

  @override
  String get videoEditorDrawToolCalligraphySemanticLabel =>
      'Narzędzie kaligrafii';

  @override
  String get videoEditorTimelineLabel => 'Oś czasu';

  @override
  String get videoEditorVideoLabel => 'Wideo';

  @override
  String get videoEditorFeedPreviewContent =>
      'Unikaj umieszczania treści za tymi obszarami.';

  @override
  String get videoEditorStickersDivineOriginals => 'Divine Oryginały';

  @override
  String videoEditorAnimatedStickerDownloadFailed(String names) {
    return 'Nie udało się pobrać animacji: $names.';
  }

  @override
  String get videoEditorLookDownloadFailed =>
      'Nie udało się pobrać efektu z tego filmu. Podgląd odtwarza się bez niego.';

  @override
  String get videoEditorLookBlocked =>
      'Efekt z tego filmu nie jest już dostępny i nie będzie widoczny.';

  @override
  String get videoEditorEffectUnsupported =>
      'Efekt z tego filmu nie działa na tym urządzeniu i nie będzie widoczny.';

  @override
  String get videoEditorStickersStill => 'Statyczne';

  @override
  String get videoEditorStickersAnimated => 'Animowane';

  @override
  String get videoEditorStickersModeSemanticLabel =>
      'Naklejki statyczne lub animowane';

  @override
  String get videoEditorStickerSearchHint => 'Szukaj naklejek...';

  @override
  String get videoEditorInfoStickersTitle => 'Info';

  @override
  String get videoEditorSocialStickersTitle => 'Społecznościowe';

  @override
  String get videoEditorSocialStickerMention => 'Wzmianka';

  @override
  String get videoEditorSocialStickerHashtag => 'Hashtag';

  @override
  String get videoEditorSocialStickerSoundCredit => 'Dźwięk';

  @override
  String get videoEditorSocialStickerMentionSample => 'twojeimie';

  @override
  String get videoEditorSocialStickerHashtagSample => 'hashtag';

  @override
  String get videoEditorSocialStickerChoosePerson => 'Wybierz osobę';

  @override
  String get videoEditorSocialStickerMentionNote =>
      'Ta osoba zostanie wspomniana w twoim poście i dostanie powiadomienie.';

  @override
  String get videoEditorSocialStickerCrew => 'Ekipa';

  @override
  String videoEditorSocialStickerCrewNames(String first, String second) {
    return '$first i $second';
  }

  @override
  String videoEditorSocialStickerCrewOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count osoby',
      many: '+$count osób',
      few: '+$count osoby',
      one: '+$count osoba',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorSocialStickerCrewSampleFirst => 'Ola';

  @override
  String get videoEditorSocialStickerCrewSampleSecond => 'Kuba';

  @override
  String get videoEditorSocialStickerCrewAdd => 'Dodaj kogoś';

  @override
  String videoEditorSocialStickerCrewRemove(String name) {
    return 'Usuń: $name';
  }

  @override
  String videoEditorSocialStickerCrewReorder(String name) {
    return 'Przeciągnij, aby zmienić kolejność $name';
  }

  @override
  String get videoEditorSocialStickerCrewMinimum =>
      'Dodaj co najmniej dwie osoby.';

  @override
  String get videoEditorSocialStickerCrewFull =>
      'Więcej osób nie zmieści się na jednej naklejce.';

  @override
  String get videoEditorSocialStickerCrewNote =>
      'Każda z tych osób zostanie wspomniana w twoim poście i dostanie powiadomienie.';

  @override
  String get videoEditorSocialStickerHashtagHint => 'Wpisz hashtag';

  @override
  String get videoEditorSocialStickerHashtagNote =>
      'Zostanie też dodany do hashtagów twojego posta.';

  @override
  String get videoEditorSocialStickerLyricHint =>
      'Wers tekstu piosenki (opcjonalnie)';

  @override
  String get videoEditorSocialStickerLink => 'Link';

  @override
  String get videoEditorSocialStickerLinkUrlHint => 'Adres strony';

  @override
  String get videoEditorSocialStickerLinkTitleHint => 'Tytuł (opcjonalnie)';

  @override
  String get videoEditorSocialStickerLinkNote =>
      'Adres zostanie dodany do twojego posta.';

  @override
  String get videoEditorSocialStickerLinkInvalid =>
      'To jeszcze nie jest adres strony.';

  @override
  String get videoEditorSocialStickerPlaylist => 'Playlista';

  @override
  String get videoEditorSocialStickerPlaylistSample =>
      'Wszystkie moje przepisy';

  @override
  String get videoEditorSocialStickerPlaylistTitleHint => 'Tytuł';

  @override
  String get videoEditorSocialStickerPlaylistNote =>
      'Wybierz jedną ze swoich publicznych list. Widzowie stukają w naklejkę, żeby ją otworzyć.';

  @override
  String get videoEditorSocialStickerPlaylistEmpty =>
      'Nie masz jeszcze publicznych list. Tu pojawią się listy, które upublicznisz w swoim profilu.';

  @override
  String get videoEditorSocialStickerPlaylistPrivateNote =>
      'Widzowie nie widzą prywatnych list. Upublicznij jedną w swoim profilu, żeby wybrać ją tutaj.';

  @override
  String get videoEditorSocialStickerChallenge => 'Wyzwanie';

  @override
  String get videoEditorSocialStickerChallengeNote =>
      'Widzowie stukają w nią, żeby otworzyć wyzwanie i dołączyć.';

  @override
  String get videoEditorInteractiveStickersTitle => 'Interaktywne';

  @override
  String get videoEditorSocialStickerCountdown => 'Odliczanie';

  @override
  String get videoEditorSocialStickerCountdownSample => 'Lato';

  @override
  String get videoEditorSocialStickerCountdownTitleHint =>
      'Do czego odliczasz?';

  @override
  String get videoEditorSocialStickerCountdownNote =>
      'Widzowie widzą, ile czasu zostało, i mogą ustawić przypomnienie.';

  @override
  String get videoEditorSocialStickerCountdownOver =>
      'Ten moment już minął. Wybierz nowy.';

  @override
  String get videoEditorSocialStickerRsvp => 'Będę';

  @override
  String get videoEditorSocialStickerRsvpSample => 'Sesja skate';

  @override
  String get videoEditorSocialStickerRsvpTitleHint => 'Co się dzieje?';

  @override
  String get videoEditorSocialStickerRsvpNote =>
      'Widzowie mogą dać znać, że będą, i dostać przypomnienie, gdy się zacznie.';

  @override
  String get videoEditorSocialStickerReply => 'Odpowiedź';

  @override
  String get videoEditorSocialStickerReplyNote =>
      'Widzowie stukają w nią, żeby zobaczyć, na co odpowiadasz.';

  @override
  String get videoEditorSocialStickerPoll => 'Ankieta';

  @override
  String get videoEditorSocialStickerQuiz => 'Quiz';

  @override
  String get videoEditorSocialStickerSlider => 'Suwak';

  @override
  String get videoEditorSocialStickerPollSampleQuestion => 'Które?';

  @override
  String get videoEditorSocialStickerPollSampleYes => 'Tak';

  @override
  String get videoEditorSocialStickerPollSampleNo => 'Nie';

  @override
  String get videoEditorSocialStickerQuizSampleQuestion =>
      'Vine wystartował w…';

  @override
  String get videoEditorSocialStickerSliderSampleQuestion =>
      'Jak bardzo chce ci się jeść?';

  @override
  String get videoEditorSocialStickerPollQuestionHint => 'Zadaj pytanie';

  @override
  String videoEditorSocialStickerPollOptionHint(String number) {
    return 'Odpowiedź $number';
  }

  @override
  String videoEditorSocialStickerPollRemoveOption(String number) {
    return 'Usuń odpowiedź $number';
  }

  @override
  String videoEditorSocialStickerQuizMarkRight(String number) {
    return 'Oznacz odpowiedź $number jako poprawną';
  }

  @override
  String get videoEditorSocialStickerPollAddOption => 'Dodaj odpowiedź';

  @override
  String get videoEditorSocialStickerPollNote =>
      'Widzowie zobaczą wyniki po oddaniu głosu. Głosy są publiczne.';

  @override
  String get videoEditorSocialStickerQuizNote =>
      'Zaznacz poprawną odpowiedź. Widzowie zobaczą ją po udzieleniu odpowiedzi.';

  @override
  String get videoEditorSocialStickerSliderNote =>
      'Widzowie przeciągają emoji, aby odpowiedzieć, i widzą, gdzie średnio ląduje.';

  @override
  String get videoEditorSocialStickerQuestion => 'Pytanie';

  @override
  String get videoEditorSocialStickerAddYours => 'Twoja kolej';

  @override
  String get videoEditorSocialStickerReplies => 'Odpowiedzi';

  @override
  String get videoEditorSocialStickerQuestionSample =>
      'Zapytaj mnie o cokolwiek';

  @override
  String get videoEditorSocialStickerAddYoursSample => 'Pokaż swoje biurko';

  @override
  String get videoEditorSocialStickerRepliesSample => 'Odpowiedz filmem';

  @override
  String get videoEditorSocialStickerQuestionHint => 'Twoje pytanie';

  @override
  String get videoEditorSocialStickerAddYoursPromptHint =>
      'Co mają pokazać inni?';

  @override
  String get videoEditorSocialStickerAddYoursHashtagHint => 'Hashtag';

  @override
  String get videoEditorSocialStickerRepliesTitleHint => 'Tytuł';

  @override
  String get videoEditorSocialStickerQuestionNote =>
      'Odpowiedzi trafiają do ciebie jako prywatne wiadomości.';

  @override
  String get videoEditorSocialStickerAddYoursNote =>
      'Widzowie odpowiadają własnym filmem. Każda odpowiedź dostaje ten hashtag i prowadzi z powrotem do twojego filmu.';

  @override
  String get videoEditorSocialStickerRepliesNote =>
      'Pokazuje odpowiedzi wideo na ten film. Stuknięcie otwiera odpowiedzi.';

  @override
  String get videoEditorSocialStickerAudienceTitle => 'Kto może odpowiadać';

  @override
  String get videoEditorSocialStickerAudienceEveryone => 'Każda osoba';

  @override
  String get videoEditorSocialStickerAudienceFollowing => 'Krąg znajomych';

  @override
  String get videoEditorSocialStickerAudienceCreator => 'Tylko ja';

  @override
  String get videoEditorSocialStickerAudienceFollowingAddYoursNote =>
      'Dołączyć mogą tylko osoby, które obserwujesz. Reszta widzi naklejkę, gdy ktoś już dołączy.';

  @override
  String get videoEditorSocialStickerAudienceFollowingRepliesNote =>
      'Naklejka pokazuje tylko odpowiedzi filmem od osób, które obserwujesz. Reszta widzi ją, gdy któraś z tych osób odpowie.';

  @override
  String get videoEditorSocialStickerAudienceCreatorAddYoursNote =>
      'Dołączyć możesz tylko ty. Dla reszty naklejka pozostaje niewidoczna, dopóki tego nie zrobisz.';

  @override
  String get videoEditorSocialStickerAudienceCreatorRepliesNote =>
      'Naklejka pokazuje tylko twoje odpowiedzi filmem. Dla reszty pozostaje niewidoczna, dopóki nie odpowiesz.';

  @override
  String get videoEditorInteractiveCardAreaHint =>
      'Ta naklejka zostaje w tej ramce, żeby widzowie mogli w nią stuknąć';

  @override
  String get videoEditorSocialStickerSoundNote => 'Nuta';

  @override
  String get videoEditorSocialStickerSoundVinyl => 'Płyta';

  @override
  String get videoEditorSocialStickerSoundCassette => 'Kaseta';

  @override
  String get videoEditorSocialStickerSoundEqualizer => 'Korektor';

  @override
  String get videoEditorSocialStickerSoundPlayer => 'Odtwarzacz';

  @override
  String get videoEditorInfoStickerTime => 'Godzina';

  @override
  String get videoEditorInfoStickerDate => 'Data';

  @override
  String get videoEditorInfoStickerLocation => 'Miejsce';

  @override
  String get videoEditorInfoStickerWeather => 'Pogoda';

  @override
  String get videoEditorInfoStickerAltitude => 'Wysokość';

  @override
  String get videoEditorInfoStickerBattery => 'Bateria';

  @override
  String get videoEditorInfoStickerStyleLight => 'Jasny';

  @override
  String get videoEditorInfoStickerStyleDark => 'Ciemny';

  @override
  String get videoEditorInfoStickerStyleBrand => 'Zielony';

  @override
  String get videoEditorInfoStickerStyleOutline => 'Kontur';

  @override
  String get videoEditorInfoStickerStyleDigital => 'Cyfrowy';

  @override
  String get videoEditorInfoStickerStyleAnalog => 'Analogowy';

  @override
  String get videoEditorInfoStickerStyleGlass => 'Szkło';

  @override
  String get videoEditorInfoStickerStyleHighlight => 'Żółty';

  @override
  String get videoEditorInfoStickerStyleNeon => 'Neon';

  @override
  String get videoEditorInfoStickerStylePlain => 'Prosty';

  @override
  String get videoEditorInfoStickerChangePlace => 'Zmień miejsce';

  @override
  String get videoEditorInfoStickerPlaceSearchUnavailable =>
      'Wyszukiwanie miejsc nie jest dostępne na tym urządzeniu.';

  @override
  String videoEditorInfoStickerRecordedValue(String value) {
    return 'Nagranie · $value';
  }

  @override
  String videoEditorInfoStickerNowValue(String value) {
    return 'Teraz · $value';
  }

  @override
  String videoEditorInfoStickerTodayValue(String value) {
    return 'Dziś · $value';
  }

  @override
  String get videoEditorInfoStickerDayCount => 'Licznik dni';

  @override
  String get videoEditorInfoStickerSun => 'Słońce';

  @override
  String get videoEditorInfoStickerMoon => 'Księżyc';

  @override
  String get videoEditorInfoStickerRecTimer => 'Licznik REC';

  @override
  String get videoEditorInfoStickerStyleFilm => 'Klisza';

  @override
  String get videoEditorInfoStickerStyleCamcorder => 'Kamera';

  @override
  String videoEditorInfoStickerDayCountValue(String day) {
    return 'Dzień $day';
  }

  @override
  String videoEditorInfoStickerDayCountOfValue(String day, String total) {
    return 'Dzień $day z $total';
  }

  @override
  String get videoEditorInfoStickerDayLabel => 'Dzień';

  @override
  String get videoEditorInfoStickerDayTotalLabel => 'Liczba dni (opcjonalnie)';

  @override
  String get videoEditorInfoStickerSymbolPin => 'Pinezka';

  @override
  String get videoEditorInfoStickerSymbolFlag => 'Flaga';

  @override
  String get videoEditorInfoStickerSymbolGlobe => 'Globus';

  @override
  String get videoEditorInfoStickerSymbolMap => 'Mapa';

  @override
  String get videoEditorInfoStickerMoonNew => 'Nów';

  @override
  String get videoEditorInfoStickerMoonWaxingCrescent => 'Przybywający sierp';

  @override
  String get videoEditorInfoStickerMoonFirstQuarter => 'Pierwsza kwadra';

  @override
  String get videoEditorInfoStickerMoonWaxingGibbous => 'Przybywający garb';

  @override
  String get videoEditorInfoStickerMoonFull => 'Pełnia';

  @override
  String get videoEditorInfoStickerMoonWaningGibbous => 'Ubywający garb';

  @override
  String get videoEditorInfoStickerMoonLastQuarter => 'Ostatnia kwadra';

  @override
  String get videoEditorInfoStickerMoonWaningCrescent => 'Ubywający sierp';

  @override
  String get videoEditorInfoStickerPlaceSearchHint =>
      'Szukaj miasta lub miejsca';

  @override
  String get videoEditorInfoStickerPlaceNoResults => 'Nie znaleziono miejsc';

  @override
  String get videoEditorInfoStickerPlaceSearchFailed =>
      'Nie udało się wyszukać miejsc. Spróbuj ponownie.';

  @override
  String get videoEditorInfoStickerPlacePrivacyNote =>
      'Do twojego filmu trafia tylko nazwa miejsca, nigdy twoja dokładna lokalizacja.';

  @override
  String get videoEditorInfoStickerLoading => 'Wczytywanie…';

  @override
  String get videoEditorInfoStickerLoadFailed =>
      'Nie udało się wczytać. Spróbuj ponownie.';

  @override
  String get videoEditorInfoStickerMetAttribution => 'Dane: MET Norway';

  @override
  String get videoEditorInfoStickerWeatherNow =>
      'Dla starszych filmów nie ma danych o pogodzie, więc to pogoda w tej chwili.';

  @override
  String get videoEditorInfoStickerWeatherSunny => 'Słonecznie';

  @override
  String get videoEditorInfoStickerWeatherClearNight => 'Bezchmurna noc';

  @override
  String get videoEditorInfoStickerWeatherPartlyCloudy =>
      'Częściowe zachmurzenie';

  @override
  String get videoEditorInfoStickerWeatherCloudy => 'Pochmurno';

  @override
  String get videoEditorInfoStickerWeatherFog => 'Mgła';

  @override
  String get videoEditorInfoStickerWeatherRain => 'Deszcz';

  @override
  String get videoEditorInfoStickerWeatherShowers => 'Przelotne opady';

  @override
  String get videoEditorInfoStickerWeatherSnow => 'Śnieg';

  @override
  String get videoEditorInfoStickerWeatherThunderstorm => 'Burza';

  @override
  String get videoEditorInfoStickerSunTimeZoneNote =>
      'Godziny są w strefie czasowej twojego telefonu.';

  @override
  String get videoEditorInfoStickerTemperatureLabel => 'Temperatura';

  @override
  String get videoEditorInfoStickerUnitLabel => 'Jednostka';

  @override
  String get videoEditorInfoStickerBatteryLevelLabel => 'Poziom baterii';

  @override
  String get videoEditorInfoStickerAdd => 'Dodaj naklejkę';

  @override
  String get videoEditorSelectFontSemanticLabel => 'Wybierz czcionkę';

  @override
  String get videoEditorFontUnknown => 'Nieznana';

  @override
  String get videoEditorSplitPlayheadOutsideClip =>
      'Aby podzielić, głowica odtwarzania musi znajdować się w wybranym klipie.';

  @override
  String get videoEditorTimelineTrimStartSemanticLabel => 'Przytnij początek';

  @override
  String get videoEditorTimelineTrimEndSemanticLabel => 'Przytnij koniec';

  @override
  String get videoEditorTimelineTrimClipHint =>
      'Przeciągnij uchwyty, aby dostosować długość klipu';

  @override
  String videoEditorTimelineDraggingClipSemanticLabel(int index) {
    return 'Przeciąganie klipu $index';
  }

  @override
  String videoEditorTimelineClipSemanticLabel(
    int index,
    int total,
    String duration,
  ) {
    return 'Klip $index z $total, $duration sekund';
  }

  @override
  String get videoEditorTimelineClipReorderHint =>
      'Przytrzymaj, aby zmienić kolejność';

  @override
  String get videoEditorTimelineClipMoveLeft => 'Przesuń w lewo';

  @override
  String get videoEditorTimelineClipMoveRight => 'Przesuń w prawo';

  @override
  String videoEditorTimelineClipSelectedSemanticLabel(int index, int total) {
    return 'Klip $index z $total, zaznaczony';
  }

  @override
  String videoEditorTimelineClipUnselectedSemanticLabel(int index, int total) {
    return 'Klip $index z $total, niezaznaczony';
  }

  @override
  String get videoEditorMultiSelectLabel => 'Zaznacz';

  @override
  String get videoEditorMultiSelectSemanticLabel => 'Zaznacz wiele klipów';

  @override
  String get videoEditorMultiSelectDoneSemanticLabel => 'Zakończ zaznaczanie';

  @override
  String videoEditorMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zaznaczono $count klipów',
      one: 'Zaznaczono 1 klip',
      zero: 'Nie zaznaczono klipów',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorLayerMultiSelectDoneSemanticLabel =>
      'Zakończ wybieranie rysunków';

  @override
  String get videoEditorDeleteSelectedDrawingsSemanticLabel =>
      'Usuń wybrane rysunki';

  @override
  String videoEditorLayerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Wybrano rysunki: $count',
      one: 'Wybrano 1 rysunek',
      zero: 'Nie wybrano rysunków',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorStickerMultiSelectDoneSemanticLabel =>
      'Zakończ wybieranie naklejek';

  @override
  String get videoEditorDeleteSelectedStickersSemanticLabel =>
      'Usuń wybrane naklejki';

  @override
  String videoEditorStickerMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Wybrano $count naklejki',
      many: 'Wybrano $count naklejek',
      few: 'Wybrano $count naklejki',
      one: 'Wybrano 1 naklejkę',
      zero: 'Nie wybrano naklejek',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorCombineStickerLayersSemanticLabel =>
      'Połącz wybrane naklejki w jedną warstwę';

  @override
  String get videoEditorCopyStyleLabel => 'Kopiuj styl';

  @override
  String get videoEditorPasteStyleLabel => 'Wklej styl';

  @override
  String get videoEditorCopyClipStyleSemanticLabel => 'Kopiuj styl tego klipu';

  @override
  String get videoEditorCopyLayerStyleSemanticLabel =>
      'Kopiuj styl tej warstwy';

  @override
  String get videoEditorPasteClipStyleSemanticLabel =>
      'Wklej skopiowany styl do tego klipu';

  @override
  String get videoEditorPasteLayerStyleSemanticLabel =>
      'Wklej skopiowany styl do tej warstwy';

  @override
  String get videoEditorPasteStyleSelectedClipsSemanticLabel =>
      'Wklej skopiowany styl do zaznaczonych klipów';

  @override
  String get videoEditorPasteStyleSelectedLayersSemanticLabel =>
      'Wklej skopiowany styl do wybranych warstw';

  @override
  String get videoEditorStyleCopied => 'Skopiowano styl';

  @override
  String videoEditorPasteStyleColorMaskFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Nie udało się wkleić maski koloru do $count klipu. Reszta stylu jest nałożona.',
      many:
          'Nie udało się wkleić maski koloru do $count klipów. Reszta stylu jest nałożona.',
      few:
          'Nie udało się wkleić maski koloru do $count klipów. Reszta stylu jest nałożona.',
      one:
          'Nie udało się wkleić maski koloru do $count klipu. Reszta stylu jest nałożona.',
    );
    return '$_temp0';
  }

  @override
  String videoEditorLayersMultiSelectCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Wybrano $count warstwy',
      many: 'Wybrano $count warstw',
      few: 'Wybrano $count warstwy',
      one: 'Wybrano $count warstwę',
      zero: 'Nie wybrano warstw',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorDeleteSelectedLayersSemanticLabel =>
      'Usuń wybrane warstwy';

  @override
  String get videoEditorLayersMultiSelectDoneSemanticLabel =>
      'Zakończ wybieranie warstw';

  @override
  String get videoEditorSelectMultipleLayersSemanticLabel =>
      'Wybierz wiele warstw';

  @override
  String videoEditorStickerGroupLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count naklejki',
      many: '$count naklejek',
      few: '$count naklejki',
      one: '1 naklejka',
    );
    return '$_temp0';
  }

  @override
  String get videoEditorMergeLabel => 'Scal';

  @override
  String get videoEditorMergeSelectedClipsSemanticLabel =>
      'Scal zaznaczone klipy';

  @override
  String get videoEditorDeleteSelectedClipsSemanticLabel =>
      'Usuń zaznaczone klipy';

  @override
  String get videoEditorDeleteSelectedFramesSemanticLabel =>
      'Usuń zaznaczone klatki';

  @override
  String get videoEditorReverseSelectedFramesSemanticLabel =>
      'Odwróć zaznaczone klatki';

  @override
  String get videoEditorDuplicateSelectedFramesSemanticLabel =>
      'Duplikuj zaznaczone klatki';

  @override
  String videoEditorStopMotionTooShortSnackbar(int seconds) {
    return 'Twój film musi trwać co najmniej ${seconds}s – dodaj jeszcze kilka klatek.';
  }

  @override
  String get videoEditorMergeProgressLabel => 'Chwila, scalamy Twoje klipy';

  @override
  String get videoEditorMergeFailed =>
      'Nie udało się scalić klipów. Spróbuj ponownie.';

  @override
  String get videoEditorLibraryImportProgressLabel =>
      'Chwila, zamieniamy Twoje zdjęcia w klip';

  @override
  String get videoEditorLibraryImportFailed =>
      'Nie udało się zamienić tych zdjęć w klip. Twoja oś czasu pozostaje bez zmian.';

  @override
  String get videoEditorLibraryImportStillsProgressLabel =>
      'Chwila, zamieniamy Twój klip w zdjęcia';

  @override
  String get videoEditorLibraryImportStillsFailed =>
      'Nie udało się zamienić tego klipu w zdjęcia. Twoja oś czasu pozostaje bez zmian.';

  @override
  String get videoEditorLibraryImportStillsMissing =>
      'Nie udało się znaleźć tych zdjęć. Twoja oś czasu pozostaje bez zmian.';

  @override
  String get videoEditorTimelineLongPressToDragHint =>
      'Przytrzymaj, aby przeciągnąć';

  @override
  String get videoEditorVideoTimelineSemanticLabel => 'Oś czasu wideo';

  @override
  String videoEditorTimelinePositionFormat(int minutes, String seconds) {
    return '$minutes min $seconds s';
  }

  @override
  String videoEditorColorSelectedSemanticLabel(String colorName) {
    return '$colorName, wybrany';
  }

  @override
  String get videoEditorCloseColorPickerSemanticLabel => 'Zamknij wybór koloru';

  @override
  String get videoEditorPickColorTitle => 'Wybierz kolor';

  @override
  String get videoEditorConfirmColorSemanticLabel => 'Potwierdź kolor';

  @override
  String get videoEditorEyedropperSemanticLabel => 'Wybierz kolor z filmu';

  @override
  String get videoEditorEyedropperHint =>
      'Dotknij i przeciągnij, aby wybrać kolor';

  @override
  String get videoEditorEyedropperCancelSemanticLabel =>
      'Przestań wybierać kolor';

  @override
  String get videoEditorHueSemanticLabel => 'Odcień';

  @override
  String get videoEditorLevelSemanticLabel => 'Poziom';

  @override
  String get videoEditorBrushSizeSemanticLabel => 'Rozmiar pędzla';

  @override
  String get videoEditorDrawFrameSettingsSemanticLabel => 'Ustawienia animacji';

  @override
  String get videoEditorDrawFrameSettingsTitle => 'Animacja';

  @override
  String get videoEditorDrawFrameModeLabel => 'Rysuj klatka po klatce';

  @override
  String get videoEditorDrawFrameModeDescription =>
      'Każdy rysunek widać przez chwilę, potem zastępuje go następny, jak w kineografie.';

  @override
  String get videoEditorDrawFrameLengthLabel => 'Długość klatki';

  @override
  String get videoEditorDrawFrameLengthToEnd => 'Do końca';

  @override
  String get videoEditorDrawOnionSkinLabel => 'Pokaż poprzednie klatki';

  @override
  String get videoEditorDrawOnionSkinOff => 'Wyłączone';

  @override
  String videoEditorDrawOptionSemanticLabel(String setting, String value) {
    return '$setting: $value';
  }

  @override
  String videoEditorDrawFrameIndicator(String current, String total) {
    return 'Klatka $current/$total';
  }

  @override
  String videoEditorDrawFrameIndicatorSemanticLabel(
    String current,
    String total,
  ) {
    return 'Klatka $current z $total';
  }

  @override
  String get videoEditorDrawPreviousFrameSemanticLabel => 'Poprzednia klatka';

  @override
  String get videoEditorDrawNextFrameSemanticLabel => 'Następna klatka';

  @override
  String get videoMetadataClosePostDetailsSemanticLabel =>
      'Zamknij szczegóły posta';

  @override
  String get videoMetadataDismissHelpDialogSemanticLabel =>
      'Zamknij okno pomocy';

  @override
  String get videoMetadataGotItButton => 'Rozumiem!';

  @override
  String get videoMetadataLimitReachedWarning =>
      'Osiągnięto limit 64 KB. Usuń część treści, aby kontynuować.';

  @override
  String get videoMetadataExpirationLabel => 'Wygaśnięcie';

  @override
  String get videoMetadataSelectExpirationSemanticLabel =>
      'Wybierz czas wygaśnięcia';

  @override
  String get videoMetadataScheduleLabel => 'Godzina publikacji';

  @override
  String get videoMetadataSelectScheduleSemanticLabel =>
      'Wybierz godzinę publikacji';

  @override
  String get videoMetadataScheduleNow => 'Teraz';

  @override
  String videoMetadataScheduleTonight(String time) {
    return 'Dziś o $time';
  }

  @override
  String videoMetadataScheduleTomorrowMorning(String time) {
    return 'Jutro o $time';
  }

  @override
  String get videoMetadataSchedulePickDateTime => 'Wybierz datę i godzinę';

  @override
  String get videoMetadataSchedulePickerTitle => 'Kiedy ma wyjść?';

  @override
  String videoMetadataScheduleTooSoon(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Zostaw co najmniej $minutes minuty.',
      many: 'Zostaw co najmniej $minutes minut.',
      few: 'Zostaw co najmniej $minutes minuty.',
      one: 'Zostaw co najmniej $minutes minutę.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataScheduleTooFar(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'To ponad $days dnia od teraz. Wybierz coś bliższego.',
      many: 'To ponad $days dni od teraz. Wybierz coś bliższego.',
      few: 'To ponad $days dni od teraz. Wybierz coś bliższego.',
      one: 'To ponad $days dzień od teraz. Wybierz coś bliższego.',
    );
    return '$_temp0';
  }

  @override
  String get videoMetadataScheduleButton => 'Zaplanuj';

  @override
  String videoMetadataScheduleVideoHint(String time) {
    return 'Planuje ten film na $time';
  }

  @override
  String get videoAudienceLabel => 'Odbiorcy';

  @override
  String get videoAudienceEveryone => 'Każda osoba';

  @override
  String get videoAudienceOnlyMe => 'Tylko ja';

  @override
  String get videoAudienceLocalHelp =>
      'Zapis tylko w szkicach na tym urządzeniu. Aby opublikować, wybierz „Każda osoba”.';

  @override
  String get videoAudiencePrivateHelp =>
      'Przesyła film, ale na Divine widzisz go tylko ty. Możesz go później upublicznić.';

  @override
  String get privateVideoUploaded =>
      'Twój film jest przesłany i widzisz go tylko ty. Na twoim profilu ma kłódkę.';

  @override
  String get privateVideoHideTitle => 'Ustawić ten film jako prywatny?';

  @override
  String get privateVideoHideMessage =>
      'Zniknie z feedów, wyszukiwania i twojego publicznego profilu na Divine. Polubienia, komentarze i pętle zostaną zachowane i wrócą, gdy znów ustawisz go jako publiczny. Kopie poza Divine albo zapisane przez innych mogą zostać w sieci.';

  @override
  String get privateVideoHideConfirm => 'Ustaw jako prywatny';

  @override
  String get privateVideoHidden =>
      'Teraz tylko ty widzisz ten film na Divine. Na twoim profilu ma ikonę kłódki.';

  @override
  String get privateVideoHiddenLinkWorks =>
      'Film jest już ukryty na Divine, ale plik nadal otwiera się przez bezpośredni link.';

  @override
  String get privateVideoFileOpenTitle => 'Plik filmu jest nadal dostępny';

  @override
  String get privateVideoFileOpenMessage =>
      'Post jest ukryty, ale plik nadal można odtworzyć przez bezpośredni link.';

  @override
  String get privateVideoNotFullyHiddenTitle =>
      'Ten film może nie być w pełni ukryty';

  @override
  String get privateVideoNotFullyHiddenMessage =>
      'Inni mogą nadal go widzieć lub otworzyć plik przez bezpośredni link. Jeśli ponowna próba nie pomoże, poczekaj kilka minut.';

  @override
  String get privateVideoChangeFailed =>
      'Nie udało się zmienić, kto widzi ten film. Spróbuj ponownie.';

  @override
  String get privateVideoLimitReached =>
      'Masz już maksymalną liczbę prywatnych filmów. Najpierw ustaw któryś jako publiczny.';

  @override
  String get privateVideoNotOnDivine =>
      'Divine nie ma tego filmu, więc nie można go ukryć. Jeśli został opublikowany przed chwilą, spróbuj ponownie za kilka minut.';

  @override
  String get privateVideoShowTitle => 'Ustawić ten film jako publiczny?';

  @override
  String get privateVideoShowMessage =>
      'Znów zobaczą go wszyscy, razem z polubieniami, komentarzami i pętlami. Może minąć do 10 minut, zanim pojawi się wszędzie.';

  @override
  String get privateVideoPostMessage =>
      'Zostanie teraz opublikowany i każdy będzie mógł go zobaczyć.';

  @override
  String get privateVideoShowConfirm => 'Ustaw jako publiczny';

  @override
  String get privateVideoPublicAgain =>
      'Twój film jest znów publiczny. Może minąć do 10 minut, zanim pojawi się wszędzie.';

  @override
  String get privateVideoNotice => 'Na Divine tylko ty widzisz ten film.';

  @override
  String get privateVideoNotFound =>
      'To nie jest jeden z twoich prywatnych filmów.';

  @override
  String get profilePrivateLabel => 'Prywatny';

  @override
  String get profilePrivateLoadFailed =>
      'Nie udało się wczytać twoich prywatnych filmów';

  @override
  String get videoMetadataTitleLabel => 'Tytuł';

  @override
  String get videoMetadataDescriptionLabel => 'Opis';

  @override
  String get videoMetadataTagsLabel => 'Tagi';

  @override
  String videoMetadataDeleteTagHint(String tag) {
    return 'Usuń tag $tag';
  }

  @override
  String get videoMetadataContentWarningLabel => 'Ostrzeżenie o treści';

  @override
  String get videoMetadataSelectContentWarningsSemanticLabel =>
      'Wybierz ostrzeżenia o treści';

  @override
  String get videoMetadataContentWarningSelectAllThatApply =>
      'Wybierz wszystko, co dotyczy Twojej treści';

  @override
  String get videoMetadataContentWarningRequiredByEffect =>
      'Zostaje włączone: twój film ma migający efekt';

  @override
  String get videoMetadataContentWarningRequiredByFlashing =>
      'Zostaje włączone: twój film szybko miga';

  @override
  String get videoMetadataContentWarningCheckingFlashing =>
      'Sprawdzanie filmu pod kątem migania…';

  @override
  String get videoMetadataContentWarningCheckFailed =>
      'Zostaje włączone: nie udało się sprawdzić twojego filmu pod kątem migania';

  @override
  String get videoMetadataFlashingNoticeTitle =>
      'Dodaliśmy ostrzeżenie o migających światłach';

  @override
  String get videoMetadataFlashingNoticeMessage =>
      'Twój film miga na tyle szybko, że może zaszkodzić osobom wrażliwym na migające światło.';

  @override
  String get videoMetadataAudioReuseSubtitle =>
      'Pozwól innym zapisać i ponownie użyć dźwięku z tego wideo.';

  @override
  String get videoMetadataVideoReuseTitle => 'Pozwól innym używać tego filmu';

  @override
  String get videoMetadataVideoReuseSubtitle =>
      'Mogą dodać go do swoich klipów i opublikować. Pojawisz się jako źródło.';

  @override
  String get videoMetadataVideoReuseSoundLicenseSubtitle =>
      'Licencja tego dźwięku nie pozwala na ponowne użycie.';

  @override
  String get publishAudioReuseDegradedWarning =>
      'Twój film jest opublikowany, ale dźwięk nie. Edytuj film, aby go udostępnić.';

  @override
  String get videoMetadataCollaboratorsLabel => 'Współtwórcy';

  @override
  String get videoMetadataAddCollaboratorSemanticLabel => 'Dodaj współtwórcę';

  @override
  String get videoMetadataMutualFollowersSearchText => 'Wzajemni obserwujący';

  @override
  String get videoMetadataInspiredByLabel => 'Zainspirowane przez';

  @override
  String get videoMetadataSetInspiredBySemanticLabel =>
      'Ustaw zainspirowane przez';

  @override
  String get videoMetadataCreatorCannotBeReferencedSnackbar =>
      'Nie można odwołać się do tego twórcy.';

  @override
  String get videoMetadataPostDetailsTitle => 'Szczegóły posta';

  @override
  String get videoMetadataSavedToLibrarySnackbar => 'Zapisano w bibliotece';

  @override
  String get videoMetadataFailedToSaveSnackbar => 'Nie udało się zapisać';

  @override
  String get videoMetadataGoToLibraryButton => 'Przejdź do biblioteki';

  @override
  String get videoMetadataSaveForLaterSemanticLabel =>
      'Przycisk zapisz na później';

  @override
  String get videoMetadataSavingVideoHint => 'Zapisywanie wideo...';

  @override
  String videoMetadataSaveToDraftsHint(String destination) {
    return 'Zapisz wideo w wersjach roboczych i $destination';
  }

  @override
  String videoMetadataSaveToDraftsWithoutGalleryHint(String destination) {
    return 'Zapisz film w wersjach roboczych. Nie ma jeszcze wyrenderowanego filmu, więc kopia nie trafi do $destination.';
  }

  @override
  String get videoMetadataSaveForLaterButton => 'Zapisz na później';

  @override
  String get videoMetadataPostSemanticLabel => 'Przycisk opublikuj';

  @override
  String get videoMetadataPublishVideoHint => 'Opublikuj wideo w feedzie';

  @override
  String get videoMetadataPostingVideoHint => 'Przygotowujemy Twój film';

  @override
  String get videoMetadataShareReplyToFeedTitle =>
      'Udostępnij też w moim feedzie';

  @override
  String get videoMetadataShareReplyToFeedSubtitle =>
      'Wyłączenie sprawia, że ten film zostaje tylko w wątku komentarzy.';

  @override
  String get videoMetadataFormNotReadyHint => 'Wypełnij formularz, aby włączyć';

  @override
  String get videoMetadataPostButton => 'Opublikuj';

  @override
  String get videoMetadataOpenPreviewSemanticLabel =>
      'Otwórz ekran podglądu posta';

  @override
  String get videoMetadataShareTitle => 'Udostępnij';

  @override
  String get videoMetadataVideoDetailsSubtitle => 'Szczegóły wideo';

  @override
  String get videoMetadataClassicDoneButton => 'Gotowe';

  @override
  String get videoMetadataPlayPreviewSemanticLabel => 'Odtwórz podgląd';

  @override
  String get videoMetadataPausePreviewSemanticLabel => 'Wstrzymaj podgląd';

  @override
  String get videoMetadataClosePreviewSemanticLabel => 'Zamknij podgląd wideo';

  @override
  String get videoMetadataRemoveSemanticLabel => 'Usuń';

  @override
  String get fullscreenFeedRemovedMessage => 'Film usunięty';

  @override
  String get fullscreenFeedEmptyMessage => 'Nie ma tu już nic do odtworzenia';

  @override
  String get settingsBadgesTitle => 'Odznaki';

  @override
  String get settingsBadgesSubtitle =>
      'Akceptuj nagrody i sprawdzaj status wydanych odznak.';

  @override
  String get badgesTitle => 'Odznaki';

  @override
  String get badgeSubscriptionsPublicNotice =>
      'Your badge subscriptions are public.';

  @override
  String get badgeSubscribeAction => 'Obserwuj społeczność';

  @override
  String get badgeSubscribedAction => 'Obserwujesz społeczność';

  @override
  String get badgeAcceptedHoldersTitle => 'Osoby w tej społeczności';

  @override
  String get badgeSubscriptionLoadError =>
      'Nie udało się wczytać twoich subskrypcji odznak. Spróbuj ponownie.';

  @override
  String get badgesLoadError => 'Nie udało się wczytać odznak';

  @override
  String get badgesUpdateError => 'Nie udało się zaktualizować odznaki';

  @override
  String get badgesAwardedEmptyTitle => 'Jeszcze brak odznak';

  @override
  String get badgesAwardedEmptySubtitle =>
      'Gdy ktoś przyzna ci odznakę Nostr, wyląduje tutaj.';

  @override
  String get badgesStatusAccepted => 'Zaakceptowano';

  @override
  String get badgesStatusNotAccepted => 'Niezaakceptowano';

  @override
  String get badgesActionRemove => 'Usuń';

  @override
  String get badgesActionAccept => 'Akceptuj';

  @override
  String get badgesActionReject => 'Odrzuć';

  @override
  String get badgesIssuedEmptyTitle => 'Jeszcze brak wydanych odznak';

  @override
  String get badgesIssuedEmptySubtitle =>
      'Odznaki, które wydasz, pokażą tutaj status akceptacji.';

  @override
  String get badgesIssuedNoRecipients =>
      'Nie znaleziono odbiorców tej nagrody.';

  @override
  String get badgesRecipientAcceptedStatus => 'Zaakceptowane przez odbiorcę';

  @override
  String get badgesRecipientWaitingStatus => 'Oczekiwanie na odbiorcę';

  @override
  String badgesHiddenSectionTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ukryte ($count)',
      one: 'Ukryta (1)',
    );
    return '$_temp0';
  }

  @override
  String get badgesActionRestore => 'Przywróć';

  @override
  String get badgesHiddenSnackbar => 'Odznaka ukryta';

  @override
  String get badgesHiddenSnackbarUndo => 'Cofnij';

  @override
  String get badgesTabAwarded => 'Otrzymane';

  @override
  String get badgesTabCreated => 'Utworzone';

  @override
  String get badgesTabIssued => 'Przyznane';

  @override
  String get badgesCreateAction => 'Nowa odznaka';

  @override
  String get badgesCreatedEmptyTitle => 'Nie masz jeszcze odznak';

  @override
  String get badgesCreatedEmptySubtitle =>
      'Zrób jedną i daj komuś, kto na nią zasłużył.';

  @override
  String badgesCreatedAwardSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Przyznana $count osobom',
      one: 'Przyznana 1 osobie',
      zero: 'Jeszcze nieprzyznana',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorCreateTitle => 'Nowa odznaka';

  @override
  String get badgeEditorEditTitle => 'Edytuj odznakę';

  @override
  String get badgeEditorNameLabel => 'Nazwa';

  @override
  String get badgeEditorNameHint => 'Kradnie scenę';

  @override
  String get badgeEditorIdentifierLabel => 'Identyfikator';

  @override
  String get badgeEditorIdentifierHelp =>
      'To część adresu odznaki, więc po jej utworzeniu już się nie zmienia.';

  @override
  String get badgeEditorIdentifierTaken =>
      'Masz już odznakę z tym identyfikatorem. Edytuj tamtą — opublikowanie tutaj by ją zastąpiło.';

  @override
  String get badgeEditorIdentifierRequired =>
      'Każda odznaka potrzebuje identyfikatora — wpisz go, jeśli nazwa go nie uzupełniła.';

  @override
  String get badgeEditorDescriptionLabel => 'Opis';

  @override
  String get badgeEditorDescriptionHint =>
      'Dla kogoś, kto kradnie scenę jedną pętlą.';

  @override
  String get badgeEditorArtworkLabel => 'Grafika';

  @override
  String get badgeEditorArtworkAdd => 'Dodaj grafikę';

  @override
  String get badgeEditorArtworkReplace => 'Zamień';

  @override
  String get badgeEditorArtworkError => 'Nie udało się wysłać tego obrazu';

  @override
  String get badgeEditorArtworkRequired => 'Każda odznaka potrzebuje grafiki.';

  @override
  String get badgeEditorArtworkRemove => 'Usuń grafikę';

  @override
  String get badgeEditorArtworkSheetTitle => 'Grafika odznaki';

  @override
  String get badgeDetailDeleteAction => 'Usuń odznakę';

  @override
  String get badgeDetailDeleteTitle => 'Usunąć tę odznakę?';

  @override
  String get badgeDetailDeleteBody =>
      'To prosi przekaźniki o usunięcie odznaki i wszystkich przyznań, których dokonałeś. Przekaźniki mogą odmówić, a kto przypiął ją do profilu, zachowa ją do czasu, aż sam ją usunie.';

  @override
  String get badgeDetailDeleteConfirm => 'Usuń';

  @override
  String get badgeEditorSaveAction => 'Opublikuj odznakę';

  @override
  String get badgeEditorSaveError => 'Nie udało się opublikować odznaki';

  @override
  String badgeEditorRelaysUnanswered(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Brak odpowiedzi od $relays, więc publikacja mogłaby nadpisać odznakę, której nie widzimy. Nic nie zostało opublikowane. Spróbuj ponownie albo usuń te przekaźniki.',
      many:
          'Brak odpowiedzi od $relays, więc publikacja mogłaby nadpisać odznakę, której nie widzimy. Nic nie zostało opublikowane. Spróbuj ponownie albo usuń te przekaźniki.',
      few:
          'Brak odpowiedzi od $relays, więc publikacja mogłaby nadpisać odznakę, której nie widzimy. Nic nie zostało opublikowane. Spróbuj ponownie albo usuń te przekaźniki.',
      one:
          'Brak odpowiedzi od $relays, więc publikacja mogłaby nadpisać odznakę, której nie widzimy. Nic nie zostało opublikowane. Spróbuj ponownie albo usuń ten przekaźnik.',
    );
    return '$_temp0';
  }

  @override
  String get badgeEditorDivineRelayUnanswered =>
      'Przekaźnik Divine nie odpowiedział, więc publikacja mogłaby nadpisać odznakę, której nie widzimy. Nic nie zostało opublikowane. Spróbuj za chwilę.';

  @override
  String get badgeEditorRelaysUnreachable =>
      'Nie udało się połączyć z żadnym z twoich przekaźników, więc nic nie zostało opublikowane. Sprawdź połączenie i spróbuj ponownie.';

  @override
  String get badgeEditorDefinitionMissing =>
      'Tej odznaki nie ma już na twoich przekaźnikach, więc nie ma czego aktualizować. Mogła zostać usunięta w innej aplikacji.';

  @override
  String get relaysManageAction => 'Zarządzaj przekaźnikami';

  @override
  String relaysUnansweredNothingChanged(int count, String relays) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Brak odpowiedzi od $relays, więc nic nie zmieniono. Spróbuj ponownie albo usuń te przekaźniki.',
      many:
          'Brak odpowiedzi od $relays, więc nic nie zmieniono. Spróbuj ponownie albo usuń te przekaźniki.',
      few:
          'Brak odpowiedzi od $relays, więc nic nie zmieniono. Spróbuj ponownie albo usuń te przekaźniki.',
      one:
          'Brak odpowiedzi od $relays, więc nic nie zmieniono. Spróbuj ponownie albo usuń ten przekaźnik.',
    );
    return '$_temp0';
  }

  @override
  String get divineRelayUnansweredNothingChanged =>
      'Przekaźnik Divine nie odpowiedział, więc nic nie zmieniono. Spróbuj za chwilę.';

  @override
  String get relaysUnreachableNothingChanged =>
      'Nie udało się połączyć z żadnym z twoich przekaźników, więc nic nie zmieniono. Sprawdź połączenie i spróbuj ponownie.';

  @override
  String get badgeEditorLoadError => 'Nie udało się wczytać tej odznaki';

  @override
  String get badgeDetailTitle => 'Odznaka';

  @override
  String get badgeDetailMadeBy => 'Autor';

  @override
  String get badgeDetailWatchSeriesAction =>
      'Obejrzyj serię najlepszych momentów';

  @override
  String get badgeDetailRecipientsTitle => 'Przyznana';

  @override
  String get badgeDetailNoRecipients => 'Nikt jej jeszcze nie ma.';

  @override
  String get badgeDetailAwardAction => 'Przyznaj tę odznakę';

  @override
  String get badgeDetailEditAction => 'Edytuj odznakę';

  @override
  String get badgeDetailShareAction => 'Udostępnij';

  @override
  String badgeDetailShareMessage(String link) {
    return 'Zobacz tę odznakę na Divine: $link';
  }

  @override
  String get badgeDetailRevokeAction => 'Odbierz odznakę';

  @override
  String get badgeDetailRevokeTitle => 'Odebrać tę odznakę?';

  @override
  String get badgeDetailRevokeBody =>
      'To prosi przekaźniki o usunięcie przyznania, którego dokonałeś tej osobie. Przekaźniki mogą odmówić, a jeśli odznaka jest już przypięta, zostaje na profilu, dopóki sama jej nie usunie. Tak czy inaczej, nikt jej o tym nie powiadomi.';

  @override
  String get badgeDetailRevokeSelfBody =>
      'To prosi przekaźniki o usunięcie przyznania, którego dokonałeś sobie, i zdejmuje odznakę z twojego profilu. Jeśli przekaźniki odmówią usunięcia, nic się nie zmieni.';

  @override
  String get badgeDetailRevokeConfirm => 'Odbierz';

  @override
  String get badgeDetailRevokeSuccess => 'Odznaka odebrana';

  @override
  String get badgeDetailBlockClaimantsAction => 'Zablokuj osoby z tą odznaką';

  @override
  String get badgeDetailBlockClaimantsTitle => 'Zablokuj osoby z tą odznaką';

  @override
  String get badgeDetailBlockClaimantsLoadError =>
      'Nie udało się wczytać osób z tą odznaką';

  @override
  String get badgeDetailBlockClaimantsEmptyTitle =>
      'Nikt teraz nie ma tej odznaki';

  @override
  String get badgeDetailBlockClaimantsEmptyBody =>
      'Nie znaleźliśmy teraz nikogo do zablokowania.';

  @override
  String badgeDetailBlockClaimantsHeading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zablokować $count konta?',
      many: 'Zablokować $count kont?',
      few: 'Zablokować $count konta?',
      one: 'Zablokować 1 konto?',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'To zablokuje $count konta, które mają teraz tę odznakę. Ich posty nie będą pojawiać się w twoich kanałach i nie zostaną powiadomione.',
      many:
          'To zablokuje $count kont, które mają teraz tę odznakę. Ich posty nie będą pojawiać się w twoich kanałach i nie zostaną powiadomione.',
      few:
          'To zablokuje $count konta, które mają teraz tę odznakę. Ich posty nie będą pojawiać się w twoich kanałach i nie zostaną powiadomione.',
      one: 'To zablokuje konto, które ma teraz tę odznakę. Jego posty nie będą pojawiać się w twoich kanałach i nie zostanie powiadomione.',
    );
    return '$_temp0';
  }

  @override
  String badgeDetailBlockClaimantsConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zablokuj $count konta',
      many: 'Zablokuj $count kont',
      few: 'Zablokuj $count konta',
      one: 'Zablokuj 1 konto',
    );
    return '$_temp0';
  }

  @override
  String get badgeAutoBlockTitle => 'Blokuj przyszłych posiadaczy';

  @override
  String get badgeAutoBlockHelp =>
      'To urządzenie sprawdza po Twoim powrocie, kto przyjął odznakę. Blokady są synchronizowane między urządzeniami. Wyłączenie tej opcji w sekcji Bezpieczeństwo zachowuje istniejące blokady.';

  @override
  String get badgeAutoBlockEnabled =>
      'Automatyczne blokowanie jest włączone dla tej odznaki.';

  @override
  String get badgeDetailBlockClaimantsSuccess =>
      'Zablokowano osoby z tą odznaką';

  @override
  String get badgeDetailBlockClaimantsFailure =>
      'Nie udało się zablokować osób z tą odznaką';

  @override
  String get badgeDetailLoadError => 'Nie udało się wczytać tej odznaki';

  @override
  String get badgeDetailMissing =>
      'Nie znaleźliśmy tej odznaki na żadnym przekaźniku.';

  @override
  String get badgeDetailActionError => 'To się nie udało';

  @override
  String get badgeAwardTitle => 'Przyznaj odznakę';

  @override
  String get badgeAwardPickAction => 'Wybierz osoby';

  @override
  String get badgeAwardManualLabel => 'Albo wklej klucze';

  @override
  String get badgeAwardManualHint => 'npub1…, npub1…';

  @override
  String get badgeAwardEmptyHint => 'Wybierz przynajmniej jedną osobę.';

  @override
  String badgeAwardSubmitAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Przyznaj $count osobom',
      one: 'Przyznaj 1 osobie',
      zero: 'Przyznaj odznakę',
    );
    return '$_temp0';
  }

  @override
  String get badgeAwardToProfileAction => 'Przyznaj';

  @override
  String get badgeAwardToProfileAwarded => 'Przyznano';

  @override
  String get badgeAwardToProfileSuccess => 'Odznaka przyznana';

  @override
  String get profileBadgeAwardedBy => 'Przyznana przez';

  @override
  String get profileBadgeRecipients => 'Odbiorcy';

  @override
  String profileBadgeMoreRecipients(int count) {
    return '+$count więcej';
  }

  @override
  String profileBadgeSemanticLabel(String name) {
    return 'Odznaka $name';
  }

  @override
  String get profileBadgeFallbackSemanticLabel => 'Odznaka';

  @override
  String get profileBadgeFooterBody =>
      'Odznaki to małe wyróżnienia, które każdy może stworzyć w Nostr. Podaruj jedną przyjacielowi, twórcy albo komuś, kto umilił ci dzień.';

  @override
  String get profileBadgeFooterLink => 'Zrób własną odznakę';

  @override
  String get minorAccountReviewWelcomePageTitle => 'Przewodnik dla rodzin';

  @override
  String get minorAccountReviewWelcomeTitle =>
      'Nie masz jeszcze 16 lat? W porządku.';

  @override
  String get minorAccountReviewFamilyGuideBody =>
      'You need to be 16 or older to have your own Divine account. A parent or guardian can hold their own account and use it with your family.\n\nWhen you turn 16, you\'re welcome to make your own.';

  @override
  String get minorAccountReviewModerationTitle =>
      'Potrzebujemy jeszcze jednego kroku';

  @override
  String get minorAccountReviewModerationBody =>
      'Poproszono nas o dokładniejsze przyjrzenie się temu kontu, bo może należeć do osoby poniżej 16 lat. Ten proces zachowuje kolejne kroki prywatnie i pokazuje ścieżkę właściwą dla twojego wieku.';

  @override
  String get minorAccountReviewRulesTitle =>
      'Zasady nie wszędzie są takie same';

  @override
  String get minorAccountReviewRulesBody =>
      'Różne kraje i regiony inaczej podchodzą do korzystania z mediów społecznościowych przez nastolatków. Dlatego prosimy rodziny, żeby zwolniły, sprawdziły fakty i wspólnie wybrały kolejny krok.';

  @override
  String get minorAccountReviewApproachTitle => 'Jak patrzy na to Divine';

  @override
  String get minorAccountReviewApproachBody =>
      'Uważamy, że zdrowe nawyki technologiczne biorą się z zatrzymania się, refleksji i kierowania uwagi na lepsze rzeczy, a nie ze śledzenia dzieci czy robienia z rodziców strażników. Badania też to potwierdzają.';

  @override
  String get minorAccountReviewLearnMoreTitle => 'Więcej dla rodzin';

  @override
  String get minorAccountReviewKidsPolicyCta =>
      'Przeczytaj politykę Divine dotyczącą dzieci';

  @override
  String get minorAccountReviewFamilyResourcesBody =>
      'Zajrzyj do przewodnika Divine dla rodzin po praktyczne wskazówki, narzędzia do rozmowy i materiały pomagające nastolatkom bezpieczniej korzystać z mediów społecznościowych.';

  @override
  String get minorAccountReviewFamilyResourcesCta =>
      'Pobierz przewodniki i wskazówki dla rodzin';

  @override
  String get minorAccountReviewFooter =>
      'Jeśli masz 16 lat lub więcej i trafiłeś(-aś) tu przez pomyłkę, skontaktuj się ze wsparciem Divine, żeby sprawdził to prawdziwy człowiek.';

  @override
  String get minorAccountReviewTitle => 'Weryfikacja konta';

  @override
  String get minorAccountReviewCheckingStatusTitle =>
      'Sprawdzanie stanu konta...';

  @override
  String get minorAccountReviewCheckingStatusBody =>
      'Poczekaj, aż potwierdzimy bieżący stan weryfikacji tego konta.';

  @override
  String get minorAccountReviewDefaultTitle => 'Wymagana weryfikacja konta';

  @override
  String get minorAccountReviewDefaultBody =>
      'Musimy sprawdzić to konto, zanim będzie mogło normalnie korzystać z Divine.';

  @override
  String minorAccountReviewCaseId(String caseId) {
    return 'Numer sprawy: $caseId';
  }

  @override
  String get minorAccountReviewCaseIdShortLabel => 'Numer sprawy';

  @override
  String get minorAccountReviewRestrictionsTitle => 'Co jest teraz ograniczone';

  @override
  String get minorAccountReviewRestrictionPosting =>
      'Publikowanie jest wstrzymane';

  @override
  String get minorAccountReviewRestrictionEngagement =>
      'Komentarze, polubienia, udostępnienia i obserwacje są wstrzymane';

  @override
  String get minorAccountReviewRestrictionMessaging =>
      'Rozpoczynanie i odpowiadanie na zwykłe wiadomości jest wstrzymane';

  @override
  String get minorAccountReviewRestrictionSupport =>
      'Wsparcie i twoja wiadomość od moderacji pozostają dostępne';

  @override
  String get minorAccountReviewContentTitle => 'What happens to your videos';

  @override
  String get minorAccountReviewContentBody =>
      'Your videos are hidden while this review is open. If your account is cleared, they come back. If the review closes without a response, your account is closed and your videos are deleted.';

  @override
  String get minorAccountReviewContentReviewBody =>
      'We\'ve hidden your videos while this review is open. If your account is cleared, they come back.';

  @override
  String get minorAccountReviewResponseClockRunningTitle => 'Time to respond';

  @override
  String minorAccountReviewResponseClockRunningDays(int days, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0 left to respond. Deadline: $date.';
  }

  @override
  String minorAccountReviewResponseClockRunningHours(int hours, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours hours',
      one: '1 hour',
    );
    return '$_temp0 left to respond. Deadline: $date.';
  }

  @override
  String get minorAccountReviewResponseClockPausedTitle =>
      'Response clock paused';

  @override
  String minorAccountReviewResponseClockPausedBody(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return 'The response clock is paused. About $_temp0 will remain when it restarts.';
  }

  @override
  String get minorAccountReviewResponseClockExpiredTitle =>
      'Response deadline passed';

  @override
  String get minorAccountReviewResponseClockExpiredBody =>
      'The response deadline has passed. Contact support if you need help.';

  @override
  String get minorAccountReviewResponseClockUnavailableTitle =>
      'Deadline unavailable';

  @override
  String get minorAccountReviewResponseClockUnavailableBody =>
      'We can\'t show your response deadline right now. Contact support if you need help.';

  @override
  String get minorAccountReviewAppealUnder13Body =>
      'Your parent or guardian can email support and tell us what happened. We may take another look, but we can’t promise the decision will change.';

  @override
  String get minorAccountReviewOpenModerationMessage =>
      'Otwórz wiadomość od moderacji';

  @override
  String get minorAccountReviewOpenReviewPage => 'Otwórz stronę weryfikacji';

  @override
  String get minorAccountReviewCheckAgain => 'Sprawdź ponownie';

  @override
  String get minorAccountReviewLogOut => 'Wyloguj się';

  @override
  String get minorAccountReviewNextStepTitle => 'Następny krok';

  @override
  String get minorAccountReviewNextStepBody =>
      'Otwórz centrum pomocy lub wiadomość od moderacji, jeśli potrzebujesz pomocy przy tej weryfikacji.';

  @override
  String get minorAccountReviewInProgressTitle => 'Weryfikacja w toku';

  @override
  String get minorAccountReviewInProgressBody =>
      'Na razie mamy to, czego potrzebujemy. Nasz zespół sprawdza tę sprawę, zanim przywróci normalny dostęp do konta.';

  @override
  String get minorAccountReviewFollowUpTitle =>
      'Our team is reviewing this account';

  @override
  String get minorAccountReviewFollowUpBody =>
      'This account stays restricted while our team reviews it. We haven\'t closed it or deleted your videos. Use Check Again to see the latest.';

  @override
  String get minorAccountReviewSupportReviewBody =>
      'Contact Divine support so our team can review this account.';

  @override
  String get minorAccountReviewUnder13Title => 'Konta osób poniżej 13 lat';

  @override
  String minorAccountReviewUnder13Body(String supportEmail) {
    return 'Jeśli to konto należy do osoby poniżej 13 lat, rodzic lub opiekun musi napisać na $supportEmail i podać numer sprawy.';
  }

  @override
  String get minorAccountReviewUnder13PublicTitle =>
      'Nie możemy jeszcze dać ci konta';

  @override
  String get minorAccountReviewUnder13PublicBody =>
      'Divine nie jest tworzone dla dzieci poniżej 13 lat, a przepisy o mediach społecznościowych na świecie wiążą nam ręce.\n\nWiele rzeczy w internecie popycha cię do kłamstwa, żeby dostać to, czego chcesz, i tego nie znosimy. To zła lekcja na życie i nie będziemy cię jej tu uczyć.';

  @override
  String get minorAccountReviewUnder13FamilyTitle =>
      'Co zamiast tego może zrobić twoja rodzina';

  @override
  String get minorAccountReviewUnder13FamilyBody =>
      'Rodzic lub opiekun może prowadzić konto i publikować, a ty spokojnie możesz występować z nimi w filmach. Chcemy, żeby rodziny korzystały z Divine tak, jak im pasuje.';

  @override
  String get minorAccountReviewUnder13ComeBackTitle => 'Gdy skończysz 13 lat';

  @override
  String get minorAccountReviewUnder13ComeBackBody =>
      'W zależności od przepisów w twoim kraju możesz wtedy wrócić i poprosić o własne konto. Jeśli będziesz mieć od 13 do 15 lat, potrzebna będzie zgoda rodzica lub opiekuna.';

  @override
  String get minorAccountReviewUnder13HonestyTitle =>
      'Dlaczego nie powiemy ci po prostu „kliknij wstecz”';

  @override
  String get minorAccountReviewUnder13HonestyBody =>
      'Duża część internetu jest tak ustawiona, by nagradzać ludzi za mówienie tego, co pozwoli im przejść przez bramkę. Nie uważamy, że to dobre. Tak, mógłbyś wrócić i powiedzieć, że jesteś starszy, niż jesteś, ale to nie byłoby uczciwe, a my nie zamierzamy uczyć cię kłamania, żeby dostać to, czego chcesz.';

  @override
  String get minorAccountReviewUnder13LegalBody =>
      'Staramy się pomóc młodym ludziom korzystać z Divine w sposób zdrowy i pozytywny dla nich i osób wokół nich. Musimy też przestrzegać praw, które są różne w różnych miejscach. Więc jeśli masz mniej niż 13 lat, odpowiedź jest taka, że dzisiaj nie możesz mieć własnego konta.';

  @override
  String get minorAccountReviewParentSupportInstructions =>
      'Instrukcje wsparcia dla rodziców';

  @override
  String get minorAccountReviewErrorTitle =>
      'Nie udało nam się wczytać stanu weryfikacji twojego konta.';

  @override
  String get minorAccountReviewErrorBody => 'Spróbuj ponownie za chwilę.';

  @override
  String get minorAccountReviewTryAgain => 'Spróbuj ponownie';

  @override
  String get minorAccountReviewBackToReview => 'Wróć do weryfikacji konta';

  @override
  String get minorAccountReviewUnder13SupportTitle => 'Wsparcie dla rodziców';

  @override
  String get minorAccountReviewUnder13Heading =>
      'Rodzic lub opiekun musi skontaktować się z Divine';

  @override
  String get minorAccountReviewUnder13SupportBody =>
      'W przypadku kont prawdopodobnie należących do osób poniżej 13 lat kolejnym krokiem jest kontakt e-mailowy od rodzica lub opiekuna.';

  @override
  String get minorAccountReviewSupportEmailLabel => 'E-mail wsparcia';

  @override
  String get minorAccountReviewCopySupportEmail => 'Skopiuj e-mail wsparcia';

  @override
  String get minorAccountReviewSupportEmailCopied =>
      'Skopiowano e-mail wsparcia';

  @override
  String get minorAccountReviewCopyCaseId => 'Skopiuj numer sprawy';

  @override
  String get minorAccountReviewCaseIdCopied => 'Skopiowano numer sprawy';

  @override
  String get minorAccountReviewUnavailable => 'Niedostępne';

  @override
  String get minorAccountReviewUnder13Instructions =>
      'Poproś rodzica lub opiekuna, żeby podał numer sprawy i wyjaśnił, że kontaktuje się z Divine w sprawie tej weryfikacji konta.';

  @override
  String minorAccountReviewUnder13EmailSubject(String caseId) {
    return 'Weryfikacja konta osoby poniżej 13 lat, sprawa $caseId';
  }

  @override
  String minorAccountReviewUnder13EmailBody(String caseId) {
    return 'Dzień dobry, wsparcie Divine,\n\njestem rodzicem lub opiekunem dziecka poniżej 13 lat i piszę w sprawie weryfikacji konta $caseId.\n\nDziękuję.';
  }

  @override
  String get devOptionsMinorReviewSimulationTitle =>
      'Symulacja weryfikacji konta osoby niepełnoletniej';

  @override
  String get devOptionsMinorReviewCurrentStateLabel => 'Bieżący stan';

  @override
  String devOptionsMinorReviewStateRestricted(String state) {
    return 'Ograniczone ($state)';
  }

  @override
  String get devOptionsMinorReviewStateActive => 'Aktywne';

  @override
  String get devOptionsMinorReviewStateLoading => 'Wczytywanie...';

  @override
  String get devOptionsMinorReviewStateError => 'Błąd wczytywania stanu';

  @override
  String get devOptionsMinorReviewClearTitle => 'Wyczyść nadpisanie symulacji';

  @override
  String get devOptionsMinorReviewClearSubtitle =>
      'Znów używaj backendu lub domyślnego stanu aktywnego';

  @override
  String get devOptionsMinorReviewTeenTitle =>
      'Symuluj sprawę weryfikacji 13–15';

  @override
  String get devOptionsMinorReviewTeenSubtitle =>
      'Ograniczone konto ze ścieżką kontaktu z rodzicem';

  @override
  String get devOptionsMinorReviewUnder13Title =>
      'Symuluj sprawę wsparcia poniżej 13 lat';

  @override
  String get devOptionsMinorReviewUnder13Subtitle =>
      'Ograniczone konto z instrukcjami tylko przez e-mail rodzica';

  @override
  String get devOptionsMinorReviewClearedToast =>
      'Wyczyszczono symulację weryfikacji konta osoby niepełnoletniej';

  @override
  String get devOptionsMinorReviewUnder13EnabledToast =>
      'Włączono symulowaną sprawę wsparcia poniżej 13 lat';

  @override
  String get devOptionsAgeReviewClosureTitle => 'Simulate age-review closure';

  @override
  String get devOptionsAgeReviewClosureSubtitle =>
      'Banned account closed by age review, as seen on Account status';

  @override
  String get devOptionsAgeReviewClosureEnabledToast =>
      'Simulated age-review closure enabled';

  @override
  String get devOptionsMinorReviewResponseClockTitle => 'Response clock';

  @override
  String get devOptionsMinorReviewResponseClockRunning => 'Running';

  @override
  String get devOptionsMinorReviewResponseClockPaused => 'Paused';

  @override
  String get devOptionsMinorReviewResponseClockExpired => 'Expired';

  @override
  String get devOptionsMinorReviewResponseClockNotApplicable =>
      'Not applicable';

  @override
  String get devOptionsMinorReviewResponseClockMalformed => 'Malformed payload';

  @override
  String get devOptionsMinorReviewResponseClockRunningToast =>
      'Simulated running response clock';

  @override
  String get devOptionsMinorReviewResponseClockPausedToast =>
      'Simulated paused response clock';

  @override
  String get devOptionsMinorReviewResponseClockExpiredToast =>
      'Simulated expired response clock';

  @override
  String get devOptionsMinorReviewResponseClockNotApplicableToast =>
      'Simulated not-applicable response clock';

  @override
  String get devOptionsMinorReviewResponseClockMalformedToast =>
      'Simulated malformed response clock';

  @override
  String get devOptionsProtectedMinorSimulationTitle =>
      'Symulacja chronionej osoby niepełnoletniej';

  @override
  String get devOptionsProtectedMinorCurrentStateLabel => 'Bieżący stan';

  @override
  String get devOptionsProtectedMinorStateProtected =>
      'Chroniona osoba niepełnoletnia (13–15)';

  @override
  String get devOptionsProtectedMinorStateNotProtected => 'Niechronione';

  @override
  String get devOptionsProtectedMinorStateLoading => 'Wczytywanie…';

  @override
  String get devOptionsProtectedMinorStateError => 'Błąd odczytu stanu';

  @override
  String get devOptionsProtectedMinorOverrideNone =>
      'Bez nadpisania (rzeczywisty stan konta)';

  @override
  String get devOptionsProtectedMinorOverrideProtected =>
      'Nadpisanie: wymuszona ochrona';

  @override
  String get devOptionsProtectedMinorOverrideNotProtected =>
      'Nadpisanie: wymuszony brak ochrony';

  @override
  String get devOptionsProtectedMinorSimulateTitle =>
      'Symuluj chronioną osobę niepełnoletnią (13–15)';

  @override
  String get devOptionsProtectedMinorSimulateSubtitle =>
      'Wymuś stan chronionej osoby niepełnoletniej, aby przetestować zabezpieczenia #175/#176';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorTitle =>
      'Symuluj osobę pełnoletnią';

  @override
  String get devOptionsProtectedMinorSimulateNonMinorSubtitle =>
      'Wymuś brak ochrony (wyraźne „nie”, co różni się od braku nadpisania)';

  @override
  String get devOptionsProtectedMinorClearTitle => 'Wyczyść nadpisanie';

  @override
  String get devOptionsProtectedMinorClearSubtitle =>
      'Wróć do rzeczywistego stanu konta z Keycast';

  @override
  String get devOptionsProtectedMinorEnabledToast =>
      'Wymuszono stan chronionej osoby niepełnoletniej';

  @override
  String get devOptionsProtectedMinorNonMinorToast =>
      'Wyłączono stan chronionej osoby niepełnoletniej';

  @override
  String get devOptionsProtectedMinorClearedToast =>
      'Wyczyszczono nadpisanie chronionej osoby niepełnoletniej';

  @override
  String get devOptionsConfirmationAccessTitle => 'Divine Confirmation access';

  @override
  String get devOptionsConfirmationAccessReal => 'Real answer';

  @override
  String get devOptionsConfirmationAccessHas => 'Has Confirmation';

  @override
  String get devOptionsConfirmationAccessHasNot => 'Doesn\'t have Confirmation';

  @override
  String get devOptionsConfirmationAccessUnknown => 'Couldn\'t check';

  @override
  String get devOptionsConfirmationRequirementSimulatedTitle =>
      'Act as if Confirmation is required';

  @override
  String get devOptionsConfirmationRequirementSimulatedSubtitle =>
      'Treats signing in as needing Confirmation even when the verifier doesn\'t. Needs the Confirmation Sign-in flag; choose \"Doesn\'t have Confirmation\" above to see the offer. The verifier still approves sign-ins.';

  @override
  String get commentsRecordVideoButtonLabel => 'Nagraj komentarz wideo';

  @override
  String get commentsOpenVideoLabel => 'Otwórz komentarz wideo';

  @override
  String get commentsMuteVideoReplyLabel => 'Wycisz odpowiedź wideo';

  @override
  String get commentsUnmuteVideoReplyLabel => 'Włącz dźwięk odpowiedzi wideo';

  @override
  String get commentsOpenReplyParentLabel =>
      'Otwórz film, na który to odpowiada';

  @override
  String get commentsReplyParentSectionTitle => 'W odpowiedzi na';

  @override
  String commentsReplyParentLabel(String target) {
    return 'Odpowiedź na $target';
  }

  @override
  String get commentsReplyParentFallbackLabel => 'Odpowiedź na film';

  @override
  String verifiedAccountChipSemanticLabel(String platform, String identity) {
    return 'Zweryfikowane konto $platform: $identity';
  }

  @override
  String get profileEditVerifiedAccountsTitle => 'Zweryfikowane konta';

  @override
  String get profileEditGetVerifiedCta => 'Zweryfikuj się';

  @override
  String get profileEditGetVerifiedSubtitle =>
      'Połącz swoje konta w mediach społecznościowych, żeby ludzie wiedzieli, że to naprawdę ty.';

  @override
  String profileWebsiteSemanticLabel(String url) {
    return 'Odwiedź stronę: $url';
  }

  @override
  String get profileCouldNotOpenWebsite => 'Nie udało się otworzyć strony';

  @override
  String get videoMetadataEditCoverTitle => 'Edytuj okładkę';

  @override
  String get videoMetadataEditCoverCloseSemanticLabel =>
      'Odrzuć zmiany okładki';

  @override
  String get videoMetadataEditCoverConfirmSemanticLabel =>
      'Użyj wybranej klatki jako okładki filmu';

  @override
  String get videoMetadataEditCoverStripSemanticLabel =>
      'Przewijaj wideo, aby wybrać klatkę okładki';

  @override
  String videoMetadataSeriesEpisodeLabel(String number, String count) {
    return 'Odcinek $number z $count';
  }

  @override
  String get videoEditorSeriesAddCut => 'Tnij tutaj';

  @override
  String get videoEditorSeriesRemoveCut => 'Usuń cięcie';

  @override
  String videoEditorSeriesCutSemanticLabel(String first, String second) {
    return 'Cięcie między odcinkiem $first a odcinkiem $second';
  }

  @override
  String get videoRecorderSixtySecondsMode => 'Seria 60s';

  @override
  String get videoRecorderSixtySecondsTitle => 'Minuta w odcinkach';

  @override
  String get videoRecorderSixtySecondsSubtitle =>
      'Filmy na Divine trwają maksymalnie 6,3 sekundy, więc Twoja minuta zostaje pocięta na odcinki publikowane po kolei jako seria. Wolisz inne cięcia? Przesuń je lub dodaj w edytorze.';

  @override
  String get videoMetadataTagsPickerSearchHint => 'Szukaj lub dodaj tagi';

  @override
  String get videoMetadataTagsPickerEmptyHint =>
      'Dodaj tagi, aby inni odkryli Twój film';

  @override
  String get videoMetadataTagsPickerNoResults => 'Brak pasujących tagów';

  @override
  String videoMetadataTagsPickerTagTooLong(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Hashtag może mieć maksymalnie $max znaku.',
      many: 'Hashtag może mieć maksymalnie $max znaków.',
      few: 'Hashtag może mieć maksymalnie $max znaki.',
      one: 'Hashtag może mieć maksymalnie $max znak.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitReached(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Możesz dodać maksymalnie $max hashtaga.',
      many: 'Możesz dodać maksymalnie $max hashtagów.',
      few: 'Możesz dodać maksymalnie $max hashtagi.',
      one: 'Możesz dodać maksymalnie $max hashtag.',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerTagLimitRemoveCount(int max, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'Możesz dodać maksymalnie $max hashtaga.',
      many: 'Możesz dodać maksymalnie $max hashtagów.',
      few: 'Możesz dodać maksymalnie $max hashtagi.',
      one: 'Możesz dodać maksymalnie $max hashtag.',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Usuń $count, aby zrobić miejsce.',
      many: 'Usuń $count, aby zrobić miejsce.',
      few: 'Usuń $count, aby zrobić miejsce.',
      one: 'Usuń jeden, aby zrobić miejsce.',
    );
    return '$_temp0 $_temp1';
  }

  @override
  String videoMetadataTagsPickerCharacterCount(int count, int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: '$count z $max znaku',
      many: '$count z $max znaków',
      few: '$count z $max znaków',
      one: '$count z $max znaku',
    );
    return '$_temp0';
  }

  @override
  String videoMetadataTagsPickerAddTag(String tag) {
    return 'Dodaj „#$tag\"';
  }

  @override
  String videoMetadataTagsPickerStickerTag(String tag) {
    return '$tag, z naklejki w twoim filmie';
  }

  @override
  String get authUnder16Prefix => 'Nie masz jeszcze 16 lat? To w porządku. ';

  @override
  String get authAgeRequirementNotice =>
      'Divine accounts are for people 16 and older.';

  @override
  String get authUnder16FamilyCta => 'Here\'s how families can use Divine.';

  @override
  String get minorAccountReviewUnder13WhyTitle => 'Oto dlaczego';

  @override
  String get generalSettingsHoldToRecord => 'Przytrzymaj, aby nagrywać';

  @override
  String get generalSettingsHoldToRecordSubtitle =>
      'Nagrywanie rozpoczyna się po przytrzymaniu i zatrzymuje się po zwolnieniu';

  @override
  String get settingsBackUpRecordings => 'Kopia nagrań w galerii';

  @override
  String get settingsBackUpRecordingsSubtitle =>
      'Zapisuje kopię każdego nowego nagrania w galerii. Inne aplikacje i kopie zapasowe zdjęć w chmurze mogą ją tam zobaczyć.';

  @override
  String get settingsMirrorFrontCamera =>
      'Odbicie lustrzane przedniego aparatu';

  @override
  String get settingsMirrorFrontCameraSubtitle =>
      'Zapisuje klipy z przedniego aparatu tak, jak widać je w podglądzie. Tekst w kadrze będzie odwrócony.';

  @override
  String uploadPublishedCountMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filmów opublikowanych na twoim profilu',
      many: '$count filmów opublikowanych na twoim profilu',
      few: '$count filmy opublikowane na twoim profilu',
      one: 'Film opublikowany na twoim profilu',
    );
    return '$_temp0';
  }

  @override
  String get dmMessageSendLabel => 'Wyślij wiadomość';

  @override
  String get emojiPickerSearchHint => 'Szukaj';

  @override
  String get emojiCategoryRecent => 'Ostatnie';

  @override
  String get emojiCategorySmileys => 'Uśmiechy i ludzie';

  @override
  String get emojiCategoryAnimals => 'Zwierzęta i natura';

  @override
  String get emojiCategoryFood => 'Jedzenie i napoje';

  @override
  String get emojiCategoryActivities => 'Aktywności';

  @override
  String get emojiCategoryTravel => 'Podróże i miejsca';

  @override
  String get emojiCategoryObjects => 'Przedmioty';

  @override
  String get emojiCategorySymbols => 'Symbole';

  @override
  String get emojiCategoryFlags => 'Flagi';

  @override
  String get videoEditorMarkerLabel => 'Znacznik';

  @override
  String get videoEditorAddTimelineMarkerSemanticLabel =>
      'Dodaj znacznik osi czasu';

  @override
  String get videoEditorRemoveTimelineMarkerSemanticLabel =>
      'Usuń znacznik osi czasu';

  @override
  String get videoEditorRemoveTimelineMarkerAtPlayheadSemanticLabel =>
      'Usuń znacznik przy głowicy odtwarzania';

  @override
  String get videoEditorDeleteTimelineMarkerTitle => 'Usunąć znacznik?';

  @override
  String get videoEditorDeleteTimelineMarkerSubtitle =>
      'Spowoduje to usunięcie znacznika z osi czasu. Twoja edycja pozostanie bez zmian.';

  @override
  String get videoEditorVolumeLongPressHint =>
      'Wycisz lub wyłącz wyciszenie wszystkich ścieżek';

  @override
  String get videoEditorSplitFailed => 'Podział nieudany. Spróbuj ponownie.';

  @override
  String get videoEditEditSubtitles => 'Edytuj napisy';

  @override
  String get subtitleEditorTitle => 'Edytuj napisy';

  @override
  String get subtitleEditorSave => 'Zapisz';

  @override
  String get subtitleEditorProcessing =>
      'Napisy są jeszcze generowane. Zajrzyj za chwilę.';

  @override
  String get subtitleEditorNoSpeech =>
      'Nie wykryto mowy w tym filmie, więc nie ma nic do opisania napisami.';

  @override
  String get subtitleEditorWriteOwn => 'Napisz je sam';

  @override
  String get subtitleEditorWriteOwnReplaces =>
      'Ten film ma już napisy. Jeśli napiszesz nowe, zapisanie zastąpi stare.';

  @override
  String get subtitleEditorAddCue => 'Dodaj linijkę';

  @override
  String get subtitleEditorRemoveCue => 'Usuń tę linijkę';

  @override
  String get subtitleEditorPreviewUnavailable =>
      'Filmu nie da się teraz odtworzyć, ale napisy nadal możesz poprawić.';

  @override
  String get subtitleEditorPlayPreview => 'Odtwórz film';

  @override
  String get subtitleEditorPausePreview => 'Wstrzymaj film';

  @override
  String get subtitleEditorInvalidHint =>
      'Każda linijka potrzebuje tekstu i końca po swoim początku.';

  @override
  String get subtitleEditorLoadError =>
      'Nie udało się wczytać napisów. Spróbuj ponownie.';

  @override
  String get subtitleEditorSaveSuccess => 'Napisy zaktualizowane';

  @override
  String get subtitleEditorSaveError =>
      'Nie udało się zapisać napisów. Spróbuj ponownie.';

  @override
  String get subtitleEditorRetry => 'Spróbuj ponownie';

  @override
  String get subtitleEditorCueHint => 'Tekst napisu';

  @override
  String get imageCropEditorRotateLabel => 'Obróć';

  @override
  String get imageCropEditorFlipLabel => 'Odbij';

  @override
  String get imageCropEditorResetLabel => 'Resetuj';

  @override
  String get imageCropEditorCloseSemanticLabel => 'Anuluj kadrowanie';

  @override
  String get imageCropEditorDoneSemanticLabel => 'Zastosuj kadrowanie';

  @override
  String get imageCropEditorProcessing => 'Stosowanie kadrowania…';

  @override
  String get backgroundUploadNotificationTitle => 'Przesyłanie wideo';

  @override
  String get monetizationSettingsTitle => 'Wsparcie twórców';

  @override
  String get monetizationSettingsSubtitle =>
      'Dodaj linki do napiwków i subskrypcji';

  @override
  String get monetizationSettingsIntroTitle => 'Tylko linki zewnętrzne';

  @override
  String get monetizationSettingsIntroBody =>
      'Dodaj miejsca, które sam(a) kontrolujesz. Divine nigdy nie obsługuje płatności ani nie odblokowuje treści w aplikacji przez te linki.';

  @override
  String monetizationSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count aktywnych linków w twoim profilu',
      many: '$count aktywnych linków w twoim profilu',
      few: '$count aktywne linki w twoim profilu',
      one: '1 aktywny link w twoim profilu',
    );
    return '$_temp0';
  }

  @override
  String get monetizationSettingsTipSection => 'Wyślij napiwek';

  @override
  String get monetizationSettingsSubscriptionSection => 'Subskrybuj / wesprzyj';

  @override
  String get monetizationSettingsSave => 'Zapisz linki wsparcia';

  @override
  String get monetizationSettingsSaving => 'Zapisywanie...';

  @override
  String get monetizationSettingsSaved => 'Zaktualizowano linki wsparcia';

  @override
  String get monetizationSettingsSaveFailed =>
      'Nie udało się zapisać linków wsparcia. Sprawdź połączenie i spróbuj ponownie.';

  @override
  String get monetizationSettingsErrorEmpty =>
      'Dodaj nazwę użytkownika lub URL.';

  @override
  String get monetizationSettingsErrorInvalid =>
      'Ten link nie wygląda poprawnie.';

  @override
  String get monetizationSettingsErrorWrongProvider =>
      'Użyj linku dla tego dostawcy.';

  @override
  String get monetizationSettingsHintCashApp => '\$cashtag lub link cash.app';

  @override
  String get monetizationSettingsHintPayPal => 'Nazwa lub link PayPal.me';

  @override
  String get monetizationSettingsHintVenmo => 'Nazwa lub link Venmo';

  @override
  String get monetizationSettingsHintPatreon => 'Nazwa lub link Patreon';

  @override
  String get monetizationSettingsHintSubstack => 'Domena lub link Substack';

  @override
  String get monetizationSettingsHintMedium => 'Nazwa lub link Medium';

  @override
  String get monetizationSettingsHintOpenCollective =>
      'Identyfikator lub link Open Collective';

  @override
  String get profileSupportSheetTitle => 'Wesprzyj tego twórcę';

  @override
  String get profileSupportSheetBody =>
      'Te linki otwierają się poza Divine. Nic tutaj nie odblokowuje treści w aplikacji.';

  @override
  String get profileSupportTipSection => 'Wyślij napiwek';

  @override
  String get profileSupportSubscriptionSection => 'Subskrybuj / wesprzyj';

  @override
  String get profileSupportButtonLabel => 'Wesprzyj';

  @override
  String get monetizationTipsSettingsTitle => 'Napiwki';

  @override
  String get monetizationTipsSettingsSubtitle =>
      'Dodaj opcjonalne linki do napiwków';

  @override
  String get monetizationTipsSettingsIntroTitle => 'Tylko opcjonalne napiwki';

  @override
  String get monetizationTipsSettingsIntroBody =>
      'Napiwki to opcjonalne prezenty od użytkownika dla użytkownika. Nie odblokowują w Divine treści, subskrypcji, funkcji, pozycji w rankingu, widoczności ani dostępu.';

  @override
  String monetizationTipsSettingsConfiguredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count aktywnych linków do napiwków w twoim profilu',
      many: '$count aktywnych linków do napiwków w twoim profilu',
      few: '$count aktywne linki do napiwków w twoim profilu',
      one: '1 aktywny link do napiwków w twoim profilu',
    );
    return '$_temp0';
  }

  @override
  String get monetizationTipsSettingsSave => 'Zapisz linki do napiwków';

  @override
  String get monetizationTipsSettingsSaved =>
      'Zaktualizowano linki do napiwków';

  @override
  String get profileTipButtonLabel => 'Napiwek';

  @override
  String get profileTipSheetTitle => 'Daj napiwek temu twórcy';

  @override
  String get profileTipSheetBody =>
      'Linki do napiwków otwierają się poza Divine. Są opcjonalne i nie odblokowują w Divine treści, subskrypcji, funkcji ani dostępu.';

  @override
  String get settingsStorageTitle => 'Pamięć';

  @override
  String get settingsStorageUsedByDivine => 'Używane przez Divine';

  @override
  String get settingsStorageCacheLegend => 'Pamięć podręczna';

  @override
  String get settingsStorageOtherLegend => 'Inne aplikacje i system';

  @override
  String get settingsStorageFreeLegend => 'Wolne miejsce';

  @override
  String get settingsStorageFreeUpSpace => 'Zwolnij miejsce';

  @override
  String settingsStorageFreeUpButton(String size) {
    return 'Zwolnij $size';
  }

  @override
  String get settingsStorageFreeUpHint =>
      'Twoje klipy i wersje robocze zostaną.';

  @override
  String settingsStorageFreeUpConfirmTitle(String size) {
    return 'Zwolnić $size?';
  }

  @override
  String get settingsStorageFreeUpConfirmMessage =>
      'Spowoduje to usunięcie filmów z pamięci podręcznej, miniatur i plików, których nie używa już żaden klip ani wersja robocza. Twoje klipy i wersje robocze zostaną.';

  @override
  String get settingsStorageFreeUpConfirmAction => 'Zwolnij';

  @override
  String settingsStorageFreedUp(String size) {
    return 'Zwolniono $size';
  }

  @override
  String get settingsStorageVideoCacheTitle => 'Pamięć podręczna wideo';

  @override
  String get settingsStorageVideoCacheDescription =>
      'Oglądane filmy są przez jakiś czas zapisywane, żeby następnym razem od razu się włączały.';

  @override
  String settingsStorageVideoCacheAutomatic(String size) {
    return 'Automatycznie, do $size';
  }

  @override
  String settingsStorageVideoCacheFixed(String size) {
    return 'Do $size';
  }

  @override
  String get settingsStorageFixProblemsTitle => 'Rozwiąż problemy';

  @override
  String get settingsStorageFixProblemsSubtitle =>
      'Sprawdź klipy lub zresetuj dane aplikacji';

  @override
  String settingsStorageBrokenClipsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nie można odtworzyć $count klipu',
      many: 'Nie można odtworzyć $count klipów',
      few: 'Nie można odtworzyć $count klipów',
      one: 'Nie można odtworzyć $count klipu',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageBrokenClipsSubtitle =>
      'Brak pliku wideo. Stuknij, aby usunąć.';

  @override
  String settingsStorageTrashTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count usuniętego klipu',
      many: '$count usuniętych klipów',
      few: '$count usunięte klipy',
      one: '$count usunięty klip',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageTrashSubtitle(String size) {
    return 'Nadal zajęte: $size. Stuknij, aby opróżnić kosz.';
  }

  @override
  String get settingsStorageTrashOtherAccounts =>
      'Obejmuje to też klipy z twoich innych kont na tym urządzeniu.';

  @override
  String settingsStorageUnclaimedRecordingsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nagrania jest poza twoją biblioteką',
      many: '$count nagrań jest poza twoją biblioteką',
      few: '$count nagrania są poza twoją biblioteką',
      one: '$count nagranie jest poza twoją biblioteką',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageUnclaimedRecordingsSubtitle(String size) {
    return 'Zajęte: $size. Stuknij, aby usunąć.';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Usunąć $count nagrania?',
      many: 'Usunąć $count nagrań?',
      few: 'Usunąć $count nagrania?',
      one: 'Usunąć $count nagranie?',
    );
    return '$_temp0';
  }

  @override
  String settingsStorageRemoveRecordingsConfirmMessage(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Żaden klip ani wersja robocza nie używa tych nagrań, ale to nadal twoje filmy. Usunięcie zwolni $size. Tego nie da się cofnąć.',
      many:
          'Żaden klip ani wersja robocza nie używa tych nagrań, ale to nadal twoje filmy. Usunięcie zwolni $size. Tego nie da się cofnąć.',
      few:
          'Żaden klip ani wersja robocza nie używa tych nagrań, ale to nadal twoje filmy. Usunięcie zwolni $size. Tego nie da się cofnąć.',
      one:
          'Żaden klip ani wersja robocza nie używa tego nagrania, ale to nadal twój film. Usunięcie zwolni $size. Tego nie da się cofnąć.',
    );
    return '$_temp0';
  }

  @override
  String get settingsStorageRecordingsRemoved => 'Nagrania usunięte';

  @override
  String get settingsStorageChecking => 'Sprawdzanie…';

  @override
  String get settingsStorageMeasuring => 'Obliczanie…';

  @override
  String get settingsStorageContentSectionTitle =>
      'Twoje klipy i wersje robocze';

  @override
  String get settingsStorageLibraryDescription =>
      'Sprawdź uszkodzone klipy, których plik wideo jest niedostępny.';

  @override
  String get settingsStorageScanButton => 'Sprawdź bibliotekę';

  @override
  String get settingsStorageLibraryHealthy =>
      'Nie znaleziono uszkodzonych klipów';

  @override
  String get settingsStorageBrokenClipsRemoved => 'Uszkodzone klipy usunięte';

  @override
  String get settingsStorageError => 'Coś poszło nie tak';

  @override
  String get settingsStorageMaxVideoCacheLabel =>
      'Maksymalna pamięć podręczna wideo';

  @override
  String get settingsStorageAutoCacheTitle => 'Dobieraj rozmiar automatycznie';

  @override
  String get settingsStorageAutoCacheSubtitle =>
      'Zmniejsza się, gdy telefon się zapełnia, pomagając zachować wolne miejsce.';

  @override
  String settingsStorageAutoCacheUsing(String size) {
    return 'Do $size na filmy';
  }

  @override
  String get settingsStorageAutoCacheLowSpace =>
      'Mniejszy niż zwykle, bo w telefonie kończy się miejsce';

  @override
  String settingsStorageApproxVideos(int count) {
    return '≈ $count filmów';
  }

  @override
  String get settingsStorageRemoveBrokenConfirmTitle =>
      'Usunąć uszkodzone klipy?';

  @override
  String get settingsStorageRepairDescription =>
      'Jeśli aplikacja się wysypuje albo dziwnie działa, zresetowanie danych lokalnych zwykle pomaga. Twoje klipy i wersje robocze zostają.';

  @override
  String get settingsStorageRepairButton => 'Zresetuj dane aplikacji';

  @override
  String get settingsStorageRepairConfirmTitle => 'Zresetować dane aplikacji?';

  @override
  String get settingsStorageRepairConfirmMessage =>
      'To usunie zapisane dane kanału i pliki tymczasowe. Twoje klipy, wersje robocze, ustawienia i zalogowanie zostaną, ale trzeba będzie potem zrestartować aplikację.';

  @override
  String settingsStorageRepairFootprint(String size) {
    return 'Zostanie usunięte: $size';
  }

  @override
  String get settingsStorageRepairConfirmAction => 'Zresetuj';

  @override
  String get settingsStorageRepairInProgress => 'Resetowanie…';

  @override
  String get settingsStorageRepairSuccess =>
      'Gotowe — zrestartuj aplikację, żeby zakończyć.';

  @override
  String get settingsStorageRepairFailure =>
      'Nie udało się zresetować wszystkiego. Spróbuj ponownie po restarcie.';

  @override
  String get nostrSettingsSignatureVerification => 'Weryfikacja podpisu';

  @override
  String get nostrSettingsSignatureVerificationIntro =>
      'Wybierz, kiedy Divine sprawdza podpisy zdarzeń z relayów. ID zdarzeń są zawsze walidowane jako pierwsze.';

  @override
  String get nostrSettingsSignatureVerificationAll => 'Wszystkie relaye';

  @override
  String get nostrSettingsSignatureVerificationAllSubtitle =>
      'Najbezpieczniej. Weryfikuj podpis każdego zdarzenia z relaya.';

  @override
  String get nostrSettingsSignatureVerificationUntrusted => 'Niezaufane relaye';

  @override
  String get nostrSettingsSignatureVerificationUntrustedSubtitle =>
      'Pomiń sprawdzanie relayów, które są już w skonfigurowanej puli.';

  @override
  String get nostrSettingsSignatureVerificationNonDivine =>
      'Relaye spoza Divine';

  @override
  String get nostrSettingsSignatureVerificationNonDivineSubtitle =>
      'Ufaj relayom Divine, weryfikuj resztę.';

  @override
  String get settingsCrosspostingTitle => 'Crossposting';

  @override
  String get settingsCrosspostingSubtitle =>
      'Udostępniaj swoje filmy na innych platformach';

  @override
  String get crosspostingSignInRequired =>
      'Zaloguj się przez Divine, żeby zarządzać crosspostingiem';

  @override
  String get crosspostingLoadFailed =>
      'Nie udało się wczytać twoich ustawień crosspostingu';

  @override
  String get crosspostingNoPlatforms =>
      'W tej chwili nie ma dostępnych platform crosspostingu';

  @override
  String get crosspostingRetry => 'Ponów';

  @override
  String get crosspostingNotConnected => 'Niepołączony';

  @override
  String get crosspostingConnected => 'Połączono';

  @override
  String get crosspostingNeedsReconnect => 'Wymaga ponownego połączenia';

  @override
  String get crosspostingConnect => 'Połącz';

  @override
  String get crosspostingReconnect => 'Połącz ponownie';

  @override
  String get crosspostingDisconnect => 'Odłącz';

  @override
  String get crosspostingModeOff => 'Wyłączony';

  @override
  String get crosspostingModeManual => 'Ręczny';

  @override
  String get crosspostingModeManualSubtitle => 'Wybierasz przy każdym filmie';

  @override
  String get crosspostingModeAutomatic => 'Automatyczny';

  @override
  String get crosspostingModeAutomaticSubtitle =>
      'Kolejne filmy publikują się same — tylko te opublikowane po włączeniu tej opcji';

  @override
  String get crosspostingNotConnectedError =>
      'Najpierw połącz tę platformę, żeby zmienić sposób publikowania.';

  @override
  String get crosspostingGenericError =>
      'Coś poszło nie tak. Spróbuj ponownie.';

  @override
  String get crosspostingCallbackTimeoutError =>
      'Strona logowania nigdy nie odpowiedziała. Jeśli udało ci się tam skończyć, odśwież — twoje konto może już być połączone.';

  @override
  String crosspostingConnectionSuccess(String platform) {
    return 'Połączono $platform';
  }

  @override
  String crosspostingConnectionFailed(String platform) {
    return 'Nie udało się połączyć $platform';
  }

  @override
  String crosspostingConnectionDenied(String platform) {
    return 'Połączenie zostało anulowane na $platform';
  }

  @override
  String get supporterMembershipBody =>
      'Help keep Divine human, independent, and open. Your membership supports the network.';

  @override
  String get supporterRecognitionDisclaimer =>
      'Divine confirms supporter status after the store verifies your purchase. Public recognition is optional. A Supporter badge is not identity verification.';

  @override
  String get supporterBadgeLabel => 'Supporter';

  @override
  String get supporterStickerPacks =>
      'Osoby wspierające Divine zyskują dodatkowe zestawy naklejek do filmów i czatów.';

  @override
  String get supporterJoinLabel => 'Wesprzyj Divine';

  @override
  String supporterLightboxHeadline(String name, String badge) {
    return '$name jest w gronie $badge';
  }

  @override
  String get supporterLightboxBadge => 'Wspierających Divine';

  @override
  String get supporterLightboxBody =>
      'Wspiera niezależną aplikację dla bardziej otwartego i kreatywnego internetu.';

  @override
  String get supporterLightboxBenefitIndependent =>
      'Pomaga utrzymać niezależność Divine';

  @override
  String get supporterLightboxBenefitFeatures =>
      'Wspiera nowe, ekscytujące funkcje';

  @override
  String get supporterLightboxBenefitCommunity =>
      'Napędza bardziej kreatywną społeczność';

  @override
  String get supporterLightboxMaybeLater => 'Może później';

  @override
  String get supporterPublicRecognition => 'Show my Supporter badge publicly';

  @override
  String get supporterPublicRecognitionBody =>
      'Let others see that you support Divine. This is optional and is not a verification badge.';

  @override
  String get supporterTitle => 'Wspierający Divine';

  @override
  String get supporterTileSubtitle => 'Wesprzyj Divine opcjonalną subskrypcją.';

  @override
  String get supporterHeroTitle => 'Niech Divine działa dalej';

  @override
  String get supporterActiveBadge =>
      'Jesteś w gronie Wspierających Divine. Dziękujemy, że utrzymujesz to w ruchu.';

  @override
  String get supporterPreparingCheckout => 'Przygotowywanie płatności…';

  @override
  String get supporterPurchasePending => 'Zakup oczekuje na zatwierdzenie.';

  @override
  String get supporterPurchaseConfirming => 'Potwierdzanie wsparcia…';

  @override
  String get supporterStoreChecking => 'Sprawdzanie sklepu…';

  @override
  String get supporterUnavailable =>
      'Subskrypcje wspierające nie są tu teraz dostępne.';

  @override
  String get supporterStoreNotInThisBuild =>
      'W tej wersji Divine członkostwa działają przez Google Play lub App Store. Inne sposoby wspierania Divine są w drodze.';

  @override
  String get supporterPricePerMonth => 'miesięcznie';

  @override
  String get supporterPricePerYear => 'rocznie';

  @override
  String supporterSavePercent(String percent) {
    return 'Oszczędź $percent';
  }

  @override
  String get supporterRestorePurchases => 'Przywróć zakupy';

  @override
  String get supporterTermsOfUse => 'Warunki korzystania';

  @override
  String get supporterAutoRenewNoticeAppStore =>
      'Plany odnawiają się automatycznie w podanej cenie, dopóki ich nie anulujesz. Możesz anulować w dowolnym momencie w ustawieniach subskrypcji App Store, co najmniej 24 godziny przed kolejnym odnowieniem.';

  @override
  String get supporterAutoRenewNoticeGooglePlay =>
      'Plany odnawiają się automatycznie w podanej cenie, dopóki ich nie anulujesz. Możesz anulować w dowolnym momencie w ustawieniach subskrypcji Google Play, co najmniej 24 godziny przed kolejnym odnowieniem.';

  @override
  String get supporterConfirmationUpgradeNoticeAppStore =>
      'Abonament dla wspierających obejmuje Divine Confirmation. Po wykupieniu abonamentu dla wspierających anuluj osobną subskrypcję Divine Confirmation w ustawieniach App Store, żeby nie płacić za obie.';

  @override
  String get supporterConfirmationUpgradeNoticeGooglePlay =>
      'Abonament dla wspierających obejmuje Divine Confirmation. Po wykupieniu abonamentu dla wspierających anuluj osobną subskrypcję Divine Confirmation w ustawieniach Google Play, żeby nie płacić za obie.';

  @override
  String get supporterDismissError => 'Zamknij błąd';

  @override
  String get supporterErrorStoreUnavailable =>
      'Sklep jest niedostępny na tym urządzeniu.';

  @override
  String get supporterErrorPurchaseFailed =>
      'Zakup nie został zrealizowany. Nie pobrano opłaty.';

  @override
  String get supporterErrorOfferChanged =>
      'Cena lub oferta zmieniła się przed płatnością. Nie pobrano opłaty. Sprawdź plany i spróbuj ponownie.';

  @override
  String get supporterErrorPurchasePending =>
      'Zakup oczekuje na zatwierdzenie.';

  @override
  String get supporterErrorRestoreFailed =>
      'Nie znaleziono subskrypcji wspierającej do przywrócenia.';

  @override
  String get supporterErrorOwnershipConflict =>
      'Ten zakup należy do innego konta Divine.';

  @override
  String get supporterErrorVerificationUnavailable =>
      'Divine nie może teraz potwierdzić statusu wspierającego.';

  @override
  String get supporterErrorUnknown => 'Coś poszło nie tak. Spróbuj ponownie.';

  @override
  String get profileNotifyBellOff => 'Powiadamiaj o nowych vine\'ach';

  @override
  String get profileNotifyBellOn => 'Nie powiadamiaj o nowych vine\'ach';

  @override
  String get profileNotifyUpdateFailed =>
      'Nie udało się zapisać. Spróbować ponownie?';

  @override
  String get savedSoundYourLabel => 'Twoja etykieta';

  @override
  String get savedSoundAddHashtags => 'Dodaj hashtagi';

  @override
  String get savedSoundDeviceOnly => 'Zapisane na tym urządzeniu';

  @override
  String get savedSoundDetailsRetry =>
      'Nie udało się zapisać tych danych. Dotknij, aby ponowić.';

  @override
  String get savedSoundFallbackTitle => 'Zapisany dźwięk';

  @override
  String get savedSoundPreviewAction => 'Posłuchaj dźwięku';

  @override
  String get savedSoundEditAction => 'Edytuj dane dźwięku';

  @override
  String get savedSoundRemoveAction => 'Usuń zapisany dźwięk';

  @override
  String get savedSoundOpenAction => 'Otwórz dźwięk';

  @override
  String get savedSoundReuseUnavailable =>
      'Nie można go już używać w nowych filmach';

  @override
  String get savedSoundClearHashtagFilter => 'Wyczyść filtr hashtagów';

  @override
  String get soundAllowRemix => 'Pozwól innym remiksować ten dźwięk';

  @override
  String get soundReuseUnavailable =>
      'Tego dźwięku nie można teraz remiksować.';

  @override
  String get soundPublicCredit => 'Publiczne oznaczenie autora dźwięku';

  @override
  String get soundCreditRequired =>
      'Dodaj publiczne oznaczenie autora dźwięku przed opublikowaniem.';

  @override
  String get soundSharedAs => 'Udostępnione jako';

  @override
  String get soundOwnWork => 'To ja stworzyłem(-am) ten dźwięk';

  @override
  String soundCreatorBy(String creator) {
    return 'Autor: $creator';
  }

  @override
  String soundSharedBy(String publisher) {
    return 'Udostępnione przez $publisher';
  }

  @override
  String get soundRemixingAllowed => 'Remiksowanie dozwolone';

  @override
  String get soundCreditOnly => 'Tylko oznaczenie autora';

  @override
  String get soundCreditTitleLabel => 'Tytuł dźwięku';

  @override
  String get soundCreditCreatorLabel => 'Twórca';

  @override
  String get soundCreditSourceUrlLabel => 'URL źródła';

  @override
  String get soundCreditPublicHashtagsLabel => 'Publiczne hashtagi';

  @override
  String get videoMetadataTagsPickerCancelSemanticLabel => 'Anuluj wybór tagów';

  @override
  String get videoMetadataTagsPickerConfirmSemanticLabel =>
      'Zastosuj wybrane tagi';

  @override
  String get userPickerCancelSemanticLabel => 'Anuluj wybór użytkowników';

  @override
  String get userPickerConfirmSemanticLabel =>
      'Potwierdź wybranych użytkowników';

  @override
  String get userPickerClearSelectionSemanticLabel =>
      'Wyczyść wybór użytkowników';

  @override
  String get videoMetadataContentWarningsPickerCancelSemanticLabel =>
      'Anuluj wybór ostrzeżeń o treści';

  @override
  String get videoMetadataContentWarningsPickerConfirmSemanticLabel =>
      'Zastosuj wybrane ostrzeżenia o treści';

  @override
  String get videoEditorCloseEditorSemanticLabel => 'Zamknij edytor wideo';

  @override
  String get videoEditorContinueToPostDetailsSemanticLabel =>
      'Przejdź do szczegółów posta';

  @override
  String get videoEditorWatermarkLabel => 'Znak wodny';

  @override
  String videoEditorDiscardToolChangesSemanticLabel(String tool) {
    return 'Odrzuć zmiany w $tool';
  }

  @override
  String videoEditorApplyToolChangesSemanticLabel(String tool) {
    return 'Zastosuj zmiany w $tool';
  }

  @override
  String get videoEditorRemoveAudioSemanticLabel => 'Usuń dźwięk';

  @override
  String rgbColorSemanticLabel(int red, int green, int blue) {
    return 'RGB $red, $green, $blue';
  }

  @override
  String videoEditorColorPickerSwatchSemanticLabel(
    String picker,
    String color,
  ) {
    return '$picker, $color';
  }

  @override
  String get connectedAccountsTitle => 'Connected accounts';

  @override
  String get connectedShareDetail =>
      'Share your videos for free. No subscription or verified profile link required.';

  @override
  String get connectedVerifyDetail =>
      'Show which profiles you own with Divine Confirmation or a free proof post where supported.';

  @override
  String get connectedLoginTitle => 'Manage Divine sign-in';

  @override
  String get connectedLoginDetail =>
      'Review sign-in and recovery options in your browser.';

  @override
  String get connectedSignInUnavailable =>
      'Sign-in is unavailable here. Try again in a supported browser.';

  @override
  String get connectedProfessionalOnly =>
      'Use an Instagram creator or business account.';

  @override
  String get verifyTitle => 'Zweryfikowane konta';

  @override
  String get verifySignedOutMessage =>
      'Zaloguj się, żeby połączyć swoje konta.';

  @override
  String get verifyIntro =>
      'Połącz konta, które już masz, żeby było widać, że to naprawdę ty.';

  @override
  String get verifyLoadFailed => 'Nie udało się wczytać twoich połączeń.';

  @override
  String get verifyRetry => 'Spróbuj ponownie';

  @override
  String get verifyLinkedSectionTitle => 'Połączone';

  @override
  String get verifyVerifierUnreachable =>
      'Weryfikator był nieosiągalny, więc wszystko pokazuje się jako niesprawdzone.';

  @override
  String get verifyAddSectionTitle => 'Dodaj konto';

  @override
  String get verifyAllPlatformsLinked =>
      'Połączyłeś już wszystko, co obsługujemy.';

  @override
  String get verifyStatusVerified => 'Zweryfikowane';

  @override
  String get verifyStatusUnverified => 'Niezweryfikowane';

  @override
  String get verifyStatusSignInExpired => 'Sign-in expired';

  @override
  String get verifyStatusAccountChanged => 'Account changed';

  @override
  String get verifyStatusNeedsConfirmation => 'Needs Confirmation';

  @override
  String get verifyConfirmationTitle => 'Divine Confirmation';

  @override
  String get verifyConfirmationHeroBody =>
      'Zyskaj na profilu znaczek potwierdzenia, który pokazuje połączone konta. Połącz konta, logując się na każde z nich.';

  @override
  String get verifyConfirmationIncludedTitle => 'Co obejmuje subskrypcja';

  @override
  String get verifyConfirmationIncludedCheckmark =>
      'Znaczek potwierdzenia na profilu';

  @override
  String get verifyConfirmationIncludedSignIn =>
      'Łączenie kont przez logowanie';

  @override
  String get verifyConfirmationUnavailable =>
      'Divine Confirmation isn\'t available to buy here yet.';

  @override
  String get verifyConfirmationPurchaseConfirming =>
      'Confirming your purchase…';

  @override
  String get verifyConfirmationAlreadyHave =>
      'You already have Divine Confirmation.';

  @override
  String get verifyConfirmationPurchased =>
      'Purchase complete. Thanks for getting Divine Confirmation!';

  @override
  String get verifyConfirmationErrorNotConfirmed =>
      'Your purchase went through, but Divine couldn\'t confirm it yet. Try Restore purchases in a little while.';

  @override
  String get verifyConfirmationErrorServiceUnavailable =>
      'Divine can\'t take this purchase right now. You weren\'t charged. Try again in a bit.';

  @override
  String get verifyConfirmationErrorRestoreFailed =>
      'The store couldn\'t restore your purchases. Try again in a bit.';

  @override
  String get verifyConfirmationErrorRefused =>
      'Divine couldn\'t accept this purchase. Please contact support so we can sort it out.';

  @override
  String get verifyConfirmationReceivedNotActive =>
      'We\'ve got your purchase, but Divine Confirmation isn\'t active yet. Check back in a little while, and contact support if it still isn\'t on.';

  @override
  String get verifyConfirmationIncludedNotActive =>
      'Divine Confirmation comes with your Supporter membership, so you don\'t need to buy it. If it isn\'t working yet, check back in a few minutes or contact support.';

  @override
  String get verifyConfirmationUnfinishedPurchase =>
      'Already paid for Divine Confirmation? Tap Restore purchases to finish setting it up.';

  @override
  String get verifyConfirmationStoreOnly =>
      'Divine Confirmation is available in the App Store and Google Play versions of Divine.';

  @override
  String get verifyConfirmationCardTitle => 'Link by signing in';

  @override
  String get verifyConfirmationCardBody =>
      'One-tap linking is part of Divine Confirmation.';

  @override
  String get verifyGetConfirmation => 'Wykup Divine Confirmation';

  @override
  String get verifyProofAlwaysAvailable => 'Proof posts are always available';

  @override
  String get verifyConfirmationSheetTitle =>
      'Linking by signing in needs Divine Confirmation';

  @override
  String get verifyConfirmationSheetSubtitle =>
      'You can still link this account with a proof post.';

  @override
  String get verifyConfirmationSheetUseProof => 'Use a proof post';

  @override
  String verifyUnlinkSemanticLabel(String platform, String identity) {
    return 'Odłącz konto $platform $identity';
  }

  @override
  String get verifySignInAgain => 'Sign in again';

  @override
  String verifySignInAgainSemanticLabel(String platform, String identity) {
    return 'Sign in again to $platform account $identity';
  }

  @override
  String verifyUnlinkConfirmTitle(String platform) {
    return 'Odłączyć $platform?';
  }

  @override
  String verifyUnlinkConfirmSubtitle(String identity) {
    return '$identity przestanie być widoczne w twoim profilu. Możesz połączyć je ponownie później, ale trzeba będzie zalogować się jeszcze raz albo opublikować nowy dowód.';
  }

  @override
  String get verifyUnlinkConfirmCta => 'Odłącz';

  @override
  String verifyLinkSemanticLabel(String platform) {
    return 'Połącz swoje konto $platform';
  }

  @override
  String verifyLinkNeedsConfirmationSemanticLabel(String platform) {
    return 'Link your $platform account. Signing in needs Divine Confirmation';
  }

  @override
  String get verifyOneTapBadge => 'Jedno tapnięcie';

  @override
  String get verifyOneTapWithConfirmationBadge => 'One tap with Confirmation';

  @override
  String get verifyRenewConfirmation => 'Renew Confirmation';

  @override
  String verifyRenewConfirmationSemanticLabel(
    String platform,
    String identity,
  ) {
    return 'Renew Divine Confirmation to restore $platform account $identity';
  }

  @override
  String verifyConnectSignInLifetime(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '$days day',
    );
    return 'Sign-in links last $_temp0. After that, sign in again to keep the link.';
  }

  @override
  String verifyConnectOauthExplainer(String platform) {
    return 'Zaloguj się na $platform, resztą zajmiemy się my. Nic nie zostanie opublikowane.';
  }

  @override
  String verifyConnectOauthCta(String platform) {
    return 'Kontynuuj z $platform';
  }

  @override
  String verifyConnectSignedInTitle(String platform, String account) {
    return 'Signed in to $platform as $account.';
  }

  @override
  String get verifyConnectSignedInCta => 'Link to my Divine account';

  @override
  String get verifyConnectSignedInCancel => 'Cancel';

  @override
  String get verifyConnectProofTitle => 'Albo opublikuj dowód';

  @override
  String get verifyConnectProofExplainer =>
      'Opublikuj swój npub na koncie, a potem wklej link do tego wpisu.';

  @override
  String get verifyPreviewPost => 'Preview proof post';

  @override
  String get verifyShowOnlyNpub => 'Show only my npub';

  @override
  String get verifyCopyPost => 'Copy proof post';

  @override
  String get verifyPostCopied => 'Proof post copied';

  @override
  String verifyPostTemplate(String profileUrl, String npub) {
    return 'I\'m on Divine, bringing back six-second loops made by real people.\n\n$profileUrl\n\nMy Divine public key is $npub';
  }

  @override
  String get verifyNpubLabel => 'Twój npub';

  @override
  String get verifyCopyNpubSemanticLabel => 'Skopiuj swój npub';

  @override
  String get verifyNpubCopied => 'npub skopiowany';

  @override
  String get verifyIdentityLabel => 'Nazwa konta';

  @override
  String get verifyProofLabel => 'Link do twojego wpisu';

  @override
  String get verifyConnectProofCta => 'Sprawdź i połącz';

  @override
  String get verifyErrorProofRejected =>
      'That didn\'t check out. Check the link and the account name, then try again.';

  @override
  String get verifyErrorProofMissingNpub =>
      'We couldn\'t find your npub in that post.';

  @override
  String get verifyErrorDiscordDmLink =>
      'That\'s a link to a DM, which our bot can\'t read. Post your npub in a server channel instead.';

  @override
  String get verifyErrorDiscordChannelLink =>
      'That\'s a link to the channel, not your message. Long-press your message and pick Copy Message Link.';

  @override
  String get verifyErrorDiscordMessageNotFound =>
      'We couldn\'t find that message. Check the link, and make sure the message is still up.';

  @override
  String get verifyErrorDiscordBotNoAccess =>
      'Our bot can\'t read that channel. Post your npub somewhere it can see.';

  @override
  String get verifyErrorDiscordAuthorMismatch =>
      'That message is from a different account. Use your Discord username — the one on your profile, not your display name.';

  @override
  String get verifyErrorDiscordContentUnavailable =>
      'We couldn\'t read that message\'s text. That\'s on us — please tell support.';

  @override
  String get verifyErrorVerifierUnreachable =>
      'Weryfikator nieosiągalny. Spróbuj za chwilę.';

  @override
  String get verifyErrorOauthFailed => 'Nie poszło. Spróbuj jeszcze raz.';

  @override
  String get verifyErrorSignInNotConfirmed =>
      'That sign-in couldn\'t be confirmed. Sign in again.';

  @override
  String get verifyErrorNotSigned =>
      'Signing didn\'t go through, so nothing was linked. Try again.';

  @override
  String get verifyErrorHandleRequired => 'Najpierw podaj swój handle.';

  @override
  String get verifyErrorPublishFailed =>
      'Zweryfikowane, ale żaden przekaźnik nie przyjął aktualizacji. Spróbuj ponownie.';

  @override
  String get verifyErrorConfirmationRequired =>
      'Linking by signing in needs Divine Confirmation. You can still link with a proof post.';

  @override
  String get verifyErrorConfirmationUnavailable =>
      'Couldn\'t check Divine Confirmation right now. Try again in a few minutes.';

  @override
  String get verifyErrorConfirmationPending =>
      'This can take a minute after buying. Try again shortly.';

  @override
  String get verifyErrorOauthUnavailable =>
      'Logowanie jednym tapnięciem nie jest tu jeszcze skonfigurowane. Skorzystaj z dowodu poniżej.';

  @override
  String get verifyConnectProofExplainerGithub =>
      'Utwórz publiczny gist z npub w pierwszym pliku i wklej link do gista.';

  @override
  String get verifyConnectProofExplainerDiscord =>
      'Opublikuj swój npub na kanale Discorda, który nasz bot może czytać, i wklej link do wiadomości. Zaproszenie na serwer niczego nie dowodzi.';

  @override
  String get verifyConnectProofExplainerTwitter =>
      'Wrzuć tweeta ze swoim npub z tego konta i wklej link do tweeta.';

  @override
  String get verifyConnectProofExplainerMastodon =>
      'Opublikuj swój npub z tego konta i wklej link. Nazwa konta musi zawierać instancję — mastodon.social/@example, nie samo example.';

  @override
  String get verifyConnectProofExplainerTelegram =>
      'Łączony jest kanał, nie twoje konto Telegram. Najpierw potrzebuje publicznego linku (Telegram tworzy nowe jako prywatne). Opublikuj tam npub i wklej link do wiadomości.';

  @override
  String get verifyConnectProofExplainerBluesky =>
      'Zalogowano powyżej? Nic więcej nie trzeba. W przeciwnym razie opublikuj npub i wklej link do wpisu.';

  @override
  String get verifyConnectProofExplainerTiktok =>
      'Wpisz swój npub w opisie filmu i wklej link do tego filmu.';

  @override
  String get verifyConnectProofExplainerYoutube =>
      'Wpisz swój npub w opisie filmu i wklej link do tego filmu.';

  @override
  String verifyLinkedConfirmation(String platform) {
    return '$platform połączone.';
  }

  @override
  String get verifyErrorTelegramNotPublic =>
      'To prywatny kanał albo zaproszenie. Nadaj kanałowi publiczny link, a potem wklej link do wiadomości.';

  @override
  String get verifyErrorRemoveFailed =>
      'Nie udało się odłączyć. Spróbuj ponownie.';

  @override
  String get verifyErrorLinksUnreadable =>
      'Nie udało się odczytać twoich obecnych połączeń, więc nic nie zmieniono. Sprawdź połączenie i spróbuj ponownie.';

  @override
  String get verifyChannelLabel => 'Nazwa kanału';

  @override
  String get verifyHowItWorksTitle => 'Jak to działa?';

  @override
  String get verifyHowItWorksIntro =>
      'Pomyśl o tym jak o uścisku dłoni między dwoma kontami:';

  @override
  String get verifyHowItWorksYourSide =>
      'Twój profil Divine mówi: „Jestem @example na Twitterze”.';

  @override
  String get verifyHowItWorksOtherSide =>
      'Twoje konto na Twitterze potwierdza: „Tak, ten profil Divine jest mój”.';

  @override
  String get verifyHowItWorksBothSides =>
      'Sprawdzamy obie strony. Jeśli się zgadzają, jesteś zweryfikowany. Nie da się tego podrobić — imię i zdjęcie można skopiować, opublikować z twojego prawdziwego konta nie.';

  @override
  String get verifyHowItWorksOwnership =>
      'Połączenia znajdują się w twojej własnej tożsamości Nostr, więc możesz je stąd usunąć, kiedy zechcesz.';

  @override
  String get generalSettingsSectionIdentity => 'Tożsamość';

  @override
  String get libraryFilterAll => 'Wszystkie';

  @override
  String get libraryFilterArchive => 'Archiwum';

  @override
  String get libraryFilterDeleted => 'Usunięte';

  @override
  String get libraryCategoryNewChipLabel => 'Nowa';

  @override
  String get libraryCategoryCreateSemanticLabel => 'Utwórz kategorię';

  @override
  String get libraryCategoryCreateTitle => 'Nowa kategoria';

  @override
  String get libraryCategoryCreateAction => 'Utwórz';

  @override
  String get libraryCategoryRenameTitle => 'Zmień nazwę kategorii';

  @override
  String get libraryCategoryRenameAction => 'Zmień nazwę';

  @override
  String get libraryCategoryDeleteAction => 'Usuń kategorię';

  @override
  String get libraryCategoryNameLabel => 'Nazwa kategorii';

  @override
  String libraryCategoryDeleteConfirmTitle(String name) {
    return 'Usunąć „$name”?';
  }

  @override
  String get libraryCategoryDeleteConfirmMessage =>
      'Twoje klipy zostają. Wracają tylko do Wszystkich.';

  @override
  String get libraryCategoryManageSemanticLabel =>
      'Zmień nazwę lub usuń tę kategorię';

  @override
  String get libraryCategoryMoveTitle => 'Przenieś do';

  @override
  String get libraryCategoryMoveNone => 'Bez kategorii';

  @override
  String get libraryCategoryMoveNewCategory => 'Nowa kategoria';

  @override
  String get libraryArchiveAction => 'Archiwizuj';

  @override
  String get libraryUnarchiveAction => 'Przywróć z archiwum';

  @override
  String libraryArchiveKeepCategoryTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zostawić w tych kategoriach?',
      one: 'Zostawić w tej kategorii?',
    );
    return '$_temp0';
  }

  @override
  String libraryArchiveKeepCategoryAction(String name) {
    return 'Zostaw w $name';
  }

  @override
  String get libraryArchiveKeepCategoryActionMixed => 'Zostaw w kategoriach';

  @override
  String libraryArchiveRemoveCategoryAction(String name) {
    return 'Usuń z $name';
  }

  @override
  String get libraryArchiveRemoveCategoryActionMixed => 'Usuń z kategorii';

  @override
  String get libraryMoveSelectedClipsTooltip => 'Przenieś wybrane klipy';

  @override
  String get libraryCategoryEmptyTitle => 'Jeszcze nic tu nie ma';

  @override
  String get libraryCategoryEmptySubtitle =>
      'Wybierz kilka klipów i przenieś je do tej kategorii.';

  @override
  String get libraryArchiveEmptyTitle => 'Nic w archiwum';

  @override
  String get libraryArchiveEmptySubtitle =>
      'Zarchiwizowane klipy czekają tutaj, poza główną biblioteką.';

  @override
  String libraryClipsMovedToCategory(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Przeniesiono $count klipów do $name',
      many: 'Przeniesiono $count klipów do $name',
      few: 'Przeniesiono $count klipy do $name',
      one: 'Przeniesiono 1 klip do $name',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsRemovedFromCategory(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Usunięto $count klipów z kategorii',
      many: 'Usunięto $count klipów z kategorii',
      few: 'Usunięto $count klipy z kategorii',
      one: 'Usunięto 1 klip z kategorii',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsArchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zarchiwizowano $count klipów',
      many: 'Zarchiwizowano $count klipów',
      few: 'Zarchiwizowano $count klipy',
      one: 'Zarchiwizowano 1 klip',
    );
    return '$_temp0';
  }

  @override
  String libraryClipsUnarchived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count klipów wróciło do biblioteki',
      many: '$count klipów wróciło do biblioteki',
      few: '$count klipy wróciły do biblioteki',
      one: '1 klip wrócił do biblioteki',
    );
    return '$_temp0';
  }

  @override
  String get accountSettingsChangeEmail => 'Zmień e-mail';

  @override
  String get accountSettingsChangeEmailSubtitle =>
      'Przenieś konto na inny adres';

  @override
  String get accountSettingsChangePassword => 'Zmień hasło';

  @override
  String get accountSettingsChangePasswordSubtitle =>
      'Wybierz nowe hasło do logowania';

  @override
  String get accountCredentialsNeedsSignIn =>
      'Sesja wygasła. Zaloguj się ponownie, żeby to zmienić.';

  @override
  String get accountCredentialsPasswordNotSet =>
      'Logujesz się przez Google lub Apple, więc nie masz jeszcze hasła. Możemy wysłać ci e-mailem link do jego ustawienia.';

  @override
  String get accountCredentialsPasswordSetupSend => 'Wyślij mi link e-mailem';

  @override
  String get accountCredentialsPasswordSetupSent =>
      'Sprawdź skrzynkę: znajdziesz tam link do ustawienia hasła.';

  @override
  String get accountCredentialsRateLimited =>
      'Za dużo prób. Odczekaj kilka minut.';

  @override
  String get accountCredentialsNetwork =>
      'Nie udało się połączyć z Divine. Sprawdź połączenie i spróbuj ponownie.';

  @override
  String get accountCredentialsUnknown => 'Nie udało się. Spróbuj ponownie.';

  @override
  String get changePasswordSubtitle =>
      'Wpisz obecne hasło, a potem wybierz nowe.';

  @override
  String get changePasswordCurrentLabel => 'Obecne hasło';

  @override
  String get changePasswordWrongCurrent => 'To nie jest twoje obecne hasło.';

  @override
  String get changePasswordSuccess => 'Hasło zmienione.';

  @override
  String get changeEmailSubtitle =>
      'Wyślemy link na twój nowy adres e-mail. Jeśli na twoim koncie jest już adres e-mail, tam też wyślemy link.';

  @override
  String changeEmailCurrentAddress(String email) {
    return 'Na twoim koncie: $email';
  }

  @override
  String get changeEmailNewLabel => 'Nowy e-mail';

  @override
  String get changeEmailPasswordLabel => 'Twoje hasło';

  @override
  String get changeEmailSameAsCurrent => 'To już jest twój adres e-mail.';

  @override
  String get changeEmailWrongPassword => 'To nie jest twoje hasło.';

  @override
  String get changeEmailSubmit => 'Poproś o potwierdzenie';

  @override
  String get changeEmailSentTitle => 'Sprawdź pocztę';

  @override
  String changeEmailSentMessage(String email) {
    return 'Otwórz link wysłany na $email. Jeśli na twoim koncie jest już adres e-mail, otwórz też link wysłany na ten adres.';
  }

  @override
  String get changeEmailSentExpiry => 'Każdy link wygasa po 24 godzinach.';

  @override
  String get changeEmailSentDone => 'Jasne';

  @override
  String searchUserVideoCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formattedCount filmu',
      many: '$formattedCount filmów',
      few: '$formattedCount filmy',
      one: '$formattedCount film',
    );
    return '$_temp0';
  }

  @override
  String get socialProofMutual => 'Obserwujecie się';

  @override
  String get socialProofFollowsYou => 'Obserwuje Cię';

  @override
  String get socialProofYouFollow => 'Obserwujesz';

  @override
  String socialProofFollowerCount(int count, String formattedCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formattedCount obserwujących',
      many: '$formattedCount obserwujących',
      few: '$formattedCount obserwujących',
      one: '$formattedCount obserwujący',
    );
    return '$_temp0';
  }

  @override
  String get feedOutageMessage =>
      'Filmy się teraz nie ładują.\nTo po naszej stronie — już to naprawiamy.';

  @override
  String get feedOfflineMessage =>
      'Jesteś offline.\nSprawdź połączenie i spróbuj ponownie.';

  @override
  String get dbFailureTitle => 'nie można odblokować lokalnej bazy danych';

  @override
  String get dbFailureAdviceResettable =>
      'Ponowne uruchomienie tego nie naprawi. Zresetowanie lokalnej bazy danych poniżej da Divine czysty start — Twoje konto zostaje.';

  @override
  String get dbFailureAdviceRestart =>
      'Uruchom Divine ponownie po odblokowaniu urządzenia. Jeśli to się powtarza, zaktualizuj aplikację lub skontaktuj się z pomocą techniczną.';

  @override
  String get dbFailureAdviceHotJournal =>
      'Spróbuj raz ponownie uruchomić Divine. Jeśli problem będzie się powtarzał, zaktualizuj aplikację lub skontaktuj się z pomocą. Twoje lokalne dane nadal są zachowane.';

  @override
  String dbFailureDiagnostic(String code) {
    return 'Diagnostyka: $code';
  }

  @override
  String get dbFailureCloseApp => 'zamknij Divine';

  @override
  String get dbFailureResetAction => 'zresetuj lokalną bazę danych';

  @override
  String get dbFailureConfirmTitle => 'zresetować lokalną bazę danych?';

  @override
  String get dbFailureConfirmBody =>
      'Twoje konto zostaje. Wersje robocze i klipy zapisane na tym urządzeniu zostaną usunięte — wiadomości i kanały wrócą z sieci.';

  @override
  String get dbFailureResetConfirm => 'zresetuj teraz lokalną bazę danych';

  @override
  String get dbFailureCancel => 'anuluj';

  @override
  String get dbFailureResetFailed =>
      'To nie zadziałało. Zamknij Divine i spróbuj ponownie.';

  @override
  String get dbFailureResetDoneTitle => 'lokalna baza danych zresetowana';

  @override
  String get dbFailureResetDoneBody =>
      'Zamknij Divine i otwórz go ponownie — następne uruchomienie utworzy nową lokalną bazę danych.';

  @override
  String get authSignInOptionsInfo => 'Informacje o opcjach logowania';

  @override
  String get authShowPassword => 'Pokaż hasło';

  @override
  String get authHidePassword => 'Ukryj hasło';

  @override
  String get followUserSemanticLabel => 'Obserwuj użytkownika';

  @override
  String get unfollowUserSemanticLabel => 'Przestań obserwować użytkownika';

  @override
  String get commentsLoadingSemanticLabel => 'Wczytywanie komentarzy';

  @override
  String get analyticsWindowAll => 'Wszystko';

  @override
  String followUserIndexedSemanticLabel(String index) {
    return 'Obserwuj użytkownika $index';
  }

  @override
  String unfollowUserIndexedSemanticLabel(String index) {
    return 'Przestań obserwować użytkownika $index';
  }

  @override
  String supporterTierMonthlyLabel(String title, String price) {
    return '$title — $price / miesiąc';
  }

  @override
  String supporterTierAnnualLabel(String title, String price) {
    return '$title — $price / rok';
  }

  @override
  String supporterTierLabel(String title, String price) {
    return '$title — $price';
  }

  @override
  String get videoDetailHiddenBySettingsTitle => 'Hidden by your settings';

  @override
  String videoDetailHiddenByHostFilterBody(String host) {
    return 'This one\'s hosted on $host, and you\'re set to only show Divine-hosted videos.';
  }

  @override
  String get videoDetailHiddenByContentFilterBody =>
      'Your content filters are hiding this one.';

  @override
  String get videoDetailHiddenByProvenanceFilterBody =>
      'We haven\'t verified that this one came from a camera, and you\'re set to only show camera-verified videos.';

  @override
  String get videoDetailHiddenShowAnyway => 'Show it anyway';

  @override
  String get videoDetailHiddenOpenSettings => 'Change setting';

  @override
  String get safetySettingsShowVerifiedOnly =>
      'Only show camera-verified videos';

  @override
  String get safetySettingsShowVerifiedOnlySubtitle =>
      'Hide videos whose camera proof we haven\'t verified. Vine archive videos are always shown.';

  @override
  String get accountStatusTitle => 'Account status';

  @override
  String get accountStatusTileSubtitleRestricted =>
      'Your account is restricted';

  @override
  String get accountStatusAllClearHeading => 'Everything looks good!';

  @override
  String get profileAccountRestricted => 'Account restricted';

  @override
  String get accountStatusSuspendedHeading => 'Your account is suspended';

  @override
  String get accountStatusSuspendedBody =>
      'You can\'t post, comment, or send messages on Divine right now. Your videos are hidden rather than deleted, and they come back if the suspension is lifted.';

  @override
  String get accountStatusBannedHeading => 'Your account is banned';

  @override
  String get accountStatusBannedBody =>
      'You can\'t post, comment, or send messages on Divine, and your videos have been taken down from Divine.';

  @override
  String get accountStatusAgeClosureHeading => 'Your account has been closed';

  @override
  String get accountStatusAgeClosureAgeRuleBody =>
      'You didn\'t do anything wrong. Divine accounts are for people 16 and older, so we\'ve closed your account and removed your videos.';

  @override
  String get accountStatusAgeClosureFamilyBody =>
      'A parent or guardian can hold their own Divine account and use it with your family. When you turn 16, you\'re welcome to make your own.';

  @override
  String get accountStatusAgeClosureMistakeBody =>
      'Ask a parent or guardian to contact us. If you\'re 16 or older, you can contact us yourself.';

  @override
  String get accountStatusRestrictedHeading => 'Your account is restricted';

  @override
  String get accountStatusRestrictedBody =>
      'Some things you can normally do on Divine are unavailable right now. Updating the app may show you more detail.';

  @override
  String get accountStatusLastKnownBody =>
      'We couldn\'t refresh your status. This is the last status we received.';

  @override
  String get accountStatusUnavailableHeading =>
      'We couldn\'t check your status';

  @override
  String get accountStatusUnavailableBody =>
      'Check your connection and try again.';

  @override
  String get accountStatusSignedOutHeading =>
      'Sign in to check your account status';

  @override
  String get accountStatusSignedOutBody =>
      'There isn\'t a signed-in account to check right now.';

  @override
  String get accountStatusKeysUnaffectedHeading =>
      'Your account still belongs to you';

  @override
  String get accountStatusKeysUnaffectedBody =>
      'This restriction applies to Divine. Your keys and your identity are yours, your followers travel with them, and you can keep using them on other apps and servers that Divine doesn\'t run.';

  @override
  String get accountAppealHeading => 'Think we got this wrong?';

  @override
  String get accountAppealBody =>
      'Contact support and tell us what happened. We may take another look, but we can’t promise the decision will change.';

  @override
  String get accountStatusMoveAccount => 'Move your account';

  @override
  String get accountStatusRetry => 'Try again';

  @override
  String get updateGentleTitle => 'Nowa aktualizacja';

  @override
  String updateGentleBody(String version) {
    return 'Wersja $version już jest';
  }

  @override
  String get updateModerateTitle =>
      'Od ostatniego sprawdzenia pojawiła się aktualizacja';

  @override
  String get updateUrgentTitle => 'Brakuje Ci ważnych poprawek';

  @override
  String get requiredUpdateTitle => 'Pora zaktualizować Divine';

  @override
  String get requiredUpdateBody =>
      'Ta wersja ma problem i nie możemy pozwolić jej dalej działać. Zaktualizuj, aby kontynuować. Twoje szkice i klipy zostają na tym urządzeniu.';

  @override
  String get requiredUpdateUnavailableTitle =>
      'Tej wersji nie można już używać';

  @override
  String get requiredUpdateUnavailableBody =>
      'Ma problem i nie możemy pozwolić jej dalej działać, a na to urządzenie nie znajdujemy jeszcze aktualizacji. Spróbuj ponownie później lub skontaktuj się z pomocą. Nie usuwaj aplikacji, bo stracisz swoje szkice i klipy.';

  @override
  String get updateNotNow => 'Nie teraz';

  @override
  String get updateAction => 'Aktualizuj';

  @override
  String get announcementViewContest => 'Zobacz konkurs';

  @override
  String get featuredFeedUnavailable =>
      'Ten polecany kanał nie jest już dostępny.';

  @override
  String updateNewIn(String version) {
    return 'Nowości w wersji $version:';
  }

  @override
  String get settingsUpdateAvailable => 'Dostępna aktualizacja';

  @override
  String get soundUploadChooseFile => 'Wybierz plik audio';

  @override
  String get soundUploadSupportedFormats => 'AAC, M4A, MP3, WAV lub FLAC';

  @override
  String get soundUploadChangeFile => 'Zmień';

  @override
  String get soundUploadReuseNotice =>
      'Każdy na Divine może użyć tego dźwięku w swoich wideo. Za każdym razem widać, że jest twój.';

  @override
  String get soundUploadShareAction => 'Udostępnij dźwięk';

  @override
  String get soundUploadShared =>
      'Twój dźwięk jest już online i zapisany w Dźwiękach.';

  @override
  String get soundUploadFailed =>
      'Nie udało się udostępnić tego dźwięku. Spróbuj ponownie.';

  @override
  String get soundUploadSignInFirst => 'Zaloguj się, aby udostępnić dźwięk.';

  @override
  String get soundUploadAccountRestricted =>
      'Twoje konto ma ograniczenia, więc tego dźwięku nie udało się udostępnić.';

  @override
  String get savedSoundDeleteConfirmTitle => 'Usunąć ten dźwięk?';

  @override
  String get savedSoundDeleteConfirmMessage =>
      'Jest twój, więc zniknie dla wszystkich z list dźwięków i podpisów na Divine. Sam plik audio na razie zostaje pod swoim linkiem, a wideo, które już go używają, zachowują swoje audio.';

  @override
  String get savedSoundDeleteForEveryone => 'Usuń dla wszystkich';

  @override
  String get savedSoundRemoveLocallyOnly => 'Usuń tylko z Dźwięków';

  @override
  String get savedSoundDeleted => 'Dźwięk usunięty';

  @override
  String get savedSoundDeleteFailed =>
      'Nie udało się usunąć tego dźwięku. Spróbuj ponownie.';

  @override
  String get savedSoundDeleteFailedNotOwner =>
      'Możesz usuwać tylko dźwięki, które sam(a) udostępniłeś(-aś).';

  @override
  String get audioPickerTypeGroup => 'Audio';

  @override
  String get soundUploadRetrySaveAction =>
      'Spróbuj ponownie zapisać w Dźwiękach';

  @override
  String get crosspostingBenefitTitle => 'Zabierz swoje loopy wszędzie';

  @override
  String get crosspostingBenefitBody =>
      'Opublikuj raz na Divine i udostępnij prosto na Instagram. Twoi ludzie już tam są — idź ich poznać. Każdy wysłany loop niesie ze sobą mały link do domu, żeby następny twórca też nas znalazł.';

  @override
  String crosspostingBenefitConnect(String platform) {
    return 'Połącz $platform';
  }

  @override
  String get crosspostingAutoTitle => 'Ustaw raz';

  @override
  String crosspostingAutoBody(String platform) {
    return 'Każdy nowy loop, który opublikujesz, trafia za ciebie na $platform — bez dodatkowych kliknięć. Dotyczy tylko loopów opublikowanych po włączeniu tej opcji.';
  }

  @override
  String get crosspostingAutoEnable => 'Włącz automatyczne';

  @override
  String get settingsAccountTitle => 'Konto';

  @override
  String get settingsWhatYouSeeTitle => 'To, co widzisz';

  @override
  String get settingsCreateShareTitle => 'Tworzenie i udostępnianie';

  @override
  String get settingsPrivacySafetyTitle => 'Prywatność i bezpieczeństwo';

  @override
  String get settingsAppPreferencesTitle => 'Ustawienia aplikacji';

  @override
  String get settingsConnectionsTitle => 'Połączenia';

  @override
  String get settingsHelpAboutTitle => 'Pomoc i informacje o Divine';

  @override
  String get settingsCreatorToolsSection => 'Narzędzia twórcy';

  @override
  String get settingsNostrNetworkSection => 'Sieć Nostr';

  @override
  String get settingsAboutDivineSection => 'O Divine';

  @override
  String get settingsAdvancedSection => 'Zaawansowane';

  @override
  String get settingsAccountSubtitle =>
      'Logowanie, tożsamość, klucze i dane konta';

  @override
  String get settingsWhatYouSeeSubtitle =>
      'Język, napisy, układ wideo i filtry';

  @override
  String get settingsCreateShareSubtitle =>
      'Nagrywanie, publikowanie i narzędzia twórcy';

  @override
  String get settingsPrivacySafetySubtitle =>
      'Dane użytkowania, moderacja i zablokowane konta';

  @override
  String get settingsAppPreferencesSubtitle =>
      'Wygląd, język, pamięć i opcje zaawansowane';

  @override
  String get settingsConnectionsSubtitle =>
      'Aplikacje, przekaźniki, serwery mediów i uprawnienia';

  @override
  String get settingsHelpAboutSubtitle =>
      'Pomoc, informacje prawne i szczegóły aplikacji';

  @override
  String get settingsDiscordTitle => 'Dołącz do naszego serwera na Discordzie';

  @override
  String get settingsDiscordSubtitle =>
      'Porozmawiaj z zespołem i społecznością Divine';

  @override
  String get settingsDiscordOpenError => 'Nie udało się otworzyć Discorda';

  @override
  String listLoopsCount(int count, String formatted) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$formatted pętli',
      many: '$formatted pętli',
      few: '$formatted pętle',
      one: '$formatted pętla',
    );
    return '$_temp0';
  }

  @override
  String peopleListsPeopleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count osoby',
      many: '$count osób',
      few: '$count osoby',
      one: '$count osoba',
    );
    return '$_temp0';
  }

  @override
  String listMemberCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count członka',
      many: '$count członków',
      few: '$count członków',
      one: '$count członek',
    );
    return '$_temp0';
  }

  @override
  String get peopleListsViewAllMembers => 'Zobacz wszystkich';

  @override
  String get peopleListsLoadFailed => 'Nie udało się wczytać tej listy.';

  @override
  String get listStatsSeparator => ' ∙ ';

  @override
  String get peopleListsExplainer =>
      'Dodaj osoby do listy, a ich najnowsze filmy trafią do jednego kanału, który każdy może oglądać.';

  @override
  String get peopleListsPublicNotice =>
      'Ta lista jest publiczna. Każdy może zobaczyć jej nazwę, opis i osoby na niej.';

  @override
  String get peopleListsPeopleLabel => 'Osoby';

  @override
  String get peopleListsPeopleNone => 'Nie dodano żadnych osób';

  @override
  String get peopleListsSessionChanged =>
      'Twoje konto lub dostęp do listy uległy zmianie. Otwórz tę stronę ponownie, aby kontynuować.';

  @override
  String get listMemberNamesSeparator => ', ';

  @override
  String listCardSemanticLabel(String name, String visibility, String count) {
    String _temp0 = intl.Intl.selectLogic(
      visibility,
      {
        'private': '$name, Prywatna, $count',
        'other': '$name, $count',
      },
    );
    return '$_temp0';
  }

  @override
  String postPublishCrosspostReconnect(int count, String platforms) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Połącz ponownie te konta w ustawieniach crosspostingu, aby kontynuować publikowanie: $platforms.',
      many:
          'Połącz ponownie te konta w ustawieniach crosspostingu, aby kontynuować publikowanie: $platforms.',
      few:
          'Połącz ponownie te konta w ustawieniach crosspostingu, aby kontynuować publikowanie: $platforms.',
      one:
          'Połącz ponownie $platforms w ustawieniach crosspostingu, aby kontynuować publikowanie.',
    );
    return '$_temp0';
  }

  @override
  String get subtitleMachineTranslated => 'Tłumaczenie maszynowe';

  @override
  String get ideasNeedIdeas => 'Potrzebujesz pomysłów?';

  @override
  String get ideasHide => 'Ukryj pomysły';

  @override
  String get ideasFromVideo => 'Z mojego filmu';

  @override
  String get ideasSurprise => 'Zaskocz mnie';

  @override
  String get ideasPrepare => 'Przygotuj sugestie na urządzeniu';

  @override
  String get ideasUnavailable =>
      'Pomysły z filmu są teraz niedostępne. Spróbuj Zaskocz mnie.';

  @override
  String get ideasSourceVideo => 'Na podstawie Twojego filmu';

  @override
  String get ideasSourceTranscript => 'Na podstawie Twojej transkrypcji';

  @override
  String get ideasSourcePremade => 'Trochę inspiracji';

  @override
  String get ideasUseBoth => 'Użyj obu';

  @override
  String get ideasMore => 'Więcej pomysłów';

  @override
  String get ideasGenerateTranscript => 'Wygeneruj transkrypcję';

  @override
  String get ideasEditTranscript => 'Edytuj transkrypcję';

  @override
  String get ideasTranscript => 'Transkrypcja do pomysłów';

  @override
  String get ideasTranscriptionNotice =>
      'Transkrypcja korzysta z usługi Divine, a w razie potrzeby z urządzenia. Sugestie tekstu pozostają na telefonie. Nie doda to napisów do posta.';

  @override
  String get ideasApplied => 'Pomysł dodany. Nadaj mu swój styl.';

  @override
  String get ideasUndo => 'Cofnij';

  @override
  String get ideasTitleOne => 'Mała chwila';

  @override
  String get ideasDescriptionOne => 'Chcę się tym podzielić.';

  @override
  String get ideasTitleTwo => 'No to start';

  @override
  String get ideasDescriptionTwo => 'Mały fragment mojego dnia.';

  @override
  String get ideasTitleThree => 'Do zapętlenia';

  @override
  String get ideasDescriptionThree => 'Chwila warta zachowania.';

  @override
  String get ideasTitleFour => 'Moje dzieło';

  @override
  String get ideasDescriptionFour => 'Mała rzecz ode mnie.';

  @override
  String get ideasTitleFive => 'Bez wielkich wyjaśnień';

  @override
  String get ideasDescriptionFive => 'Po prostu chcę się podzielić.';

  @override
  String get ideasTitleSix => 'Odrobina dzisiaj';

  @override
  String get ideasDescriptionSix => 'Zostawiam to tutaj.';

  @override
  String messagesRoomsUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Pokoje, $displayCount nieprzeczytanej wiadomości',
      many: 'Pokoje, $displayCount nieprzeczytanych wiadomości',
      few: 'Pokoje, $displayCount nieprzeczytane wiadomości',
      one: 'Pokoje, $displayCount nieprzeczytana wiadomość',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomNewCount(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nieprzeczytane: $displayCount',
      many: 'Nieprzeczytane: $displayCount',
      few: 'Nieprzeczytane: $displayCount',
      one: 'Nieprzeczytane: $displayCount',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomUnreadLabel(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount nieprzeczytanej wiadomości',
      many: '$displayCount nieprzeczytanych wiadomości',
      few: '$displayCount nieprzeczytane wiadomości',
      one: '$displayCount nieprzeczytana wiadomość',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomLatestMessage(String author, String message) {
    return '$author: $message';
  }

  @override
  String messagesRoomContributors(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount osoby',
      many: '$displayCount osób',
      few: '$displayCount osoby',
      one: '$displayCount osoba',
    );
    return '$_temp0';
  }

  @override
  String messagesRoomRecentMessages(int count, String displayCount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$displayCount wiadomości',
      many: '$displayCount wiadomości',
      few: '$displayCount wiadomości',
      one: '$displayCount wiadomość',
    );
    return '$_temp0';
  }

  @override
  String get messagesRoomActivityPeriod => 'Ostatnie 24 godz.';

  @override
  String get messagesRoomLoading => 'Sprawdzanie aktywności…';

  @override
  String get messagesRoomLoadFailed => 'Nie udało się wczytać aktywności.';

  @override
  String get messagesRoomEmpty =>
      'Ostatnio nie było wiadomości. Przywitaj się.';

  @override
  String get messagesDirect => 'Bezpośrednie';

  @override
  String get messagesRooms => 'Pokoje';

  @override
  String messagesRoomsWithUnread(String badge) {
    return 'Pokoje ($badge)';
  }

  @override
  String get messagesPublicTestRooms => 'Publiczne pokoje testowe';

  @override
  String get messagesPublicTestDisclosure =>
      'Te pokoje testowe są publiczne. Każdy, kto ma dostęp, może czytać Twoje wiadomości.';

  @override
  String get messagesNoRooms => 'Nie ma jeszcze pokoi';

  @override
  String get messagesRoomConnectionError =>
      'Nie można połączyć się z tym pokojem. Sprawdź połączenie i spróbuj ponownie.';

  @override
  String get followedHashtagsTitle => 'Obserwowane hashtagi';

  @override
  String get manageHashtags => 'Zarządzaj hashtagami';

  @override
  String get followedHashtagsEmpty =>
      'Obserwuj hashtag na jego stronie, aby znaleźć go tutaj.';

  @override
  String get soundRequestAction => 'Poproś o ten dźwięk';

  @override
  String get soundRequestTitle => 'Ktoś chce użyć Twojego dźwięku';

  @override
  String get soundRequestDescription =>
      'Zezwól na ponowne użycie dźwięku z tego filmu, aby każdy mógł tworzyć z nim remiksy.';

  @override
  String get soundRequestEnable => 'Zezwól na używanie dźwięku';

  @override
  String get soundRequestSent => 'Prośba o dźwięk wysłana';

  @override
  String get soundReadyTitle => 'Dźwięk, o który prosisz, jest gotowy';

  @override
  String get soundReadyDescription =>
      'Użyj go w kolejnym filmie lub zapisz w bibliotece dźwięków.';

  @override
  String get soundReadyUse => 'Użyj tego dźwięku';

  @override
  String get soundReadySave => 'Zapisz w Moich dźwiękach';

  @override
  String get soundRequestSaved => 'Zapisano';

  @override
  String get inboxRequestsMarkAllReadShort =>
      'Oznacz wszystkie jako przeczytane';

  @override
  String get inboxRequestsDismissed => 'Odłożone';

  @override
  String get inboxRequestsDismissedEmpty => 'Brak odłożonych rozmów';

  @override
  String get inboxRequestDismiss => 'Odłóż';

  @override
  String get inboxRequestRestore => 'Przywróć';

  @override
  String get inboxThreadMarkRead => 'Oznacz jako przeczytane';

  @override
  String get inboxThreadMarkedRead => 'Oznaczono jako przeczytane';

  @override
  String get videoEditorLayoutLabel => 'Układ';

  @override
  String get videoEditorOpenLayoutSemanticLabel =>
      'Ułóż klipy na podzielonym ekranie';

  @override
  String get videoEditorMakeSquareLabel => 'Kwadratowy';

  @override
  String get videoEditorMakeVerticalLabel => 'Pionowy';

  @override
  String get videoEditorMakeSquareSemanticLabel => 'Zmień wideo na kwadratowe';

  @override
  String get videoEditorMakeVerticalSemanticLabel => 'Zmień wideo na pionowe';

  @override
  String get videoEditorMadeSquareAnnouncement => 'Wideo jest teraz kwadratowe';

  @override
  String get videoEditorMadeVerticalAnnouncement => 'Wideo jest teraz pionowe';

  @override
  String get videoEditorLayoutTitle => 'Układ';

  @override
  String get videoEditorLayoutCloseSemanticLabel => 'Zamknij układ';

  @override
  String get videoEditorLayoutDoneSemanticLabel => 'Wstaw układ';

  @override
  String get videoEditorLayoutPresetSideBySide => 'Obok siebie';

  @override
  String get videoEditorLayoutPresetStacked => 'Jeden nad drugim';

  @override
  String get videoEditorLayoutPresetThreeStacked => 'Trzy rzędy';

  @override
  String get videoEditorLayoutPresetOneOverTwo => 'Jeden nad dwoma';

  @override
  String get videoEditorLayoutPresetGrid => 'Siatka z czterech';

  @override
  String get videoEditorLayoutPresetThreeColumns => 'Trzy obok siebie';

  @override
  String get videoEditorLayoutPresetTwoOverOne => 'Dwa nad jednym';

  @override
  String get videoEditorLayoutPresetOneBesideTwo => 'Jeden obok dwóch';

  @override
  String get videoEditorLayoutPresetTwoBesideOne => 'Dwa obok jednego';

  @override
  String get videoEditorLayoutPresetOneOverThree => 'Jeden nad trzema';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopLeft =>
      'Obraz w obrazie, w lewym górnym rogu';

  @override
  String get videoEditorLayoutPresetPictureInPictureTopRight =>
      'Obraz w obrazie, w prawym górnym rogu';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomLeft =>
      'Obraz w obrazie, w lewym dolnym rogu';

  @override
  String get videoEditorLayoutPresetPictureInPictureBottomRight =>
      'Obraz w obrazie, w prawym dolnym rogu';

  @override
  String get videoEditorLayoutPresetSlantedSideBySide =>
      'Obok siebie po skosie';

  @override
  String get videoEditorLayoutPresetSlantedStacked =>
      'Jeden nad drugim po skosie';

  @override
  String get videoEditorLayoutPresetSlantedThreeStacked =>
      'Trzy rzędy po skosie';

  @override
  String get videoEditorLayoutPresetFourColumns => 'Cztery obok siebie';

  @override
  String get videoEditorLayoutPresetFourStacked => 'Cztery rzędy';

  @override
  String get videoEditorLayoutPresetThreeOverOne => 'Trzy nad jednym';

  @override
  String get videoEditorLayoutPresetOneBesideThree => 'Jeden obok trzech';

  @override
  String get videoEditorLayoutPresetThreeBesideOne => 'Trzy obok jednego';

  @override
  String get videoEditorLayoutPresetCircleTopLeft =>
      'Okrągłe okno, w lewym górnym rogu';

  @override
  String get videoEditorLayoutPresetCircleTopRight =>
      'Okrągłe okno, w prawym górnym rogu';

  @override
  String get videoEditorLayoutPresetCircleBottomLeft =>
      'Okrągłe okno, w lewym dolnym rogu';

  @override
  String get videoEditorLayoutPresetCircleBottomRight =>
      'Okrągłe okno, w prawym dolnym rogu';

  @override
  String get videoEditorLayoutPresetTwoCircles => 'Dwa okrągłe okna';

  @override
  String get videoEditorLayoutPresetThreeCircles => 'Trzy okrągłe okna';

  @override
  String videoEditorLayoutCellSemanticLabel(String number) {
    return 'Komórka $number';
  }

  @override
  String videoEditorLayoutCellEmptySemanticLabel(String number) {
    return 'Komórka $number, pusta';
  }

  @override
  String get videoEditorLayoutReplaceClipLabel => 'Zamień klip w komórce';

  @override
  String get videoEditorLayoutRemoveClipLabel => 'Usuń klip z komórki';

  @override
  String get videoEditorLayoutGapLabel => 'Odstęp';

  @override
  String get videoEditorLayoutBorderColorLabel => 'Kolor obramowania';

  @override
  String get videoEditorLayoutApplying => 'Układanie klipów…';

  @override
  String videoEditorLayoutApplyStep(String step, String count) {
    return 'Krok $step z $count';
  }

  @override
  String get videoEditorLayoutFailed =>
      'Nie udało się wstawić układu. Spróbuj jeszcze raz.';

  @override
  String get videoEditorLayoutClipsDidNotFit =>
      'Nie wszystkie klipy się zmieściły — wszystkie komórki są zajęte.';

  @override
  String userRowPosted(String time) {
    return 'Opublikowano $time';
  }

  @override
  String get inboxActionLeaveGroup => 'Opuść grupę';

  @override
  String get inboxGroupMemberNamesSeparator => ', ';

  @override
  String get inboxGroupMembers => 'Członkowie grupy';

  @override
  String get inboxRenameGroup => 'Zmień nazwę grupy';

  @override
  String get inboxGroupNameLabel => 'Nazwa grupy';

  @override
  String get inboxRenameGroupSave => 'Zapisz';

  @override
  String get inboxRenameGroupFailed =>
      'Nie udało się zmienić nazwy grupy. Spróbuj ponownie.';

  @override
  String inboxGroupRenamedByYou(String name) {
    return 'Nazwa grupy została przez Ciebie zmieniona na „$name”';
  }

  @override
  String inboxGroupRenamedBy(String sender, String name) {
    return '$sender: nowa nazwa grupy – „$name”';
  }

  @override
  String inboxGroupRenamed(String name) {
    return 'Nowa nazwa grupy: „$name”';
  }

  @override
  String get inboxLeaveGroupConfirmTitle => 'Opuścić grupę?';

  @override
  String get inboxLeaveGroupConfirmBody =>
      'Zniknie z Twojej skrzynki odbiorczej, a nowe wiadomości jej nie przywrócą. Napisz w niej ponownie, aby wrócić. Pozostali nie dostaną powiadomienia.';

  @override
  String get inboxLeaveGroupConfirmConfirm => 'Opuść';

  @override
  String get inboxLeftGroup => 'Opuszczono grupę';

  @override
  String get listPrivateConversionTooLarge =>
      'Ta lista jest zbyt duża, by ustawić ją jako prywatną. Najpierw usuń kilka filmów. Twoje zmiany pozostają tutaj i nie zostały jeszcze zapisane.';

  @override
  String get listsDiscoveryLoadingLabel => 'Wczytywanie list';

  @override
  String get listsDiscoveryEmpty =>
      'Tym razem nie pojawiła się żadna lista. Pociągnij, aby odświeżyć.';

  @override
  String get listSearchPeopleUnavailable => 'Listy osób są teraz niedostępne.';

  @override
  String get listSearchVideosUnavailable =>
      'Listy filmów są teraz niedostępne.';

  @override
  String get authAccountCleanupFailed =>
      'Nie udało się usunąć danych poprzedniego konta. Spróbuj ponownie.';

  @override
  String get peopleListsAddPeopleSearchHint => 'Szukaj osób';

  @override
  String peopleListsRemovePersonSemanticLabel(String name) {
    return 'Usuń $name z listy';
  }

  @override
  String get peopleListsMembershipUpdateFailed =>
      'Nie udało się zaktualizować listy. Spróbuj ponownie.';

  @override
  String peopleListsAddPersonSemanticLabel(String name) {
    return 'Dodaj $name do listy';
  }

  @override
  String get listMakePublicLabel => 'Ustaw jako publiczną';

  @override
  String get listMakePublicSubtitle => 'Pozwól innym zobaczyć tę listę';

  @override
  String get listVideoNotAdded =>
      'Twoja lista została utworzona, ale ten film nie został dodany.';

  @override
  String get listPrivateCollaboratorsWarning =>
      'Ustawienie tej listy jako prywatnej usunie też jej współtwórców.';

  @override
  String get listVideoPendingSync =>
      'Twoja lista i film są zapisane tutaj. Film czeka na synchronizację.';

  @override
  String get listRetrySync => 'Synchronizuj teraz';

  @override
  String get listRelayBlocked =>
      'Przekaźnik odrzucił tę zmianę. Twoje zmiany są zapisane na tym urządzeniu.';

  @override
  String get listConflictNotice =>
      'Ta lista została zmieniona gdzie indziej. Twoje lokalne zmiany są nadal tutaj zapisane.';

  @override
  String get listUseLatestVersion => 'Użyj najnowszej zsynchronizowanej listy';

  @override
  String get listDiscardDraftConfirmation =>
      'Twoje lokalne zmiany zostaną odrzucone i zastąpione najnowszą zsynchronizowaną listą.';

  @override
  String get listDiscardLocalEdits => 'Odrzuć lokalne zmiany';

  @override
  String get listPermissionsUnconfirmed =>
      'Nie udało się potwierdzić tej zmiany. Spróbuj ponownie.';

  @override
  String get listRecoveryPending =>
      'Ta lista ma zmiany oczekujące na synchronizację.';

  @override
  String get listPermissionsRecoveryPending =>
      'Zmiana została zaakceptowana. Dotknij Synchronizuj teraz, aby dokończyć zapisywanie. Do tego czasu edycja jest wstrzymana.';

  @override
  String get listRecoveryReadOnly =>
      'Niektóre zapisane zmiany na listach filmów wymagają odzyskania. Możesz przeglądać listy filmów, ale edycja jest wstrzymana.';

  @override
  String get listAddToLists => 'Dodaj do list';

  @override
  String get accountDeletionProcessingSignOutFailed =>
      'Usuwanie twojego konta trwa, ale nie udało się dokończyć wylogowania. Spróbuj ponownie.';

  @override
  String get accountDeletionCompletedStillSignedIn =>
      'Twoje konto Divine zostało usunięte, ale twoja sesja na tym urządzeniu jest nadal aktywna. Spróbuj ponownie.';

  @override
  String get videoEditorLoopRepairSmoothed => 'Pętla wygładzona';

  @override
  String get videoEditorLoopRepairProgress => 'Wyrównywanie pętli…';

  @override
  String videoEditorLoopRepairTrimmed(String seconds) {
    return 'Pętla wygładzona. Usunięto $seconds s.';
  }

  @override
  String get notificationFromDivine => 'Od Divine';

  @override
  String get announcementUnavailable => 'To ogłoszenie nie jest już dostępne.';

  @override
  String get challengeTitle => 'Challenges';

  @override
  String get challengeTestNotice =>
      'Test build. Some challenges and entries may be missing.';

  @override
  String get challengeOpenLink => 'Open a challenge link';

  @override
  String get challengeLinkLabel => 'Challenge naddr or Divine link';

  @override
  String get challengeUnavailable =>
      'This challenge is unavailable. Refresh to check its current rules.';

  @override
  String get challengeSignIn => 'Sign in to view and enter a challenge.';

  @override
  String get challengeRecord => 'Record a video';

  @override
  String get challengeChoose => 'Choose one of your videos';

  @override
  String get challengeReview => 'Review your entry';

  @override
  String get challengeWithdraw => 'Withdraw entry';

  @override
  String get challengeWithdrawReview => 'Review withdrawal';

  @override
  String get challengeWithdrawConfirm => 'Confirm withdrawal';

  @override
  String get challengeWithdrawExplanation =>
      'This withdraws this entry. Your video stays published.';

  @override
  String get challengeEmpty => 'No visible entries on the relays checked.';

  @override
  String get challengeNoVideos => 'No published videos found for your account.';

  @override
  String get challengeRules => 'Current rules';

  @override
  String get challengeOwner => 'Signing account';

  @override
  String get challengeVideoRevision => 'Video revision';

  @override
  String get challengeRulesRevision => 'Rules revision';

  @override
  String get challengeRetry => 'Retry delivery';

  @override
  String get challengePending => 'Delivery pending';

  @override
  String get challengeSubmitted => 'Submitted to a challenge relay';

  @override
  String get challengeIndexing => 'Indexing not yet confirmed';

  @override
  String get challengeIndexed => 'Indexing confirmed';

  @override
  String get challengeWithdrawn => 'Withdrawal submitted';

  @override
  String get challengeRecover => 'Review your published video';

  @override
  String get challengeEntries => 'Entries';

  @override
  String get challengeWinnerUnavailable => 'Selected entry unavailable';

  @override
  String get challengePlay => 'Play video';

  @override
  String get challengeOpen => 'Open for entries';

  @override
  String get challengeScheduled => 'Not open yet';

  @override
  String get challengeClosed => 'Entries closed';

  @override
  String get challengeCancelled => 'Challenge cancelled';

  @override
  String get challengeResult => 'Results published';

  @override
  String get challengeChanged =>
      'Rules changed — review the current rules again.';

  @override
  String get challengePaused => 'Delivery paused. Your signed entry is saved.';

  @override
  String get challengeBlocked =>
      'This action is unavailable under current account or content rules.';

  @override
  String get challengeOwnerChanged =>
      'The signing account changed. Return with the original account.';

  @override
  String get challengeFailed =>
      'Could not complete the action. Your published video is unchanged.';

  @override
  String get challengeTooLarge =>
      'This video or rules snapshot is too large for an entry.';

  @override
  String get challengeReviewRequired =>
      'Review the current rules and exact video before submitting.';

  @override
  String get challengeYourAccount => 'Your current account';

  @override
  String get challengePreviewUnavailable =>
      'This video cannot be previewed right now. Try again before submitting.';

  @override
  String get challengePublicConsent =>
      'Your entry will be public and linked to this video and these rules.';

  @override
  String get challengeDetails => 'Technical details';

  @override
  String challengeLocalDeadline(String deadline, String timeZone) {
    return 'Deadline: $deadline ($timeZone)';
  }

  @override
  String get challengeEnter => 'Enter challenge';

  @override
  String get challengeEnterVideo => 'Enter this video';

  @override
  String get challengeOrganizer => 'Organizer';

  @override
  String get challengeAllRules => 'Show all rules';

  @override
  String get challengeWinners => 'Winners';

  @override
  String get challengeAwaitingResults => 'Awaiting results';

  @override
  String challengeOrganizerTimezone(String timeZone) {
    return 'Organizer timezone: $timeZone';
  }

  @override
  String challengeOrganizerTime(String deadline, String timeZone) {
    return 'Organizer time: $deadline ($timeZone)';
  }

  @override
  String get creatorHighlightLabel => 'Twój moment dnia';

  @override
  String creatorHighlightCreatedToday(int count) {
    return 'Twoje dzisiejsze filmy: $count.';
  }

  @override
  String creatorHighlightCreationDays(int count) {
    return 'Dni twórczości w tym tygodniu: $count. Twórz dalej.';
  }

  @override
  String creatorHighlightWeeklyViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Łączna liczba wyświetleń do tej pory filmów opublikowanych przez ciebie w tym tygodniu: $countString.';
  }

  @override
  String get creatorHighlightTopVideo =>
      'Najczęściej oglądany z twoich filmów opublikowanych w tym tygodniu';

  @override
  String creatorHighlightTopVideoViews(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Wyświetlenia do tej pory: $countString i wciąż przybywa.';
  }

  @override
  String creatorHighlightWeeklyLikes(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Łączna liczba polubień do tej pory filmów opublikowanych przez ciebie w tym tygodniu: $countString.';
  }

  @override
  String creatorHighlightWeeklyComments(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Łączna liczba komentarzy do tej pory pod filmami opublikowanymi przez ciebie w tym tygodniu: $countString.';
  }

  @override
  String get creatorHighlightAnalytics => 'Zobacz swoje statystyki';

  @override
  String get creatorHighlightInvite => 'Zaproś bliskie ci osoby';

  @override
  String get inviteFriendsTitle => 'Zaproś bliskie ci osoby';

  @override
  String get inviteFriendsMessageLabel => 'Twoja wiadomość';

  @override
  String get inviteFriendsDefaultMessage =>
      'Pamiętasz Vine? Wrócił, a do tego zakazali AI!';

  @override
  String inviteFriendsLinkNote(String url) {
    return 'Twój link zostanie dodany na końcu: $url';
  }

  @override
  String get inviteFriendsShare => 'Udostępnij';

  @override
  String get inviteFriendsShareFailed =>
      'Nie udało się otworzyć udostępniania. Spróbuj ponownie.';

  @override
  String get messagesPublicRoomsDisclosure =>
      'These rooms are public. Anyone with access can read your messages, and rooms linked to Discord show them there with your name and profile picture.';

  @override
  String get messagesRoomRetiredDraft =>
      'This older message wasn’t confirmed. Restore it as a draft to send again.';

  @override
  String get messagesRoomRestoreDraft => 'Restore draft';

  @override
  String get messagesRoomDiscardDraft => 'Discard draft';

  @override
  String dmVideoOutcomeInChat(String chat, String outcome) {
    return '$chat: $outcome';
  }

  @override
  String get collabRoomInviteDmBody =>
      'Zróbmy razem wideo! Otwórz Divine, dołącz do mojego pokoju i nagraj swoją część.';

  @override
  String get collabRoomJoinDmBody =>
      'Wchodzę w to! Nie mogę się doczekać, aż nagram swoją część.';

  @override
  String get collabRoomDeclineDmBody => 'Tym razem odpadam. Bawcie się dobrze!';

  @override
  String get collabRoomLeaveDmBody =>
      'Wyszłam/wyszedłem z naszego pokoju wideo.';

  @override
  String get collabRoomStartedDmBody =>
      'Nagrywamy! Otwórz Divine i nagraj swoją część.';

  @override
  String get collabRoomPostedDmBody =>
      'Nasze wideo jest już opublikowane! Dzięki, że w tym jesteś.';

  @override
  String get collabRoomCancelledDmBody => 'Odwołuję nasz pokój wideo.';

  @override
  String get collabRoomUpdatedDmBody =>
      'W naszym pokoju wideo coś się zmieniło. Otwórz Divine i zobacz.';

  @override
  String get collabRoomCameraMode => 'Razem';

  @override
  String get collabRoomTitle => 'Zróbcie to razem';

  @override
  String get collabRoomMissing => 'Tego pokoju już nie ma.';

  @override
  String get collabRoomYou => 'Ty';

  @override
  String get collabRoomHost => 'Gospodarz';

  @override
  String get collabRoomStatusInvited => 'Zaproszenie wysłane';

  @override
  String get collabRoomStatusJoined => 'W środku';

  @override
  String get collabRoomStatusPartIn => 'Część dotarła';

  @override
  String get collabRoomStatusDeclined => 'Nie da rady';

  @override
  String get collabRoomStatusLeft => 'Wyjście z pokoju';

  @override
  String get collabRoomStatusRemoved => 'Nie tym razem';

  @override
  String get collabRoomPickLayout => 'Wybierz układ';

  @override
  String get collabRoomStartButton => 'Zacznij nagrywać';

  @override
  String get collabRoomStartHint =>
      'Zacznij, gdy ktoś dołączy. Kto do tego czasu nie dołączy, tym razem odpada.';

  @override
  String get collabRoomWaitingForHost => 'Czekamy na rozpoczęcie nagrywania.';

  @override
  String get collabRoomJoinButton => 'Dołącz';

  @override
  String get collabRoomLeaveButton => 'Opuść pokój';

  @override
  String get collabRoomFilmPartButton => 'Nagraj moją część';

  @override
  String get collabRoomRefilmPartButton => 'Nagraj jeszcze raz';

  @override
  String get collabRoomFilmHint =>
      'Każdy nagrywa swoją część. Zostanie przycięta do kształtu twojego pola.';

  @override
  String get collabRoomComposeButton => 'Złóż w całość';

  @override
  String get collabRoomComposeWaiting => 'Czekamy na części wszystkich.';

  @override
  String get collabRoomSoundHint => 'Dotknij części, aby użyć jej dźwięku.';

  @override
  String get collabRoomSoundSemanticLabel => 'Użyj dźwięku tej części';

  @override
  String get collabRoomRemoveMember => 'Usuń';

  @override
  String get collabRoomCancelButton => 'Odwołaj';

  @override
  String get collabRoomCancelConfirmTitle => 'Odwołać to wideo?';

  @override
  String get collabRoomCancelConfirmBody => 'Pokój zamknie się dla wszystkich.';

  @override
  String get collabRoomPickNewLayout =>
      'Ktoś odpadł. Wybierz układ dla tych, którzy zostali.';

  @override
  String get collabRoomPickLayoutForAll =>
      'Ktoś dołączył. Wybierz układ dla wszystkich.';

  @override
  String get collabRoomComposing => 'Składanie w całość…';

  @override
  String get collabRoomComposeFailed =>
      'Nie udało się złożyć wideo. Spróbuj ponownie.';

  @override
  String get collabRoomPosted =>
      'To wideo jest opublikowane. Świetna robota, ekipo!';

  @override
  String get collabRoomCancelled => 'Ten pokój został odwołany.';

  @override
  String get collabRoomActionFailed =>
      'Nie udało się. Sprawdź połączenie i spróbuj ponownie.';

  @override
  String get collabRoomRemovedYou => 'Tym razem cię tu nie ma.';

  @override
  String get collabRoomDeclinedYou => 'Odrzucono to zaproszenie.';

  @override
  String get collabRoomPartSent =>
      'Twoja część dotarła. Teraz wszystko zostanie złożone w całość.';

  @override
  String get collabRoomPartTitle => 'Twoja część';

  @override
  String get collabRoomPartRendering => 'Przygotowywanie twojej części…';

  @override
  String get collabRoomPartRenderFailed =>
      'Nie udało się przygotować twojej części.';

  @override
  String get collabRoomPartSendButton => 'Wyślij moją część';

  @override
  String collabRoomPartUploading(String progress) {
    return 'Przesyłanie twojej części… $progress';
  }

  @override
  String get collabRoomPartUploaded => 'Przesłano. Gotowe do wysłania.';

  @override
  String get collabRoomInviteAgain => 'Zaproś ponownie';

  @override
  String get collabRoomLeaveConfirmTitle => 'Opuścić ten pokój?';

  @override
  String get collabRoomLeaveConfirmBody =>
      'Tylko gospodarz może zaprosić cię z powrotem.';

  @override
  String get collabRoomPartSendFailed =>
      'Nie udało się wysłać twojej części. Spróbuj ponownie.';

  @override
  String get collabRoomLobbyTitle => 'Zróbcie wideo razem';

  @override
  String get collabRoomLobbyBody =>
      'Zaproś do 3 znajomych. Każdy nagrywa swoją część, a wszystko łączy się w jedno wideo z podzielonym ekranem.';

  @override
  String get collabRoomLobbyBodyShort =>
      'Do 3 znajomych osób. Jedno wideo z podzielonym ekranem.';

  @override
  String get collabRoomLobbyInvite => 'Zaproś znajomych';

  @override
  String get collabRoomInvitePickerTitle => 'Kto wchodzi?';

  @override
  String get collabRoomTileHosting => 'Twój pokój';

  @override
  String get collabRoomTileGuest => 'Pokój znajomej osoby';

  @override
  String collabRoomTileOwner(String name) {
    return 'Pokój: $name';
  }

  @override
  String get collabRoomTileInvited => 'Masz zaproszenie';

  @override
  String collabRoomTilePartsIn(String done, String total) {
    return 'Nagrywanie części · $done z $total';
  }

  @override
  String get collabRoomPhaseLobby => 'Czekamy, aż ktoś dołączy';

  @override
  String get collabRoomPhaseReady => 'Wszystko gotowe do nagrywania';

  @override
  String get collabRoomPhaseWaitingForHost =>
      'Czekamy na rozpoczęcie nagrywania';

  @override
  String get collabRoomCreateFailed =>
      'Nie udało się wysłać zaproszeń. Spróbuj ponownie.';

  @override
  String get collabRoomInviteCardTitle => 'Zróbmy razem wideo';

  @override
  String get collabRoomInviteCardBody =>
      'Dołącz do pokoju, a każdy nagra swoją część.';

  @override
  String get collabRoomOpenButton => 'Otwórz pokój';

  @override
  String get collabRoomCallMute => 'Wycisz';

  @override
  String get collabRoomCallUnmute => 'Wyłącz wyciszenie';

  @override
  String get collabRoomCallCameraOn => 'Włącz kamerę';

  @override
  String get collabRoomCallCameraOff => 'Wyłącz kamerę';

  @override
  String get collabRoomCallConnecting => 'Łączenie rozmowy…';

  @override
  String get collabRoomCallFailed =>
      'Nie udało się rozpocząć rozmowy. Sprawdź, czy Divine może używać mikrofonu.';

  @override
  String get collabRoomCallUnreachable =>
      'Nie udało się połączyć z pozostałymi. Sprawdź połączenie i spróbuj ponownie.';

  @override
  String get collabRoomCallJoin => 'Dołącz do rozmowy';

  @override
  String get collabRoomCallCameraFailed => 'Nie udało się włączyć kamery.';

  @override
  String get collabRoomCallMuted => 'Wyciszony mikrofon';

  @override
  String get collabRoomSwapSeatHint =>
      'Dotknij dwóch miejsc w układzie, aby je zamienić.';

  @override
  String get collabRoomSwapSeatSemanticLabel => 'Zamień to miejsce';

  @override
  String get collabRoomArrangementSideBySide => 'Obok siebie';

  @override
  String get collabRoomArrangementSeries => 'Jedna po drugiej';

  @override
  String get collabRoomPartLengthLabel => 'Każda część';

  @override
  String get collabRoomSwapOrderHint =>
      'Dotknij dwóch części, aby zamienić ich kolejność.';

  @override
  String collabRoomFilmSeriesHint(String seconds) {
    return 'Każdy nagrywa swoją część, do $seconds s. Części lecą jedna po drugiej.';
  }

  @override
  String get collabRoomSeriesReadyHint =>
      'Wszystkie części są. Złóż je w całość!';

  @override
  String get badgeDiscoveryTitle => 'Odznaki łączą ludzi';

  @override
  String get badgeDiscoveryBody =>
      'Każdy może tworzyć i przyznawać odznaki. Ty wybierasz, które pojawią się na twoim profilu. Odkryj odznakę, poznaj jej społeczność i obserwuj jej członków.';

  @override
  String get badgeDiscoveryMyBadges => 'Moje odznaki';

  @override
  String get badgeDiscoveryEmpty =>
      'Nie znaleziono jeszcze społeczności. Przeciągnij w dół, aby spróbować ponownie.';

  @override
  String get badgeCommunityFollowHint =>
      'Dodaje filmy społeczności do aktualności Obserwowani. Osoby obserwujesz osobno.';

  @override
  String get badgeOfficialLabel => 'Oficjalna';

  @override
  String badgeDiscoveryCardLabel(String badgeName, String issuerName) {
    return '$badgeName, $issuerName';
  }

  @override
  String badgeDiscoveryOfficialCardLabel(
    String badgeName,
    String issuerName,
    String officialLabel,
  ) {
    return '$badgeName, $issuerName, $officialLabel';
  }

  @override
  String badgeDiscoveryWebsiteLabel(String website) {
    return 'Dowiedz się więcej na $website';
  }

  @override
  String badgeDiscoveryVideosLabel(String badgeName) {
    return 'Filmy społeczności $badgeName';
  }

  @override
  String get menuBarEdit => 'Edycja';

  @override
  String get menuBarUndo => 'Cofnij';

  @override
  String get menuBarRedo => 'Ponów';

  @override
  String get menuBarCut => 'Wytnij';

  @override
  String get menuBarCopy => 'Kopiuj';

  @override
  String get menuBarPaste => 'Wklej';

  @override
  String get menuBarSelectAll => 'Zaznacz wszystko';

  @override
  String get menuBarView => 'Widok';

  @override
  String get menuBarVideo => 'Wideo';

  @override
  String get menuBarPreviousVideo => 'Poprzednie wideo';

  @override
  String get menuBarNextVideo => 'Następne wideo';

  @override
  String get menuBarPlayPause => 'Odtwórz/wstrzymaj';

  @override
  String get menuBarMute => 'Wycisz';

  @override
  String get menuBarUnmute => 'Włącz dźwięk';

  @override
  String get menuBarWindow => 'Okno';

  @override
  String get menuBarHelp => 'Pomoc';

  @override
  String get emailConfirmationTitle => 'Potwierdź swój e-mail';

  @override
  String emailConfirmationProfileSubtitle(String email) {
    return 'Wysłaliśmy link na adres $email. Dotknij go, żeby odblokować wiadomości i mieć pewność, że zawsze wrócisz na swoje konto.';
  }

  @override
  String get emailConfirmationResendButton => 'Wyślij e-mail ponownie';

  @override
  String emailConfirmationNotice(String email) {
    return 'Jesteś w środku! Sprawdź skrzynkę $email, żeby potwierdzić konto.';
  }

  @override
  String get emailConfirmationResendSent =>
      'Prośba o potwierdzenie przyjęta. Sprawdź skrzynkę odbiorczą.';

  @override
  String get emailConfirmationResendFailed =>
      'Nie udało się wysłać. Spróbuj ponownie za chwilę.';

  @override
  String get emailConfirmationMessagesTitle =>
      'Potwierdź e-mail, żeby zacząć pisać wiadomości';

  @override
  String emailConfirmationMessagesBody(String email) {
    return 'Dotknij linku, który wysłaliśmy na adres $email. Potem możesz pisać do woli.';
  }

  @override
  String get emailConfirmationCheckInbox =>
      'Poszukaj linku potwierdzającego w skrzynce odbiorczej.';

  @override
  String get emailConfirmationDone =>
      'E-mail potwierdzony. Wiadomości odblokowane.';

  @override
  String get emailConfirmationLinkConfirmed => 'E-mail potwierdzony.';

  @override
  String get emailConfirmationAddEmailTitle => 'Dodaj e-mail';

  @override
  String get emailConfirmationAddEmailSubtitle =>
      'Twoje konto nie ma teraz adresu e-mail. Dodaj go, żeby zawsze móc wrócić na swoje konto.';

  @override
  String get emailConfirmationAddEmailButton => 'Dodaj e-mail';

  @override
  String get emailConfirmationSendBlocked =>
      'Potwierdź e-mail, żeby wysyłać wiadomości.';

  @override
  String get emailConfirmationCapReached =>
      'To limit godzinowy dla nowych kont. Potwierdź e-mail, żeby go znieść.';

  @override
  String get findPeopleTitle => 'Znajdź ludzi';

  @override
  String get findPeopleDescription =>
      'Obserwuj aktywnych twórców i przywrócone archiwa Vine.';

  @override
  String get findPeopleSuggested => 'Propozycja dla ciebie';

  @override
  String get findPeopleArchive => 'Przywrócone archiwum Vine';

  @override
  String get findPeopleEmpty =>
      'Na razie nie ma więcej propozycji. Spróbuj kogoś wyszukać.';

  @override
  String get findPeopleDismiss => 'Odrzuć propozycję';

  @override
  String get findPeopleLoadMore => 'Wczytaj więcej';

  @override
  String get findPeopleContinueWatching => 'Oglądaj dalej';

  @override
  String get settingsSearchHint => 'Szukaj w ustawieniach';

  @override
  String get settingsSearchNoResults =>
      'Nie znaleziono ustawień. Spróbuj innego słowa.';

  @override
  String get settingsSearchTextSizeKeywords =>
      'rozmiar czcionki powiększenie zoom większe mniejsze litery dostępność';

  @override
  String get settingsSearchAppearanceKeywords =>
      'motyw tryb ciemny tryb jasny kolory';

  @override
  String get libraryBackupTitle => 'Kopia zapasowa biblioteki';

  @override
  String get settingsStorageBackupDescription =>
      'Przenieś klipy i wersje robocze na inne urządzenie. Ich poświadczenia treści przejdą razem z nimi.';

  @override
  String get settingsStorageBackupButton => 'Utwórz lub przywróć kopię';

  @override
  String get libraryBackupIntro =>
      'Zapisz swoje klipy i wersje robocze w jednym pliku, a potem przywróć go na innym urządzeniu. Poświadczenia treści zostają przy twoich klipach.';

  @override
  String get libraryBackupEncryptionNote =>
      'Plik jest zaszyfrowany. Otworzyć go może tylko twoje konto.';

  @override
  String get libraryBackupBackUpButton => 'Utwórz kopię biblioteki';

  @override
  String get libraryBackupRestoreButton => 'Przywróć z kopii';

  @override
  String get libraryBackupPreparing => 'Przygotowuję twoją bibliotekę…';

  @override
  String get libraryBackupWriting => 'Zapisuję kopię…';

  @override
  String get libraryBackupReading => 'Otwieram kopię…';

  @override
  String get libraryBackupRestoring => 'Przywracam bibliotekę…';

  @override
  String libraryBackupProgress(String done, String total) {
    return '$done z $total';
  }

  @override
  String get libraryBackupKeepOpen =>
      'Nie zamykaj Divine, dopóki się nie skończy.';

  @override
  String get libraryBackupSavedTitle => 'Kopia zapisana';

  @override
  String get libraryBackupRestoredTitle => 'Biblioteka przywrócona';

  @override
  String get libraryBackupSizeLabel => 'Rozmiar';

  @override
  String get libraryBackupLeftOutTitle => 'Niektóre klipy zostają poza kopią';

  @override
  String get libraryBackupLeftOutIntro =>
      'Kopia zawiera tylko klipy z poświadczeniami treści i wersje robocze, których wszystkie klipy je mają, dzięki czemu wszystko, co przywraca, nadal dowodzi, że nagrano to w Divine. Te elementy nie mogą do niej trafić:';

  @override
  String get libraryBackupLeftOutLabel => 'Pominięte klipy';

  @override
  String get libraryBackupBackUpRestButton => 'Utwórz kopię reszty';

  @override
  String get libraryBackupNothingLeft =>
      'Nic nie może jeszcze trafić do kopii.';

  @override
  String get libraryBackupLeftOutMissingFootage =>
      'Jego plik wideo nie jest już na tym urządzeniu.';

  @override
  String get libraryBackupLeftOutSigningUnavailable =>
      'Nie udało się teraz dodać jego poświadczeń treści, może dlatego, że jesteś offline. Utwórz kopię później, żeby go uwzględnić.';

  @override
  String get libraryBackupLeftOutSigningUnsupported =>
      'Ta wersja Divine nie może dodawać poświadczeń treści.';

  @override
  String get libraryBackupLeftOutStopMotion =>
      'Klipy poklatkowe składają się ze zdjęć, które nie mogą mieć poświadczeń treści.';

  @override
  String get libraryBackupLeftOutNoProof =>
      'Nie ma poświadczeń treści, a Divine nie może ich dodać później.';

  @override
  String get libraryBackupLeftOutNotVerified =>
      'Jego poświadczenia treści nie potwierdzają, że nagrano go w Divine.';

  @override
  String get libraryBackupLeftOutDraftsLabel => 'Pominięte wersje robocze';

  @override
  String get libraryBackupLeftOutDraftMissingFootage =>
      'Jednego z jej klipów nie ma już na tym urządzeniu.';

  @override
  String get libraryBackupLeftOutDraftSigningUnavailable =>
      'Nie udało się teraz dodać poświadczeń treści do jednego z jej klipów, może dlatego, że jesteś offline. Utwórz kopię później, żeby ją uwzględnić.';

  @override
  String get libraryBackupLeftOutDraftNoProof =>
      'Jeden z jej klipów nie ma poświadczeń treści, a Divine nie może ich dodać później.';

  @override
  String get libraryBackupLeftOutDraftNotVerified =>
      'Poświadczenia treści jednego z jej klipów nie potwierdzają, że nagrano go w Divine.';

  @override
  String get libraryBackupAlreadyHereLabel => 'Już na tym urządzeniu';

  @override
  String get libraryBackupUnreadableLabel => 'Pominięte, nie dało się odczytać';

  @override
  String get libraryBackupUnprovenLabel =>
      'Pominięte, brak ważnych poświadczeń treści';

  @override
  String get libraryBackupDoneButton => 'Gotowe';

  @override
  String get libraryBackupUnavailable =>
      'Twoje konto nie jest jeszcze gotowe. Spróbuj ponownie za chwilę.';

  @override
  String get libraryBackupNothingToBackUp => 'Nie ma jeszcze czego kopiować.';

  @override
  String get libraryBackupSignerFailed =>
      'Nie udało się dotrzeć do klucza twojego konta. Sprawdź połączenie i spróbuj ponownie.';

  @override
  String get libraryBackupCheckUnavailable =>
      'Nie udało się sprawdzić poświadczeń treści. Połącz się z internetem i spróbuj ponownie.';

  @override
  String get libraryBackupWrongAccount =>
      'Ta kopia należy do innego konta. Zaloguj się na to konto, żeby ją przywrócić.';

  @override
  String get libraryBackupNotABackup => 'Ten plik nie jest kopią z Divine.';

  @override
  String get libraryBackupNewerVersion =>
      'Ta kopia pochodzi z nowszej wersji Divine. Zaktualizuj aplikację i spróbuj ponownie.';

  @override
  String get libraryBackupDamaged =>
      'Ta kopia jest uszkodzona. Nic nie zostało przywrócone.';

  @override
  String get libraryBackupStorageFailed =>
      'Nie udało się odczytać ani zapisać pliku. Sprawdź, czy jest dość miejsca, i spróbuj ponownie.';

  @override
  String get contentFiltersWebManagedNsfwMessage =>
      'Ustawienia treści NSFW są zarządzane na divine.video.';

  @override
  String get videoErrorAgeRestrictedWebOnlyBody =>
      'Ten film ma ograniczenie wiekowe. Zarządzaj ustawieniami treści dla dorosłych na divine.video.';

  @override
  String get contentWarningNsfwBadge => 'NSFW';

  @override
  String get authTermsZeroToleranceNotice =>
      ' Divine nie toleruje obraźliwych treści ani nadużywających użytkowników.';

  @override
  String get cameraTipsOpenLabel => '6-sekundowe wskazówki';

  @override
  String get cameraTipsSheetTitle => '6-sekundowe wskazówki';

  @override
  String get cameraTipsAttribution => 'Poradniki od @howtodivine';

  @override
  String get cameraTipsRecommendedSection => 'Dla tego narzędzia';

  @override
  String get cameraTipsMoreSection => 'Więcej 6-sekundowych wskazówek';

  @override
  String get cameraTipsAllSection => 'Obejrzyj 6-sekundowe poradniki';

  @override
  String get cameraTipsLoadErrorTitle =>
      'Nie udało się wczytać poradników wideo';

  @override
  String get cameraTipsLoadErrorRetry => 'Spróbuj ponownie';

  @override
  String get cameraTipsEmptyMessage =>
      'Zajrzyj wkrótce po nowe 6-sekundowe poradniki od @howtodivine.';

  @override
  String get cameraTipsPlayVideoLabel => 'Odtwórz poradnik';

  @override
  String get cameraTipsPauseVideoLabel => 'Wstrzymaj poradnik';

  @override
  String get cameraTipsClosePlayerLabel => 'Zamknij odtwarzacz poradnika';

  @override
  String get cameraTipsFullscreenLabel => 'Obejrzyj poradnik na pełnym ekranie';

  @override
  String get cameraTipsExitFullscreenLabel => 'Zamknij pełny ekran';

  @override
  String get cameraTipsLoadingLabel => 'Wczytywanie poradników';

  @override
  String cameraTipsCreditMusicLabel(String work, String author) {
    return 'Muzyka: $work, autor: $author';
  }

  @override
  String get cameraTipsCreditCreatorLabel => 'Twórca';

  @override
  String cameraTipsCreditCreatorOnSource(String author, String source) {
    return '$author w serwisie $source';
  }

  @override
  String get cameraTipsCreditLicenseLabel => 'Licencja';

  @override
  String get cameraTipsCreditEdited => 'Zmieniona na potrzeby tego poradnika';

  @override
  String get cameraTipsVideoUnavailable => 'Podgląd jest teraz niedostępny';

  @override
  String get cameraTipsQuickTipCapture =>
      'Stuknij lub przytrzymaj migawkę, aby nagrać klipy do 6 sekund, a potem dopracuj je w edytorze.';

  @override
  String get cameraTipsQuickTipStopMotion =>
      'Stukaj migawkę, aby robić ujęcia klatka po klatce i stworzyć zapętloną animację.';

  @override
  String get cameraTipsQuickTipTogether =>
      'Zaproś znajomych do wspólnego nagrania 6-sekundowej pętli na podzielonym ekranie.';

  @override
  String get cameraTipsQuickTipClassic =>
      'Stuknij i przytrzymaj w dowolnym miejscu kwadratowego podglądu, by nagrać 6-sekundową pętlę.';

  @override
  String get cameraTipsQuickTipUpload =>
      'Każdy film na Divine jest nagrywany w aplikacji, aby treści pozostały tworzone przez ludzi.';

  @override
  String get cameraTipsQuickTipEditorMain =>
      'Przycinaj klipy, dodawaj dźwięki, rysuj lub nakładaj naklejki — Twój szkic jest bezpieczny.';

  @override
  String get cameraTipsQuickTipEditorText =>
      'Stylizuj napisy i przeciągaj je w dowolne miejsce kadru.';

  @override
  String get cameraTipsQuickTipEditorDraw =>
      'Rysuj bezpośrednio na filmie, wyróżniaj momenty lub zakrywaj wybrane miejsca.';

  @override
  String get cameraTipsQuickTipEditorStickers =>
      'Dodawaj wzmianki, hasła lub naklejki odpowiedzi, aby inni mogli dołączyć do Twojej pętli.';

  @override
  String get cameraTipsQuickTipEditorAudio =>
      'Nakładaj muzykę, własne dźwięki lub lektora i dopasuj ich czas do klipów.';

  @override
  String get cameraTipsQuickTipEditorLayout =>
      'Układaj klipy na podzielonym ekranie albo odłączaj je jako ruchome nakładki.';

  @override
  String get cameraTipsQuickTipEditorEffects =>
      'Łącz efekty wizualne, filtry i korektę kolorów, aby nadać pętli własny styl.';

  @override
  String get videoRecorderShutterHintCapture =>
      'Stuknij lub przytrzymaj, by nagrywać';

  @override
  String get videoRecorderShutterHintStopMotion =>
      'Stuknij, aby uchwycić klatkę';

  @override
  String get videoRecorderShutterHintClassic =>
      'Stuknij i przytrzymaj gdziekolwiek, by nagrywać';

  @override
  String get walletTitle => 'Portfel';

  @override
  String get walletSettingsSubtitle => 'Ecash Cashu i Zapy';

  @override
  String walletBalanceSats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sats',
      many: '$count sats',
      few: '$count sats',
      one: '$count sat',
    );
    return '$_temp0';
  }

  @override
  String get walletDisabledMessage =>
      'Portfel jest niedostępny dla tego konta.';

  @override
  String get walletApprovalNeededTitle => 'Zatwierdź konfigurację portfela';

  @override
  String get walletApprovalNeededBody =>
      'Twój signer wymaga zgody na skonfigurowanie portfela Cashu.';

  @override
  String get walletApprovalNeededAction => 'Spróbuj ponownie';

  @override
  String get walletPendingRecoveryNotice =>
      'Sprawdzanie poprzedniej płatności w tle. Odśwież, jeśli saldo wygląda na niepełne.';

  @override
  String get walletRefreshTooltip => 'Odśwież portfel';

  @override
  String get walletDepositAction => 'Wpłać';

  @override
  String get walletWithdrawAction => 'Wypłać';

  @override
  String get walletReceiveTokenAction => 'Odbierz token';

  @override
  String get walletSendTokenAction => 'Wyślij token';

  @override
  String get walletDepositTitle => 'Wpłać przez Lightning';

  @override
  String get walletAmountSatsLabel => 'Kwota (sats)';

  @override
  String get walletCreateInvoiceAction => 'Utwórz fakturę';

  @override
  String get walletInvoiceReadyTitle => 'Faktura Lightning';

  @override
  String get walletCopyInvoiceAction => 'Kopiuj fakturę';

  @override
  String get walletInvoiceCopied => 'Faktura skopiowana do schowka';

  @override
  String get walletCheckPaymentAction => 'Sprawdź płatność';

  @override
  String get walletDismissAction => 'Zamknij';

  @override
  String get walletWithdrawTitle => 'Opłać fakturę Lightning';

  @override
  String get walletInvoiceInputLabel => 'Faktura BOLT11';

  @override
  String get walletPayInvoiceAction => 'Opłać fakturę';

  @override
  String get walletReceiveTokenTitle => 'Zrealizuj token Cashu';

  @override
  String get walletTokenInputLabel => 'Token Cashu (cashuB...)';

  @override
  String get walletRedeemAction => 'Zrealizuj';

  @override
  String get walletSendTokenTitle => 'Utwórz token Cashu';

  @override
  String get walletExportTokenAction => 'Utwórz token';

  @override
  String get walletExportedTokenTitle => 'Token Cashu gotowy';

  @override
  String get walletCopyTokenAction => 'Kopiuj token';

  @override
  String get walletTokenCopied => 'Token skopiowany do schowka';

  @override
  String get walletLightningAddressCopied => 'Adres Lightning skopiowany';

  @override
  String get walletMintsSectionTitle => 'Minty';

  @override
  String get walletNoMintsConfigured =>
      'Nie skonfigurowano jeszcze żadnych mintów.';

  @override
  String get walletAddMintAction => 'Dodaj mint';

  @override
  String get walletAddMintTitle => 'Dodaj mint Cashu';

  @override
  String get walletMintUrlLabel => 'URL mintu';

  @override
  String get walletHistorySectionTitle => 'Ostatnia aktywność';

  @override
  String get walletHistoryEmpty => 'Brak aktywności portfela.';

  @override
  String get walletHistoryReceived => 'Odebrano';

  @override
  String get walletHistorySent => 'Wysłano';

  @override
  String walletFeedbackDepositClaimed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Dodano $count sats do portfela',
      many: 'Dodano $count sats do portfela',
      few: 'Dodano $count sats do portfela',
      one: 'Dodano $count sat do portfela',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackDepositPending =>
      'Faktura nie została jeszcze opłacona. Opłać ją i sprawdź ponownie.';

  @override
  String walletFeedbackTokenRedeemed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zrealizowano $count sats',
      many: 'Zrealizowano $count sats',
      few: 'Zrealizowano $count sats',
      one: 'Zrealizowano $count sat',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackTokenExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Utworzono token na $count sats',
      many: 'Utworzono token na $count sats',
      few: 'Utworzono token na $count sats',
      one: 'Utworzono token na $count sat',
    );
    return '$_temp0';
  }

  @override
  String walletFeedbackWithdrawPaid(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zapłacono $count sats',
      many: 'Zapłacono $count sats',
      few: 'Zapłacono $count sats',
      one: 'Zapłacono $count sat',
    );
    return '$_temp0';
  }

  @override
  String get walletFeedbackWithdrawPending =>
      'Płatność oczekuje na potwierdzenie.';

  @override
  String get walletFeedbackWithdrawUncertain =>
      'Status płatności jest niepewny — środki mogą być nadal w drodze. Odśwież portfel przed ponowieniem próby.';

  @override
  String get walletFeedbackMintAdded => 'Dodano mint';

  @override
  String get walletPaymentInsufficientBalance =>
      'Masz za mało satoshi, by pokryć kwotę i opłaty.';

  @override
  String get zapRecipientWalletUnavailable =>
      'Ta osoba nie może otrzymywać Zapów.';

  @override
  String get walletGenericError => 'Operacja portfela nie powiodła się';

  @override
  String get walletNotReadyError =>
      'Portfel nie jest jeszcze gotowy. Otwórz Portfel w Ustawieniach, aby dokończyć konfigurację.';

  @override
  String get zapActionLabel => 'Zap';

  @override
  String zapSheetTitle(String recipient) {
    return 'Wyślij Zap do $recipient';
  }

  @override
  String get zapSheetTitleFallback => 'Wyślij Zap';

  @override
  String get zapCustomAmountLabel => 'Własna kwota (sats)';

  @override
  String get zapCommentLabel => 'Notatka (może być publiczna)';

  @override
  String zapSendButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Wyślij $count sats',
      many: 'Wyślij $count sats',
      few: 'Wyślij $count sats',
      one: 'Wyślij $count sat',
    );
    return '$_temp0';
  }

  @override
  String get zapInsufficientBalance =>
      'Niewystarczające saldo. Wpłać sats przez Lightning, aby kontynuować.';

  @override
  String get zapAddSatsAction => 'Dodaj sats przez Lightning';

  @override
  String get zapSendingLabel => 'Wysyłanie Zapa...';

  @override
  String zapSuccessTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Wysłano $count sats',
      many: 'Wysłano $count sats',
      few: 'Wysłano $count sats',
      one: 'Wysłano $count sat',
    );
    return '$_temp0';
  }

  @override
  String get zapPendingTitle => 'Zap oczekuje na potwierdzenie';

  @override
  String get zapUncertainTitle => 'Status Zapa niepewny';

  @override
  String get zapUncertainBody =>
      'Ta płatność może być nadal w drodze. Nie ponawiaj w ciemno — odśwież portfel, aby sprawdzić przed ponownym wysłaniem.';

  @override
  String get zapFailedTitle => 'Zap nie powiódł się';

  @override
  String get zapDoneAction => 'Gotowe';

  @override
  String get zapRetryAction => 'Spróbuj ponownie';

  @override
  String get zapCancelAction => 'Anuluj';

  @override
  String get walletPaymentSendingDisabled =>
      'Wysyłanie Zapów jest wyłączone dla tego konta.';

  @override
  String get walletPaymentInvalidInput =>
      'Sprawdź fakturę lub token i spróbuj ponownie.';

  @override
  String get walletDeleteAccountBlockedTitle =>
      'Najpierw przenieś środki z portfela';

  @override
  String get walletDeleteAccountBlockedBalance =>
      'Twój portfel nadal zawiera satoshi ecash. Wypłać lub wyeksportuj saldo przed usunięciem tego konta — usuniętych kluczy podpisu nie można odzyskać.';

  @override
  String get walletDeleteAccountBlockedPending =>
      'Płatność z portfela wciąż jest rozliczana w tle. Otwórz portfel i odświeżaj go do zakończenia przed usunięciem tego konta.';

  @override
  String get walletDeleteAccountBlockedExport =>
      'Masz wyeksportowany token Cashu, który nie został jeszcze odebrany. Sprawdź jego status lub odbierz go z powrotem przed usunięciem tego konta.';

  @override
  String get walletDeleteAccountBlockedUnreadable =>
      'Na tym urządzeniu istnieje lokalny plik portfela, ale nie udało się odczytać jego klucza szyfrowania. Sprawdź portfel przed usunięciem tego konta.';

  @override
  String get walletOpenWalletAction => 'Otwórz portfel';

  @override
  String get walletCustodyDisclosure =>
      'Salda ecash są przechowywane przez Twój mint Cashu, a nie przez Divine. Divine nie może odzyskać środków, jeśli mint zostanie zamknięty lub przestanie honorować tokeny.';

  @override
  String get walletWithdrawOnlyNotice =>
      'Wysyłanie Zapów i nowe wpłaty są wyłączone dla tego konta. Nadal możesz wypłacić lub wyeksportować pozostałe saldo.';

  @override
  String get walletTakeBackTokenAction => 'Odbierz z powrotem';

  @override
  String get walletReviewPaymentAction => 'Sprawdź płatność';

  @override
  String get walletReviewTokenAction => 'Sprawdź token';

  @override
  String get walletPreviewAmountLabel => 'Kwota';

  @override
  String get walletWithdrawFeeReserveLabel => 'Maks. rezerwa opłaty';

  @override
  String get walletPreviewMintLabel => 'Mint';

  @override
  String get walletEditInputAction => 'Edytuj';

  @override
  String walletUnfamiliarMintWarning(String mintHost) {
    return 'Ten token pochodzi z nieznanego mintu ($mintHost). Realizuj tylko tokeny z mintów, którym ufasz.';
  }

  @override
  String get walletDeleteAccountBlockedDeposit =>
      'Masz aktywną fakturę wpłaty Lightning, która jeszcze nie wygasła. Otwórz portfel i sprawdź płatność przed usunięciem tego konta.';

  @override
  String walletDeleteAccountBlockedBalanceAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Twój portfel nadal zawiera $count sats. Wypłać lub wyeksportuj saldo przed usunięciem tego konta — usuniętych kluczy podpisu nie można odzyskać.',
      many:
          'Twój portfel nadal zawiera $count sats. Wypłać lub wyeksportuj saldo przed usunięciem tego konta — usuniętych kluczy podpisu nie można odzyskać.',
      few:
          'Twój portfel nadal zawiera $count sats. Wypłać lub wyeksportuj saldo przed usunięciem tego konta — usuniętych kluczy podpisu nie można odzyskać.',
      one:
          'Twój portfel nadal zawiera $count sat. Wypłać lub wyeksportuj saldo przed usunięciem tego konta — usuniętych kluczy podpisu nie można odzyskać.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountAnywayAction => 'Usuń mimo to';

  @override
  String get walletDeleteAccountForfeitTitle =>
      'Trwale utracić środki z portfela?';

  @override
  String get walletDeleteAccountForfeitWarning =>
      'Usunięcie tego konta trwale usuwa jego klucze podpisu. Każde pozostałe saldo ecash lub oczekująca płatność przepadnie na zawsze i Divine nie będzie mogło ich odzyskać.';

  @override
  String walletDeleteAccountForfeitWarningAmount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Usunięcie tego konta trwale usuwa jego klucze podpisu. Pozostałe $count sats przepadną na zawsze i Divine nie będzie mogło ich odzyskać.',
      many:
          'Usunięcie tego konta trwale usuwa jego klucze podpisu. Pozostałe $count sats przepadną na zawsze i Divine nie będzie mogło ich odzyskać.',
      few:
          'Usunięcie tego konta trwale usuwa jego klucze podpisu. Pozostałe $count sats przepadną na zawsze i Divine nie będzie mogło ich odzyskać.',
      one:
          'Usunięcie tego konta trwale usuwa jego klucze podpisu. Pozostały $count sat przepadnie na zawsze i Divine nie będzie mogło go odzyskać.',
    );
    return '$_temp0';
  }

  @override
  String get walletDeleteAccountConfirmForfeitAction => 'Usuń i utrać środki';

  @override
  String get yearInReviewTitle => '2026 w pętli';

  @override
  String get yearInReviewUnavailable => 'Twoje podsumowanie jest niedostępne.';

  @override
  String yearInReviewThrough(String date) {
    return 'Do $date';
  }

  @override
  String get yearInReviewIncludeStats => 'Pokaż moje statystyki';

  @override
  String yearInReviewTopVideos(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Moje filmy z największą liczbą polubień · top $countString',
      many: 'Moje filmy z największą liczbą polubień · top $countString',
      few: 'Moje filmy z największą liczbą polubień · top $countString',
      one: 'Mój film z największą liczbą polubień',
    );
    return '$_temp0';
  }

  @override
  String get yearInReviewTagline => 'Do zobaczenia w następnej pętli.';

  @override
  String get yearInReviewPreview => 'Utwórz moje podsumowanie';

  @override
  String get yearInReviewSharePost => 'Udostępnij post';

  @override
  String get yearInReviewPublicPost =>
      'Każdy może obejrzeć i udostępnić ten post.';

  @override
  String get yearInReviewPost => 'Opublikuj w Divine';

  @override
  String get yearInReviewCommunity => 'Rok Divine w pętlach';

  @override
  String get yearInReviewPosts => 'Moje opublikowane filmy';

  @override
  String yearInReviewApproximateValue(String count) {
    return '≈$count';
  }

  @override
  String yearInReviewViewersSince(String date) {
    return 'Osoby, które oglądały od $date';
  }

  @override
  String get yearInReviewClipsUnavailable =>
      'Niektóre filmy były niedostępne i zostały pominięte w podsumowaniu.';

  @override
  String get watchHistoryTitle => 'Historia oglądania';

  @override
  String get watchHistorySettingsSubtitle =>
      'Filmy obejrzane na tym urządzeniu';

  @override
  String get watchHistoryEmptyTitle => 'Nic jeszcze nie obejrzano';

  @override
  String get watchHistoryEmptyMessage =>
      'Filmy, które oglądasz, pojawiają się tutaj, żeby łatwo było je znaleźć.';

  @override
  String get watchHistoryClearLabel => 'Wyczyść historię oglądania';

  @override
  String get watchHistoryClearConfirmTitle => 'Wyczyścić historię oglądania?';

  @override
  String get watchHistoryClearConfirmMessage =>
      'Zostanie usunięta z tego urządzenia i nie da się tego cofnąć. Obejrzane już filmy mogą znowu pojawić się w twoich kanałach.';

  @override
  String get watchHistoryClearConfirmButton => 'Wyczyść';

  @override
  String get watchHistoryClearFailed =>
      'Nie udało się wyczyścić historii oglądania. Spróbuj ponownie.';

  @override
  String get desktopRailActivity => 'Aktywność';

  @override
  String get desktopRailLibrary => 'Biblioteka';

  @override
  String get desktopRailCreate => 'Utwórz';

  @override
  String get desktopToggleAutoAdvance => 'Automatyczne przechodzenie';

  @override
  String get desktopToggleReactions => 'Reakcje';

  @override
  String get desktopAboutMadeWith => 'Stworzone z';

  @override
  String get desktopProvenanceVerified => 'Zweryfikowano';

  @override
  String get desktopProvenanceRecordedInDivine =>
      'Nagrane aparatem Divine i podpisane na urządzeniu.';

  @override
  String get desktopProvenanceHowWeVerify => 'Jak weryfikujemy';

  @override
  String get desktopMenuComment => 'Skomentuj';

  @override
  String get desktopCopyLink => 'Kopiuj link';

  @override
  String get desktopShareTitle => 'Udostępnij loop';

  @override
  String get desktopShareSendTo => 'Wyślij do';

  @override
  String get desktopShareSaveToLibrary => 'Zapisz w bibliotece';

  @override
  String get desktopShareEscToClose => 'Esc, aby zamknąć';

  @override
  String get desktopCreatorLatestLoops => 'Najnowsze loopy';

  @override
  String get desktopCreatorOpenProfile => 'Otwórz profil';

  @override
  String desktopCreatorFollowedByOne(String name) {
    return 'Obserwuje: $name';
  }

  @override
  String desktopCreatorFollowedByTwo(String first, String second) {
    return 'Obserwują: $first i $second';
  }

  @override
  String desktopCreatorFollowedByMore(
    String first,
    String second,
    String count,
  ) {
    return 'Obserwują: $first, $second i jeszcze $count';
  }

  @override
  String get profileConfirmedBadgeTitle => 'Potwierdzony profil';

  @override
  String get profileConfirmedBadgeSemanticHint =>
      'Zobacz, jak ten profil został potwierdzony';

  @override
  String get profileConfirmedSheetSubtitle =>
      'Ten profil potwierdził kontrolę nad poniższymi kontami.';

  @override
  String get profileConfirmedAccountControlDisclaimer =>
      'Divine Confirmation potwierdza kontrolę nad połączonymi kontami, a nie tożsamość prawną.';

  @override
  String profileConfirmedAccountOpenSemanticLabel(
    String platform,
    String identity,
  ) {
    return 'Otwórz profil $platform dla $identity';
  }

  @override
  String get profileLinkedAccountsHeading => 'Połączone konta';
}
