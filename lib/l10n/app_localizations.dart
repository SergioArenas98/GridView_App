import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
  ];

  /// Application name shown in the app bar and task switcher.
  ///
  /// In en, this message translates to:
  /// **'GridView'**
  String get appTitle;

  /// Bottom navigation label for the Home branch.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// Bottom navigation label for the Calendar branch.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get navCalendar;

  /// Bottom navigation label for the Standings branch.
  ///
  /// In en, this message translates to:
  /// **'Standings'**
  String get navStandings;

  /// Bottom navigation label for the Explore branch.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get navExplore;

  /// Season context header, e.g. '2026 season'.
  ///
  /// In en, this message translates to:
  /// **'{season} season'**
  String seasonLabel(String season);

  /// Grand Prix round label, e.g. 'Round 3'.
  ///
  /// In en, this message translates to:
  /// **'Round {round}'**
  String roundLabel(String round);

  /// Section action that opens the full list.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get seeAll;

  /// Accessibility label for the settings action in the app bar.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get settingsOpen;

  /// Notice that the screen shows placeholder content.
  ///
  /// In en, this message translates to:
  /// **'Preview layout. Live data arrives in a later update.'**
  String get previewDataNotice;

  /// Status for a finished Grand Prix.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get eventStateCompleted;

  /// Status for a future Grand Prix.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get eventStateUpcoming;

  /// Home hero section title.
  ///
  /// In en, this message translates to:
  /// **'Next Grand Prix'**
  String get homeNextGrandPrix;

  /// Home sessions/status block title.
  ///
  /// In en, this message translates to:
  /// **'Weekend sessions'**
  String get homeSessions;

  /// Home latest-result section title.
  ///
  /// In en, this message translates to:
  /// **'Latest result'**
  String get homeLatestResult;

  /// Home upcoming-events section title.
  ///
  /// In en, this message translates to:
  /// **'Upcoming events'**
  String get homeUpcoming;

  /// Action opening the featured Grand Prix.
  ///
  /// In en, this message translates to:
  /// **'View Grand Prix'**
  String get homeOpenGrandPrix;

  /// Calendar screen title.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get calendarTitle;

  /// Grand Prix detail screen title.
  ///
  /// In en, this message translates to:
  /// **'Grand Prix'**
  String get grandPrixTitle;

  /// Grand Prix detail circuit section title.
  ///
  /// In en, this message translates to:
  /// **'Circuit'**
  String get grandPrixCircuit;

  /// Grand Prix detail sessions section title.
  ///
  /// In en, this message translates to:
  /// **'Sessions'**
  String get grandPrixSessions;

  /// Grand Prix detail results section title.
  ///
  /// In en, this message translates to:
  /// **'Results'**
  String get grandPrixResults;

  /// Placeholder shown when results are not yet available.
  ///
  /// In en, this message translates to:
  /// **'Results will appear once the session is complete.'**
  String get grandPrixResultsPending;

  /// Navigation to the circuit detail.
  ///
  /// In en, this message translates to:
  /// **'View circuit'**
  String get grandPrixViewCircuit;

  /// Standings screen title.
  ///
  /// In en, this message translates to:
  /// **'Standings'**
  String get standingsTitle;

  /// Drivers standings segment label.
  ///
  /// In en, this message translates to:
  /// **'Drivers'**
  String get standingsDrivers;

  /// Constructors standings segment label.
  ///
  /// In en, this message translates to:
  /// **'Constructors'**
  String get standingsConstructors;

  /// Accessibility label for the drivers/constructors championship selector.
  ///
  /// In en, this message translates to:
  /// **'Championship'**
  String get standingsChampionshipSelector;

  /// Accessibility label for the Standings refresh action.
  ///
  /// In en, this message translates to:
  /// **'Refresh standings'**
  String get standingsRefreshAction;

  /// Compact indication that the selected standings table is being refreshed.
  ///
  /// In en, this message translates to:
  /// **'Refreshing…'**
  String get standingsRefreshingLabel;

  /// Title for a valid but empty drivers' championship table.
  ///
  /// In en, this message translates to:
  /// **'No drivers\' standings yet'**
  String get standingsDriversEmptyTitle;

  /// Message for a valid but empty drivers' championship table.
  ///
  /// In en, this message translates to:
  /// **'The drivers\' championship has no classified entries for this season yet. They will appear here as soon as they do.'**
  String get standingsDriversEmptyMessage;

  /// Title for a valid but empty constructors' championship table.
  ///
  /// In en, this message translates to:
  /// **'No constructors\' standings yet'**
  String get standingsConstructorsEmptyTitle;

  /// Message for a valid but empty constructors' championship table.
  ///
  /// In en, this message translates to:
  /// **'The constructors\' championship has no classified entries for this season yet. They will appear here as soon as they do.'**
  String get standingsConstructorsEmptyMessage;

  /// Title for the drivers' standings first-load error state.
  ///
  /// In en, this message translates to:
  /// **'Can\'t load the drivers\' standings'**
  String get standingsDriversErrorTitle;

  /// Title for the constructors' standings first-load error state.
  ///
  /// In en, this message translates to:
  /// **'Can\'t load the constructors\' standings'**
  String get standingsConstructorsErrorTitle;

  /// Title shown on Standings when no current season could be resolved locally.
  ///
  /// In en, this message translates to:
  /// **'Season unavailable'**
  String get standingsSeasonUnavailableTitle;

  /// Message shown on Standings when no current season could be resolved locally.
  ///
  /// In en, this message translates to:
  /// **'GridView could not determine the current season. Check your connection and try again.'**
  String get standingsSeasonUnavailableMessage;

  /// Displayed instead of a championship position when the standing is unranked. Never a zero.
  ///
  /// In en, this message translates to:
  /// **'—'**
  String get standingsUnrankedPosition;

  /// Accessible meaning of an unranked championship position.
  ///
  /// In en, this message translates to:
  /// **'Position unavailable'**
  String get standingsUnrankedSemantics;

  /// Accessible reading of a championship position.
  ///
  /// In en, this message translates to:
  /// **'Position {position}'**
  String standingsPositionSemantics(String position);

  /// Accessible reading of a championship points total, already locale-formatted.
  ///
  /// In en, this message translates to:
  /// **'{points} points'**
  String standingsPointsSemantics(String points);

  /// Number of wins shown on a standings row. A confirmed zero is shown; an unavailable value is omitted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 win} other{{count} wins}}'**
  String standingsWinsLabel(int count);

  /// Accessible equivalent of the leader emphasis, for a confirmed position 1.
  ///
  /// In en, this message translates to:
  /// **'Championship leader'**
  String get standingsLeaderSemantics;

  /// Accessible equivalent of the leader emphasis when several rows share a confirmed position 1.
  ///
  /// In en, this message translates to:
  /// **'Tied for the championship lead'**
  String get standingsTiedLeaderSemantics;

  /// Marks an individual standings row the contract reports as provisional.
  ///
  /// In en, this message translates to:
  /// **'Provisional'**
  String get standingsProvisionalBadge;

  /// Section-level notice shown when every row that states it is provisional.
  ///
  /// In en, this message translates to:
  /// **'These standings are provisional and may still change.'**
  String get standingsProvisionalNotice;

  /// Fallback shown when a competitor's name is not stored locally. Never replaces identity with an invented name.
  ///
  /// In en, this message translates to:
  /// **'Name unavailable'**
  String get standingsNameUnavailable;

  /// Accessible label for an optional statistic the contract did not supply.
  ///
  /// In en, this message translates to:
  /// **'Not available'**
  String get standingsValueUnavailable;

  /// Explore screen title.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get exploreTitle;

  /// Explore drivers entry / list title.
  ///
  /// In en, this message translates to:
  /// **'Drivers'**
  String get exploreDrivers;

  /// Explore teams entry / list title.
  ///
  /// In en, this message translates to:
  /// **'Teams'**
  String get exploreTeams;

  /// Explore circuits entry / list title.
  ///
  /// In en, this message translates to:
  /// **'Circuits'**
  String get exploreCircuits;

  /// Explore drivers entry-card description.
  ///
  /// In en, this message translates to:
  /// **'Every driver on the current grid'**
  String get exploreDriversDescription;

  /// Explore teams entry-card description.
  ///
  /// In en, this message translates to:
  /// **'Every constructor this season'**
  String get exploreTeamsDescription;

  /// Explore circuits entry-card description.
  ///
  /// In en, this message translates to:
  /// **'Every circuit on the calendar'**
  String get exploreCircuitsDescription;

  /// Driver detail screen title.
  ///
  /// In en, this message translates to:
  /// **'Driver'**
  String get driverTitle;

  /// Driver detail current-team section.
  ///
  /// In en, this message translates to:
  /// **'Current team'**
  String get driverCurrentTeam;

  /// Driver detail season-standing section.
  ///
  /// In en, this message translates to:
  /// **'Season standing'**
  String get driverSeasonStanding;

  /// Driver detail statistics section.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get driverStatistics;

  /// Constructor (team) detail screen title.
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get constructorTitle;

  /// Constructor detail drivers section.
  ///
  /// In en, this message translates to:
  /// **'Current drivers'**
  String get constructorDrivers;

  /// Constructor detail standing section.
  ///
  /// In en, this message translates to:
  /// **'Constructor standing'**
  String get constructorStanding;

  /// Constructor detail information section.
  ///
  /// In en, this message translates to:
  /// **'Team information'**
  String get constructorInformation;

  /// Circuit detail screen title.
  ///
  /// In en, this message translates to:
  /// **'Circuit'**
  String get circuitTitle;

  /// Circuit detail information section.
  ///
  /// In en, this message translates to:
  /// **'Circuit information'**
  String get circuitInformation;

  /// Circuit detail layout section.
  ///
  /// In en, this message translates to:
  /// **'Layout'**
  String get circuitLayout;

  /// Circuit detail related-event section.
  ///
  /// In en, this message translates to:
  /// **'This season\'s Grand Prix'**
  String get circuitRelatedGrandPrix;

  /// Label for the stable technical id shown on detail screens.
  ///
  /// In en, this message translates to:
  /// **'Identifier'**
  String get fieldIdentifier;

  /// Driver car-number field label.
  ///
  /// In en, this message translates to:
  /// **'Number'**
  String get fieldNumber;

  /// Points field label.
  ///
  /// In en, this message translates to:
  /// **'Points'**
  String get fieldPoints;

  /// Championship-position field label.
  ///
  /// In en, this message translates to:
  /// **'Position'**
  String get fieldPosition;

  /// Constructor power-unit field label.
  ///
  /// In en, this message translates to:
  /// **'Power unit'**
  String get fieldPowerUnit;

  /// Constructor base field label.
  ///
  /// In en, this message translates to:
  /// **'Base'**
  String get fieldBase;

  /// Circuit country field label.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get fieldCountry;

  /// Circuit length field label.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get fieldLength;

  /// Circuit laps field label.
  ///
  /// In en, this message translates to:
  /// **'Laps'**
  String get fieldLaps;

  /// Fallback display name for an entity that is not in the placeholder catalogue.
  ///
  /// In en, this message translates to:
  /// **'Profile placeholder'**
  String get genericEntityName;

  /// Settings screen title.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// Settings developer section header (non-production only).
  ///
  /// In en, this message translates to:
  /// **'Developer'**
  String get settingsSectionDeveloper;

  /// Language setting label.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// Theme setting label.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// Privacy setting label.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get settingsPrivacy;

  /// Acknowledgements setting label.
  ///
  /// In en, this message translates to:
  /// **'Acknowledgements'**
  String get settingsAcknowledgements;

  /// App information setting label.
  ///
  /// In en, this message translates to:
  /// **'App information'**
  String get settingsAppInformation;

  /// Version field label.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get settingsVersion;

  /// Developer entry to the component catalogue.
  ///
  /// In en, this message translates to:
  /// **'Component catalogue'**
  String get settingsComponentCatalogue;

  /// Component catalogue entry description.
  ///
  /// In en, this message translates to:
  /// **'Development-only design-system gallery'**
  String get settingsComponentCatalogueDescription;

  /// Not-found screen title.
  ///
  /// In en, this message translates to:
  /// **'Screen not found'**
  String get notFoundTitle;

  /// Not-found screen message.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t open this page. It may have moved or never existed.'**
  String get notFoundMessage;

  /// Invalid-parameter screen title.
  ///
  /// In en, this message translates to:
  /// **'Invalid link'**
  String get invalidRouteTitle;

  /// Invalid-parameter screen message.
  ///
  /// In en, this message translates to:
  /// **'This link points to something that doesn\'t exist.'**
  String get invalidRouteMessage;

  /// Recovery action returning to Home.
  ///
  /// In en, this message translates to:
  /// **'Go to Home'**
  String get notFoundGoHome;

  /// Freshness caption: when this device last checked the content with the server successfully (a 200 or a 304). Not when the content was published or last changed.
  ///
  /// In en, this message translates to:
  /// **'Last successful check: {time}'**
  String homeUpdated(String time);

  /// Accessibility-only announcement placed once around a screen's loading placeholder. Never rendered visually; a screen reader speaks it instead of the decorative skeleton shapes.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get a11yLoading;

  /// Notice shown when cached content is stale.
  ///
  /// In en, this message translates to:
  /// **'This data may be out of date — showing the last saved version.'**
  String get offlineStaleNotice;

  /// Combined notice (N-2, approved wording) shown instead of refreshFailedNotice and offlineStaleNotice only when the refresh failure and the stale data concern the same resource (the season calendar).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t refresh. Saved data may be out of date.'**
  String get refreshFailedStaleNotice;

  /// Notice shown when a refresh failed but cached content is visible.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t refresh — showing saved data.'**
  String get refreshFailedNotice;

  /// Retry action for a recoverable error.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// Title for the Home first-load error state.
  ///
  /// In en, this message translates to:
  /// **'Can\'t load Home'**
  String get homeErrorTitle;

  /// User-facing message for a network-unavailable failure.
  ///
  /// In en, this message translates to:
  /// **'You appear to be offline.'**
  String get errorOffline;

  /// User-facing message for a timeout failure.
  ///
  /// In en, this message translates to:
  /// **'The connection timed out.'**
  String get errorTimeout;

  /// User-facing message for a server-unavailable failure.
  ///
  /// In en, this message translates to:
  /// **'The service is temporarily unavailable.'**
  String get errorServer;

  /// User-facing message for a not-found failure.
  ///
  /// In en, this message translates to:
  /// **'That data isn\'t available.'**
  String get errorNotFound;

  /// User-facing message for an unsupported API/schema version.
  ///
  /// In en, this message translates to:
  /// **'Please update GridView to continue.'**
  String get errorUnsupported;

  /// User-facing message for an unknown or invalid failure.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong.'**
  String get errorGeneric;

  /// Title for the Grand Prix not-found state.
  ///
  /// In en, this message translates to:
  /// **'Grand Prix not found'**
  String get grandPrixNotFoundTitle;

  /// Message for the Grand Prix not-found state.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find this Grand Prix on the calendar.'**
  String get grandPrixNotFoundMessage;

  /// Title for the Grand Prix detail error state.
  ///
  /// In en, this message translates to:
  /// **'Can\'t load this Grand Prix'**
  String get grandPrixErrorTitle;

  /// Shown when a Grand Prix has classified results.
  ///
  /// In en, this message translates to:
  /// **'Results are available.'**
  String get grandPrixResultsAvailable;

  /// Status for a scheduled Grand Prix.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get eventStateScheduled;

  /// Status for an in-progress Grand Prix or session.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get eventStateLive;

  /// Status for a postponed Grand Prix.
  ///
  /// In en, this message translates to:
  /// **'Postponed'**
  String get eventStatePostponed;

  /// Status for a cancelled Grand Prix or session.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get eventStateCancelled;

  /// Status for a scheduled session.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get sessionStateScheduled;

  /// Status for a completed session.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get sessionStateCompleted;

  /// Banner shown in dev/staging builds that use fixture data.
  ///
  /// In en, this message translates to:
  /// **'Sample data — not live results'**
  String get mockDataBanner;

  /// Banner shown in a test-only build that bundles a frozen snapshot of captured data instead of sample data. The data never changes.
  ///
  /// In en, this message translates to:
  /// **'Frozen test data captured {date} — not live, no updates'**
  String frozenDataBanner(String date);

  /// Banner shown in a fixture build whose bundled data could not be identified as sample or captured data.
  ///
  /// In en, this message translates to:
  /// **'Test data of unverified origin — not live results'**
  String get unverifiedDataBanner;

  /// Caption: when this device last checked the resource with the server successfully (a 200 or a 304). Not when the content was published or last changed.
  ///
  /// In en, this message translates to:
  /// **'Last successful check: {time}'**
  String lastUpdatedLabel(String time);

  /// Fallback label for an event status this app version does not recognise.
  ///
  /// In en, this message translates to:
  /// **'Status unknown'**
  String get eventStateUnknown;

  /// Fallback label for a session status this app version does not recognise.
  ///
  /// In en, this message translates to:
  /// **'Status unknown'**
  String get sessionStateUnknown;

  /// Fallback name for a session whose type this app version does not recognise.
  ///
  /// In en, this message translates to:
  /// **'Session'**
  String get sessionNameUnknown;

  /// Label for a standard (non-sprint) Grand Prix weekend.
  ///
  /// In en, this message translates to:
  /// **'Standard weekend'**
  String get weekendFormatStandard;

  /// Label for a sprint Grand Prix weekend.
  ///
  /// In en, this message translates to:
  /// **'Sprint weekend'**
  String get weekendFormatSprint;

  /// Fallback label for a weekend format this app version does not recognise.
  ///
  /// In en, this message translates to:
  /// **'Format unknown'**
  String get weekendFormatUnknown;

  /// Marks the next relevant event in the calendar list.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get calendarNextLabel;

  /// Calendar action shown right after a refresh-failure or stale-data notice (XS-19, owner-approved wording). Scrolls the Calendar list to the next Grand Prix row; it does not open the Grand Prix.
  ///
  /// In en, this message translates to:
  /// **'Go to next Grand Prix'**
  String get calendarGoToNextAction;

  /// Variant of calendarGoToNextAction when the relevant Grand Prix is in progress (XS-19, owner-approved wording). Scrolls the Calendar list to that row; it does not open the Grand Prix.
  ///
  /// In en, this message translates to:
  /// **'Go to current Grand Prix'**
  String get calendarGoToCurrentAction;

  /// Title for a valid but empty season calendar.
  ///
  /// In en, this message translates to:
  /// **'No races scheduled yet'**
  String get calendarEmptyTitle;

  /// Message for a valid but empty season calendar.
  ///
  /// In en, this message translates to:
  /// **'The calendar for this season has not been published. It will appear here as soon as it is.'**
  String get calendarEmptyMessage;

  /// Title for the Calendar first-load error state.
  ///
  /// In en, this message translates to:
  /// **'Can\'t load the calendar'**
  String get calendarErrorTitle;

  /// Title shown when no current season could be resolved locally.
  ///
  /// In en, this message translates to:
  /// **'Season not available yet'**
  String get calendarSeasonUnavailableTitle;

  /// Message shown when no current season could be resolved locally.
  ///
  /// In en, this message translates to:
  /// **'GridView could not determine the current season. Check your connection and try again.'**
  String get calendarSeasonUnavailableMessage;

  /// Accessibility label for the Calendar refresh action.
  ///
  /// In en, this message translates to:
  /// **'Refresh calendar'**
  String get calendarRefreshAction;

  /// Accessibility label for a calendar event card.
  ///
  /// In en, this message translates to:
  /// **'{name}, round {round}, {status}'**
  String calendarEventSemantics(String name, String round, String status);

  /// Title shown when a Grand Prix has no persisted sessions.
  ///
  /// In en, this message translates to:
  /// **'Schedule not available'**
  String get grandPrixNoSessionsTitle;

  /// Message shown when a Grand Prix has no persisted sessions.
  ///
  /// In en, this message translates to:
  /// **'Session times for this weekend have not been published yet.'**
  String get grandPrixNoSessionsMessage;

  /// Section title for a sprint classification.
  ///
  /// In en, this message translates to:
  /// **'Sprint results'**
  String get grandPrixSprintResults;

  /// Section title for a race classification.
  ///
  /// In en, this message translates to:
  /// **'Race results'**
  String get grandPrixRaceResults;

  /// Title shown when an event has no classification yet.
  ///
  /// In en, this message translates to:
  /// **'Results not available yet'**
  String get grandPrixResultsUnavailableTitle;

  /// Title for a recoverable result-section error.
  ///
  /// In en, this message translates to:
  /// **'Can\'t load results'**
  String get grandPrixResultsErrorTitle;

  /// Accessibility label for navigating from a result row to a driver.
  ///
  /// In en, this message translates to:
  /// **'Open driver {name}'**
  String grandPrixOpenDriver(String name);

  /// Accessibility label for navigating from a result row to a constructor.
  ///
  /// In en, this message translates to:
  /// **'Open team {name}'**
  String grandPrixOpenConstructor(String name);

  /// Circuit field label on the Grand Prix detail.
  ///
  /// In en, this message translates to:
  /// **'Circuit'**
  String get fieldCircuit;

  /// Locality/country field label.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get fieldLocation;

  /// Weekend date-range field label.
  ///
  /// In en, this message translates to:
  /// **'Dates'**
  String get fieldDates;

  /// Field label for the event's own IANA time zone.
  ///
  /// In en, this message translates to:
  /// **'Event time zone'**
  String get fieldEventTimeZone;

  /// Field label for the device's local time zone.
  ///
  /// In en, this message translates to:
  /// **'Your time zone'**
  String get fieldDeviceTimeZone;

  /// Shown in place of a driver's name when the driver's profile has not synchronised yet. Never a name derived from the stable identifier.
  ///
  /// In en, this message translates to:
  /// **'Driver name unavailable'**
  String get driverNameUnavailable;

  /// Shown in place of a team's name when the constructor's profile has not synchronised yet. Never a name derived from the stable identifier.
  ///
  /// In en, this message translates to:
  /// **'Team name unavailable'**
  String get constructorNameUnavailable;

  /// Accessibility label for navigating from a result row to a constructor whose name is not available yet.
  ///
  /// In en, this message translates to:
  /// **'Open team'**
  String get grandPrixOpenConstructorUnnamed;

  /// Badge/label marking the fastest lap of a session.
  ///
  /// In en, this message translates to:
  /// **'Fastest lap'**
  String get resultsFastestLap;

  /// How many whole laps behind the leader a classified driver finished.
  ///
  /// In en, this message translates to:
  /// **'{laps, plural, =1{+1 lap} other{+{laps} laps}}'**
  String resultLapsBehind(int laps);

  /// A classification that is not yet final.
  ///
  /// In en, this message translates to:
  /// **'Provisional'**
  String get resultStatusProvisional;

  /// A final classification.
  ///
  /// In en, this message translates to:
  /// **'Final'**
  String get resultStatusFinal;

  /// A classification that has not been produced yet.
  ///
  /// In en, this message translates to:
  /// **'Not available'**
  String get resultStatusUnavailable;

  /// Fallback for a result status this app version does not recognise.
  ///
  /// In en, this message translates to:
  /// **'Status unknown'**
  String get resultStatusUnknown;

  /// Driver finished the session.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get finishStatusFinished;

  /// Driver finished one or more laps behind.
  ///
  /// In en, this message translates to:
  /// **'Lapped'**
  String get finishStatusLapped;

  /// Did not finish.
  ///
  /// In en, this message translates to:
  /// **'DNF'**
  String get finishStatusDnf;

  /// Did not start.
  ///
  /// In en, this message translates to:
  /// **'DNS'**
  String get finishStatusDns;

  /// Disqualified.
  ///
  /// In en, this message translates to:
  /// **'DSQ'**
  String get finishStatusDsq;

  /// Did not qualify.
  ///
  /// In en, this message translates to:
  /// **'DNQ'**
  String get finishStatusDnq;

  /// Fallback for a finish status this app version does not recognise.
  ///
  /// In en, this message translates to:
  /// **'Status unknown'**
  String get finishStatusUnknown;

  /// Accessibility label for the Drivers/Teams/Circuits category selector.
  ///
  /// In en, this message translates to:
  /// **'Explore category'**
  String get exploreCategorySelector;

  /// Title shown when the season's driver collection has synchronised and legitimately contains no drivers.
  ///
  /// In en, this message translates to:
  /// **'No drivers yet'**
  String get exploreDriversEmptyTitle;

  /// Body for the empty drivers collection.
  ///
  /// In en, this message translates to:
  /// **'This season has no drivers listed yet. They will appear here as soon as they do.'**
  String get exploreDriversEmptyMessage;

  /// Title shown when the season's team collection has synchronised and legitimately contains no teams.
  ///
  /// In en, this message translates to:
  /// **'No teams yet'**
  String get exploreTeamsEmptyTitle;

  /// Body for the empty teams collection.
  ///
  /// In en, this message translates to:
  /// **'This season has no teams listed yet. They will appear here as soon as they do.'**
  String get exploreTeamsEmptyMessage;

  /// Title shown when the season's circuit collection has synchronised and legitimately contains no circuits.
  ///
  /// In en, this message translates to:
  /// **'No circuits yet'**
  String get exploreCircuitsEmptyTitle;

  /// Body for the empty circuits collection.
  ///
  /// In en, this message translates to:
  /// **'This season has no circuits listed yet. They will appear here as soon as they do.'**
  String get exploreCircuitsEmptyMessage;

  /// First-load error title for the drivers collection.
  ///
  /// In en, this message translates to:
  /// **'Can\'t load the drivers'**
  String get exploreDriversErrorTitle;

  /// First-load error title for the teams collection.
  ///
  /// In en, this message translates to:
  /// **'Can\'t load the teams'**
  String get exploreTeamsErrorTitle;

  /// First-load error title for the circuits collection.
  ///
  /// In en, this message translates to:
  /// **'Can\'t load the circuits'**
  String get exploreCircuitsErrorTitle;

  /// Shown when no current season could be resolved locally, so no season-scoped collection can be read.
  ///
  /// In en, this message translates to:
  /// **'Season unavailable'**
  String get exploreSeasonUnavailableTitle;

  /// Body for the unresolved-season state on Explore.
  ///
  /// In en, this message translates to:
  /// **'GridView could not determine the current season. Check your connection and try again.'**
  String get exploreSeasonUnavailableMessage;

  /// Non-blocking notice shown with cached cards when a refresh of this collection failed. Deliberately does not claim the device is offline.
  ///
  /// In en, this message translates to:
  /// **'Update failed'**
  String get exploreUpdateFailed;

  /// Notice shown when a collection is rendered from the local database and may be out of date.
  ///
  /// In en, this message translates to:
  /// **'Showing saved data'**
  String get exploreCachedNotice;

  /// Accessibility label for opening a driver from the Explore drivers list.
  ///
  /// In en, this message translates to:
  /// **'Open driver {name}'**
  String exploreOpenDriver(String name);

  /// Accessibility label for opening a team from the Explore teams list.
  ///
  /// In en, this message translates to:
  /// **'Open team {name}'**
  String exploreOpenTeam(String name);

  /// Accessibility label for opening a circuit from the Explore circuits list.
  ///
  /// In en, this message translates to:
  /// **'Open circuit {name}'**
  String exploreOpenCircuit(String name);

  /// Title shown when an entity detail resource definitively reports the entity does not exist.
  ///
  /// In en, this message translates to:
  /// **'Not available'**
  String get detailNotFoundTitle;

  /// Body for a definitive entity not-found state.
  ///
  /// In en, this message translates to:
  /// **'This profile is not available. It may have been removed, or the link may be out of date.'**
  String get detailNotFoundMessage;

  /// Shown when neither an origin season nor a locally stored current season is available, so no season-scoped detail request may be made.
  ///
  /// In en, this message translates to:
  /// **'Season unavailable'**
  String get detailSeasonUnavailableTitle;

  /// Body for the unresolved-season state on an entity detail screen.
  ///
  /// In en, this message translates to:
  /// **'GridView could not determine which season to show. Check your connection and try again.'**
  String get detailSeasonUnavailableMessage;

  /// Non-blocking notice shown with cached detail content when its refresh failed.
  ///
  /// In en, this message translates to:
  /// **'Update failed'**
  String get detailUpdateFailed;

  /// Notice shown when detail content is rendered from the local database and may be out of date.
  ///
  /// In en, this message translates to:
  /// **'Details may be outdated'**
  String get detailCachedNotice;

  /// Shown when only a collection-derived summary is available locally and the detail resource has never synchronised.
  ///
  /// In en, this message translates to:
  /// **'Some profile information is unavailable'**
  String get detailPartialNotice;

  /// First-load error title for an entity detail screen with no local content.
  ///
  /// In en, this message translates to:
  /// **'Can\'t load this profile'**
  String get detailLoadErrorTitle;

  /// Section title for a driver's curated biography.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get driverAbout;

  /// Section title for a driver's biographical facts.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get driverProfileSection;

  /// Section title listing a driver's participation spans in the selected season.
  ///
  /// In en, this message translates to:
  /// **'Season participation'**
  String get driverParticipationSection;

  /// Section title for a driver's championship summary.
  ///
  /// In en, this message translates to:
  /// **'Championship'**
  String get driverChampionshipSection;

  /// Field label for the driver's number in the selected season.
  ///
  /// In en, this message translates to:
  /// **'Race number'**
  String get driverRaceNumber;

  /// Field label for the driver's permanent career number, distinct from the season race number.
  ///
  /// In en, this message translates to:
  /// **'Permanent number'**
  String get driverPermanentNumber;

  /// Driver role: a race seat.
  ///
  /// In en, this message translates to:
  /// **'Race driver'**
  String get driverRoleRace;

  /// Driver role: reserve.
  ///
  /// In en, this message translates to:
  /// **'Reserve driver'**
  String get driverRoleReserve;

  /// Driver role: test.
  ///
  /// In en, this message translates to:
  /// **'Test driver'**
  String get driverRoleTest;

  /// Fallback for a driver role this app version does not recognise, or one the contract did not supply.
  ///
  /// In en, this message translates to:
  /// **'Role unavailable'**
  String get driverRoleUnknown;

  /// Accessibility label for opening a driver's team from the driver detail screen.
  ///
  /// In en, this message translates to:
  /// **'Open team {name}'**
  String driverOpenTeam(String name);

  /// Action opening the drivers' championship table for the selected season.
  ///
  /// In en, this message translates to:
  /// **'View drivers\' standings'**
  String get driverViewStandings;

  /// Shown when no authoritative team can be resolved for a driver's participation. Never an identifier.
  ///
  /// In en, this message translates to:
  /// **'Team unavailable'**
  String get driverTeamUnavailable;

  /// Semantic label for the driver portrait placeholder. Phase 7C downloads no media.
  ///
  /// In en, this message translates to:
  /// **'Driver portrait unavailable'**
  String get driverPortraitPlaceholder;

  /// Section title for a team's season line-up.
  ///
  /// In en, this message translates to:
  /// **'Drivers'**
  String get teamLineupSection;

  /// Section title for a team's season facts (power unit, principal, base, chassis).
  ///
  /// In en, this message translates to:
  /// **'Team details'**
  String get teamFactsSection;

  /// Section title for a team's constructors' championship summary.
  ///
  /// In en, this message translates to:
  /// **'Championship'**
  String get teamChampionshipSection;

  /// Section title for a team's curated biography.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get teamAbout;

  /// Field label for the team principal.
  ///
  /// In en, this message translates to:
  /// **'Team principal'**
  String get fieldTeamPrincipal;

  /// Field label for the season chassis designation.
  ///
  /// In en, this message translates to:
  /// **'Chassis'**
  String get fieldChassis;

  /// Accessibility label for opening a line-up driver from the team detail screen.
  ///
  /// In en, this message translates to:
  /// **'Open driver {name}'**
  String teamOpenDriver(String name);

  /// Action opening the constructors' championship table for the selected season.
  ///
  /// In en, this message translates to:
  /// **'View constructors\' standings'**
  String get teamViewStandings;

  /// Shown when a team's season line-up cannot be derived from local participation data.
  ///
  /// In en, this message translates to:
  /// **'Line-up unavailable'**
  String get teamLineupUnavailable;

  /// Semantic label for the team logo placeholder. Phase 7C downloads no media.
  ///
  /// In en, this message translates to:
  /// **'Team logo unavailable'**
  String get teamLogoPlaceholder;

  /// Section title for a circuit's physical facts.
  ///
  /// In en, this message translates to:
  /// **'Circuit facts'**
  String get circuitFactsSection;

  /// Section title for a circuit's lap record.
  ///
  /// In en, this message translates to:
  /// **'Lap record'**
  String get circuitLapRecordSection;

  /// Field label for the number of corners.
  ///
  /// In en, this message translates to:
  /// **'Corners'**
  String get fieldCorners;

  /// Field label for the racing direction.
  ///
  /// In en, this message translates to:
  /// **'Direction'**
  String get fieldDirection;

  /// Field label for the year of the circuit's first Grand Prix.
  ///
  /// In en, this message translates to:
  /// **'First Grand Prix'**
  String get fieldFirstGrandPrix;

  /// Field label for the lap-record time.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get fieldLapRecordTime;

  /// Field label for the lap-record holder.
  ///
  /// In en, this message translates to:
  /// **'Driver'**
  String get fieldLapRecordDriver;

  /// Field label for the year the lap record was set.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get fieldLapRecordYear;

  /// A clockwise circuit.
  ///
  /// In en, this message translates to:
  /// **'Clockwise'**
  String get circuitDirectionClockwise;

  /// A counter-clockwise circuit.
  ///
  /// In en, this message translates to:
  /// **'Counter-clockwise'**
  String get circuitDirectionCounterClockwise;

  /// Safe fallback for an unknown or unsupplied racing direction.
  ///
  /// In en, this message translates to:
  /// **'Direction unavailable'**
  String get circuitDirectionUnknown;

  /// Shown when the lap-record holder's name is not resolvable locally. Never the driver identifier.
  ///
  /// In en, this message translates to:
  /// **'Driver unavailable'**
  String get circuitLapRecordDriverUnavailable;

  /// Shown when a circuit hosts no event in the selected season. A valid state, not an error.
  ///
  /// In en, this message translates to:
  /// **'No Grand Prix this season'**
  String get circuitNoRelatedGrandPrix;

  /// Accessibility label for opening a circuit's related Grand Prix.
  ///
  /// In en, this message translates to:
  /// **'Open {name}'**
  String circuitOpenGrandPrix(String name);

  /// Semantic label for the circuit layout placeholder when no layout media is available.
  ///
  /// In en, this message translates to:
  /// **'Circuit layout unavailable'**
  String get circuitLayoutPlaceholder;

  /// Semantic label for a loaded circuit-layout diagram. This image is informative rather than decorative: the shape of the track is information the adjacent text does not convey. Never contains an identifier, a filename or a URL.
  ///
  /// In en, this message translates to:
  /// **'Track layout of {circuit}'**
  String circuitLayoutImage(String circuit);

  /// A circuit length converted from the stored metres to a localized kilometre display.
  ///
  /// In en, this message translates to:
  /// **'{value} km'**
  String lengthKilometers(String value);

  /// Field label for the number of wins.
  ///
  /// In en, this message translates to:
  /// **'Wins'**
  String get fieldWins;

  /// Field label for the number of podium finishes.
  ///
  /// In en, this message translates to:
  /// **'Podiums'**
  String get fieldPodiums;

  /// Field label for a nationality.
  ///
  /// In en, this message translates to:
  /// **'Nationality'**
  String get fieldNationality;

  /// Field label for a date of birth.
  ///
  /// In en, this message translates to:
  /// **'Date of birth'**
  String get fieldDateOfBirth;

  /// Field label for a place of birth.
  ///
  /// In en, this message translates to:
  /// **'Place of birth'**
  String get fieldPlaceOfBirth;

  /// Field label for a team association.
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get fieldTeam;

  /// A participation span already in effect at the start of the season's observed scope, with no exit observed yet. Never a claim that the driver raced the whole season.
  ///
  /// In en, this message translates to:
  /// **'From season start'**
  String get participationFromSeasonStart;

  /// A participation span that starts mid-season.
  ///
  /// In en, this message translates to:
  /// **'From round {round}'**
  String participationFromRound(int round);

  /// A participation span that ends mid-season.
  ///
  /// In en, this message translates to:
  /// **'Until round {round}'**
  String participationUntilRound(int round);

  /// A bounded participation span.
  ///
  /// In en, this message translates to:
  /// **'Rounds {start}–{end}'**
  String participationRoundRange(int start, int end);

  /// Shown when a competitor has no championship position. Never rendered as zero.
  ///
  /// In en, this message translates to:
  /// **'Unranked'**
  String get positionUnranked;

  /// Field label for a driver's role in a season entry.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get fieldRole;

  /// Field label for a driver's participation span within a season.
  ///
  /// In en, this message translates to:
  /// **'Participation'**
  String get fieldParticipation;

  /// Shown in place of a Grand Prix name when the event's name has not synchronised yet. Never a name derived from the stable identifier.
  ///
  /// In en, this message translates to:
  /// **'Grand Prix name unavailable'**
  String get grandPrixNameUnavailable;

  /// App-bar action that refreshes the Home dashboard.
  ///
  /// In en, this message translates to:
  /// **'Refresh Home'**
  String get homeRefreshAction;

  /// Hero section title while the featured event's weekend is under way.
  ///
  /// In en, this message translates to:
  /// **'Current Grand Prix'**
  String get homeCurrentGrandPrix;

  /// Hero section title when the featured event is completed or has a classified race result. It names the event, never its lifecycle status.
  ///
  /// In en, this message translates to:
  /// **'Latest Grand Prix'**
  String get homeLatestGrandPrix;

  /// Badge shown on the hero while the race weekend is under way.
  ///
  /// In en, this message translates to:
  /// **'Race weekend'**
  String get homeRaceWeekend;

  /// Relative-timing label for a session that is authoritatively live.
  ///
  /// In en, this message translates to:
  /// **'Live now'**
  String get homeLiveNow;

  /// Relative-timing label for a session starting within the next minute.
  ///
  /// In en, this message translates to:
  /// **'Starting soon'**
  String get homeStartingSoon;

  /// Relative-timing label, less than an hour away.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Starts in 1 minute} other{Starts in {count} minutes}}'**
  String homeStartsInMinutes(int count);

  /// Relative-timing label, less than a day away.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Starts in 1 hour} other{Starts in {count} hours}}'**
  String homeStartsInHours(int count);

  /// Relative-timing label, a day or more away.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Starts in 1 day} other{Starts in {count} days}}'**
  String homeStartsInDays(int count);

  /// Label for the session that is running now.
  ///
  /// In en, this message translates to:
  /// **'Current session'**
  String get homeCurrentSession;

  /// Label for the next session of the weekend.
  ///
  /// In en, this message translates to:
  /// **'Next session'**
  String get homeNextSession;

  /// Home session row label when only a summary is available and the next session cannot be confirmed.
  ///
  /// In en, this message translates to:
  /// **'Next session unconfirmed'**
  String get homeNextSessionUnconfirmed;

  /// Shown when the weekend supplied no usable session times.
  ///
  /// In en, this message translates to:
  /// **'Session times not available'**
  String get homeSessionUnavailable;

  /// Title when no current season could be resolved.
  ///
  /// In en, this message translates to:
  /// **'Season not available'**
  String get homeSeasonUnavailableTitle;

  /// Message when no current season could be resolved.
  ///
  /// In en, this message translates to:
  /// **'GridView could not determine the current season. Check your connection and try again.'**
  String get homeSeasonUnavailableMessage;

  /// Title for a valid season with no known events.
  ///
  /// In en, this message translates to:
  /// **'Calendar not available'**
  String get homeCalendarUnavailableTitle;

  /// Message for a valid season with no known events.
  ///
  /// In en, this message translates to:
  /// **'This season has no published events yet. Home will fill in as soon as it does.'**
  String get homeCalendarUnavailableMessage;

  /// Home heading grouping the drivers' and constructors' championship leader cards.
  ///
  /// In en, this message translates to:
  /// **'Championship Leaders'**
  String get homeChampionshipLeaders;

  /// Section title for the drivers' championship leader module.
  ///
  /// In en, this message translates to:
  /// **'Drivers\' Championship leader'**
  String get homeDriversLeaderTitle;

  /// Section title for the teams' championship leader module.
  ///
  /// In en, this message translates to:
  /// **'Constructors\' Championship leader'**
  String get homeTeamsLeaderTitle;

  /// Shown when several competitors share a confirmed position 1.
  ///
  /// In en, this message translates to:
  /// **'Tied leaders'**
  String get homeTiedLeaders;

  /// Shown when the standings table has no materialized local representation, so no leader can be calculated.
  ///
  /// In en, this message translates to:
  /// **'Leader unavailable'**
  String get homeLeaderUnavailable;

  /// Shown when the standings table is available and simply names no confirmed leader yet.
  ///
  /// In en, this message translates to:
  /// **'No leader yet'**
  String get homeNoLeaderYet;

  /// A compact championship points total.
  ///
  /// In en, this message translates to:
  /// **'{points} pts'**
  String homePointsValue(String points);

  /// Label preceding the winner of the latest race.
  ///
  /// In en, this message translates to:
  /// **'Winner'**
  String get homeWinnerLabel;

  /// Shown when the cached classification names no resolvable winner.
  ///
  /// In en, this message translates to:
  /// **'Winner unavailable'**
  String get homeWinnerUnavailable;

  /// Shown when no classification is cached for the latest event.
  ///
  /// In en, this message translates to:
  /// **'Result unavailable'**
  String get homeResultUnavailable;

  /// Shown on the latest-result card when the event has a classified race result that Home has not loaded locally.
  ///
  /// In en, this message translates to:
  /// **'Classified result available — open the Grand Prix to view it'**
  String get homeResultNotLoaded;

  /// Shown when the calendar is available and the season legitimately has no further scheduled events.
  ///
  /// In en, this message translates to:
  /// **'No upcoming events'**
  String get homeNoUpcomingEvents;

  /// Shown when the season calendar has no materialized local representation, so upcoming events cannot be calculated.
  ///
  /// In en, this message translates to:
  /// **'Upcoming events unavailable'**
  String get homeUpcomingUnavailable;

  /// Action opening the Calendar branch.
  ///
  /// In en, this message translates to:
  /// **'View Calendar'**
  String get homeViewCalendar;

  /// Section title for the Drivers / Teams / Circuits shortcuts.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get homeQuickLinks;

  /// Accessible label for the Drivers shortcut.
  ///
  /// In en, this message translates to:
  /// **'Open Drivers'**
  String get homeOpenDrivers;

  /// Accessible label for the Teams shortcut.
  ///
  /// In en, this message translates to:
  /// **'Open Teams'**
  String get homeOpenTeams;

  /// Accessible label for the Circuits shortcut.
  ///
  /// In en, this message translates to:
  /// **'Open Circuits'**
  String get homeOpenCircuits;

  /// Accessible label for opening the leading driver.
  ///
  /// In en, this message translates to:
  /// **'Open Driver {name}'**
  String homeOpenDriver(String name);

  /// Accessible label for opening the leading team.
  ///
  /// In en, this message translates to:
  /// **'Open Team {name}'**
  String homeOpenTeam(String name);

  /// Concise notice when one or more optional Home modules are missing.
  ///
  /// In en, this message translates to:
  /// **'Some information is unavailable'**
  String get homeSomeInformationUnavailable;

  /// Aggregate notice when at least one visible Home module is stale.
  ///
  /// In en, this message translates to:
  /// **'Some information may be outdated'**
  String get homeSomeInformationOutdated;

  /// Notice that Home is rendering saved content.
  ///
  /// In en, this message translates to:
  /// **'Showing cached data'**
  String get homeCachedNotice;

  /// Non-blocking notice that the last Home refresh failed.
  ///
  /// In en, this message translates to:
  /// **'Update failed'**
  String get homeUpdateFailed;

  /// Home notice (N-2, approved wording) shown instead of the separate failure and stale notices only when the failed Home refresh and the out-of-date saved data concern the same content.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t refresh. Saved data may be out of date.'**
  String get homeUpdateFailedStale;

  /// Settings section for user preferences.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get settingsSectionPreferences;

  /// Settings section for data and application information.
  ///
  /// In en, this message translates to:
  /// **'Data and application'**
  String get settingsSectionDataApp;

  /// Settings section for privacy and support.
  ///
  /// In en, this message translates to:
  /// **'Privacy and support'**
  String get settingsSectionPrivacySupport;

  /// Time-display setting label.
  ///
  /// In en, this message translates to:
  /// **'Time display'**
  String get settingsTimeDisplay;

  /// Entry to the data-source and update information screen.
  ///
  /// In en, this message translates to:
  /// **'Data and updates'**
  String get settingsDataAndUpdates;

  /// Entry that opens the configured contact address.
  ///
  /// In en, this message translates to:
  /// **'Send feedback'**
  String get settingsFeedback;

  /// Language option that follows the device language.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get settingsLanguageSystem;

  /// Explains the system language option.
  ///
  /// In en, this message translates to:
  /// **'Use the device language when GridView supports it, otherwise English.'**
  String get settingsLanguageSystemDescription;

  /// English language option, always shown in English.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get settingsLanguageEnglish;

  /// Spanish language option, always shown in Spanish.
  ///
  /// In en, this message translates to:
  /// **'Español'**
  String get settingsLanguageSpanish;

  /// Theme option that follows the device setting.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsThemeSystem;

  /// Explains the system theme option.
  ///
  /// In en, this message translates to:
  /// **'Follow the device light or dark setting.'**
  String get settingsThemeSystemDescription;

  /// Dark theme option.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// Light theme option.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// Time-display option using the device time zone.
  ///
  /// In en, this message translates to:
  /// **'Device time'**
  String get settingsTimeDevice;

  /// Explains the device time option.
  ///
  /// In en, this message translates to:
  /// **'Show session times in your device\'s time zone.'**
  String get settingsTimeDeviceDescription;

  /// Time-display option using the event time zone.
  ///
  /// In en, this message translates to:
  /// **'Event time'**
  String get settingsTimeEvent;

  /// Explains the event time option.
  ///
  /// In en, this message translates to:
  /// **'Show session times in the circuit\'s local time zone.'**
  String get settingsTimeEventDescription;

  /// Time-display option showing both time zones.
  ///
  /// In en, this message translates to:
  /// **'Both'**
  String get settingsTimeBoth;

  /// Explains the both option.
  ///
  /// In en, this message translates to:
  /// **'Show the event time and your device time together.'**
  String get settingsTimeBothDescription;

  /// Label for the build environment.
  ///
  /// In en, this message translates to:
  /// **'Environment'**
  String get settingsDataEnvironment;

  /// Label for the active data source.
  ///
  /// In en, this message translates to:
  /// **'Data source'**
  String get settingsDataSource;

  /// The app is reading the real GridView service.
  ///
  /// In en, this message translates to:
  /// **'GridView service'**
  String get settingsDataSourceRemote;

  /// The app is reading bundled sample data.
  ///
  /// In en, this message translates to:
  /// **'Sample data'**
  String get settingsDataSourceSample;

  /// The data source is not configured in this build.
  ///
  /// In en, this message translates to:
  /// **'Not configured'**
  String get settingsDataSourceUnavailable;

  /// The app is reading a bundled frozen snapshot of captured data, fixed at the capture date.
  ///
  /// In en, this message translates to:
  /// **'Frozen test data captured {date}'**
  String settingsDataSourceFrozen(String date);

  /// The app is reading bundled test data whose origin could not be identified.
  ///
  /// In en, this message translates to:
  /// **'Test data of unverified origin'**
  String get settingsDataSourceUnverified;

  /// Label for the API version.
  ///
  /// In en, this message translates to:
  /// **'API version'**
  String get settingsDataApiVersion;

  /// Label for the locally resolved season.
  ///
  /// In en, this message translates to:
  /// **'Current season'**
  String get settingsDataCurrentSeason;

  /// Shown when no season has been stored locally yet.
  ///
  /// In en, this message translates to:
  /// **'Not available yet'**
  String get settingsDataCurrentSeasonUnresolved;

  /// Explains the offline-first behaviour of a build that reads the GridView service (DATA_SOURCE=remote).
  ///
  /// In en, this message translates to:
  /// **'GridView keeps the season on your device, so it opens and works without a connection. New information is downloaded when the app starts and when you refresh.'**
  String get settingsDataOfflineExplanation;

  /// Replaces the offline explanation in a build that serves bundled fixture data (DATA_SOURCE=fixture) that is not a dated frozen capture: sample, synthetic or unverified data. Must not promise downloads or updates, and must not call the data captured.
  ///
  /// In en, this message translates to:
  /// **'This build uses data bundled with the app. It does not download updates: nothing new arrives when the app starts or when you refresh.'**
  String get settingsDataBundledExplanation;

  /// Replaces the offline explanation in a test-only build that bundles a frozen snapshot of captured data. Must not promise downloads or updates.
  ///
  /// In en, this message translates to:
  /// **'This test build contains a fixed snapshot of data captured {date}. It does not update: nothing new is downloaded when the app starts or when you refresh.'**
  String settingsDataFrozenExplanation(String date);

  /// Label for the application name.
  ///
  /// In en, this message translates to:
  /// **'Application'**
  String get settingsAboutApplication;

  /// Label for the build number.
  ///
  /// In en, this message translates to:
  /// **'Build'**
  String get settingsAboutBuild;

  /// Mandatory unofficial-application disclosure.
  ///
  /// In en, this message translates to:
  /// **'GridView is an independent application. It is not associated with, endorsed by or affiliated with Formula 1, the FIA or any team.'**
  String get settingsAboutUnofficial;

  /// Entry to the privacy and legal screen.
  ///
  /// In en, this message translates to:
  /// **'Privacy and legal'**
  String get settingsPrivacyAndLegal;

  /// Action that opens the configured privacy policy.
  ///
  /// In en, this message translates to:
  /// **'Read the privacy policy'**
  String get settingsPrivacyPolicyOpen;

  /// Shown when no privacy policy URL is configured.
  ///
  /// In en, this message translates to:
  /// **'No privacy policy is configured in this build.'**
  String get settingsPrivacyPolicyUnavailable;

  /// Label for the crash-reporting status.
  ///
  /// In en, this message translates to:
  /// **'Crash reporting'**
  String get settingsPrivacyCrashReporting;

  /// Label for the performance-monitoring status.
  ///
  /// In en, this message translates to:
  /// **'Performance monitoring'**
  String get settingsPrivacyPerformance;

  /// Label for the advertising status.
  ///
  /// In en, this message translates to:
  /// **'Advertising'**
  String get settingsPrivacyAdvertising;

  /// The build is configured to collect this kind of diagnostics.
  ///
  /// In en, this message translates to:
  /// **'Configured'**
  String get settingsPrivacyConfigured;

  /// Label for whether the app's own reporting started during this run.
  ///
  /// In en, this message translates to:
  /// **'App reporting this session'**
  String get settingsPrivacySessionReporting;

  /// The app's reporting for this session is still starting up.
  ///
  /// In en, this message translates to:
  /// **'Starting'**
  String get settingsPrivacyStarting;

  /// The app's reporting started successfully during this session.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get settingsPrivacySessionActive;

  /// The app's own reporting could not be confirmed this session. Deliberately not 'disabled': it is not evidence that diagnostics collection is off.
  ///
  /// In en, this message translates to:
  /// **'Not confirmed'**
  String get settingsPrivacySessionUnconfirmed;

  /// Explains that diagnostics ship in all builds, that production builds are configured to collect, and that the session line is only about the app's own reporting.
  ///
  /// In en, this message translates to:
  /// **'Diagnostic components are included in every version of the app. In production builds, crash and performance diagnostics are configured and can start collecting as soon as the app opens. The line above describes only whether this app\'s own reporting could be confirmed during this session.'**
  String get settingsPrivacyDiagnosticsNote;

  /// A platform service is disabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get settingsPrivacyDisabled;

  /// Empty state for the acknowledgements screen.
  ///
  /// In en, this message translates to:
  /// **'No attributions are stored yet.'**
  String get settingsAcknowledgementsEmpty;

  /// Section header for the data-source acknowledgement.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get settingsAcknowledgementsData;

  /// Section header for media attributions.
  ///
  /// In en, this message translates to:
  /// **'Images'**
  String get settingsAcknowledgementsMedia;

  /// Section header for the third-party data-source attributions.
  ///
  /// In en, this message translates to:
  /// **'Data sources'**
  String get settingsAcknowledgementsSources;

  /// Status of a credited data source that GridView does not retrieve data from yet. Must not claim that data from it is being served.
  ///
  /// In en, this message translates to:
  /// **'Not connected yet. GridView does not currently retrieve data from this source automatically.'**
  String get settingsSourceStatusDormant;

  /// Status of a credited data source whose data GridView publishes only through operator-run, reviewed batches. Must stay true before the first batch is published (it must not claim that data from the source is being shown) and must not imply automatic or live retrieval.
  ///
  /// In en, this message translates to:
  /// **'GridView does not retrieve data from this source automatically. Any data from it that GridView shows was captured, reviewed and published by GridView\'s operator, by hand and in batches, so it changes only when a new batch is published and can lag behind the source.'**
  String get settingsSourceStatusActive;

  /// Status of a credited data source whose data GridView's service can retrieve automatically on a schedule, or, while that is switched off, publish in operator-run batches; the two never run at once, because a Worker that checks automatically refuses batches. Stated as a capability: an environment may not run the schedule yet. Must stay true before anything from the source is published (it must not claim that data from the source is being shown), and must not claim live or real-time data.
  ///
  /// In en, this message translates to:
  /// **'GridView\'s service can check this source automatically, on an hourly schedule, and publishes its data only after the data passes GridView\'s checks. While that automatic checking is switched off, GridView\'s operator can publish reviewed batches of it instead. Either way, data from it can lag behind the source, and a published result can later be corrected.'**
  String get settingsSourceStatusAutomatic;

  /// Status of a credited data source in a test-only build that bundles a frozen snapshot of its data. Must not claim live retrieval.
  ///
  /// In en, this message translates to:
  /// **'This test build contains a fixed snapshot of data from this source, captured {date}. It receives no updates.'**
  String settingsSourceStatusFrozen(String date);

  /// Licence modification notice (CC BY-NC-SA 4.0 indicate-changes duty) for a credited data source.
  ///
  /// In en, this message translates to:
  /// **'Where GridView uses data from this source, it transforms, normalizes and combines that data with independently curated information, so what you see is not the original data.'**
  String get settingsSourceModified;

  /// Licence notice for a credited data source. Source and licence names are shown as published.
  ///
  /// In en, this message translates to:
  /// **'Data from {source} is licensed under {license}.'**
  String settingsSourceLicenseNotice(String source, String license);

  /// Non-endorsement notice for a credited data source.
  ///
  /// In en, this message translates to:
  /// **'{source} has not reviewed or endorsed GridView.'**
  String settingsSourceNotEndorsed(String source);

  /// Link row that opens a data source's project page.
  ///
  /// In en, this message translates to:
  /// **'Source project'**
  String get settingsSourceProject;

  /// Link row that opens a data source's licence.
  ///
  /// In en, this message translates to:
  /// **'License'**
  String get settingsSourceLicense;

  /// Link row that opens a data source's published terms of use.
  ///
  /// In en, this message translates to:
  /// **'Terms of use'**
  String get settingsSourceTerms;

  /// Label for a warranty-disclaimer notice supplied by a data source, shown as published.
  ///
  /// In en, this message translates to:
  /// **'Source notice'**
  String get settingsSourceNotice;

  /// Label for a copyright notice supplied by a data source, shown as published.
  ///
  /// In en, this message translates to:
  /// **'Copyright'**
  String get settingsSourceCopyright;

  /// Label for a creator designation requested by a data source, shown as published.
  ///
  /// In en, this message translates to:
  /// **'Credit'**
  String get settingsSourceCredit;

  /// Shown if the bundled data-source attribution record cannot be read.
  ///
  /// In en, this message translates to:
  /// **'Data source details could not be loaded.'**
  String get settingsSourcesUnavailable;

  /// Shown when no feedback contact is configured.
  ///
  /// In en, this message translates to:
  /// **'No contact address is configured.'**
  String get settingsFeedbackUnavailable;

  /// Non-fatal failure when an external link cannot be opened.
  ///
  /// In en, this message translates to:
  /// **'That link could not be opened.'**
  String get settingsOpenFailed;

  /// Non-fatal failure when a preference write fails.
  ///
  /// In en, this message translates to:
  /// **'That setting could not be saved. Please try again.'**
  String get settingsSaveFailed;

  /// Accessibility state for the chosen option in a settings list.
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get settingsSelected;

  /// Media category: a driver portrait.
  ///
  /// In en, this message translates to:
  /// **'Portrait'**
  String get mediaCategoryPortrait;

  /// Media category: a team logo.
  ///
  /// In en, this message translates to:
  /// **'Logo'**
  String get mediaCategoryLogo;

  /// Media category: a car image.
  ///
  /// In en, this message translates to:
  /// **'Car'**
  String get mediaCategoryCar;

  /// Media category: a circuit layout diagram.
  ///
  /// In en, this message translates to:
  /// **'Circuit layout'**
  String get mediaCategoryCircuitLayout;

  /// Media category: a large feature image.
  ///
  /// In en, this message translates to:
  /// **'Feature image'**
  String get mediaCategoryHero;

  /// Media category: a small thumbnail.
  ///
  /// In en, this message translates to:
  /// **'Thumbnail'**
  String get mediaCategoryThumbnail;

  /// Media category used when the contract supplies an unrecognised category.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get mediaCategoryOther;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
