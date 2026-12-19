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

  /// Bottom navigation label for the Season Atlas branch.
  ///
  /// In en, this message translates to:
  /// **'Atlas'**
  String get navAtlas;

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

  /// Accessibility label for the settings action in the app bar.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get settingsOpen;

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

  /// Short visual heading of the position column in the drivers' classification. Not announced; each row carries its own position semantics.
  ///
  /// In en, this message translates to:
  /// **'Pos'**
  String get standingsColumnPosition;

  /// Visual heading of the driver column in the drivers' classification.
  ///
  /// In en, this message translates to:
  /// **'Driver'**
  String get standingsColumnDriver;

  /// Short visual heading of the points column in the drivers' classification.
  ///
  /// In en, this message translates to:
  /// **'Pts'**
  String get standingsColumnPoints;

  /// Accessible reading of a championship position.
  ///
  /// In en, this message translates to:
  /// **'Position {position}'**
  String standingsPositionSemantics(String position);

  /// Accessible reading of a points total, already locale-formatted; exactly one point reads in the singular.
  ///
  /// In en, this message translates to:
  /// **'{points, select, 1{1 point} other{{points} points}}'**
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

  /// Driver detail screen title.
  ///
  /// In en, this message translates to:
  /// **'Driver'**
  String get driverTitle;

  /// Constructor (team) detail screen title.
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get constructorTitle;

  /// Constructor detail standing section.
  ///
  /// In en, this message translates to:
  /// **'Constructor standing'**
  String get constructorStanding;

  /// Circuit detail screen title.
  ///
  /// In en, this message translates to:
  /// **'Circuit'**
  String get circuitTitle;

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

  /// Circuit length field label.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get fieldLength;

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

  /// App information setting label.
  ///
  /// In en, this message translates to:
  /// **'App information'**
  String get settingsAppInformation;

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
  /// **'Season unavailable'**
  String get calendarSeasonUnavailableTitle;

  /// Message shown when no current season could be resolved locally.
  ///
  /// In en, this message translates to:
  /// **'GridView could not determine the current season. Check your connection and try again.'**
  String get calendarSeasonUnavailableMessage;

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

  /// Accessibility label for navigating from a result row to a constructor.
  ///
  /// In en, this message translates to:
  /// **'Open team {name}'**
  String grandPrixOpenConstructor(String name);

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
  /// **'Season unavailable'**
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
  /// **'View Season Atlas'**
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

  /// Time-display setting label.
  ///
  /// In en, this message translates to:
  /// **'Time display'**
  String get settingsTimeDisplay;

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

  /// Mandatory unofficial-application disclosure.
  ///
  /// In en, this message translates to:
  /// **'GridView is an independent application, not affiliated with Formula 1, the FIA or its teams.'**
  String get settingsAboutUnofficial;

  /// Shown when no privacy policy URL is configured.
  ///
  /// In en, this message translates to:
  /// **'No privacy policy is configured in this build.'**
  String get settingsPrivacyPolicyUnavailable;

  /// Section header for media attributions.
  ///
  /// In en, this message translates to:
  /// **'Images'**
  String get settingsAcknowledgementsMedia;

  /// Link row that opens a data source's published terms of use.
  ///
  /// In en, this message translates to:
  /// **'Terms of use'**
  String get settingsSourceTerms;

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

  /// Settings row and dialog title for the light, dark or system appearance preference.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// Settings row and dialog title for data, map, circuit and image credits.
  ///
  /// In en, this message translates to:
  /// **'Acknowledgements'**
  String get settingsAcknowledgements;

  /// Acknowledgements credit for the bundled Season Atlas geography and globe imagery. Source names are not translated.
  ///
  /// In en, this message translates to:
  /// **'Maps and imagery · Natural Earth, NASA Earth Observatory and GEBCO/BODC'**
  String get settingsMapCredit;

  /// Acknowledgements credit for the bundled circuit outlines used by Atlas, Race Weekend and Circuit Detail.
  ///
  /// In en, this message translates to:
  /// **'Circuit outlines · Tomislav Bacinger'**
  String get settingsCircuitCredit;

  /// Opens the offline licence and notice viewer.
  ///
  /// In en, this message translates to:
  /// **'Licences and notices'**
  String get settingsLicences;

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

  /// Settings row that opens the release history and title of that screen.
  ///
  /// In en, this message translates to:
  /// **'What\'s new'**
  String get settingsWhatsNew;

  /// Settings row that opens the hosted privacy policy in the browser.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get settingsPrivacyPolicy;

  /// Settings section for application information.
  ///
  /// In en, this message translates to:
  /// **'Application'**
  String get settingsSectionApplication;

  /// Section header for data-source attribution in App information.
  ///
  /// In en, this message translates to:
  /// **'Data source'**
  String get settingsAboutDataSources;

  /// Heading of an unreleased What's new draft.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get whatsNewUpcoming;

  /// Caption of an unreleased What's new draft (non-production builds only).
  ///
  /// In en, this message translates to:
  /// **'Draft, not released yet'**
  String get whatsNewDraft;

  /// The installed application version, under the application name.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String settingsAboutVersion(String version);

  /// Attribution and adaptation notice for a credited data source. {source} and {license} are shown as published and become links to the source project and the licence; they are never translated.
  ///
  /// In en, this message translates to:
  /// **'Data from {source}, adapted by GridView under the {license} licence.'**
  String settingsAboutDataCredit(String source, String license);

  /// Localized rendering of the source's non-endorsement and warranty disclaimer. The licensor's original English notice stays in the attribution record.
  ///
  /// In en, this message translates to:
  /// **'{source} does not endorse this application or guarantee data uptime, availability or accuracy.'**
  String settingsAboutDataDisclaimer(String source);

  /// No description provided for @horizonCountdownDays.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, one{In 1 day} other{In {days} days}}'**
  String horizonCountdownDays(int days);

  /// No description provided for @horizonCountdownTime.
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, =0{In {minutes} min} other{In {hours} h {minutes} min}}'**
  String horizonCountdownTime(int hours, int minutes);

  /// Short column heading in the Home championship table: points behind the leader.
  ///
  /// In en, this message translates to:
  /// **'GAP'**
  String get horizonChampionshipGap;

  /// Short column heading in the Home championship table: points behind the position above.
  ///
  /// In en, this message translates to:
  /// **'INT'**
  String get horizonChampionshipInterval;

  /// Action that opens the Home data freshness details.
  ///
  /// In en, this message translates to:
  /// **'Data details'**
  String get horizonDataDetails;

  /// Label for when the app last checked the data source successfully.
  ///
  /// In en, this message translates to:
  /// **'Last successful check'**
  String get horizonLastCheck;

  /// Label for when the data source last published an update.
  ///
  /// In en, this message translates to:
  /// **'Source last updated'**
  String get horizonSourceUpdated;

  /// Placeholder on a circuit stage or circuit card when GridView has no verified track outline for the venue.
  ///
  /// In en, this message translates to:
  /// **'Track layout not available yet'**
  String get circuitLayoutUnavailable;

  /// Race Weekend holding sheet, shown in place of a session's results. Status label while the session is running.
  ///
  /// In en, this message translates to:
  /// **'UNDER WAY'**
  String get weekendHoldingRunningLabel;

  /// Race Weekend holding sheet, shown in place of a session's results. Body while the session is running; GridView never shows live timing.
  ///
  /// In en, this message translates to:
  /// **'The session is under way. GridView has no live timing.'**
  String get weekendHoldingRunningBody;

  /// Race Weekend holding sheet, shown in place of a session's results. Status label in the last hour before a scheduled start.
  ///
  /// In en, this message translates to:
  /// **'APPROACHING'**
  String get weekendHoldingApproachingLabel;

  /// Race Weekend holding sheet, shown in place of a session's results. Status label for a session that has not started.
  ///
  /// In en, this message translates to:
  /// **'SCHEDULED'**
  String get weekendHoldingScheduledLabel;

  /// Race Weekend holding sheet, shown in place of a session's results. Headline above the countdown to a scheduled start.
  ///
  /// In en, this message translates to:
  /// **'Scheduled start'**
  String get weekendHoldingScheduledHeadline;

  /// Race Weekend holding sheet, shown in place of a session's results. Status label once the scheduled start has passed and no outcome is published.
  ///
  /// In en, this message translates to:
  /// **'SCHEDULE ELAPSED'**
  String get weekendHoldingElapsedLabel;

  /// Race Weekend holding sheet, shown in place of a session's results. Headline once the scheduled start has passed and no outcome is published.
  ///
  /// In en, this message translates to:
  /// **'Scheduled start elapsed'**
  String get weekendHoldingElapsedHeadline;

  /// Race Weekend holding sheet, shown in place of a session's results. Status label for a completed race whose results are not published yet.
  ///
  /// In en, this message translates to:
  /// **'PUBLICATION PENDING'**
  String get weekendHoldingPendingLabel;

  /// Race Weekend holding sheet, shown in place of a session's results. Status label for a completed session.
  ///
  /// In en, this message translates to:
  /// **'SESSION COMPLETE'**
  String get weekendHoldingCompletedLabel;

  /// Race Weekend holding sheet, shown in place of a session's results. Headline for a completed session.
  ///
  /// In en, this message translates to:
  /// **'Session completed'**
  String get weekendHoldingCompletedHeadline;

  /// Race Weekend holding sheet, shown in place of a session's results. Neutral body for a race whose results are not published yet.
  ///
  /// In en, this message translates to:
  /// **'Results appear here once they are published.'**
  String get weekendHoldingResultsPending;

  /// Race Weekend holding sheet, shown in place of a session's results. Neutral body for practice, qualifying and sprint sessions: GridView publishes Grand Prix race results only (ADR 0028 D12, ADR 0033 D9).
  ///
  /// In en, this message translates to:
  /// **'GridView shows race results only.'**
  String get weekendHoldingRaceResultsOnly;

  /// Race Weekend holding sheet, shown in place of a session's results. Status label when nothing is known about the session.
  ///
  /// In en, this message translates to:
  /// **'NO DATA'**
  String get weekendHoldingNoDataLabel;

  /// Race Weekend holding sheet, shown in place of a session's results. Headline when the weekend has no session programme.
  ///
  /// In en, this message translates to:
  /// **'Programme unavailable'**
  String get weekendHoldingProgrammeTitle;

  /// Race Weekend holding sheet, shown in place of a session's results. Body when the weekend has no session programme.
  ///
  /// In en, this message translates to:
  /// **'Session information is unavailable for this weekend.'**
  String get weekendHoldingProgrammeBody;

  /// Race Weekend holding sheet, shown in place of a session's results. Caption above the scheduled start-to-end rail.
  ///
  /// In en, this message translates to:
  /// **'Scheduled window'**
  String get weekendHoldingScheduledWindow;

  /// Race Weekend holding sheet, shown in place of a session's results. Hatched band when the weekend has no session programme.
  ///
  /// In en, this message translates to:
  /// **'PROGRAMME UNAVAILABLE'**
  String get weekendHoldingBandProgramme;

  /// Race Weekend holding sheet, shown in place of a session's results. Hatched band for sessions whose results GridView does not show.
  ///
  /// In en, this message translates to:
  /// **'RACE RESULTS ONLY'**
  String get weekendHoldingBandRaceOnly;

  /// Race Weekend holding sheet, shown in place of a session's results. Hatched band for a race whose scheduled start has passed with no results published.
  ///
  /// In en, this message translates to:
  /// **'RESULTS NOT PUBLISHED YET'**
  String get weekendHoldingBandNotPublished;

  /// Race Weekend holding sheet, shown in place of a session's results. Hatched band for a race that has no results, for example a cancelled one.
  ///
  /// In en, this message translates to:
  /// **'NO RESULTS'**
  String get weekendHoldingBandNoResults;

  /// Race Weekend holding sheet, shown in place of a session's results. The session's scheduled start time.
  ///
  /// In en, this message translates to:
  /// **'Scheduled start · {time}'**
  String weekendHoldingScheduledStartAt(String time);

  /// Shown next to session times when the reader asked for the circuit's time but the event publishes no usable time zone, so GridView shows the device's time instead.
  ///
  /// In en, this message translates to:
  /// **'Your time (track time unavailable)'**
  String get timeTrackUnavailableLabel;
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
