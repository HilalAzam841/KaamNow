import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ur.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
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
    Locale('ur'),
  ];

  /// No description provided for @aboutMinutes.
  ///
  /// In en, this message translates to:
  /// **'about {n} min'**
  String aboutMinutes(Object n);

  /// No description provided for @aboutYou.
  ///
  /// In en, this message translates to:
  /// **'About you'**
  String get aboutYou;

  /// No description provided for @accept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get accept;

  /// No description provided for @acceptAndPickTime.
  ///
  /// In en, this message translates to:
  /// **'Accept and pick a time'**
  String get acceptAndPickTime;

  /// No description provided for @accountTitle.
  ///
  /// In en, this message translates to:
  /// **'Account holder name'**
  String get accountTitle;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @addAService.
  ///
  /// In en, this message translates to:
  /// **'Add a service'**
  String get addAService;

  /// No description provided for @addAddress.
  ///
  /// In en, this message translates to:
  /// **'Add address'**
  String get addAddress;

  /// No description provided for @addAfterPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add an after photo'**
  String get addAfterPhoto;

  /// No description provided for @addBeforePhoto.
  ///
  /// In en, this message translates to:
  /// **'Add a before photo'**
  String get addBeforePhoto;

  /// No description provided for @addBusinessAddress.
  ///
  /// In en, this message translates to:
  /// **'Add address'**
  String get addBusinessAddress;

  /// No description provided for @addContact.
  ///
  /// In en, this message translates to:
  /// **'Add contact'**
  String get addContact;

  /// No description provided for @addPackage.
  ///
  /// In en, this message translates to:
  /// **'Add package'**
  String get addPackage;

  /// No description provided for @addPart.
  ///
  /// In en, this message translates to:
  /// **'Add part'**
  String get addPart;

  /// No description provided for @addPerson.
  ///
  /// In en, this message translates to:
  /// **'Add person'**
  String get addPerson;

  /// No description provided for @addPersonHint.
  ///
  /// In en, this message translates to:
  /// **'They need a KaamNow customer account on this number.'**
  String get addPersonHint;

  /// No description provided for @addPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get addPhoto;

  /// No description provided for @addServicesToSeeJobs.
  ///
  /// In en, this message translates to:
  /// **'Add the services you offer to see matching jobs.'**
  String get addServicesToSeeJobs;

  /// No description provided for @addTimeOff.
  ///
  /// In en, this message translates to:
  /// **'Add days off'**
  String get addTimeOff;

  /// No description provided for @address.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get address;

  /// No description provided for @addressAfterBooking.
  ///
  /// In en, this message translates to:
  /// **'The exact address is shared once you are booked.'**
  String get addressAfterBooking;

  /// No description provided for @addressDefaultBadge.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get addressDefaultBadge;

  /// No description provided for @addressDeleted.
  ///
  /// In en, this message translates to:
  /// **'Address deleted.'**
  String get addressDeleted;

  /// No description provided for @addressHelper.
  ///
  /// In en, this message translates to:
  /// **'Only the worker you book will see it'**
  String get addressHelper;

  /// No description provided for @addressSaved.
  ///
  /// In en, this message translates to:
  /// **'Address saved.'**
  String get addressSaved;

  /// No description provided for @afterWork.
  ///
  /// In en, this message translates to:
  /// **'After'**
  String get afterWork;

  /// No description provided for @agree.
  ///
  /// In en, this message translates to:
  /// **'Agree'**
  String get agree;

  /// No description provided for @agreeToAmount.
  ///
  /// In en, this message translates to:
  /// **'Agree to {amount}'**
  String agreeToAmount(Object amount);

  /// No description provided for @agreeToHint.
  ///
  /// In en, this message translates to:
  /// **'The customer then confirms to book you.'**
  String get agreeToHint;

  /// No description provided for @agreeToQ.
  ///
  /// In en, this message translates to:
  /// **'Agree to {price}?'**
  String agreeToQ(Object price);

  /// No description provided for @agreedPrice.
  ///
  /// In en, this message translates to:
  /// **'Agreed price'**
  String get agreedPrice;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @allBusyHint.
  ///
  /// In en, this message translates to:
  /// **'No matching workers are free on this day. You can still post: workers may free up, or choose another day.'**
  String get allBusyHint;

  /// No description provided for @allServices.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allServices;

  /// No description provided for @allServicesOffered.
  ///
  /// In en, this message translates to:
  /// **'You already offer every service.'**
  String get allServicesOffered;

  /// No description provided for @amountDue.
  ///
  /// In en, this message translates to:
  /// **'Amount due: {amount}'**
  String amountDue(Object amount);

  /// No description provided for @answerAllQuestions.
  ///
  /// In en, this message translates to:
  /// **'Answer every question first.'**
  String get answerAllQuestions;

  /// No description provided for @anyWorkerNearby.
  ///
  /// In en, this message translates to:
  /// **'Any free worker nearby'**
  String get anyWorkerNearby;

  /// No description provided for @anythingToAdd.
  ///
  /// In en, this message translates to:
  /// **'Anything to add? (optional)'**
  String get anythingToAdd;

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'KaamNow'**
  String get appName;

  /// No description provided for @appVersion.
  ///
  /// In en, this message translates to:
  /// **'KaamNow {version}'**
  String appVersion(Object version);

  /// No description provided for @applyPromo.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get applyPromo;

  /// No description provided for @approve.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get approve;

  /// No description provided for @areaHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. DHA Phase 5'**
  String get areaHint;

  /// No description provided for @areaLine.
  ///
  /// In en, this message translates to:
  /// **'Area: {area}'**
  String areaLine(Object area);

  /// No description provided for @areaOptional.
  ///
  /// In en, this message translates to:
  /// **'Area (optional)'**
  String get areaOptional;

  /// No description provided for @areasHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Gulberg, Model Town'**
  String get areasHint;

  /// No description provided for @areasYouCover.
  ///
  /// In en, this message translates to:
  /// **'Areas you cover'**
  String get areasYouCover;

  /// No description provided for @arriveInMinutes.
  ///
  /// In en, this message translates to:
  /// **'You can arrive in (minutes)'**
  String get arriveInMinutes;

  /// No description provided for @askFreeFix.
  ///
  /// In en, this message translates to:
  /// **'Ask for a free fix'**
  String get askFreeFix;

  /// No description provided for @askFreeFixHint.
  ///
  /// In en, this message translates to:
  /// **'Tell the worker what went wrong again. They will answer within 48 hours.'**
  String get askFreeFixHint;

  /// No description provided for @askedForYou.
  ///
  /// In en, this message translates to:
  /// **'The customer asked for you'**
  String get askedForYou;

  /// No description provided for @atLeast5.
  ///
  /// In en, this message translates to:
  /// **'At least 5 characters'**
  String get atLeast5;

  /// No description provided for @atLeast8.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters'**
  String get atLeast8;

  /// No description provided for @autoCompletesAt.
  ///
  /// In en, this message translates to:
  /// **'If you do not answer, it completes on its own at {time}.'**
  String autoCompletesAt(Object time);

  /// No description provided for @autoCompletesAtWorker.
  ///
  /// In en, this message translates to:
  /// **'If they do not answer, it completes on its own at {time}.'**
  String autoCompletesAtWorker(Object time);

  /// No description provided for @availableAnyTime.
  ///
  /// In en, this message translates to:
  /// **'Available any time'**
  String get availableAnyTime;

  /// No description provided for @availableAnyTimeHelp.
  ///
  /// In en, this message translates to:
  /// **'Turn off to set the days and hours you work.'**
  String get availableAnyTimeHelp;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @backToLogin.
  ///
  /// In en, this message translates to:
  /// **'Back to log in'**
  String get backToLogin;

  /// No description provided for @badgeAlwaysOnTime.
  ///
  /// In en, this message translates to:
  /// **'Always on time'**
  String get badgeAlwaysOnTime;

  /// No description provided for @badgeCustomerFavourite.
  ///
  /// In en, this message translates to:
  /// **'Customer favourite'**
  String get badgeCustomerFavourite;

  /// No description provided for @badgeExperienced.
  ///
  /// In en, this message translates to:
  /// **'5+ years experience'**
  String get badgeExperienced;

  /// No description provided for @badgeJobs100.
  ///
  /// In en, this message translates to:
  /// **'100+ jobs'**
  String get badgeJobs100;

  /// No description provided for @badgeVerified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get badgeVerified;

  /// No description provided for @bankTransfer.
  ///
  /// In en, this message translates to:
  /// **'Bank transfer'**
  String get bankTransfer;

  /// No description provided for @baseLocation.
  ///
  /// In en, this message translates to:
  /// **'Base location'**
  String get baseLocation;

  /// No description provided for @baseLocationHint.
  ///
  /// In en, this message translates to:
  /// **'Jobs are matched by distance from here. Customers never see it.'**
  String get baseLocationHint;

  /// No description provided for @beforeWork.
  ///
  /// In en, this message translates to:
  /// **'Before'**
  String get beforeWork;

  /// No description provided for @billLine.
  ///
  /// In en, this message translates to:
  /// **'{date} · booked by {name} · worker {worker}'**
  String billLine(Object date, Object name, Object worker);

  /// No description provided for @billPaidRef.
  ///
  /// In en, this message translates to:
  /// **'Paid on {date}. Reference: {reference}'**
  String billPaidRef(Object date, Object reference);

  /// No description provided for @billPayHow.
  ///
  /// In en, this message translates to:
  /// **'Pay this bill by bank transfer to KaamNow and share the reference with support.'**
  String get billPayHow;

  /// No description provided for @billStatusOpen.
  ///
  /// In en, this message translates to:
  /// **'Waiting for payment'**
  String get billStatusOpen;

  /// No description provided for @billStatusPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get billStatusPaid;

  /// No description provided for @billSummary.
  ///
  /// In en, this message translates to:
  /// **'{amount} · {jobs} jobs · due {date}'**
  String billSummary(Object amount, Object jobs, Object date);

  /// No description provided for @billTitle.
  ///
  /// In en, this message translates to:
  /// **'Bill {number}'**
  String billTitle(Object number);

  /// No description provided for @billingAddressLabel.
  ///
  /// In en, this message translates to:
  /// **'Billing address (optional)'**
  String get billingAddressLabel;

  /// No description provided for @book.
  ///
  /// In en, this message translates to:
  /// **'Book'**
  String get book;

  /// No description provided for @bookAgain.
  ///
  /// In en, this message translates to:
  /// **'Book again'**
  String get bookAgain;

  /// No description provided for @bookAgree.
  ///
  /// In en, this message translates to:
  /// **'You agree to pay {price}. All other offers will be closed.'**
  String bookAgree(Object price);

  /// No description provided for @bookAgreeEmergency.
  ///
  /// In en, this message translates to:
  /// **'You agree to pay {price} plus the {fee} emergency fee. All other offers will be closed.'**
  String bookAgreeEmergency(Object price, Object fee);

  /// No description provided for @bookFor.
  ///
  /// In en, this message translates to:
  /// **'Book for {price}'**
  String bookFor(Object price);

  /// No description provided for @bookForBusiness.
  ///
  /// In en, this message translates to:
  /// **'Book for {name}'**
  String bookForBusiness(Object name);

  /// No description provided for @bookForBusinessHint.
  ///
  /// In en, this message translates to:
  /// **'The job goes under your business account.'**
  String get bookForBusinessHint;

  /// No description provided for @bookPackage.
  ///
  /// In en, this message translates to:
  /// **'Book'**
  String get bookPackage;

  /// No description provided for @bookThisWorker.
  ///
  /// In en, this message translates to:
  /// **'Book this worker'**
  String get bookThisWorker;

  /// No description provided for @bookWorkerQ.
  ///
  /// In en, this message translates to:
  /// **'Book {name}?'**
  String bookWorkerQ(Object name);

  /// No description provided for @booked.
  ///
  /// In en, this message translates to:
  /// **'Booked!'**
  String get booked;

  /// No description provided for @booking.
  ///
  /// In en, this message translates to:
  /// **'Booking'**
  String get booking;

  /// No description provided for @bookingCancelled.
  ///
  /// In en, this message translates to:
  /// **'Booking cancelled.'**
  String get bookingCancelled;

  /// No description provided for @bookingNumber.
  ///
  /// In en, this message translates to:
  /// **'Booking #{id}'**
  String bookingNumber(Object id);

  /// No description provided for @bookingNumberPrice.
  ///
  /// In en, this message translates to:
  /// **'Booking #{id} · {price}'**
  String bookingNumberPrice(Object id, Object price);

  /// No description provided for @bookingRemindersHint.
  ///
  /// In en, this message translates to:
  /// **'A reminder the day before and an hour before each booked job'**
  String get bookingRemindersHint;

  /// No description provided for @bookingRemindersSetting.
  ///
  /// In en, this message translates to:
  /// **'Job reminders'**
  String get bookingRemindersSetting;

  /// No description provided for @bookingWorkerDirectly.
  ///
  /// In en, this message translates to:
  /// **'Booking {name}'**
  String bookingWorkerDirectly(String name);

  /// No description provided for @bookingWorkerDirectlyHint.
  ///
  /// In en, this message translates to:
  /// **'Only this worker sees your job. If they cannot make it, you can send it to everyone.'**
  String get bookingWorkerDirectlyHint;

  /// No description provided for @budget.
  ///
  /// In en, this message translates to:
  /// **'Budget: {amount}'**
  String budget(Object amount);

  /// No description provided for @budgetLower.
  ///
  /// In en, this message translates to:
  /// **'budget {amount}'**
  String budgetLower(Object amount);

  /// No description provided for @budgetOptional.
  ///
  /// In en, this message translates to:
  /// **'Your budget (optional)'**
  String get budgetOptional;

  /// No description provided for @businessAccount.
  ///
  /// In en, this message translates to:
  /// **'Business account'**
  String get businessAccount;

  /// No description provided for @businessAccountHint.
  ///
  /// In en, this message translates to:
  /// **'Book jobs for your company and pay on one monthly bill'**
  String get businessAccountHint;

  /// No description provided for @businessAddresses.
  ///
  /// In en, this message translates to:
  /// **'Business addresses'**
  String get businessAddresses;

  /// No description provided for @businessBills.
  ///
  /// In en, this message translates to:
  /// **'Monthly bills'**
  String get businessBills;

  /// No description provided for @businessEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email for bills (optional)'**
  String get businessEmailLabel;

  /// No description provided for @businessJobTag.
  ///
  /// In en, this message translates to:
  /// **'For {name}'**
  String businessJobTag(Object name);

  /// No description provided for @businessJobs.
  ///
  /// In en, this message translates to:
  /// **'Business jobs'**
  String get businessJobs;

  /// No description provided for @businessNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Business name'**
  String get businessNameLabel;

  /// No description provided for @businessOpened.
  ///
  /// In en, this message translates to:
  /// **'Business account opened. KaamNow will check it soon.'**
  String get businessOpened;

  /// No description provided for @businessOwes.
  ///
  /// In en, this message translates to:
  /// **'Not billed yet: {unbilled} · Unpaid bills: {unpaid}'**
  String businessOwes(Object unbilled, Object unpaid);

  /// No description provided for @businessPendingNote.
  ///
  /// In en, this message translates to:
  /// **'KaamNow is checking your business account. We will let you know when it is active.'**
  String get businessPendingNote;

  /// No description provided for @businessPeople.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get businessPeople;

  /// No description provided for @businessPhoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Business phone (optional)'**
  String get businessPhoneLabel;

  /// No description provided for @businessPlaceLabel.
  ///
  /// In en, this message translates to:
  /// **'Place name (e.g. Main branch)'**
  String get businessPlaceLabel;

  /// No description provided for @businessSaved.
  ///
  /// In en, this message translates to:
  /// **'Business details saved.'**
  String get businessSaved;

  /// No description provided for @businessStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get businessStatusActive;

  /// No description provided for @businessStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting for KaamNow'**
  String get businessStatusPending;

  /// No description provided for @businessStatusSuspended.
  ///
  /// In en, this message translates to:
  /// **'Suspended'**
  String get businessStatusSuspended;

  /// No description provided for @businessSuspendedNote.
  ///
  /// In en, this message translates to:
  /// **'Your business account is suspended: {note}'**
  String businessSuspendedNote(Object note);

  /// No description provided for @call.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get call;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @cancelBooking.
  ///
  /// In en, this message translates to:
  /// **'Cancel booking'**
  String get cancelBooking;

  /// No description provided for @cancelBookingQ.
  ///
  /// In en, this message translates to:
  /// **'Cancel this booking?'**
  String get cancelBookingQ;

  /// No description provided for @cancelFeeLate.
  ///
  /// In en, this message translates to:
  /// **'Cancelling now costs {amount}, because the job starts soon. It goes to the worker for the time they set aside.'**
  String cancelFeeLate(Object amount);

  /// No description provided for @cancelFeeOnTheWay.
  ///
  /// In en, this message translates to:
  /// **'The worker is already on the way, so cancelling now costs {amount}. It goes to the worker for their trip.'**
  String cancelFeeOnTheWay(Object amount);

  /// No description provided for @cancelFreeUntil.
  ///
  /// In en, this message translates to:
  /// **'Cancelling is free until {time}. After that it costs {amount}.'**
  String cancelFreeUntil(Object time, Object amount);

  /// No description provided for @cancelPayout.
  ///
  /// In en, this message translates to:
  /// **'Cancel request'**
  String get cancelPayout;

  /// No description provided for @cancelRequest.
  ///
  /// In en, this message translates to:
  /// **'Cancel request'**
  String get cancelRequest;

  /// No description provided for @cancelRequestQ.
  ///
  /// In en, this message translates to:
  /// **'Cancel this request?'**
  String get cancelRequestQ;

  /// No description provided for @cancelledReason.
  ///
  /// In en, this message translates to:
  /// **'Cancelled: {reason}'**
  String cancelledReason(Object reason);

  /// No description provided for @cannotOpenDialer.
  ///
  /// In en, this message translates to:
  /// **'Could not open the phone app. The number is {number}.'**
  String cannotOpenDialer(Object number);

  /// No description provided for @cannotTakeJob.
  ///
  /// In en, this message translates to:
  /// **'I cannot take this job'**
  String get cannotTakeJob;

  /// No description provided for @cannotTakeJobHint.
  ///
  /// In en, this message translates to:
  /// **'The customer will be told, and the job goes to other workers nearby.'**
  String get cannotTakeJobHint;

  /// No description provided for @cannotTakeJobOk.
  ///
  /// In en, this message translates to:
  /// **'Pass on it'**
  String get cannotTakeJobOk;

  /// No description provided for @cannotTakeJobQ.
  ///
  /// In en, this message translates to:
  /// **'Pass on this job?'**
  String get cannotTakeJobQ;

  /// No description provided for @cantDoThisAnyMore.
  ///
  /// In en, this message translates to:
  /// **'I cannot do this any more'**
  String get cantDoThisAnyMore;

  /// No description provided for @cashReceivedQ.
  ///
  /// In en, this message translates to:
  /// **'Cash received?'**
  String get cashReceivedQ;

  /// No description provided for @ccAppIssue.
  ///
  /// In en, this message translates to:
  /// **'Problem with the app'**
  String get ccAppIssue;

  /// No description provided for @ccBehaviour.
  ///
  /// In en, this message translates to:
  /// **'Behaviour'**
  String get ccBehaviour;

  /// No description provided for @ccDamage.
  ///
  /// In en, this message translates to:
  /// **'Damage to property'**
  String get ccDamage;

  /// No description provided for @ccFraud.
  ///
  /// In en, this message translates to:
  /// **'Fraud'**
  String get ccFraud;

  /// No description provided for @ccNoShow.
  ///
  /// In en, this message translates to:
  /// **'Did not show up'**
  String get ccNoShow;

  /// No description provided for @ccOther.
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get ccOther;

  /// No description provided for @ccOvercharging.
  ///
  /// In en, this message translates to:
  /// **'Overcharging'**
  String get ccOvercharging;

  /// No description provided for @ccPayment.
  ///
  /// In en, this message translates to:
  /// **'Payment problem'**
  String get ccPayment;

  /// No description provided for @ccServiceQuality.
  ///
  /// In en, this message translates to:
  /// **'Poor service quality'**
  String get ccServiceQuality;

  /// No description provided for @change.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get change;

  /// No description provided for @changeHowOften.
  ///
  /// In en, this message translates to:
  /// **'Change how often'**
  String get changeHowOften;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePassword;

  /// No description provided for @changePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get changePhoto;

  /// No description provided for @changePlanAfter.
  ///
  /// In en, this message translates to:
  /// **'You can change to this plan after {date}.'**
  String changePlanAfter(Object date);

  /// No description provided for @chat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get chat;

  /// No description provided for @chooseAService.
  ///
  /// In en, this message translates to:
  /// **'Choose a service'**
  String get chooseAService;

  /// No description provided for @chooseDaysOff.
  ///
  /// In en, this message translates to:
  /// **'Choose your days off'**
  String get chooseDaysOff;

  /// No description provided for @chooseNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Choose a new password'**
  String get chooseNewPassword;

  /// No description provided for @chooseOneWorkingDay.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one working day, or turn on \"Available any time\".'**
  String get chooseOneWorkingDay;

  /// No description provided for @chooseService.
  ///
  /// In en, this message translates to:
  /// **'Choose a service.'**
  String get chooseService;

  /// No description provided for @cityLabel.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get cityLabel;

  /// No description provided for @claimAcceptedMsg.
  ///
  /// In en, this message translates to:
  /// **'Accepted. The customer has been told.'**
  String get claimAcceptedMsg;

  /// No description provided for @claimAnswerBy.
  ///
  /// In en, this message translates to:
  /// **'The customer asked for a free fix. Please answer by {time}.'**
  String claimAnswerBy(Object time);

  /// No description provided for @claimDeclined.
  ///
  /// In en, this message translates to:
  /// **'The worker declined the claim.'**
  String get claimDeclined;

  /// No description provided for @claimDeclinedMsg.
  ///
  /// In en, this message translates to:
  /// **'Declined. The customer has been told.'**
  String get claimDeclinedMsg;

  /// No description provided for @claimEscalated.
  ///
  /// In en, this message translates to:
  /// **'Sent to the KaamNow team. We will contact you.'**
  String get claimEscalated;

  /// No description provided for @claimEscalatedMsg.
  ///
  /// In en, this message translates to:
  /// **'Sent. You can follow it under complaints.'**
  String get claimEscalatedMsg;

  /// No description provided for @claimFixed.
  ///
  /// In en, this message translates to:
  /// **'Fixed. The claim is closed.'**
  String get claimFixed;

  /// No description provided for @claimRedoDone.
  ///
  /// In en, this message translates to:
  /// **'The worker says it is fixed.'**
  String get claimRedoDone;

  /// No description provided for @claimRedoDoneMsg.
  ///
  /// In en, this message translates to:
  /// **'The customer will be asked to confirm.'**
  String get claimRedoDoneMsg;

  /// No description provided for @claimSent.
  ///
  /// In en, this message translates to:
  /// **'Claim sent to the worker.'**
  String get claimSent;

  /// No description provided for @claimWaitingWorker.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the worker to answer.'**
  String get claimWaitingWorker;

  /// No description provided for @claimWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'The claim was withdrawn.'**
  String get claimWithdrawn;

  /// No description provided for @claimWithdrawnMsg.
  ///
  /// In en, this message translates to:
  /// **'Claim withdrawn.'**
  String get claimWithdrawnMsg;

  /// No description provided for @claimWorkerComing.
  ///
  /// In en, this message translates to:
  /// **'The worker will come back {time} to fix it for free.'**
  String claimWorkerComing(Object time);

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @cnicNumber.
  ///
  /// In en, this message translates to:
  /// **'CNIC number'**
  String get cnicNumber;

  /// No description provided for @cnicPrivate.
  ///
  /// In en, this message translates to:
  /// **'CNIC images are private. Only KaamNow staff can see them.'**
  String get cnicPrivate;

  /// No description provided for @codeSentTo.
  ///
  /// In en, this message translates to:
  /// **'Enter the code we sent to {phone}.'**
  String codeSentTo(String phone);

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'{method} (coming soon)'**
  String comingSoon(Object method);

  /// No description provided for @commentOptional.
  ///
  /// In en, this message translates to:
  /// **'Comment (optional)'**
  String get commentOptional;

  /// No description provided for @commissionAddedAt.
  ///
  /// In en, this message translates to:
  /// **'If no payment is confirmed, the commission is added to your wallet at {time}.'**
  String commissionAddedAt(Object time);

  /// No description provided for @commissionDue.
  ///
  /// In en, this message translates to:
  /// **'Commission due: {amount}'**
  String commissionDue(Object amount);

  /// No description provided for @commissionDueHint.
  ///
  /// In en, this message translates to:
  /// **'From cash jobs. KaamNow will contact you about settling it.'**
  String get commissionDueHint;

  /// No description provided for @commissionKeep.
  ///
  /// In en, this message translates to:
  /// **'KaamNow commission {percent}%: {amount}. You keep {earning}.'**
  String commissionKeep(Object percent, Object amount, Object earning);

  /// No description provided for @commissionLine.
  ///
  /// In en, this message translates to:
  /// **'{percent}% commission {amount} · {date}'**
  String commissionLine(Object percent, Object amount, Object date);

  /// No description provided for @commissionPaymentOpen.
  ///
  /// In en, this message translates to:
  /// **'Commission payment of {amount} in progress'**
  String commissionPaymentOpen(Object amount);

  /// No description provided for @commissionPaymentWindowClosed.
  ///
  /// In en, this message translates to:
  /// **'Payment window closed. Your wallet updates once JazzCash or Easypaisa confirms it.'**
  String get commissionPaymentWindowClosed;

  /// No description provided for @commissionPercent.
  ///
  /// In en, this message translates to:
  /// **'Commission {percent}%'**
  String commissionPercent(Object percent);

  /// No description provided for @commissionRateNow.
  ///
  /// In en, this message translates to:
  /// **'Your current commission rate is {percent}%.'**
  String commissionRateNow(Object percent);

  /// No description provided for @commissionStandard.
  ///
  /// In en, this message translates to:
  /// **'Commission standard'**
  String get commissionStandard;

  /// No description provided for @complete.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get complete;

  /// No description provided for @completeJob.
  ///
  /// In en, this message translates to:
  /// **'Complete job'**
  String get completeJob;

  /// No description provided for @completePaymentNewTab.
  ///
  /// In en, this message translates to:
  /// **'Complete the payment in the new tab. This page updates once the gateway confirms it.'**
  String get completePaymentNewTab;

  /// No description provided for @completeWithCode.
  ///
  /// In en, this message translates to:
  /// **'Complete with customer’s code'**
  String get completeWithCode;

  /// No description provided for @completedJobs.
  ///
  /// In en, this message translates to:
  /// **'Completed jobs'**
  String get completedJobs;

  /// No description provided for @completionCode.
  ///
  /// In en, this message translates to:
  /// **'Completion code'**
  String get completionCode;

  /// No description provided for @completionCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Give this code to the worker only when the job is done to your satisfaction.'**
  String get completionCodeHint;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @confirmAction.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirmAction;

  /// No description provided for @confirmBooking.
  ///
  /// In en, this message translates to:
  /// **'Confirm booking'**
  String get confirmBooking;

  /// No description provided for @confirmCashAmount.
  ///
  /// In en, this message translates to:
  /// **'Confirm you received {amount} in cash.'**
  String confirmCashAmount(Object amount);

  /// No description provided for @confirmJobDone.
  ///
  /// In en, this message translates to:
  /// **'Confirm job is done'**
  String get confirmJobDone;

  /// No description provided for @confirmNumberHint.
  ///
  /// In en, this message translates to:
  /// **'We will send a 6-digit code by SMS to {phone}. This keeps KaamNow safe for customers and workers.'**
  String confirmNumberHint(String phone);

  /// No description provided for @confirmOncePaid.
  ///
  /// In en, this message translates to:
  /// **'Confirm once the customer has paid you.'**
  String get confirmOncePaid;

  /// No description provided for @confirmYourNumber.
  ///
  /// In en, this message translates to:
  /// **'Confirm your phone number'**
  String get confirmYourNumber;

  /// No description provided for @contact.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get contact;

  /// No description provided for @contactAdded.
  ///
  /// In en, this message translates to:
  /// **'Added.'**
  String get contactAdded;

  /// No description provided for @contactPhoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get contactPhoneLabel;

  /// No description provided for @contactRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed.'**
  String get contactRemoved;

  /// No description provided for @continueAction.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueAction;

  /// No description provided for @continueTest.
  ///
  /// In en, this message translates to:
  /// **'Carry on'**
  String get continueTest;

  /// No description provided for @copyInvite.
  ///
  /// In en, this message translates to:
  /// **'Copy invite'**
  String get copyInvite;

  /// No description provided for @copyLink.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get copyLink;

  /// No description provided for @couldNotGetLocation.
  ///
  /// In en, this message translates to:
  /// **'Could not get your location.'**
  String get couldNotGetLocation;

  /// No description provided for @couldNotSendLocation.
  ///
  /// In en, this message translates to:
  /// **'Could not send your location.'**
  String get couldNotSendLocation;

  /// No description provided for @counter.
  ///
  /// In en, this message translates to:
  /// **'Counter'**
  String get counter;

  /// No description provided for @counterOffer.
  ///
  /// In en, this message translates to:
  /// **'Counter offer'**
  String get counterOffer;

  /// No description provided for @counterSent.
  ///
  /// In en, this message translates to:
  /// **'Counter offer sent.'**
  String get counterSent;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccount;

  /// No description provided for @createAnAccount.
  ///
  /// In en, this message translates to:
  /// **'Create an account'**
  String get createAnAccount;

  /// No description provided for @creditAdmin.
  ///
  /// In en, this message translates to:
  /// **'From KaamNow'**
  String get creditAdmin;

  /// No description provided for @creditApplied.
  ///
  /// In en, this message translates to:
  /// **'Credit: {amount} off'**
  String creditApplied(Object amount);

  /// No description provided for @creditBalance.
  ///
  /// In en, this message translates to:
  /// **'Your credit: {amount}'**
  String creditBalance(Object amount);

  /// No description provided for @creditHistory.
  ///
  /// In en, this message translates to:
  /// **'Credit history'**
  String get creditHistory;

  /// No description provided for @creditReferral.
  ///
  /// In en, this message translates to:
  /// **'Invite reward'**
  String get creditReferral;

  /// No description provided for @creditReturned.
  ///
  /// In en, this message translates to:
  /// **'Returned'**
  String get creditReturned;

  /// No description provided for @creditSpent.
  ///
  /// In en, this message translates to:
  /// **'Used on a booking'**
  String get creditSpent;

  /// No description provided for @creditWelcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome credit'**
  String get creditWelcome;

  /// No description provided for @currentPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get currentPassword;

  /// No description provided for @currentPlan.
  ///
  /// In en, this message translates to:
  /// **'Current plan: {name}'**
  String currentPlan(Object name);

  /// No description provided for @currentPrice.
  ///
  /// In en, this message translates to:
  /// **'Current price: {amount}'**
  String currentPrice(Object amount);

  /// No description provided for @customer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get customer;

  /// No description provided for @customerAskedToConfirm.
  ///
  /// In en, this message translates to:
  /// **'The customer has been asked to confirm.'**
  String get customerAskedToConfirm;

  /// No description provided for @customerBudget.
  ///
  /// In en, this message translates to:
  /// **'Customer budget: {amount}'**
  String customerBudget(Object amount);

  /// No description provided for @customerCounteredShort.
  ///
  /// In en, this message translates to:
  /// **'Customer countered. Your move.'**
  String get customerCounteredShort;

  /// No description provided for @customerCounteredYourMove.
  ///
  /// In en, this message translates to:
  /// **'The customer made a counter offer. Your move.'**
  String get customerCounteredYourMove;

  /// No description provided for @customerDoneHint.
  ///
  /// In en, this message translates to:
  /// **'When the work is done, tap Job completed. The job closes and the worker is free for new requests.'**
  String get customerDoneHint;

  /// No description provided for @customerNotPaid.
  ///
  /// In en, this message translates to:
  /// **'The customer has not paid yet.'**
  String get customerNotPaid;

  /// No description provided for @customerNotThere.
  ///
  /// In en, this message translates to:
  /// **'Customer not there'**
  String get customerNotThere;

  /// No description provided for @customerNotThereQ.
  ///
  /// In en, this message translates to:
  /// **'Report that the customer was not there?'**
  String get customerNotThereQ;

  /// No description provided for @customersPaid.
  ///
  /// In en, this message translates to:
  /// **'Customers paid'**
  String get customersPaid;

  /// No description provided for @customersVoiceNote.
  ///
  /// In en, this message translates to:
  /// **'Customer\'s voice note'**
  String get customersVoiceNote;

  /// No description provided for @dateRange.
  ///
  /// In en, this message translates to:
  /// **'{start} to {end}'**
  String dateRange(String start, String end);

  /// No description provided for @dayOff.
  ///
  /// In en, this message translates to:
  /// **'Day off'**
  String get dayOff;

  /// No description provided for @daysAgo.
  ///
  /// In en, this message translates to:
  /// **'{n} d ago'**
  String daysAgo(Object n);

  /// No description provided for @declineClaim.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get declineClaim;

  /// No description provided for @declineClaimHint.
  ///
  /// In en, this message translates to:
  /// **'Tell the customer why. They can send the claim to the KaamNow team if they disagree.'**
  String get declineClaimHint;

  /// No description provided for @defaultAddress.
  ///
  /// In en, this message translates to:
  /// **'Default address'**
  String get defaultAddress;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @deleteAddressQ.
  ///
  /// In en, this message translates to:
  /// **'Delete this address?'**
  String get deleteAddressQ;

  /// No description provided for @deletePackageBody.
  ///
  /// In en, this message translates to:
  /// **'Bookings already made from it are kept.'**
  String get deletePackageBody;

  /// No description provided for @deletePackageQ.
  ///
  /// In en, this message translates to:
  /// **'Delete this package?'**
  String get deletePackageQ;

  /// No description provided for @deletePhotoBody.
  ///
  /// In en, this message translates to:
  /// **'Customers will no longer see it.'**
  String get deletePhotoBody;

  /// No description provided for @deletePhotoQ.
  ///
  /// In en, this message translates to:
  /// **'Delete this photo?'**
  String get deletePhotoQ;

  /// No description provided for @describeProblem.
  ///
  /// In en, this message translates to:
  /// **'Describe the problem'**
  String get describeProblem;

  /// No description provided for @details.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get details;

  /// No description provided for @discountNote.
  ///
  /// In en, this message translates to:
  /// **'KaamNow pays the discount. Your worker still gets their full share.'**
  String get discountNote;

  /// No description provided for @distanceKm.
  ///
  /// In en, this message translates to:
  /// **'{km} km'**
  String distanceKm(Object km);

  /// No description provided for @docCertificate.
  ///
  /// In en, this message translates to:
  /// **'Certificate'**
  String get docCertificate;

  /// No description provided for @docCnicBack.
  ///
  /// In en, this message translates to:
  /// **'CNIC back'**
  String get docCnicBack;

  /// No description provided for @docCnicFront.
  ///
  /// In en, this message translates to:
  /// **'CNIC front'**
  String get docCnicFront;

  /// No description provided for @docOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get docOther;

  /// No description provided for @docUploaded.
  ///
  /// In en, this message translates to:
  /// **'{doc} uploaded.'**
  String docUploaded(Object doc);

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @downloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Download failed.'**
  String get downloadFailed;

  /// No description provided for @downloadReceiptPdf.
  ///
  /// In en, this message translates to:
  /// **'Download PDF'**
  String get downloadReceiptPdf;

  /// No description provided for @downloadStatement.
  ///
  /// In en, this message translates to:
  /// **'Download statement (CSV)'**
  String get downloadStatement;

  /// No description provided for @durationHours.
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, =1{1 hour} other{{hours} hours}}'**
  String durationHours(int hours);

  /// No description provided for @durationHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String durationHoursMinutes(int hours, int minutes);

  /// No description provided for @durationMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String durationMinutes(int minutes);

  /// No description provided for @earnings.
  ///
  /// In en, this message translates to:
  /// **'Earnings'**
  String get earnings;

  /// No description provided for @earningsReports.
  ///
  /// In en, this message translates to:
  /// **'Earnings reports'**
  String get earningsReports;

  /// No description provided for @earningsReportsHint.
  ///
  /// In en, this message translates to:
  /// **'By week or month, by service, cash and online, with a statement to download'**
  String get earningsReportsHint;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @editAddress.
  ///
  /// In en, this message translates to:
  /// **'Edit address'**
  String get editAddress;

  /// No description provided for @editCaption.
  ///
  /// In en, this message translates to:
  /// **'Edit caption'**
  String get editCaption;

  /// No description provided for @editPackage.
  ///
  /// In en, this message translates to:
  /// **'Edit package'**
  String get editPackage;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfile;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @emailOptional.
  ///
  /// In en, this message translates to:
  /// **'Email (optional, for password reset)'**
  String get emailOptional;

  /// No description provided for @emergency.
  ///
  /// In en, this message translates to:
  /// **'Emergency'**
  String get emergency;

  /// No description provided for @emergencyContacts.
  ///
  /// In en, this message translates to:
  /// **'Emergency contacts'**
  String get emergencyContacts;

  /// No description provided for @emergencyContactsHint.
  ///
  /// In en, this message translates to:
  /// **'Texted when you press SOS during a job'**
  String get emergencyContactsHint;

  /// No description provided for @emergencyFee.
  ///
  /// In en, this message translates to:
  /// **'Emergency · fee {fee}'**
  String emergencyFee(Object fee);

  /// No description provided for @emergencyFeeLabel.
  ///
  /// In en, this message translates to:
  /// **'Emergency fee'**
  String get emergencyFeeLabel;

  /// No description provided for @emergencyJob.
  ///
  /// In en, this message translates to:
  /// **'Emergency job'**
  String get emergencyJob;

  /// No description provided for @emergencyNoFee.
  ///
  /// In en, this message translates to:
  /// **'Shown first to workers. No extra fee.'**
  String get emergencyNoFee;

  /// No description provided for @emergencySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Shown first to workers. Adds {fee} to the total.'**
  String emergencySubtitle(Object fee);

  /// No description provided for @endAfterStartFor.
  ///
  /// In en, this message translates to:
  /// **'On {day}, the end time must be after the start time.'**
  String endAfterStartFor(String day);

  /// No description provided for @enterAddress.
  ///
  /// In en, this message translates to:
  /// **'Enter the address'**
  String get enterAddress;

  /// No description provided for @enterCnic.
  ///
  /// In en, this message translates to:
  /// **'Enter your CNIC number'**
  String get enterCnic;

  /// No description provided for @enterCompletionCode.
  ///
  /// In en, this message translates to:
  /// **'Enter completion code'**
  String get enterCompletionCode;

  /// No description provided for @enterFullName.
  ///
  /// In en, this message translates to:
  /// **'Enter your full name'**
  String get enterFullName;

  /// No description provided for @enterMinutes.
  ///
  /// In en, this message translates to:
  /// **'Enter minutes'**
  String get enterMinutes;

  /// No description provided for @enterNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a number'**
  String get enterNumber;

  /// No description provided for @enterPassword.
  ///
  /// In en, this message translates to:
  /// **'Enter your password'**
  String get enterPassword;

  /// No description provided for @enterPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter your phone number'**
  String get enterPhone;

  /// No description provided for @enterPrice.
  ///
  /// In en, this message translates to:
  /// **'Enter a price'**
  String get enterPrice;

  /// No description provided for @enterTheCode.
  ///
  /// In en, this message translates to:
  /// **'Enter the code from the SMS.'**
  String get enterTheCode;

  /// No description provided for @enterValidPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid phone number'**
  String get enterValidPhone;

  /// No description provided for @etaMinutes.
  ///
  /// In en, this message translates to:
  /// **'~{n} min'**
  String etaMinutes(Object n);

  /// No description provided for @feeCustomerOwed.
  ///
  /// In en, this message translates to:
  /// **'Late cancellation fee: {amount}. Please pay it before booking again.'**
  String feeCustomerOwed(Object amount);

  /// No description provided for @feeCustomerPaid.
  ///
  /// In en, this message translates to:
  /// **'Late cancellation fee of {amount} paid. Thank you.'**
  String feeCustomerPaid(Object amount);

  /// No description provided for @feeOwedHint.
  ///
  /// In en, this message translates to:
  /// **'Tap to pay it. You can book again once it is paid.'**
  String get feeOwedHint;

  /// No description provided for @feeOwedTitle.
  ///
  /// In en, this message translates to:
  /// **'You owe a late cancellation fee of {amount}'**
  String feeOwedTitle(Object amount);

  /// No description provided for @feePayOffice.
  ///
  /// In en, this message translates to:
  /// **'Online payment is not available yet. Pay at the KaamNow office or contact support.'**
  String get feePayOffice;

  /// No description provided for @feeWaived.
  ///
  /// In en, this message translates to:
  /// **'The cancellation fee was waived.'**
  String get feeWaived;

  /// No description provided for @feeWorkerOwed.
  ///
  /// In en, this message translates to:
  /// **'You get {amount} once the customer pays the late cancellation fee.'**
  String feeWorkerOwed(Object amount);

  /// No description provided for @feeWorkerPaid.
  ///
  /// In en, this message translates to:
  /// **'{amount} cancellation fee added to your wallet.'**
  String feeWorkerPaid(Object amount);

  /// No description provided for @filterActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get filterActive;

  /// No description provided for @finishPayingNewTab.
  ///
  /// In en, this message translates to:
  /// **'Finish paying in the new tab. Your plan activates once it is confirmed.'**
  String get finishPayingNewTab;

  /// No description provided for @finishedBody.
  ///
  /// In en, this message translates to:
  /// **'The customer will be asked to tap Job completed.'**
  String get finishedBody;

  /// No description provided for @finishedQ.
  ///
  /// In en, this message translates to:
  /// **'Finished the work?'**
  String get finishedQ;

  /// No description provided for @firstVisit.
  ///
  /// In en, this message translates to:
  /// **'First visit'**
  String get firstVisit;

  /// No description provided for @fixedPricePackage.
  ///
  /// In en, this message translates to:
  /// **'Fixed-price package'**
  String get fixedPricePackage;

  /// No description provided for @fixedPricePackages.
  ///
  /// In en, this message translates to:
  /// **'Fixed-price packages'**
  String get fixedPricePackages;

  /// No description provided for @forgotCodeHint.
  ///
  /// In en, this message translates to:
  /// **'If {phone} has a KaamNow account, we have sent it a code by SMS.'**
  String forgotCodeHint(String phone);

  /// No description provided for @forgotEmailOnly.
  ///
  /// In en, this message translates to:
  /// **'If this number has an account with an email address, we have emailed a link to reset the password.'**
  String get forgotEmailOnly;

  /// No description provided for @forgotHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your phone number. We will send you a code by SMS to choose a new password.'**
  String get forgotHint;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @forgotTitle.
  ///
  /// In en, this message translates to:
  /// **'Forgot your password?'**
  String get forgotTitle;

  /// No description provided for @free.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get free;

  /// No description provided for @freeWorkersOn.
  ///
  /// In en, this message translates to:
  /// **'Free workers on {day}'**
  String freeWorkersOn(String day);

  /// No description provided for @freqBiweekly.
  ///
  /// In en, this message translates to:
  /// **'Every two weeks'**
  String get freqBiweekly;

  /// No description provided for @freqMonthly.
  ///
  /// In en, this message translates to:
  /// **'Every month'**
  String get freqMonthly;

  /// No description provided for @freqWeekly.
  ///
  /// In en, this message translates to:
  /// **'Every week'**
  String get freqWeekly;

  /// No description provided for @fromKaamNowJob.
  ///
  /// In en, this message translates to:
  /// **'From a KaamNow job'**
  String get fromKaamNowJob;

  /// No description provided for @fromPrice.
  ///
  /// In en, this message translates to:
  /// **'from {price}'**
  String fromPrice(Object price);

  /// No description provided for @fromPriceCap.
  ///
  /// In en, this message translates to:
  /// **'From {price}'**
  String fromPriceCap(Object price);

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullName;

  /// No description provided for @getCompletionCode.
  ///
  /// In en, this message translates to:
  /// **'Get completion code'**
  String get getCompletionCode;

  /// No description provided for @getPaid.
  ///
  /// In en, this message translates to:
  /// **'Get paid'**
  String get getPaid;

  /// No description provided for @getVerified.
  ///
  /// In en, this message translates to:
  /// **'Get verified to send offers'**
  String get getVerified;

  /// No description provided for @getVerifiedHint.
  ///
  /// In en, this message translates to:
  /// **'Upload both sides of your CNIC, add your services and set your base location. KaamNow reviews new workers before they can bid.'**
  String get getVerifiedHint;

  /// No description provided for @guaranteeClaim.
  ///
  /// In en, this message translates to:
  /// **'Work guarantee'**
  String get guaranteeClaim;

  /// No description provided for @guaranteeUntil.
  ///
  /// In en, this message translates to:
  /// **'guarantee until {date}'**
  String guaranteeUntil(Object date);

  /// No description provided for @handIn.
  ///
  /// In en, this message translates to:
  /// **'Hand in'**
  String get handIn;

  /// No description provided for @helpAndComplaints.
  ///
  /// In en, this message translates to:
  /// **'Help and complaints'**
  String get helpAndComplaints;

  /// No description provided for @hireHelp.
  ///
  /// In en, this message translates to:
  /// **'Hire help'**
  String get hireHelp;

  /// No description provided for @homeIntro.
  ///
  /// In en, this message translates to:
  /// **'Describe the job, get prices from nearby verified workers, and pick the one you like.'**
  String get homeIntro;

  /// No description provided for @hoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{n} h ago'**
  String hoursAgo(Object n);

  /// No description provided for @howLongJob.
  ///
  /// In en, this message translates to:
  /// **'How long will the job take?'**
  String get howLongJob;

  /// No description provided for @howLongJobHelp.
  ///
  /// In en, this message translates to:
  /// **'A rough guess. Workers keep this time free for you.'**
  String get howLongJobHelp;

  /// No description provided for @howOften.
  ///
  /// In en, this message translates to:
  /// **'How often?'**
  String get howOften;

  /// No description provided for @howToInstall.
  ///
  /// In en, this message translates to:
  /// **'How to install'**
  String get howToInstall;

  /// No description provided for @iWantTo.
  ///
  /// In en, this message translates to:
  /// **'I want to'**
  String get iWantTo;

  /// No description provided for @iban.
  ///
  /// In en, this message translates to:
  /// **'IBAN'**
  String get iban;

  /// No description provided for @imOnMyWay.
  ///
  /// In en, this message translates to:
  /// **'I’m on my way'**
  String get imOnMyWay;

  /// No description provided for @install.
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get install;

  /// No description provided for @installApp.
  ///
  /// In en, this message translates to:
  /// **'Install app'**
  String get installApp;

  /// No description provided for @installHint.
  ///
  /// In en, this message translates to:
  /// **'Add it to your home screen and open it like an app.'**
  String get installHint;

  /// No description provided for @installTitle.
  ///
  /// In en, this message translates to:
  /// **'Install KaamNow'**
  String get installTitle;

  /// No description provided for @installedThanks.
  ///
  /// In en, this message translates to:
  /// **'KaamNow is installed. You can open it from your home screen.'**
  String get installedThanks;

  /// No description provided for @inviteCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Got a code from a friend? You get credit off your first booking.'**
  String get inviteCodeHint;

  /// No description provided for @inviteCodeOptional.
  ///
  /// In en, this message translates to:
  /// **'Invite code (optional)'**
  String get inviteCodeOptional;

  /// No description provided for @inviteCopied.
  ///
  /// In en, this message translates to:
  /// **'Invite copied. Paste it in WhatsApp or SMS.'**
  String get inviteCopied;

  /// No description provided for @inviteExplain.
  ///
  /// In en, this message translates to:
  /// **'Friends who sign up with your code get {welcome} off their first booking. When they pay a booking of {min} or more, you get {reward} credit.'**
  String inviteExplain(Object welcome, Object min, Object reward);

  /// No description provided for @inviteExplainWorker.
  ///
  /// In en, this message translates to:
  /// **'Customers who sign up with your code get {welcome} off their first booking. When they pay a booking of {min} or more, {reward} is added to your wallet.'**
  String inviteExplainWorker(Object welcome, Object min, Object reward);

  /// No description provided for @inviteFriends.
  ///
  /// In en, this message translates to:
  /// **'Invite friends'**
  String get inviteFriends;

  /// No description provided for @inviteMessage.
  ///
  /// In en, this message translates to:
  /// **'Book trusted workers in Lahore with KaamNow. Sign up with my code {code} and get {amount} off your first booking: {link}'**
  String inviteMessage(Object code, Object amount, Object link);

  /// No description provided for @invitedCount.
  ///
  /// In en, this message translates to:
  /// **'Friends who joined: {count}'**
  String invitedCount(int count);

  /// No description provided for @iosInstallSteps.
  ///
  /// In en, this message translates to:
  /// **'In Safari, tap the Share button, then choose “Add to Home Screen”.'**
  String get iosInstallSteps;

  /// No description provided for @itsFixed.
  ///
  /// In en, this message translates to:
  /// **'It\'s fixed'**
  String get itsFixed;

  /// No description provided for @iveArrived.
  ///
  /// In en, this message translates to:
  /// **'I’ve arrived'**
  String get iveArrived;

  /// No description provided for @iveFinished.
  ///
  /// In en, this message translates to:
  /// **'I\'ve finished the job'**
  String get iveFinished;

  /// No description provided for @iWasNotPaid.
  ///
  /// In en, this message translates to:
  /// **'I was not paid'**
  String get iWasNotPaid;

  /// No description provided for @job.
  ///
  /// In en, this message translates to:
  /// **'Job'**
  String get job;

  /// No description provided for @jobAddress.
  ///
  /// In en, this message translates to:
  /// **'Job address'**
  String get jobAddress;

  /// No description provided for @jobCompleted.
  ///
  /// In en, this message translates to:
  /// **'Job completed.'**
  String get jobCompleted;

  /// No description provided for @jobCompletedButton.
  ///
  /// In en, this message translates to:
  /// **'Job completed'**
  String get jobCompletedButton;

  /// No description provided for @jobInCity.
  ///
  /// In en, this message translates to:
  /// **'This job is in {city}.'**
  String jobInCity(Object city);

  /// No description provided for @jobIsBooked.
  ///
  /// In en, this message translates to:
  /// **'This job is booked'**
  String get jobIsBooked;

  /// No description provided for @jobLocation.
  ///
  /// In en, this message translates to:
  /// **'Job location'**
  String get jobLocation;

  /// No description provided for @jobNowRepeats.
  ///
  /// In en, this message translates to:
  /// **'This job now repeats.'**
  String get jobNowRepeats;

  /// No description provided for @jobNumberPrice.
  ///
  /// In en, this message translates to:
  /// **'Job #{id} · {price}'**
  String jobNumberPrice(Object id, Object price);

  /// No description provided for @jobPassedOn.
  ///
  /// In en, this message translates to:
  /// **'Done. The job went to other workers.'**
  String get jobPassedOn;

  /// No description provided for @jobPhotoAdded.
  ///
  /// In en, this message translates to:
  /// **'Photo added.'**
  String get jobPhotoAdded;

  /// No description provided for @jobPhotos.
  ///
  /// In en, this message translates to:
  /// **'Job photos'**
  String get jobPhotos;

  /// No description provided for @jobPhotosWorkerHint.
  ///
  /// In en, this message translates to:
  /// **'Take photos before you start and after you finish. The customer sees them, and they help if there is ever a dispute.'**
  String get jobPhotosWorkerHint;

  /// No description provided for @jobPosted.
  ///
  /// In en, this message translates to:
  /// **'Job posted.'**
  String get jobPosted;

  /// No description provided for @jobPostedNoWorkers.
  ///
  /// In en, this message translates to:
  /// **'Job posted, but no worker nearby offers this service right now. We will keep it open, and workers who come online can still send offers.'**
  String get jobPostedNoWorkers;

  /// No description provided for @jobPostedNotified.
  ///
  /// In en, this message translates to:
  /// **'Job posted. {n} nearby workers were notified.'**
  String jobPostedNotified(Object n);

  /// No description provided for @jobsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 job} other{{count} jobs}}'**
  String jobsCount(int count);

  /// No description provided for @jobsDoneCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 job done} other{{count} jobs done}}'**
  String jobsDoneCount(int count);

  /// No description provided for @jobsNearYou.
  ///
  /// In en, this message translates to:
  /// **'Jobs near you'**
  String get jobsNearYou;

  /// No description provided for @justNow.
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get justNow;

  /// No description provided for @kaamnowCommission.
  ///
  /// In en, this message translates to:
  /// **'KaamNow commission'**
  String get kaamnowCommission;

  /// No description provided for @kaamnowReply.
  ///
  /// In en, this message translates to:
  /// **'KaamNow: {text}'**
  String kaamnowReply(Object text);

  /// No description provided for @labelHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get labelHome;

  /// No description provided for @labelOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get labelOther;

  /// No description provided for @labelWork.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get labelWork;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageUrdu.
  ///
  /// In en, this message translates to:
  /// **'اردو'**
  String get languageUrdu;

  /// No description provided for @lastAttempt.
  ///
  /// In en, this message translates to:
  /// **'Last attempt: {status}. {reason}'**
  String lastAttempt(Object status, Object reason);

  /// No description provided for @lastBooked.
  ///
  /// In en, this message translates to:
  /// **'Last job for you: {date}'**
  String lastBooked(String date);

  /// No description provided for @leaveBusiness.
  ///
  /// In en, this message translates to:
  /// **'Leave this business'**
  String get leaveBusiness;

  /// No description provided for @leaveBusinessQ.
  ///
  /// In en, this message translates to:
  /// **'Leave {name}? You will no longer book jobs for it.'**
  String leaveBusinessQ(Object name);

  /// No description provided for @leaveRepeatingBody.
  ///
  /// In en, this message translates to:
  /// **'{name} will be told, and future visits will go to other workers nearby.'**
  String leaveRepeatingBody(String name);

  /// No description provided for @leaveRepeatingQ.
  ///
  /// In en, this message translates to:
  /// **'Stop doing this job?'**
  String get leaveRepeatingQ;

  /// No description provided for @leftBusiness.
  ///
  /// In en, this message translates to:
  /// **'You left the business.'**
  String get leftBusiness;

  /// No description provided for @leftRepeating.
  ///
  /// In en, this message translates to:
  /// **'Done. You will not get these visits any more.'**
  String get leftRepeating;

  /// No description provided for @levelHelp.
  ///
  /// In en, this message translates to:
  /// **'KaamNow level, from jobs done, ratings and reliability'**
  String get levelHelp;

  /// No description provided for @levelNeedsVerification.
  ///
  /// In en, this message translates to:
  /// **'Levels start once your account is verified.'**
  String get levelNeedsVerification;

  /// No description provided for @levelNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get levelNew;

  /// No description provided for @levelRising.
  ///
  /// In en, this message translates to:
  /// **'Rising'**
  String get levelRising;

  /// No description provided for @levelShownHint.
  ///
  /// In en, this message translates to:
  /// **'Customers see your level on your offers and profile.'**
  String get levelShownHint;

  /// No description provided for @levelTopRated.
  ///
  /// In en, this message translates to:
  /// **'Top rated'**
  String get levelTopRated;

  /// No description provided for @levelTrusted.
  ///
  /// In en, this message translates to:
  /// **'Trusted'**
  String get levelTrusted;

  /// No description provided for @linkCopied.
  ///
  /// In en, this message translates to:
  /// **'Link copied.'**
  String get linkCopied;

  /// No description provided for @linkExpired.
  ///
  /// In en, this message translates to:
  /// **'This link has expired or was turned off.'**
  String get linkExpired;

  /// No description provided for @live.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get live;

  /// No description provided for @liveTracking.
  ///
  /// In en, this message translates to:
  /// **'Live tracking'**
  String get liveTracking;

  /// No description provided for @loadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get loadMore;

  /// No description provided for @location.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get location;

  /// No description provided for @locationDenied.
  ///
  /// In en, this message translates to:
  /// **'Location permission was denied. You can still place the pin on the map.'**
  String get locationDenied;

  /// No description provided for @locationOff.
  ///
  /// In en, this message translates to:
  /// **'Location services are turned off.'**
  String get locationOff;

  /// No description provided for @logIn.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get logIn;

  /// No description provided for @logOut.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logOut;

  /// No description provided for @loginWithNewPassword.
  ///
  /// In en, this message translates to:
  /// **'You can log in with your new password now.'**
  String get loginWithNewPassword;

  /// No description provided for @makeDefault.
  ///
  /// In en, this message translates to:
  /// **'Use first'**
  String get makeDefault;

  /// No description provided for @markAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get markAllRead;

  /// No description provided for @markCompleteQ.
  ///
  /// In en, this message translates to:
  /// **'Mark the job as complete?'**
  String get markCompleteQ;

  /// No description provided for @markFixDone.
  ///
  /// In en, this message translates to:
  /// **'Mark fix done'**
  String get markFixDone;

  /// No description provided for @maxAddressesReached.
  ///
  /// In en, this message translates to:
  /// **'You have 10 addresses, the most allowed.'**
  String get maxAddressesReached;

  /// No description provided for @maxContactsReached.
  ///
  /// In en, this message translates to:
  /// **'You have 3 contacts, the most allowed.'**
  String get maxContactsReached;

  /// No description provided for @maxPhotosReached.
  ///
  /// In en, this message translates to:
  /// **'You have 12 photos, the most allowed. Delete one to add another.'**
  String get maxPhotosReached;

  /// No description provided for @memberDiscountLine.
  ///
  /// In en, this message translates to:
  /// **'{plan} member discount: {amount} off'**
  String memberDiscountLine(Object plan, Object amount);

  /// No description provided for @memberJob.
  ///
  /// In en, this message translates to:
  /// **'KaamNow member'**
  String get memberJob;

  /// No description provided for @memberSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved so far: {amount}'**
  String memberSaved(Object amount);

  /// No description provided for @memberUntil.
  ///
  /// In en, this message translates to:
  /// **'Active until {date}'**
  String memberUntil(Object date);

  /// No description provided for @membership.
  ///
  /// In en, this message translates to:
  /// **'KaamNow membership'**
  String get membership;

  /// No description provided for @membershipFinePrint.
  ///
  /// In en, this message translates to:
  /// **'The discount is taken off when you pay for a finished job, in cash or online. It does not apply to business account jobs. Memberships are not refunded and do not renew on their own.'**
  String get membershipFinePrint;

  /// No description provided for @membershipHint.
  ///
  /// In en, this message translates to:
  /// **'Save on every job'**
  String get membershipHint;

  /// No description provided for @membershipIntro.
  ///
  /// In en, this message translates to:
  /// **'Become a member and save on every job. KaamNow pays your discount, so workers still get their full price.'**
  String get membershipIntro;

  /// No description provided for @membershipPaymentClosed.
  ///
  /// In en, this message translates to:
  /// **'Your membership starts once the payment is confirmed.'**
  String get membershipPaymentClosed;

  /// No description provided for @messageNotSent.
  ///
  /// In en, this message translates to:
  /// **'Message not sent.'**
  String get messageNotSent;

  /// No description provided for @messageToCustomer.
  ///
  /// In en, this message translates to:
  /// **'Message to the customer (optional)'**
  String get messageToCustomer;

  /// No description provided for @messagesPrivate.
  ///
  /// In en, this message translates to:
  /// **'Messages are private between you and the other person on this booking.'**
  String get messagesPrivate;

  /// No description provided for @methodBusiness.
  ///
  /// In en, this message translates to:
  /// **'Business account'**
  String get methodBusiness;

  /// No description provided for @methodCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get methodCash;

  /// No description provided for @methodEasypaisa.
  ///
  /// In en, this message translates to:
  /// **'Easypaisa'**
  String get methodEasypaisa;

  /// No description provided for @methodJazzcash.
  ///
  /// In en, this message translates to:
  /// **'JazzCash'**
  String get methodJazzcash;

  /// No description provided for @methodRef.
  ///
  /// In en, this message translates to:
  /// **'{method} · ref {ref}'**
  String methodRef(Object method, Object ref);

  /// No description provided for @microphoneNeeded.
  ///
  /// In en, this message translates to:
  /// **'Allow the microphone to record a voice note.'**
  String get microphoneNeeded;

  /// No description provided for @minPayoutHint.
  ///
  /// In en, this message translates to:
  /// **'You can ask for a payout from {amount}.'**
  String minPayoutHint(Object amount);

  /// No description provided for @minimumIs.
  ///
  /// In en, this message translates to:
  /// **'Minimum is {amount}'**
  String minimumIs(Object amount);

  /// No description provided for @minutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{n} min ago'**
  String minutesAgo(Object n);

  /// No description provided for @monthlyBillingOff.
  ///
  /// In en, this message translates to:
  /// **'Monthly billing is off. Pay workers directly for now.'**
  String get monthlyBillingOff;

  /// No description provided for @monthlyBillingOn.
  ///
  /// In en, this message translates to:
  /// **'Monthly billing is on. Limit: {limit}'**
  String monthlyBillingOn(Object limit);

  /// No description provided for @moreDetail.
  ///
  /// In en, this message translates to:
  /// **'Please give a bit more detail (20+ characters)'**
  String get moreDetail;

  /// No description provided for @moveEarlier.
  ///
  /// In en, this message translates to:
  /// **'Move earlier'**
  String get moveEarlier;

  /// No description provided for @moveLater.
  ///
  /// In en, this message translates to:
  /// **'Move later'**
  String get moveLater;

  /// No description provided for @myLevel.
  ///
  /// In en, this message translates to:
  /// **'My level'**
  String get myLevel;

  /// No description provided for @myLevelHint.
  ///
  /// In en, this message translates to:
  /// **'Your level and badges, and how to reach the next level'**
  String get myLevelHint;

  /// No description provided for @myPackages.
  ///
  /// In en, this message translates to:
  /// **'My packages'**
  String get myPackages;

  /// No description provided for @myPackagesHint.
  ///
  /// In en, this message translates to:
  /// **'Fixed-price jobs customers can book straight away'**
  String get myPackagesHint;

  /// No description provided for @myPortfolio.
  ///
  /// In en, this message translates to:
  /// **'My work photos'**
  String get myPortfolio;

  /// No description provided for @myPortfolioHint.
  ///
  /// In en, this message translates to:
  /// **'Show customers what you have done'**
  String get myPortfolioHint;

  /// No description provided for @myReviews.
  ///
  /// In en, this message translates to:
  /// **'My reviews'**
  String get myReviews;

  /// No description provided for @myReviewsHint.
  ///
  /// In en, this message translates to:
  /// **'See what customers said and reply'**
  String get myReviewsHint;

  /// No description provided for @myScheduleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Days and times you take jobs, and days off'**
  String get myScheduleSubtitle;

  /// No description provided for @myScheduleTitle.
  ///
  /// In en, this message translates to:
  /// **'My working hours'**
  String get myScheduleTitle;

  /// No description provided for @myTips.
  ///
  /// In en, this message translates to:
  /// **'My tips'**
  String get myTips;

  /// No description provided for @myTipsHint.
  ///
  /// In en, this message translates to:
  /// **'Tips customers gave you'**
  String get myTipsHint;

  /// No description provided for @myWorkerProfile.
  ///
  /// In en, this message translates to:
  /// **'My worker profile'**
  String get myWorkerProfile;

  /// No description provided for @myWorkers.
  ///
  /// In en, this message translates to:
  /// **'My workers'**
  String get myWorkers;

  /// No description provided for @myWorkersHomeHint.
  ///
  /// In en, this message translates to:
  /// **'Book a worker you liked again'**
  String get myWorkersHomeHint;

  /// No description provided for @nFree.
  ///
  /// In en, this message translates to:
  /// **'{count} free'**
  String nFree(int count);

  /// No description provided for @negAccept.
  ///
  /// In en, this message translates to:
  /// **'{who} accepted at {amount}'**
  String negAccept(Object who, Object amount);

  /// No description provided for @negAgree.
  ///
  /// In en, this message translates to:
  /// **'{who} agreed to {amount}'**
  String negAgree(Object who, Object amount);

  /// No description provided for @negCounter.
  ///
  /// In en, this message translates to:
  /// **'{who} countered with {amount}'**
  String negCounter(Object who, Object amount);

  /// No description provided for @negOffer.
  ///
  /// In en, this message translates to:
  /// **'{who} offered {amount}'**
  String negOffer(Object who, Object amount);

  /// No description provided for @negReject.
  ///
  /// In en, this message translates to:
  /// **'{who} rejected'**
  String negReject(Object who);

  /// No description provided for @negRevise.
  ///
  /// In en, this message translates to:
  /// **'{who} revised the price to {amount}'**
  String negRevise(Object who, Object amount);

  /// No description provided for @negWithdraw.
  ///
  /// In en, this message translates to:
  /// **'{who} withdrew'**
  String negWithdraw(Object who);

  /// No description provided for @networkError.
  ///
  /// In en, this message translates to:
  /// **'Could not reach KaamNow. Check your connection.'**
  String get networkError;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @nextLevelIs.
  ///
  /// In en, this message translates to:
  /// **'To become {level}'**
  String nextLevelIs(Object level);

  /// No description provided for @nextVisitOn.
  ///
  /// In en, this message translates to:
  /// **'Next visit: {when}'**
  String nextVisitOn(String when);

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @noActiveBookings.
  ///
  /// In en, this message translates to:
  /// **'No active bookings'**
  String get noActiveBookings;

  /// No description provided for @noAlertsYet.
  ///
  /// In en, this message translates to:
  /// **'No alerts yet'**
  String get noAlertsYet;

  /// No description provided for @noBadgesYet.
  ///
  /// In en, this message translates to:
  /// **'No badges yet. They come with experience, saved-by customers and always being on time.'**
  String get noBadgesYet;

  /// No description provided for @noBookingsCustomerHint.
  ///
  /// In en, this message translates to:
  /// **'Accept an offer on one of your requests to book a worker.'**
  String get noBookingsCustomerHint;

  /// No description provided for @noBookingsWorkerHint.
  ///
  /// In en, this message translates to:
  /// **'When a customer accepts your offer, the job appears here.'**
  String get noBookingsWorkerHint;

  /// No description provided for @noBusinessAddresses.
  ///
  /// In en, this message translates to:
  /// **'No addresses yet. Add your office or branches.'**
  String get noBusinessAddresses;

  /// No description provided for @noBusinessBills.
  ///
  /// In en, this message translates to:
  /// **'No bills yet.'**
  String get noBusinessBills;

  /// No description provided for @noBusinessJobs.
  ///
  /// In en, this message translates to:
  /// **'No jobs booked for the business yet.'**
  String get noBusinessJobs;

  /// No description provided for @noCancelledBookings.
  ///
  /// In en, this message translates to:
  /// **'No cancelled bookings'**
  String get noCancelledBookings;

  /// No description provided for @noComplaints.
  ///
  /// In en, this message translates to:
  /// **'No complaints'**
  String get noComplaints;

  /// No description provided for @noComplaintsHint.
  ///
  /// In en, this message translates to:
  /// **'If something goes wrong with a job, report it here and KaamNow will look into it.'**
  String get noComplaintsHint;

  /// No description provided for @noCompletedBookings.
  ///
  /// In en, this message translates to:
  /// **'No completed bookings'**
  String get noCompletedBookings;

  /// No description provided for @noCompletedJobs.
  ///
  /// In en, this message translates to:
  /// **'No completed jobs yet.'**
  String get noCompletedJobs;

  /// No description provided for @noEmergencyContacts.
  ///
  /// In en, this message translates to:
  /// **'No emergency contacts yet'**
  String get noEmergencyContacts;

  /// No description provided for @noEmergencyContactsHint.
  ///
  /// In en, this message translates to:
  /// **'Add up to 3 people you trust. When you press SOS during a job, they get a text with a link to follow it.'**
  String get noEmergencyContactsHint;

  /// No description provided for @noMembershipPlans.
  ///
  /// In en, this message translates to:
  /// **'No membership plans right now.'**
  String get noMembershipPlans;

  /// No description provided for @noMessagesYet.
  ///
  /// In en, this message translates to:
  /// **'No messages yet'**
  String get noMessagesYet;

  /// No description provided for @noOffers.
  ///
  /// In en, this message translates to:
  /// **'No offers'**
  String get noOffers;

  /// No description provided for @noOffersHere.
  ///
  /// In en, this message translates to:
  /// **'No offers here'**
  String get noOffersHere;

  /// No description provided for @noOffersHereHint.
  ///
  /// In en, this message translates to:
  /// **'Offers you send on jobs appear here.'**
  String get noOffersHereHint;

  /// No description provided for @noOpenJobs.
  ///
  /// In en, this message translates to:
  /// **'No open jobs right now'**
  String get noOpenJobs;

  /// No description provided for @noOpenJobsHint.
  ///
  /// In en, this message translates to:
  /// **'New jobs in your area and services will show up here, and you will get an alert.'**
  String get noOpenJobsHint;

  /// No description provided for @noPackagesFound.
  ///
  /// In en, this message translates to:
  /// **'No packages here yet'**
  String get noPackagesFound;

  /// No description provided for @noPackagesFoundHint.
  ///
  /// In en, this message translates to:
  /// **'Post a job instead and workers nearby will send you offers.'**
  String get noPackagesFoundHint;

  /// No description provided for @noPackagesYet.
  ///
  /// In en, this message translates to:
  /// **'No packages yet'**
  String get noPackagesYet;

  /// No description provided for @noPortfolioHint.
  ///
  /// In en, this message translates to:
  /// **'Add up to 12 photos of jobs you did. Customers see them on your profile. Location and camera details are removed from each photo.'**
  String get noPortfolioHint;

  /// No description provided for @noPortfolioYet.
  ///
  /// In en, this message translates to:
  /// **'No work photos yet'**
  String get noPortfolioYet;

  /// No description provided for @noRepeatingJobs.
  ///
  /// In en, this message translates to:
  /// **'No repeating jobs'**
  String get noRepeatingJobs;

  /// No description provided for @noRepeatingJobsCustomer.
  ///
  /// In en, this message translates to:
  /// **'Open a booking and tap Repeat this job to have it done every week or month.'**
  String get noRepeatingJobsCustomer;

  /// No description provided for @noRepeatingJobsWorker.
  ///
  /// In en, this message translates to:
  /// **'When a customer repeats a job with you, it shows here.'**
  String get noRepeatingJobsWorker;

  /// No description provided for @noRequestsHint.
  ///
  /// In en, this message translates to:
  /// **'Post a job to get prices from nearby workers.'**
  String get noRequestsHint;

  /// No description provided for @noRequestsYet.
  ///
  /// In en, this message translates to:
  /// **'No requests yet'**
  String get noRequestsYet;

  /// No description provided for @noReviewsYet.
  ///
  /// In en, this message translates to:
  /// **'No reviews yet.'**
  String get noReviewsYet;

  /// No description provided for @noSavedAddresses.
  ///
  /// In en, this message translates to:
  /// **'No saved addresses'**
  String get noSavedAddresses;

  /// No description provided for @noSavedAddressesHint.
  ///
  /// In en, this message translates to:
  /// **'Save Home, Work and other places (up to 10) to post jobs faster, with the pin in the right place.'**
  String get noSavedAddressesHint;

  /// No description provided for @noService.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get noService;

  /// No description provided for @noServicesYet.
  ///
  /// In en, this message translates to:
  /// **'No services yet'**
  String get noServicesYet;

  /// No description provided for @noShowCustomerReported.
  ///
  /// In en, this message translates to:
  /// **'Reported: the customer was not there.'**
  String get noShowCustomerReported;

  /// No description provided for @noShowNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'What happened? (optional)'**
  String get noShowNoteLabel;

  /// No description provided for @noShowReported.
  ///
  /// In en, this message translates to:
  /// **'Reported. The booking is cancelled and our team will review it.'**
  String get noShowReported;

  /// No description provided for @noShowWait.
  ///
  /// In en, this message translates to:
  /// **'You can report this after {time}. Try calling first.'**
  String noShowWait(String time);

  /// No description provided for @noShowWorkerReported.
  ///
  /// In en, this message translates to:
  /// **'Reported: the worker did not come.'**
  String get noShowWorkerReported;

  /// No description provided for @noSkillTests.
  ///
  /// In en, this message translates to:
  /// **'None of your services needs a skills test.'**
  String get noSkillTests;

  /// No description provided for @noSlotsLeft.
  ///
  /// In en, this message translates to:
  /// **'No time slots left on this day. Choose another day.'**
  String get noSlotsLeft;

  /// No description provided for @noTimeOff.
  ///
  /// In en, this message translates to:
  /// **'No days off planned.'**
  String get noTimeOff;

  /// No description provided for @noTips.
  ///
  /// In en, this message translates to:
  /// **'No tips yet. Great work and a friendly word often bring one.'**
  String get noTips;

  /// No description provided for @notPaidChecking.
  ///
  /// In en, this message translates to:
  /// **'You told us you were not paid. KaamNow is checking, and the commission waits until then.'**
  String get notPaidChecking;

  /// No description provided for @notPaidNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'What happened? (optional)'**
  String get notPaidNoteLabel;

  /// No description provided for @notPaidSent.
  ///
  /// In en, this message translates to:
  /// **'Thank you. KaamNow will check, and the commission waits until then.'**
  String get notPaidSent;

  /// No description provided for @noWorkersYet.
  ///
  /// In en, this message translates to:
  /// **'No workers yet'**
  String get noWorkersYet;

  /// No description provided for @noWorkersYetHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the heart on a worker you liked to save them. Workers who finish a job for you also show here.'**
  String get noWorkersYetHint;

  /// No description provided for @noneFree.
  ///
  /// In en, this message translates to:
  /// **'none free'**
  String get noneFree;

  /// No description provided for @notFinishedReason.
  ///
  /// In en, this message translates to:
  /// **'What is still left to do?'**
  String get notFinishedReason;

  /// No description provided for @notFinishedYet.
  ///
  /// In en, this message translates to:
  /// **'Not finished yet'**
  String get notFinishedYet;

  /// No description provided for @notInAreaYet.
  ///
  /// In en, this message translates to:
  /// **'KaamNow is not in this area yet. We work in: {cities}.'**
  String notInAreaYet(Object cities);

  /// No description provided for @notNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNow;

  /// No description provided for @noteOptional.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get noteOptional;

  /// No description provided for @ntnLabel.
  ///
  /// In en, this message translates to:
  /// **'NTN (optional)'**
  String get ntnLabel;

  /// No description provided for @numberConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Phone number confirmed.'**
  String get numberConfirmed;

  /// No description provided for @off.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get off;

  /// No description provided for @offerSent.
  ///
  /// In en, this message translates to:
  /// **'Offer sent. The customer will be notified.'**
  String get offerSent;

  /// No description provided for @offerServices.
  ///
  /// In en, this message translates to:
  /// **'Offer services'**
  String get offerServices;

  /// No description provided for @offersADay.
  ///
  /// In en, this message translates to:
  /// **'{n} offers a day'**
  String offersADay(Object n);

  /// No description provided for @offersBlockedDebt.
  ///
  /// In en, this message translates to:
  /// **'You owe more than {amount} in commission, so you cannot send offers until you pay.'**
  String offersBlockedDebt(Object amount);

  /// No description provided for @offersCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 offer} other{{count} offers}}'**
  String offersCount(int count);

  /// No description provided for @offersHeading.
  ///
  /// In en, this message translates to:
  /// **'Offers ({n})'**
  String offersHeading(Object n);

  /// No description provided for @offersLeftToday.
  ///
  /// In en, this message translates to:
  /// **'{n} offers left today'**
  String offersLeftToday(Object n);

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @onlinePaymentSoon.
  ///
  /// In en, this message translates to:
  /// **'Online payment is coming soon. Contact KaamNow support to upgrade.'**
  String get onlinePaymentSoon;

  /// No description provided for @onlinePaymentUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Online payment is not available on this device yet.'**
  String get onlinePaymentUnavailable;

  /// No description provided for @onlyAvailableGetAlerts.
  ///
  /// In en, this message translates to:
  /// **'Only available workers get new job alerts.'**
  String get onlyAvailableGetAlerts;

  /// No description provided for @onlyIfDone.
  ///
  /// In en, this message translates to:
  /// **'Only confirm if the work is done.'**
  String get onlyIfDone;

  /// No description provided for @openAction.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get openAction;

  /// No description provided for @openBooking.
  ///
  /// In en, this message translates to:
  /// **'Open booking'**
  String get openBooking;

  /// No description provided for @openBusinessAccount.
  ///
  /// In en, this message translates to:
  /// **'Open a business account'**
  String get openBusinessAccount;

  /// No description provided for @openBusinessIntro.
  ///
  /// In en, this message translates to:
  /// **'Your shop, office or company can book workers under one account. Add your staff and your branches. Once KaamNow approves you, jobs can go on one monthly bill.'**
  String get openBusinessIntro;

  /// No description provided for @osmCredit.
  ///
  /// In en, this message translates to:
  /// **'© OpenStreetMap contributors'**
  String get osmCredit;

  /// No description provided for @otherDay.
  ///
  /// In en, this message translates to:
  /// **'Other day'**
  String get otherDay;

  /// No description provided for @packageBooked.
  ///
  /// In en, this message translates to:
  /// **'Booked! The worker has been told.'**
  String get packageBooked;

  /// No description provided for @packageBookedTimes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Booked once} other{Booked {count} times}}'**
  String packageBookedTimes(int count);

  /// No description provided for @packageChooseAddress.
  ///
  /// In en, this message translates to:
  /// **'Choose an address, or use your location.'**
  String get packageChooseAddress;

  /// No description provided for @packageDeleted.
  ///
  /// In en, this message translates to:
  /// **'Package deleted.'**
  String get packageDeleted;

  /// No description provided for @packageDescription.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get packageDescription;

  /// No description provided for @packageDuration.
  ///
  /// In en, this message translates to:
  /// **'How long it takes'**
  String get packageDuration;

  /// No description provided for @packageFixedPriceNote.
  ///
  /// In en, this message translates to:
  /// **'Customers pay exactly this price. Parts or extra work not listed are agreed in chat before you start.'**
  String get packageFixedPriceNote;

  /// No description provided for @packageHiddenByAdmin.
  ///
  /// In en, this message translates to:
  /// **'Hidden by KaamNow: {reason}'**
  String packageHiddenByAdmin(Object reason);

  /// No description provided for @packageIncludes.
  ///
  /// In en, this message translates to:
  /// **'What\'s included (one per line)'**
  String get packageIncludes;

  /// No description provided for @packageIncludesHint.
  ///
  /// In en, this message translates to:
  /// **'Filter wash\nGas pressure check'**
  String get packageIncludesHint;

  /// No description provided for @packageIncludesTooLong.
  ///
  /// In en, this message translates to:
  /// **'Keep each line under 80 characters.'**
  String get packageIncludesTooLong;

  /// No description provided for @packageIncludesTooMany.
  ///
  /// In en, this message translates to:
  /// **'List up to 8 things.'**
  String get packageIncludesTooMany;

  /// No description provided for @packageLive.
  ///
  /// In en, this message translates to:
  /// **'Package is live again.'**
  String get packageLive;

  /// No description provided for @packageNoBidding.
  ///
  /// In en, this message translates to:
  /// **'Fixed price. No offers or bargaining. You pay after the job is done.'**
  String get packageNoBidding;

  /// No description provided for @packageNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes for the worker (optional)'**
  String get packageNotes;

  /// No description provided for @packageNotesHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. gate code, AC brand, floor'**
  String get packageNotesHint;

  /// No description provided for @packagePaused.
  ///
  /// In en, this message translates to:
  /// **'Package paused. Customers no longer see it.'**
  String get packagePaused;

  /// No description provided for @packagePausedLabel.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get packagePausedLabel;

  /// No description provided for @packagePrice.
  ///
  /// In en, this message translates to:
  /// **'Fixed price'**
  String get packagePrice;

  /// No description provided for @packagePriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Package price'**
  String get packagePriceLabel;

  /// No description provided for @packageSaved.
  ///
  /// In en, this message translates to:
  /// **'Package saved.'**
  String get packageSaved;

  /// No description provided for @packageShown.
  ///
  /// In en, this message translates to:
  /// **'Shown to customers'**
  String get packageShown;

  /// No description provided for @packageTitle.
  ///
  /// In en, this message translates to:
  /// **'Package name'**
  String get packageTitle;

  /// No description provided for @packageTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. AC service (1 unit)'**
  String get packageTitleHint;

  /// No description provided for @packageTotal.
  ///
  /// In en, this message translates to:
  /// **'Total: {amount}'**
  String packageTotal(Object amount);

  /// No description provided for @packageWhen.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get packageWhen;

  /// No description provided for @packageWhere.
  ///
  /// In en, this message translates to:
  /// **'Where'**
  String get packageWhere;

  /// No description provided for @packageWriteAddress.
  ///
  /// In en, this message translates to:
  /// **'Write the full address (house, street, block).'**
  String get packageWriteAddress;

  /// No description provided for @packagesBrowseIntro.
  ///
  /// In en, this message translates to:
  /// **'Each package has a fixed price. Pick a time the worker is free and your booking is confirmed straight away.'**
  String get packagesBrowseIntro;

  /// No description provided for @packagesHomeHint.
  ///
  /// In en, this message translates to:
  /// **'Book a set job at a set price, no bargaining'**
  String get packagesHomeHint;

  /// No description provided for @packagesIntro.
  ///
  /// In en, this message translates to:
  /// **'Offer set jobs at a set price, like \"AC service, Rs 2,500\". Customers book a time you are free, with no bargaining.'**
  String get packagesIntro;

  /// No description provided for @packagesLimit.
  ///
  /// In en, this message translates to:
  /// **'You can have up to {n} packages.'**
  String packagesLimit(int n);

  /// No description provided for @packagesNear.
  ///
  /// In en, this message translates to:
  /// **'Showing workers who come to {place}'**
  String packagesNear(Object place);

  /// No description provided for @packagesNeedService.
  ///
  /// In en, this message translates to:
  /// **'Add a service to your profile first, then make packages for it.'**
  String get packagesNeedService;

  /// No description provided for @paidAmount.
  ///
  /// In en, this message translates to:
  /// **'Paid {amount}'**
  String paidAmount(Object amount);

  /// No description provided for @partAddReceipt.
  ///
  /// In en, this message translates to:
  /// **'Add receipt photo (optional)'**
  String get partAddReceipt;

  /// No description provided for @partAdded.
  ///
  /// In en, this message translates to:
  /// **'Part added. The customer has been asked to approve it.'**
  String get partAdded;

  /// No description provided for @partApprovalNote.
  ///
  /// In en, this message translates to:
  /// **'The customer must approve this before it is added to the bill.'**
  String get partApprovalNote;

  /// No description provided for @partApproved.
  ///
  /// In en, this message translates to:
  /// **'Part approved. It is added to your bill.'**
  String get partApproved;

  /// No description provided for @partEach.
  ///
  /// In en, this message translates to:
  /// **'{amount} each'**
  String partEach(Object amount);

  /// No description provided for @partName.
  ///
  /// In en, this message translates to:
  /// **'What did you buy?'**
  String get partName;

  /// No description provided for @partNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 10 amp breaker'**
  String get partNameHint;

  /// No description provided for @partQuantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get partQuantity;

  /// No description provided for @partReceipt.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get partReceipt;

  /// No description provided for @partReceiptAdded.
  ///
  /// In en, this message translates to:
  /// **'Receipt photo added'**
  String get partReceiptAdded;

  /// No description provided for @partRejected.
  ///
  /// In en, this message translates to:
  /// **'Part rejected. The worker has been told.'**
  String get partRejected;

  /// No description provided for @partRejectedBecause.
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String partRejectedBecause(Object reason);

  /// No description provided for @partStatusApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get partStatusApproved;

  /// No description provided for @partStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the customer'**
  String get partStatusPending;

  /// No description provided for @partStatusRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get partStatusRejected;

  /// No description provided for @partTotalIs.
  ///
  /// In en, this message translates to:
  /// **'Total: {amount}'**
  String partTotalIs(Object amount);

  /// No description provided for @partUnitPrice.
  ///
  /// In en, this message translates to:
  /// **'Price for one'**
  String get partUnitPrice;

  /// No description provided for @partsAndMaterials.
  ///
  /// In en, this message translates to:
  /// **'Parts and materials'**
  String get partsAndMaterials;

  /// No description provided for @partsApprovedTotal.
  ///
  /// In en, this message translates to:
  /// **'Approved parts'**
  String get partsApprovedTotal;

  /// No description provided for @partsCustomerHint.
  ///
  /// In en, this message translates to:
  /// **'Parts the worker bought for your job. Only the ones you approve are added to your bill.'**
  String get partsCustomerHint;

  /// No description provided for @partsLabel.
  ///
  /// In en, this message translates to:
  /// **'Parts and materials'**
  String get partsLabel;

  /// No description provided for @partsPendingBeforePay.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 part is waiting for you. Approve or reject it before paying.} other{{n} parts are waiting for you. Approve or reject them before paying.}}'**
  String partsPendingBeforePay(int n);

  /// No description provided for @partsWorkerHint.
  ///
  /// In en, this message translates to:
  /// **'Add the parts you bought for this job. The customer approves each one before paying. KaamNow takes no commission on parts.'**
  String get partsWorkerHint;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @passwordChanged.
  ///
  /// In en, this message translates to:
  /// **'Password changed'**
  String get passwordChanged;

  /// No description provided for @passwordChangedShort.
  ///
  /// In en, this message translates to:
  /// **'Password changed.'**
  String get passwordChangedShort;

  /// No description provided for @passwordsDontMatch.
  ///
  /// In en, this message translates to:
  /// **'The passwords do not match'**
  String get passwordsDontMatch;

  /// No description provided for @pastWork.
  ///
  /// In en, this message translates to:
  /// **'Past work'**
  String get pastWork;

  /// No description provided for @pauseRepeating.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pauseRepeating;

  /// No description provided for @pausedRepeating.
  ///
  /// In en, this message translates to:
  /// **'Paused. No visits until you resume.'**
  String get pausedRepeating;

  /// No description provided for @payCash.
  ///
  /// In en, this message translates to:
  /// **'Pay the worker in cash. They will confirm when they receive it.'**
  String get payCash;

  /// No description provided for @payCommission.
  ///
  /// In en, this message translates to:
  /// **'Pay commission'**
  String get payCommission;

  /// No description provided for @payCommissionOffice.
  ///
  /// In en, this message translates to:
  /// **'Pay online when available, or hand it to the KaamNow office and they will record it.'**
  String get payCommissionOffice;

  /// No description provided for @payOnBusinessBill.
  ///
  /// In en, this message translates to:
  /// **'Put on {name}\'s monthly bill'**
  String payOnBusinessBill(Object name);

  /// No description provided for @payWith.
  ///
  /// In en, this message translates to:
  /// **'Pay with {method}'**
  String payWith(Object method);

  /// No description provided for @payment.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get payment;

  /// No description provided for @paymentConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Payment confirmed.'**
  String get paymentConfirmed;

  /// No description provided for @paymentPageFailed.
  ///
  /// In en, this message translates to:
  /// **'The payment page could not be opened. Check your connection and try again.'**
  String get paymentPageFailed;

  /// No description provided for @paymentPending.
  ///
  /// In en, this message translates to:
  /// **'{method} payment of {amount} pending'**
  String paymentPending(Object method, Object amount);

  /// No description provided for @paymentRefunded.
  ///
  /// In en, this message translates to:
  /// **'Your payment of {amount} was refunded.'**
  String paymentRefunded(Object amount);

  /// No description provided for @paymentWindowClosed.
  ///
  /// In en, this message translates to:
  /// **'This page updates once the gateway confirms the payment.'**
  String get paymentWindowClosed;

  /// No description provided for @payoutCancelled.
  ///
  /// In en, this message translates to:
  /// **'Payout request cancelled.'**
  String get payoutCancelled;

  /// No description provided for @payoutOpen.
  ///
  /// In en, this message translates to:
  /// **'Payout of {amount} requested'**
  String payoutOpen(Object amount);

  /// No description provided for @payoutOpenHint.
  ///
  /// In en, this message translates to:
  /// **'To {method} {account}. Jobs in it are not counted in your balance until it is sent or declined.'**
  String payoutOpenHint(Object method, Object account);

  /// No description provided for @payoutRequested.
  ///
  /// In en, this message translates to:
  /// **'Payout requested. We will send it soon.'**
  String get payoutRequested;

  /// No description provided for @payoutTo.
  ///
  /// In en, this message translates to:
  /// **'Send it to'**
  String get payoutTo;

  /// No description provided for @periodCustom.
  ///
  /// In en, this message translates to:
  /// **'Choose dates'**
  String get periodCustom;

  /// No description provided for @periodLastMonth.
  ///
  /// In en, this message translates to:
  /// **'Last month'**
  String get periodLastMonth;

  /// No description provided for @periodRange.
  ///
  /// In en, this message translates to:
  /// **'{start} to {end}'**
  String periodRange(Object start, Object end);

  /// No description provided for @periodThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get periodThisMonth;

  /// No description provided for @periodThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get periodThisWeek;

  /// No description provided for @periodThisYear.
  ///
  /// In en, this message translates to:
  /// **'This year'**
  String get periodThisYear;

  /// No description provided for @perkDiscount.
  ///
  /// In en, this message translates to:
  /// **'{percent}% off every job'**
  String perkDiscount(Object percent);

  /// No description provided for @perkDiscountUpTo.
  ///
  /// In en, this message translates to:
  /// **'{percent}% off every job (up to {max} a job)'**
  String perkDiscountUpTo(Object percent, Object max);

  /// No description provided for @perkNoEmergencyFee.
  ///
  /// In en, this message translates to:
  /// **'No emergency fee on urgent jobs'**
  String get perkNoEmergencyFee;

  /// No description provided for @perkPriority.
  ///
  /// In en, this message translates to:
  /// **'Your jobs are shown first to workers'**
  String get perkPriority;

  /// No description provided for @personAdded.
  ///
  /// In en, this message translates to:
  /// **'Added. They can now book jobs for the business.'**
  String get personAdded;

  /// No description provided for @phoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get phoneNumber;

  /// No description provided for @photoAdded.
  ///
  /// In en, this message translates to:
  /// **'Photo added.'**
  String get photoAdded;

  /// No description provided for @photoCaptionLabel.
  ///
  /// In en, this message translates to:
  /// **'What is in the photo? (optional)'**
  String get photoCaptionLabel;

  /// No description provided for @photoDeleted.
  ///
  /// In en, this message translates to:
  /// **'Photo deleted.'**
  String get photoDeleted;

  /// No description provided for @photoHiddenBy.
  ///
  /// In en, this message translates to:
  /// **'Hidden by KaamNow: {reason}'**
  String photoHiddenBy(String reason);

  /// No description provided for @photoServiceLabel.
  ///
  /// In en, this message translates to:
  /// **'Service (optional)'**
  String get photoServiceLabel;

  /// No description provided for @photoUpdated.
  ///
  /// In en, this message translates to:
  /// **'Photo updated.'**
  String get photoUpdated;

  /// No description provided for @photosCount.
  ///
  /// In en, this message translates to:
  /// **'{count} of {max} photos'**
  String photosCount(int count, int max);

  /// No description provided for @photosOptional.
  ///
  /// In en, this message translates to:
  /// **'Photos (optional)'**
  String get photosOptional;

  /// No description provided for @pickATime.
  ///
  /// In en, this message translates to:
  /// **'Pick a time first.'**
  String get pickATime;

  /// No description provided for @pinPlaced.
  ///
  /// In en, this message translates to:
  /// **'Pin placed. Tap the map to move it.'**
  String get pinPlaced;

  /// No description provided for @placeNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Ammi\'s house'**
  String get placeNameHint;

  /// No description provided for @placeNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name of this place'**
  String get placeNameLabel;

  /// No description provided for @planPaymentWindowClosed.
  ///
  /// In en, this message translates to:
  /// **'Your plan activates once the payment is confirmed.'**
  String get planPaymentWindowClosed;

  /// No description provided for @plans.
  ///
  /// In en, this message translates to:
  /// **'Plans'**
  String get plans;

  /// No description provided for @play.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// No description provided for @postAJob.
  ///
  /// In en, this message translates to:
  /// **'Post a job'**
  String get postAJob;

  /// No description provided for @postJobGetOffers.
  ///
  /// In en, this message translates to:
  /// **'Post job and get offers'**
  String get postJobGetOffers;

  /// No description provided for @preferredTime.
  ///
  /// In en, this message translates to:
  /// **'Preferred time'**
  String get preferredTime;

  /// No description provided for @pricePerDays.
  ///
  /// In en, this message translates to:
  /// **'{price} / {days} days'**
  String pricePerDays(Object price, Object days);

  /// No description provided for @problem.
  ///
  /// In en, this message translates to:
  /// **'Problem'**
  String get problem;

  /// No description provided for @problemCameBack.
  ///
  /// In en, this message translates to:
  /// **'Problem came back? Ask for a free fix'**
  String get problemCameBack;

  /// No description provided for @profileSaved.
  ///
  /// In en, this message translates to:
  /// **'Profile saved.'**
  String get profileSaved;

  /// No description provided for @profileUpdated.
  ///
  /// In en, this message translates to:
  /// **'Profile updated.'**
  String get profileUpdated;

  /// No description provided for @promoApplied.
  ///
  /// In en, this message translates to:
  /// **'{code}: {amount} off'**
  String promoApplied(Object code, Object amount);

  /// No description provided for @promoCode.
  ///
  /// In en, this message translates to:
  /// **'Promo code'**
  String get promoCode;

  /// No description provided for @pushBlockedHint.
  ///
  /// In en, this message translates to:
  /// **'Blocked in your browser. Allow notifications for this site in the browser settings.'**
  String get pushBlockedHint;

  /// No description provided for @pushBlockedHintPhone.
  ///
  /// In en, this message translates to:
  /// **'Blocked in your phone settings. Allow notifications for KaamNow in Settings.'**
  String get pushBlockedHintPhone;

  /// No description provided for @pushHintCustomer.
  ///
  /// In en, this message translates to:
  /// **'Know right away when workers send offers and when your booking changes.'**
  String get pushHintCustomer;

  /// No description provided for @pushHintWorker.
  ///
  /// In en, this message translates to:
  /// **'Hear about new jobs nearby and customer replies right away.'**
  String get pushHintWorker;

  /// No description provided for @pushNeedsInstallHint.
  ///
  /// In en, this message translates to:
  /// **'On iPhone, first install KaamNow (Share, then “Add to Home Screen”), then turn this on in the installed app.'**
  String get pushNeedsInstallHint;

  /// No description provided for @pushNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Notifications were not allowed.'**
  String get pushNotAllowed;

  /// No description provided for @pushOffHint.
  ///
  /// In en, this message translates to:
  /// **'Off: you will only see alerts inside the app.'**
  String get pushOffHint;

  /// No description provided for @pushOnHint.
  ///
  /// In en, this message translates to:
  /// **'On: offers, bookings and messages arrive even when KaamNow is closed.'**
  String get pushOnHint;

  /// No description provided for @pushSetting.
  ///
  /// In en, this message translates to:
  /// **'Notifications on this device'**
  String get pushSetting;

  /// No description provided for @pushTitle.
  ///
  /// In en, this message translates to:
  /// **'Get alerts on this device'**
  String get pushTitle;

  /// No description provided for @pushTurnedOn.
  ///
  /// In en, this message translates to:
  /// **'Notifications are on for this device.'**
  String get pushTurnedOn;

  /// No description provided for @questionOf.
  ///
  /// In en, this message translates to:
  /// **'Question {n} of {total}'**
  String questionOf(Object n, Object total);

  /// No description provided for @rateThisJob.
  ///
  /// In en, this message translates to:
  /// **'Rate this job'**
  String get rateThisJob;

  /// No description provided for @rateWorker.
  ///
  /// In en, this message translates to:
  /// **'Rate {name}'**
  String rateWorker(Object name);

  /// No description provided for @ratingNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get ratingNew;

  /// No description provided for @reason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get reason;

  /// No description provided for @reasonLine.
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String reasonLine(Object reason);

  /// No description provided for @reasonOptional.
  ///
  /// In en, this message translates to:
  /// **'Reason (optional)'**
  String get reasonOptional;

  /// No description provided for @receiptBilledTo.
  ///
  /// In en, this message translates to:
  /// **'Billed to'**
  String get receiptBilledTo;

  /// No description provided for @receiptBooking.
  ///
  /// In en, this message translates to:
  /// **'Booking'**
  String get receiptBooking;

  /// No description provided for @receiptDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get receiptDate;

  /// No description provided for @receiptDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Receipt downloaded.'**
  String get receiptDownloaded;

  /// No description provided for @receiptFooter.
  ///
  /// In en, this message translates to:
  /// **'This receipt was made by computer and needs no signature.'**
  String get receiptFooter;

  /// No description provided for @receiptJob.
  ///
  /// In en, this message translates to:
  /// **'Job'**
  String get receiptJob;

  /// No description provided for @receiptNumber.
  ///
  /// In en, this message translates to:
  /// **'Receipt number'**
  String get receiptNumber;

  /// No description provided for @receiptPaidAfterRefunds.
  ///
  /// In en, this message translates to:
  /// **'Paid after refunds'**
  String get receiptPaidAfterRefunds;

  /// No description provided for @receiptPaidBy.
  ///
  /// In en, this message translates to:
  /// **'Paid by'**
  String get receiptPaidBy;

  /// No description provided for @receiptRefundOn.
  ///
  /// In en, this message translates to:
  /// **'Refund on {date}'**
  String receiptRefundOn(Object date);

  /// No description provided for @receiptRefundedTitle.
  ///
  /// In en, this message translates to:
  /// **'Receipt (refunded)'**
  String get receiptRefundedTitle;

  /// No description provided for @receiptService.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get receiptService;

  /// No description provided for @receiptTaxNumber.
  ///
  /// In en, this message translates to:
  /// **'Tax number: {number}'**
  String receiptTaxNumber(Object number);

  /// No description provided for @receiptTitle.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get receiptTitle;

  /// No description provided for @receiptTotalPaid.
  ///
  /// In en, this message translates to:
  /// **'Total paid'**
  String get receiptTotalPaid;

  /// No description provided for @receiptTransactionId.
  ///
  /// In en, this message translates to:
  /// **'Transaction ID'**
  String get receiptTransactionId;

  /// No description provided for @receiptWorkDoneBy.
  ///
  /// In en, this message translates to:
  /// **'Work done by'**
  String get receiptWorkDoneBy;

  /// No description provided for @received.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get received;

  /// No description provided for @recentJobs.
  ///
  /// In en, this message translates to:
  /// **'Recent jobs'**
  String get recentJobs;

  /// No description provided for @recentVisits.
  ///
  /// In en, this message translates to:
  /// **'Recent visits'**
  String get recentVisits;

  /// No description provided for @reconnecting.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting…'**
  String get reconnecting;

  /// No description provided for @recordVoiceNote.
  ///
  /// In en, this message translates to:
  /// **'Record a voice note (optional)'**
  String get recordVoiceNote;

  /// No description provided for @recordingFailed.
  ///
  /// In en, this message translates to:
  /// **'The recording did not work. Please try again.'**
  String get recordingFailed;

  /// No description provided for @recordingVoice.
  ///
  /// In en, this message translates to:
  /// **'Recording… {time}'**
  String recordingVoice(Object time);

  /// No description provided for @refreshJobs.
  ///
  /// In en, this message translates to:
  /// **'Refresh jobs'**
  String get refreshJobs;

  /// No description provided for @refundedToCustomer.
  ///
  /// In en, this message translates to:
  /// **'Refunded to the customer: {amount}'**
  String refundedToCustomer(Object amount);

  /// No description provided for @refundedToYou.
  ///
  /// In en, this message translates to:
  /// **'Refunded to you: {amount}'**
  String refundedToYou(Object amount);

  /// No description provided for @registrationPending.
  ///
  /// In en, this message translates to:
  /// **'Registration pending'**
  String get registrationPending;

  /// No description provided for @registrationPendingHint.
  ///
  /// In en, this message translates to:
  /// **'KaamNow is checking your details. You will get a message in the app and an SMS when you are approved.'**
  String get registrationPendingHint;

  /// No description provided for @reject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get reject;

  /// No description provided for @rejectOfferQ.
  ///
  /// In en, this message translates to:
  /// **'Reject this offer?'**
  String get rejectOfferQ;

  /// No description provided for @rejectPartReason.
  ///
  /// In en, this message translates to:
  /// **'Why? The worker will see this.'**
  String get rejectPartReason;

  /// No description provided for @rejectPartTitle.
  ///
  /// In en, this message translates to:
  /// **'Reject {name}?'**
  String rejectPartTitle(Object name);

  /// No description provided for @remindCustomer.
  ///
  /// In en, this message translates to:
  /// **'Remind the customer'**
  String get remindCustomer;

  /// No description provided for @reminderSent.
  ///
  /// In en, this message translates to:
  /// **'Reminder sent.'**
  String get reminderSent;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @removeContactQ.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String removeContactQ(String name);

  /// No description provided for @removeFromFavourites.
  ///
  /// In en, this message translates to:
  /// **'Remove from saved'**
  String get removeFromFavourites;

  /// No description provided for @removePartQ.
  ///
  /// In en, this message translates to:
  /// **'Remove this part?'**
  String get removePartQ;

  /// No description provided for @removePersonQ.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String removePersonQ(Object name);

  /// No description provided for @removePhotoBody.
  ///
  /// In en, this message translates to:
  /// **'The customer will no longer see it.'**
  String get removePhotoBody;

  /// No description provided for @removePhotoQ.
  ///
  /// In en, this message translates to:
  /// **'Remove this photo?'**
  String get removePhotoQ;

  /// No description provided for @removePromo.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removePromo;

  /// No description provided for @removeServiceQ.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String removeServiceQ(Object name);

  /// No description provided for @removeTimeOffBody.
  ///
  /// In en, this message translates to:
  /// **'You will get job alerts on these days again.'**
  String get removeTimeOffBody;

  /// No description provided for @removeTimeOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove these days off?'**
  String get removeTimeOffTitle;

  /// No description provided for @renewAddsDays.
  ///
  /// In en, this message translates to:
  /// **'Renewing now adds {days} days to your membership.'**
  String renewAddsDays(Object days);

  /// No description provided for @renewWith.
  ///
  /// In en, this message translates to:
  /// **'Renew with {method}'**
  String renewWith(Object method);

  /// No description provided for @renewsOrEnds.
  ///
  /// In en, this message translates to:
  /// **'Renews or ends {date}'**
  String renewsOrEnds(Object date);

  /// No description provided for @repeatNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Repeat new password'**
  String get repeatNewPassword;

  /// No description provided for @repeatSheetHint.
  ///
  /// In en, this message translates to:
  /// **'Two days before each visit, {name} gets the job as a book-again request. If they are not free, it goes to other workers nearby. You still accept an offer each time.'**
  String repeatSheetHint(String name);

  /// No description provided for @repeatThisJob.
  ///
  /// In en, this message translates to:
  /// **'Repeat this job'**
  String get repeatThisJob;

  /// No description provided for @repeatingJobs.
  ///
  /// In en, this message translates to:
  /// **'Repeating jobs'**
  String get repeatingJobs;

  /// No description provided for @repeatingJobsCustomerHint.
  ///
  /// In en, this message translates to:
  /// **'Jobs that repeat with the same worker'**
  String get repeatingJobsCustomerHint;

  /// No description provided for @repeatingJobsWorkerHint.
  ///
  /// In en, this message translates to:
  /// **'Customers who want you every time'**
  String get repeatingJobsWorkerHint;

  /// No description provided for @reportAverage.
  ///
  /// In en, this message translates to:
  /// **'Average per job'**
  String get reportAverage;

  /// No description provided for @reportBooking.
  ///
  /// In en, this message translates to:
  /// **'Report booking #{id}'**
  String reportBooking(Object id);

  /// No description provided for @reportByPayment.
  ///
  /// In en, this message translates to:
  /// **'How customers paid'**
  String get reportByPayment;

  /// No description provided for @reportByService.
  ///
  /// In en, this message translates to:
  /// **'By service'**
  String get reportByService;

  /// No description provided for @reportByTime.
  ///
  /// In en, this message translates to:
  /// **'Earnings over time'**
  String get reportByTime;

  /// No description provided for @reportCash.
  ///
  /// In en, this message translates to:
  /// **'Cash (you hold it)'**
  String get reportCash;

  /// No description provided for @reportChangeDown.
  ///
  /// In en, this message translates to:
  /// **'{percent}% less than the {days} days before'**
  String reportChangeDown(Object percent, int days);

  /// No description provided for @reportChangeUp.
  ///
  /// In en, this message translates to:
  /// **'{percent}% more than the {days} days before'**
  String reportChangeUp(Object percent, int days);

  /// No description provided for @reportEmpty.
  ///
  /// In en, this message translates to:
  /// **'No completed jobs in these dates.'**
  String get reportEmpty;

  /// No description provided for @reportJobs.
  ///
  /// In en, this message translates to:
  /// **'Jobs done'**
  String get reportJobs;

  /// No description provided for @reportJobsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 job} other{{count} jobs}}'**
  String reportJobsCount(int count);

  /// No description provided for @reportNet.
  ///
  /// In en, this message translates to:
  /// **'You earned'**
  String get reportNet;

  /// No description provided for @reportNoChange.
  ///
  /// In en, this message translates to:
  /// **'Same as the {days} days before'**
  String reportNoChange(int days);

  /// No description provided for @reportNoShow.
  ///
  /// In en, this message translates to:
  /// **'Report and cancel'**
  String get reportNoShow;

  /// No description provided for @reportOnline.
  ///
  /// In en, this message translates to:
  /// **'Online (KaamNow holds it)'**
  String get reportOnline;

  /// No description provided for @reportPreviousNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing earned in the {days} days before'**
  String reportPreviousNone(int days);

  /// No description provided for @reportProblem.
  ///
  /// In en, this message translates to:
  /// **'Report a problem'**
  String get reportProblem;

  /// No description provided for @reportRefundShares.
  ///
  /// In en, this message translates to:
  /// **'Refund shares taken: {amount}'**
  String reportRefundShares(Object amount);

  /// No description provided for @reportUnpaid.
  ///
  /// In en, this message translates to:
  /// **'Not paid yet'**
  String get reportUnpaid;

  /// No description provided for @reqCancelRate.
  ///
  /// In en, this message translates to:
  /// **'Bookings you cancelled in {days} days: {value}% (at most {target}%)'**
  String reqCancelRate(int days, Object value, Object target);

  /// No description provided for @reqJobs.
  ///
  /// In en, this message translates to:
  /// **'Jobs done: {value} of {target}'**
  String reqJobs(Object value, Object target);

  /// No description provided for @reqNoShows.
  ///
  /// In en, this message translates to:
  /// **'Confirmed no-shows in {days} days: {value} (at most {target})'**
  String reqNoShows(int days, Object value, Object target);

  /// No description provided for @reqRating.
  ///
  /// In en, this message translates to:
  /// **'Average rating: {value} (needs {target})'**
  String reqRating(Object value, Object target);

  /// No description provided for @reqReviews.
  ///
  /// In en, this message translates to:
  /// **'Reviews: {value} of {target}'**
  String reqReviews(Object value, Object target);

  /// No description provided for @request.
  ///
  /// In en, this message translates to:
  /// **'Request'**
  String get request;

  /// No description provided for @requestCancelled.
  ///
  /// In en, this message translates to:
  /// **'Request cancelled.'**
  String get requestCancelled;

  /// No description provided for @requestFailed.
  ///
  /// In en, this message translates to:
  /// **'Request failed.'**
  String get requestFailed;

  /// No description provided for @requestPayoutOf.
  ///
  /// In en, this message translates to:
  /// **'Ask for {amount}'**
  String requestPayoutOf(Object amount);

  /// No description provided for @requiredField.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get requiredField;

  /// No description provided for @resendIn.
  ///
  /// In en, this message translates to:
  /// **'Send a new code in {seconds}s'**
  String resendIn(int seconds);

  /// No description provided for @resetLinkIncomplete.
  ///
  /// In en, this message translates to:
  /// **'This reset link is incomplete'**
  String get resetLinkIncomplete;

  /// No description provided for @resetLinkIncompleteHint.
  ///
  /// In en, this message translates to:
  /// **'Open the link from the email again, or ask for a new one from the login screen.'**
  String get resetLinkIncompleteHint;

  /// No description provided for @resetLinkSent.
  ///
  /// In en, this message translates to:
  /// **'If that number has an account with an email, a reset link is on its way.'**
  String get resetLinkSent;

  /// No description provided for @resetPassword.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get resetPassword;

  /// No description provided for @resumeRepeating.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resumeRepeating;

  /// No description provided for @resumedRepeating.
  ///
  /// In en, this message translates to:
  /// **'Resumed.'**
  String get resumedRepeating;

  /// No description provided for @retryTest.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retryTest;

  /// No description provided for @reviewAddPhotos.
  ///
  /// In en, this message translates to:
  /// **'Add photos'**
  String get reviewAddPhotos;

  /// No description provided for @reviewPhotoFailed.
  ///
  /// In en, this message translates to:
  /// **'Your review was saved, but a photo could not be uploaded.'**
  String get reviewPhotoFailed;

  /// No description provided for @reviewPhotosHint.
  ///
  /// In en, this message translates to:
  /// **'Up to {count} photos of the finished work. Location data is removed.'**
  String reviewPhotosHint(Object count);

  /// No description provided for @reviewRemovePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get reviewRemovePhoto;

  /// No description provided for @reviewReply.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get reviewReply;

  /// No description provided for @reviewReplyHint.
  ///
  /// In en, this message translates to:
  /// **'Everyone can see your reply. You can reply once.'**
  String get reviewReplyHint;

  /// No description provided for @reviewReplyLabel.
  ///
  /// In en, this message translates to:
  /// **'Your reply'**
  String get reviewReplyLabel;

  /// No description provided for @reviewReplySent.
  ///
  /// In en, this message translates to:
  /// **'Reply posted.'**
  String get reviewReplySent;

  /// No description provided for @reviewReplyTitle.
  ///
  /// In en, this message translates to:
  /// **'Reply to this review'**
  String get reviewReplyTitle;

  /// No description provided for @reviewWorkerReply.
  ///
  /// In en, this message translates to:
  /// **'Reply from {name}'**
  String reviewWorkerReply(Object name);

  /// No description provided for @reviewsHeading.
  ///
  /// In en, this message translates to:
  /// **'Reviews ({n})'**
  String reviewsHeading(Object n);

  /// No description provided for @reviewsWithPhotos.
  ///
  /// In en, this message translates to:
  /// **'With photos'**
  String get reviewsWithPhotos;

  /// No description provided for @rewardsEarned.
  ///
  /// In en, this message translates to:
  /// **'Rewards earned: {amount}'**
  String rewardsEarned(Object amount);

  /// No description provided for @roleLabel.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get roleLabel;

  /// No description provided for @roleManager.
  ///
  /// In en, this message translates to:
  /// **'Manager'**
  String get roleManager;

  /// No description provided for @roleOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get roleOwner;

  /// No description provided for @roleStaff.
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get roleStaff;

  /// No description provided for @rsPrefix.
  ///
  /// In en, this message translates to:
  /// **'Rs '**
  String get rsPrefix;

  /// No description provided for @rupees.
  ///
  /// In en, this message translates to:
  /// **'Rs {amount}'**
  String rupees(Object amount);

  /// No description provided for @rupeesUnknown.
  ///
  /// In en, this message translates to:
  /// **'Rs —'**
  String get rupeesUnknown;

  /// No description provided for @salam.
  ///
  /// In en, this message translates to:
  /// **'Salam, {name}'**
  String salam(Object name);

  /// No description provided for @samePriceAcceptInstead.
  ///
  /// In en, this message translates to:
  /// **'That is the current price. Accept instead.'**
  String get samePriceAcceptInstead;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @saveHours.
  ///
  /// In en, this message translates to:
  /// **'Save hours'**
  String get saveHours;

  /// No description provided for @saveNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Save new password'**
  String get saveNewPassword;

  /// No description provided for @saveProfile.
  ///
  /// In en, this message translates to:
  /// **'Save profile'**
  String get saveProfile;

  /// No description provided for @saveThisPlace.
  ///
  /// In en, this message translates to:
  /// **'Save this place'**
  String get saveThisPlace;

  /// No description provided for @saveToFavourites.
  ///
  /// In en, this message translates to:
  /// **'Save worker'**
  String get saveToFavourites;

  /// No description provided for @savedAddresses.
  ///
  /// In en, this message translates to:
  /// **'Saved addresses'**
  String get savedAddresses;

  /// No description provided for @savedAddressesHint.
  ///
  /// In en, this message translates to:
  /// **'Home, work and other places you book from'**
  String get savedAddressesHint;

  /// No description provided for @savedPlaces.
  ///
  /// In en, this message translates to:
  /// **'Your places'**
  String get savedPlaces;

  /// No description provided for @savedWorkers.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get savedWorkers;

  /// No description provided for @saving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get saving;

  /// No description provided for @scheduleExplain.
  ///
  /// In en, this message translates to:
  /// **'You only get job alerts and can only send offers for jobs inside your working hours. Emergency jobs reach you whenever you are switched on as available.'**
  String get scheduleExplain;

  /// No description provided for @scheduleSaved.
  ///
  /// In en, this message translates to:
  /// **'Working hours saved.'**
  String get scheduleSaved;

  /// No description provided for @securePayment.
  ///
  /// In en, this message translates to:
  /// **'Secure payment'**
  String get securePayment;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @sendClaim.
  ///
  /// In en, this message translates to:
  /// **'Send claim'**
  String get sendClaim;

  /// No description provided for @sendCode.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get sendCode;

  /// No description provided for @sendNewCode.
  ///
  /// In en, this message translates to:
  /// **'Send a new code'**
  String get sendNewCode;

  /// No description provided for @sendOffer.
  ///
  /// In en, this message translates to:
  /// **'Send offer'**
  String get sendOffer;

  /// No description provided for @sendReport.
  ///
  /// In en, this message translates to:
  /// **'Send report'**
  String get sendReport;

  /// No description provided for @sendResetLink.
  ///
  /// In en, this message translates to:
  /// **'Send reset link'**
  String get sendResetLink;

  /// No description provided for @sendSos.
  ///
  /// In en, this message translates to:
  /// **'Send SOS'**
  String get sendSos;

  /// No description provided for @sendToEveryone.
  ///
  /// In en, this message translates to:
  /// **'Send to everyone'**
  String get sendToEveryone;

  /// No description provided for @sendToKaamNow.
  ///
  /// In en, this message translates to:
  /// **'Send to KaamNow team'**
  String get sendToKaamNow;

  /// No description provided for @sendToKaamNowHint.
  ///
  /// In en, this message translates to:
  /// **'Our team will look at the job, the photos and the chat, and contact you.'**
  String get sendToKaamNowHint;

  /// No description provided for @sendYourPrice.
  ///
  /// In en, this message translates to:
  /// **'Send your price'**
  String get sendYourPrice;

  /// No description provided for @sendingEvery15.
  ///
  /// In en, this message translates to:
  /// **'Sending every 15 seconds while this page is open.'**
  String get sendingEvery15;

  /// No description provided for @sentAgo.
  ///
  /// In en, this message translates to:
  /// **'Sent {when}'**
  String sentAgo(Object when);

  /// No description provided for @sentOnlyTo.
  ///
  /// In en, this message translates to:
  /// **'Sent only to {name}. If they cannot make it, send the job to every worker nearby.'**
  String sentOnlyTo(String name);

  /// No description provided for @serverTrouble.
  ///
  /// In en, this message translates to:
  /// **'KaamNow is having trouble right now. Please try again.'**
  String get serverTrouble;

  /// No description provided for @service.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get service;

  /// No description provided for @serviceAdded.
  ///
  /// In en, this message translates to:
  /// **'Service added.'**
  String get serviceAdded;

  /// No description provided for @serviceNotInCity.
  ///
  /// In en, this message translates to:
  /// **'This service is not offered in {city} yet.'**
  String serviceNotInCity(Object city);

  /// No description provided for @services.
  ///
  /// In en, this message translates to:
  /// **'Services'**
  String get services;

  /// No description provided for @setLocationFirst.
  ///
  /// In en, this message translates to:
  /// **'Set the job location on the map, or use your current location.'**
  String get setLocationFirst;

  /// No description provided for @setPinFirst.
  ///
  /// In en, this message translates to:
  /// **'Put the pin on the map first.'**
  String get setPinFirst;

  /// No description provided for @settlementCollection.
  ///
  /// In en, this message translates to:
  /// **'Commission paid'**
  String get settlementCollection;

  /// No description provided for @settlementHistory.
  ///
  /// In en, this message translates to:
  /// **'Payouts and payments'**
  String get settlementHistory;

  /// No description provided for @settlementLine.
  ///
  /// In en, this message translates to:
  /// **'{date} · {method}'**
  String settlementLine(Object date, Object method);

  /// No description provided for @settlementPayout.
  ///
  /// In en, this message translates to:
  /// **'Payout to you'**
  String get settlementPayout;

  /// No description provided for @shareLiveLocation.
  ///
  /// In en, this message translates to:
  /// **'Share my live location with the customer'**
  String get shareLiveLocation;

  /// No description provided for @shareTrip.
  ///
  /// In en, this message translates to:
  /// **'Share with family'**
  String get shareTrip;

  /// No description provided for @shareTripHint.
  ///
  /// In en, this message translates to:
  /// **'Anyone with this link can see the job\'s status and, while the worker is on the way, where they are. It never shows phone numbers or the address. It stops working {when}.'**
  String shareTripHint(String when);

  /// No description provided for @sharedByName.
  ///
  /// In en, this message translates to:
  /// **'{name} shared this job with you'**
  String sharedByName(String name);

  /// No description provided for @sharedJobTitle.
  ///
  /// In en, this message translates to:
  /// **'Shared job'**
  String get sharedJobTitle;

  /// No description provided for @sharedLinkEnds.
  ///
  /// In en, this message translates to:
  /// **'This link stops working {when}.'**
  String sharedLinkEnds(String when);

  /// No description provided for @sharingOn.
  ///
  /// In en, this message translates to:
  /// **'Shared with family until {time}'**
  String sharingOn(String time);

  /// No description provided for @sharingStopped.
  ///
  /// In en, this message translates to:
  /// **'Sharing stopped. The link no longer works.'**
  String get sharingStopped;

  /// No description provided for @shortBio.
  ///
  /// In en, this message translates to:
  /// **'Short bio'**
  String get shortBio;

  /// No description provided for @showMore.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get showMore;

  /// No description provided for @sixDigitCode.
  ///
  /// In en, this message translates to:
  /// **'6-digit code from the customer'**
  String get sixDigitCode;

  /// No description provided for @skillFailed.
  ///
  /// In en, this message translates to:
  /// **'Not passed · {percent}%'**
  String skillFailed(Object percent);

  /// No description provided for @skillInProgress.
  ///
  /// In en, this message translates to:
  /// **'Started, not handed in'**
  String get skillInProgress;

  /// No description provided for @skillNotTaken.
  ///
  /// In en, this message translates to:
  /// **'Not taken yet'**
  String get skillNotTaken;

  /// No description provided for @skillPassed.
  ///
  /// In en, this message translates to:
  /// **'Passed · {percent}%'**
  String skillPassed(Object percent);

  /// No description provided for @skillRetryAt.
  ///
  /// In en, this message translates to:
  /// **'Try again from {time}'**
  String skillRetryAt(Object time);

  /// No description provided for @skillTestIntro.
  ///
  /// In en, this message translates to:
  /// **'Each test has up to {questions} questions. You have {minutes} minutes and need {percent}% to pass.'**
  String skillTestIntro(Object questions, Object minutes, Object percent);

  /// No description provided for @skillTests.
  ///
  /// In en, this message translates to:
  /// **'Skills test'**
  String get skillTests;

  /// No description provided for @skipNextVisit.
  ///
  /// In en, this message translates to:
  /// **'Skip next visit'**
  String get skipNextVisit;

  /// No description provided for @skippedNextVisit.
  ///
  /// In en, this message translates to:
  /// **'Next visit skipped.'**
  String get skippedNextVisit;

  /// No description provided for @smsCode.
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get smsCode;

  /// No description provided for @somethingWentWrong.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong.'**
  String get somethingWentWrong;

  /// No description provided for @somethingWrong.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong.'**
  String get somethingWrong;

  /// No description provided for @sortFastest.
  ///
  /// In en, this message translates to:
  /// **'Fastest arrival'**
  String get sortFastest;

  /// No description provided for @sortHighestRating.
  ///
  /// In en, this message translates to:
  /// **'Highest rating'**
  String get sortHighestRating;

  /// No description provided for @sortLowestPrice.
  ///
  /// In en, this message translates to:
  /// **'Lowest price'**
  String get sortLowestPrice;

  /// No description provided for @sortMostExperience.
  ///
  /// In en, this message translates to:
  /// **'Most experience'**
  String get sortMostExperience;

  /// No description provided for @sortMostJobs.
  ///
  /// In en, this message translates to:
  /// **'Most jobs'**
  String get sortMostJobs;

  /// No description provided for @sortNearest.
  ///
  /// In en, this message translates to:
  /// **'Nearest'**
  String get sortNearest;

  /// No description provided for @sosBody.
  ///
  /// In en, this message translates to:
  /// **'KaamNow\'s team is alerted at once, and your emergency contacts get a text with a link to follow this job. The other person is not told. If you are in danger, call 15 (police) or 1122 (rescue) first.'**
  String get sosBody;

  /// No description provided for @sosButton.
  ///
  /// In en, this message translates to:
  /// **'SOS'**
  String get sosButton;

  /// No description provided for @sosContactsTexted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No emergency contacts were texted.} =1{1 emergency contact was texted.} other{{count} emergency contacts were texted.}}'**
  String sosContactsTexted(int count);

  /// No description provided for @sosNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'What is happening? (optional)'**
  String get sosNoteLabel;

  /// No description provided for @sosOpenBanner.
  ///
  /// In en, this message translates to:
  /// **'Your SOS is open. KaamNow\'s team will call you. If you are in danger, call 15.'**
  String get sosOpenBanner;

  /// No description provided for @sosSeenBanner.
  ///
  /// In en, this message translates to:
  /// **'KaamNow has seen your SOS and is on it.'**
  String get sosSeenBanner;

  /// No description provided for @sosSent.
  ///
  /// In en, this message translates to:
  /// **'SOS sent. Our team will call you now.'**
  String get sosSent;

  /// No description provided for @sosTitle.
  ///
  /// In en, this message translates to:
  /// **'Need help?'**
  String get sosTitle;

  /// No description provided for @startRepeating.
  ///
  /// In en, this message translates to:
  /// **'Start repeating'**
  String get startRepeating;

  /// No description provided for @startTest.
  ///
  /// In en, this message translates to:
  /// **'Start test'**
  String get startTest;

  /// No description provided for @startWork.
  ///
  /// In en, this message translates to:
  /// **'Start work'**
  String get startWork;

  /// No description provided for @startingPriceOptional.
  ///
  /// In en, this message translates to:
  /// **'Starting price (optional)'**
  String get startingPriceOptional;

  /// No description provided for @statementReady.
  ///
  /// In en, this message translates to:
  /// **'Statement downloaded.'**
  String get statementReady;

  /// No description provided for @statusAccepted.
  ///
  /// In en, this message translates to:
  /// **'Accepted'**
  String get statusAccepted;

  /// No description provided for @statusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get statusActive;

  /// No description provided for @statusArrived.
  ///
  /// In en, this message translates to:
  /// **'Arrived'**
  String get statusArrived;

  /// No description provided for @statusBooked.
  ///
  /// In en, this message translates to:
  /// **'Booked'**
  String get statusBooked;

  /// No description provided for @statusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get statusCancelled;

  /// No description provided for @statusCollected.
  ///
  /// In en, this message translates to:
  /// **'Collected'**
  String get statusCollected;

  /// No description provided for @statusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get statusCompleted;

  /// No description provided for @statusConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get statusConfirmed;

  /// No description provided for @statusDisputed.
  ///
  /// In en, this message translates to:
  /// **'Disputed'**
  String get statusDisputed;

  /// No description provided for @statusExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get statusExpired;

  /// No description provided for @statusFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get statusFailed;

  /// No description provided for @statusInProgress.
  ///
  /// In en, this message translates to:
  /// **'Work in progress'**
  String get statusInProgress;

  /// No description provided for @statusInReview.
  ///
  /// In en, this message translates to:
  /// **'In review'**
  String get statusInReview;

  /// No description provided for @statusOffered.
  ///
  /// In en, this message translates to:
  /// **'Offered'**
  String get statusOffered;

  /// No description provided for @statusOnTheWay.
  ///
  /// In en, this message translates to:
  /// **'On the way'**
  String get statusOnTheWay;

  /// No description provided for @statusOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get statusOpen;

  /// No description provided for @statusPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get statusPaid;

  /// No description provided for @statusPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get statusPaused;

  /// No description provided for @statusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get statusPending;

  /// No description provided for @statusPendingPayment.
  ///
  /// In en, this message translates to:
  /// **'Awaiting payment'**
  String get statusPendingPayment;

  /// No description provided for @statusRefunded.
  ///
  /// In en, this message translates to:
  /// **'Refunded'**
  String get statusRefunded;

  /// No description provided for @statusRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get statusRejected;

  /// No description provided for @statusRequested.
  ///
  /// In en, this message translates to:
  /// **'Requested'**
  String get statusRequested;

  /// No description provided for @statusResolved.
  ///
  /// In en, this message translates to:
  /// **'Resolved'**
  String get statusResolved;

  /// No description provided for @statusUpdated.
  ///
  /// In en, this message translates to:
  /// **'Status updated: {status}'**
  String statusUpdated(Object status);

  /// No description provided for @statusVerified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get statusVerified;

  /// No description provided for @statusWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'Withdrawn'**
  String get statusWithdrawn;

  /// No description provided for @stop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stop;

  /// No description provided for @stopGettingJobs.
  ///
  /// In en, this message translates to:
  /// **'You will stop getting these jobs.'**
  String get stopGettingJobs;

  /// No description provided for @stopRepeating.
  ///
  /// In en, this message translates to:
  /// **'Stop repeating'**
  String get stopRepeating;

  /// No description provided for @stopRepeatingBody.
  ///
  /// In en, this message translates to:
  /// **'No more visits will be posted. Jobs already posted stay as they are.'**
  String get stopRepeatingBody;

  /// No description provided for @stopRepeatingQ.
  ///
  /// In en, this message translates to:
  /// **'Stop repeating this job?'**
  String get stopRepeatingQ;

  /// No description provided for @stopSharing.
  ///
  /// In en, this message translates to:
  /// **'Stop sharing'**
  String get stopSharing;

  /// No description provided for @stoppedRepeating.
  ///
  /// In en, this message translates to:
  /// **'Stopped.'**
  String get stoppedRepeating;

  /// No description provided for @subject.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get subject;

  /// No description provided for @submit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get submit;

  /// No description provided for @supportEmail.
  ///
  /// In en, this message translates to:
  /// **'Support: {email}'**
  String supportEmail(Object email);

  /// No description provided for @switchToPlan.
  ///
  /// In en, this message translates to:
  /// **'Switch to this plan'**
  String get switchToPlan;

  /// No description provided for @switchedTo.
  ///
  /// In en, this message translates to:
  /// **'Switched to {name}.'**
  String switchedTo(Object name);

  /// No description provided for @tabAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get tabAccount;

  /// No description provided for @tabAlerts.
  ///
  /// In en, this message translates to:
  /// **'Alerts'**
  String get tabAlerts;

  /// No description provided for @tabBookings.
  ///
  /// In en, this message translates to:
  /// **'Bookings'**
  String get tabBookings;

  /// No description provided for @tabHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get tabHome;

  /// No description provided for @tabJobs.
  ///
  /// In en, this message translates to:
  /// **'Jobs'**
  String get tabJobs;

  /// No description provided for @tabMyOffers.
  ///
  /// In en, this message translates to:
  /// **'My offers'**
  String get tabMyOffers;

  /// No description provided for @tabMyRequests.
  ///
  /// In en, this message translates to:
  /// **'My requests'**
  String get tabMyRequests;

  /// No description provided for @tagline.
  ///
  /// In en, this message translates to:
  /// **'Trusted help in Lahore, at your price'**
  String get tagline;

  /// No description provided for @takeSkillTest.
  ///
  /// In en, this message translates to:
  /// **'Take your skills test'**
  String get takeSkillTest;

  /// No description provided for @takeSkillTestHint.
  ///
  /// In en, this message translates to:
  /// **'Pass a short quiz for {services} so KaamNow can approve you.'**
  String takeSkillTestHint(Object services);

  /// No description provided for @tapMapToPin.
  ///
  /// In en, this message translates to:
  /// **'Tap the map to place the pin.'**
  String get tapMapToPin;

  /// No description provided for @tellUsWhatHappened.
  ///
  /// In en, this message translates to:
  /// **'Tell us what happened'**
  String get tellUsWhatHappened;

  /// No description provided for @testFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Not passed this time'**
  String get testFailedTitle;

  /// No description provided for @testPassedTitle.
  ///
  /// In en, this message translates to:
  /// **'You passed!'**
  String get testPassedTitle;

  /// No description provided for @testScore.
  ///
  /// In en, this message translates to:
  /// **'{correct} of {total} right.'**
  String testScore(Object correct, Object total);

  /// No description provided for @textMyContacts.
  ///
  /// In en, this message translates to:
  /// **'Text it to my emergency contacts'**
  String get textMyContacts;

  /// No description provided for @thanksConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Thanks for confirming.'**
  String get thanksConfirmed;

  /// No description provided for @thanksForReview.
  ///
  /// In en, this message translates to:
  /// **'Thanks for your review!'**
  String get thanksForReview;

  /// No description provided for @thanksWillReview.
  ///
  /// In en, this message translates to:
  /// **'Thanks. KaamNow will review your report.'**
  String get thanksWillReview;

  /// No description provided for @timeLeft.
  ///
  /// In en, this message translates to:
  /// **'Time left: {time}'**
  String timeLeft(Object time);

  /// No description provided for @timeOff.
  ///
  /// In en, this message translates to:
  /// **'Days off'**
  String get timeOff;

  /// No description provided for @timeOffAdded.
  ///
  /// In en, this message translates to:
  /// **'Days off added.'**
  String get timeOffAdded;

  /// No description provided for @timeOffExplain.
  ///
  /// In en, this message translates to:
  /// **'Holiday, wedding or leave. You get no new jobs on these days.'**
  String get timeOffExplain;

  /// No description provided for @timeOffReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Reason (optional, only you see it)'**
  String get timeOffReasonLabel;

  /// No description provided for @timeOffReasonTitle.
  ///
  /// In en, this message translates to:
  /// **'Reason for days off'**
  String get timeOffReasonTitle;

  /// No description provided for @timeRange.
  ///
  /// In en, this message translates to:
  /// **'{start} to {end}'**
  String timeRange(String start, String end);

  /// No description provided for @timeWindow.
  ///
  /// In en, this message translates to:
  /// **'{start} to {end}'**
  String timeWindow(String start, String end);

  /// No description provided for @timeline.
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get timeline;

  /// No description provided for @tipCancelled.
  ///
  /// In en, this message translates to:
  /// **'Tip cancelled.'**
  String get tipCancelled;

  /// No description provided for @tipCashOption.
  ///
  /// In en, this message translates to:
  /// **'Cash, handed to the worker'**
  String get tipCashOption;

  /// No description provided for @tipCashSent.
  ///
  /// In en, this message translates to:
  /// **'Thanks! The worker will confirm they got the cash.'**
  String get tipCashSent;

  /// No description provided for @tipChange.
  ///
  /// In en, this message translates to:
  /// **'Change tip'**
  String get tipChange;

  /// No description provided for @tipConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Tip confirmed. Thank you!'**
  String get tipConfirmed;

  /// No description provided for @tipGotIt.
  ///
  /// In en, this message translates to:
  /// **'I got it'**
  String get tipGotIt;

  /// No description provided for @tipHint.
  ///
  /// In en, this message translates to:
  /// **'The whole tip goes to {name}. KaamNow keeps nothing.'**
  String tipHint(Object name);

  /// No description provided for @tipHow.
  ///
  /// In en, this message translates to:
  /// **'How will you pay?'**
  String get tipHow;

  /// No description provided for @tipMessage.
  ///
  /// In en, this message translates to:
  /// **'Note for the worker (optional)'**
  String get tipMessage;

  /// No description provided for @tipNotReceived.
  ///
  /// In en, this message translates to:
  /// **'Not received'**
  String get tipNotReceived;

  /// No description provided for @tipNotReceivedBody.
  ///
  /// In en, this message translates to:
  /// **'The tip will be cancelled and the customer told.'**
  String get tipNotReceivedBody;

  /// No description provided for @tipNotReceivedQ.
  ///
  /// In en, this message translates to:
  /// **'Cash tip not received?'**
  String get tipNotReceivedQ;

  /// No description provided for @tipOther.
  ///
  /// In en, this message translates to:
  /// **'Other amount (Rs)'**
  String get tipOther;

  /// No description provided for @tipPaidCustomer.
  ///
  /// In en, this message translates to:
  /// **'You tipped {amount}. Thank you!'**
  String tipPaidCustomer(Object amount);

  /// No description provided for @tipPendingCash.
  ///
  /// In en, this message translates to:
  /// **'Your cash tip of {amount} is waiting for the worker to confirm.'**
  String tipPendingCash(Object amount);

  /// No description provided for @tipPendingOnline.
  ///
  /// In en, this message translates to:
  /// **'Your tip of {amount} is not paid yet.'**
  String tipPendingOnline(Object amount);

  /// No description provided for @tipRange.
  ///
  /// In en, this message translates to:
  /// **'Enter {min} to {max}'**
  String tipRange(Object min, Object max);

  /// No description provided for @tipSend.
  ///
  /// In en, this message translates to:
  /// **'Send tip'**
  String get tipSend;

  /// No description provided for @tipStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get tipStatusCancelled;

  /// No description provided for @tipStatusPaid.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get tipStatusPaid;

  /// No description provided for @tipStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get tipStatusPending;

  /// No description provided for @tipTitle.
  ///
  /// In en, this message translates to:
  /// **'Say thanks with a tip'**
  String get tipTitle;

  /// No description provided for @tipWorker.
  ///
  /// In en, this message translates to:
  /// **'Tip {name}'**
  String tipWorker(Object name);

  /// No description provided for @tipWorkerPaid.
  ///
  /// In en, this message translates to:
  /// **'You got a tip of {amount}!'**
  String tipWorkerPaid(Object amount);

  /// No description provided for @tipWorkerPending.
  ///
  /// In en, this message translates to:
  /// **'The customer says they gave you a cash tip of {amount}.'**
  String tipWorkerPending(Object amount);

  /// No description provided for @tipWorkerPendingOnline.
  ///
  /// In en, this message translates to:
  /// **'The customer started an online tip of {amount}.'**
  String tipWorkerPendingOnline(Object amount);

  /// No description provided for @tipsTotal.
  ///
  /// In en, this message translates to:
  /// **'Tips received: {count} · Total {amount}'**
  String tipsTotal(Object count, Object amount);

  /// No description provided for @titleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Ceiling fan not working'**
  String get titleHint;

  /// No description provided for @titleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get titleLabel;

  /// No description provided for @titleTooShort.
  ///
  /// In en, this message translates to:
  /// **'Title is too short.'**
  String get titleTooShort;

  /// No description provided for @toWord.
  ///
  /// In en, this message translates to:
  /// **'to'**
  String get toWord;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @tomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get tomorrow;

  /// No description provided for @topLevelReached.
  ///
  /// In en, this message translates to:
  /// **'You are at the top level. Keep it up!'**
  String get topLevelReached;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @trackingStarts.
  ///
  /// In en, this message translates to:
  /// **'Tracking starts when the worker sets off.'**
  String get trackingStarts;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @turnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get turnOn;

  /// No description provided for @typeMessage.
  ///
  /// In en, this message translates to:
  /// **'Type a message'**
  String get typeMessage;

  /// No description provided for @unlimitedOffers.
  ///
  /// In en, this message translates to:
  /// **'Unlimited offers'**
  String get unlimitedOffers;

  /// No description provided for @updateDocsTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Update your documents and try again.'**
  String get updateDocsTryAgain;

  /// No description provided for @updatedAgo.
  ///
  /// In en, this message translates to:
  /// **'updated {when}'**
  String updatedAgo(Object when);

  /// No description provided for @upload.
  ///
  /// In en, this message translates to:
  /// **'Upload'**
  String get upload;

  /// No description provided for @urgentSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Shown first to workers. Adds a {fee} fee.'**
  String urgentSubtitle(Object fee);

  /// No description provided for @urgentTitle.
  ///
  /// In en, this message translates to:
  /// **'Urgent? Mark your job as an emergency'**
  String get urgentTitle;

  /// No description provided for @useAtLeast8.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters'**
  String get useAtLeast8;

  /// No description provided for @useCredit.
  ///
  /// In en, this message translates to:
  /// **'Use my credit ({amount})'**
  String useCredit(Object amount);

  /// No description provided for @useFirstSwitch.
  ///
  /// In en, this message translates to:
  /// **'Use this address first when posting a job'**
  String get useFirstSwitch;

  /// No description provided for @useMyLocation.
  ///
  /// In en, this message translates to:
  /// **'Use my location'**
  String get useMyLocation;

  /// No description provided for @validUntil.
  ///
  /// In en, this message translates to:
  /// **'Valid until {time}'**
  String validUntil(Object time);

  /// No description provided for @verificationDocuments.
  ///
  /// In en, this message translates to:
  /// **'Verification documents'**
  String get verificationDocuments;

  /// No description provided for @verificationRejected.
  ///
  /// In en, this message translates to:
  /// **'Verification was rejected'**
  String get verificationRejected;

  /// No description provided for @verifiedByKaamNow.
  ///
  /// In en, this message translates to:
  /// **'Verified by KaamNow'**
  String get verifiedByKaamNow;

  /// No description provided for @verifiedByKaamnow.
  ///
  /// In en, this message translates to:
  /// **'Verified by KaamNow'**
  String get verifiedByKaamnow;

  /// No description provided for @viewReceipt.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get viewReceipt;

  /// No description provided for @visitFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not be posted'**
  String get visitFailed;

  /// No description provided for @visitSentToAll.
  ///
  /// In en, this message translates to:
  /// **'Sent to workers nearby'**
  String get visitSentToAll;

  /// No description provided for @visitSentToWorker.
  ///
  /// In en, this message translates to:
  /// **'Sent to your worker'**
  String get visitSentToWorker;

  /// No description provided for @voiceMaxLength.
  ///
  /// In en, this message translates to:
  /// **'Up to 2 minutes. Tap Stop when you are done.'**
  String get voiceMaxLength;

  /// No description provided for @voiceNoteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not play the voice note.'**
  String get voiceNoteFailed;

  /// No description provided for @voiceNoteLength.
  ///
  /// In en, this message translates to:
  /// **'Voice note ({time})'**
  String voiceNoteLength(Object time);

  /// No description provided for @voiceOnlyBookedWorker.
  ///
  /// In en, this message translates to:
  /// **'Only the worker you book will hear your voice note.'**
  String get voiceOnlyBookedWorker;

  /// No description provided for @voiceUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Your job is posted, but the voice note could not be sent.'**
  String get voiceUploadFailed;

  /// No description provided for @waitingForCounter.
  ///
  /// In en, this message translates to:
  /// **'Waiting for {name} to respond to your counter offer.'**
  String waitingForCounter(Object name);

  /// No description provided for @waitingForCustomer.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the customer.'**
  String get waitingForCustomer;

  /// No description provided for @waitingForCustomerDone.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the customer to tap Job completed.'**
  String get waitingForCustomerDone;

  /// No description provided for @waitingForCustomerShort.
  ///
  /// In en, this message translates to:
  /// **'Waiting for customer'**
  String get waitingForCustomerShort;

  /// No description provided for @waitingForGateway.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the payment gateway to confirm.'**
  String get waitingForGateway;

  /// No description provided for @waitingForOffers.
  ///
  /// In en, this message translates to:
  /// **'Waiting for offers'**
  String get waitingForOffers;

  /// No description provided for @waitingForOffersHint.
  ///
  /// In en, this message translates to:
  /// **'Nearby workers have been notified. Offers appear here as they arrive.'**
  String get waitingForOffersHint;

  /// No description provided for @waitingForWorkerConfirm.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the worker to confirm.'**
  String get waitingForWorkerConfirm;

  /// No description provided for @waitingForWorkerLocation.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the worker’s location…'**
  String get waitingForWorkerLocation;

  /// No description provided for @wallet.
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get wallet;

  /// No description provided for @walletBalance.
  ///
  /// In en, this message translates to:
  /// **'Balance with KaamNow'**
  String get walletBalance;

  /// No description provided for @walletCommissionOwed.
  ///
  /// In en, this message translates to:
  /// **'Commission and charges: {amount}'**
  String walletCommissionOwed(Object amount);

  /// No description provided for @walletEarningsHeld.
  ///
  /// In en, this message translates to:
  /// **'From online payments: {amount}'**
  String walletEarningsHeld(Object amount);

  /// No description provided for @walletExplain.
  ///
  /// In en, this message translates to:
  /// **'Customers who pay online pay KaamNow, so we owe you your share. Customers who pay cash pay you, so you owe our commission. The two are netted here.'**
  String get walletExplain;

  /// No description provided for @walletNumber.
  ///
  /// In en, this message translates to:
  /// **'Mobile account number'**
  String get walletNumber;

  /// No description provided for @walletOwedToYou.
  ///
  /// In en, this message translates to:
  /// **'KaamNow owes you'**
  String get walletOwedToYou;

  /// No description provided for @walletSettled.
  ///
  /// In en, this message translates to:
  /// **'All settled'**
  String get walletSettled;

  /// No description provided for @walletYouOwe.
  ///
  /// In en, this message translates to:
  /// **'You owe KaamNow'**
  String get walletYouOwe;

  /// No description provided for @weekOf.
  ///
  /// In en, this message translates to:
  /// **'Week of {date}'**
  String weekOf(Object date);

  /// No description provided for @whatHelp.
  ///
  /// In en, this message translates to:
  /// **'What do you need help with?'**
  String get whatHelp;

  /// No description provided for @whatWentWrong.
  ///
  /// In en, this message translates to:
  /// **'What went wrong?'**
  String get whatWentWrong;

  /// No description provided for @whatWentWrongAgain.
  ///
  /// In en, this message translates to:
  /// **'What went wrong?'**
  String get whatWentWrongAgain;

  /// No description provided for @whenComeBack.
  ///
  /// In en, this message translates to:
  /// **'When will you come back?'**
  String get whenComeBack;

  /// No description provided for @whenWorkerFree.
  ///
  /// In en, this message translates to:
  /// **'When {name} is free on {day}'**
  String whenWorkerFree(String name, String day);

  /// No description provided for @withWorkerName.
  ///
  /// In en, this message translates to:
  /// **'With {name}'**
  String withWorkerName(String name);

  /// No description provided for @withdraw.
  ///
  /// In en, this message translates to:
  /// **'Withdraw'**
  String get withdraw;

  /// No description provided for @withdrawClaimBody.
  ///
  /// In en, this message translates to:
  /// **'You cannot make another claim for this job.'**
  String get withdrawClaimBody;

  /// No description provided for @withdrawClaimQ.
  ///
  /// In en, this message translates to:
  /// **'Withdraw this claim?'**
  String get withdrawClaimQ;

  /// No description provided for @withdrawHint.
  ///
  /// In en, this message translates to:
  /// **'You cannot bid on this job again.'**
  String get withdrawHint;

  /// No description provided for @withdrawOfferQ.
  ///
  /// In en, this message translates to:
  /// **'Withdraw your offer?'**
  String get withdrawOfferQ;

  /// No description provided for @workRadius.
  ///
  /// In en, this message translates to:
  /// **'Work radius (km)'**
  String get workRadius;

  /// No description provided for @workedWithBefore.
  ///
  /// In en, this message translates to:
  /// **'Worked for you before'**
  String get workedWithBefore;

  /// No description provided for @worker.
  ///
  /// In en, this message translates to:
  /// **'Worker'**
  String get worker;

  /// No description provided for @workerAway.
  ///
  /// In en, this message translates to:
  /// **'{name} is {km} km away'**
  String workerAway(Object name, Object km);

  /// No description provided for @workerDidNotCome.
  ///
  /// In en, this message translates to:
  /// **'Worker did not come'**
  String get workerDidNotCome;

  /// No description provided for @workerDidNotComeQ.
  ///
  /// In en, this message translates to:
  /// **'Report that the worker did not come?'**
  String get workerDidNotComeQ;

  /// No description provided for @workerNotFreeThatDay.
  ///
  /// In en, this message translates to:
  /// **'This worker is not free on this day. Choose another day.'**
  String get workerNotFreeThatDay;

  /// No description provided for @workerPositionNow.
  ///
  /// In en, this message translates to:
  /// **'Where the worker is now'**
  String get workerPositionNow;

  /// No description provided for @workerProfile.
  ///
  /// In en, this message translates to:
  /// **'Worker profile'**
  String get workerProfile;

  /// No description provided for @workerProfileServicesDocs.
  ///
  /// In en, this message translates to:
  /// **'Worker profile, services and documents'**
  String get workerProfileServicesDocs;

  /// No description provided for @workerRegisteredPending.
  ///
  /// In en, this message translates to:
  /// **'Account created. Your registration is pending until KaamNow approves it. Upload both sides of your CNIC to send it.'**
  String get workerRegisteredPending;

  /// No description provided for @workerSaved.
  ///
  /// In en, this message translates to:
  /// **'Worker saved. Find them in My workers.'**
  String get workerSaved;

  /// No description provided for @workerSays.
  ///
  /// In en, this message translates to:
  /// **'Worker'**
  String get workerSays;

  /// No description provided for @workerSaysFinished.
  ///
  /// In en, this message translates to:
  /// **'{name} says the work is finished. Tap Job completed if you are happy with it.'**
  String workerSaysFinished(Object name);

  /// No description provided for @workerSignupHint.
  ///
  /// In en, this message translates to:
  /// **'After signing up, upload your CNIC so KaamNow can verify you before you send offers.'**
  String get workerSignupHint;

  /// No description provided for @workerToldNotFinished.
  ///
  /// In en, this message translates to:
  /// **'The worker has been told.'**
  String get workerToldNotFinished;

  /// No description provided for @workerUnsaved.
  ///
  /// In en, this message translates to:
  /// **'Removed from saved workers.'**
  String get workerUnsaved;

  /// No description provided for @workingHours.
  ///
  /// In en, this message translates to:
  /// **'Working hours'**
  String get workingHours;

  /// No description provided for @worksIn.
  ///
  /// In en, this message translates to:
  /// **'Works in {area}'**
  String worksIn(Object area);

  /// No description provided for @wrongNumberLogOut.
  ///
  /// In en, this message translates to:
  /// **'Not your number? Log out'**
  String get wrongNumberLogOut;

  /// No description provided for @yearsExp.
  ///
  /// In en, this message translates to:
  /// **'{n} yrs exp'**
  String yearsExp(Object n);

  /// No description provided for @yearsExperience.
  ///
  /// In en, this message translates to:
  /// **'Years of experience'**
  String get yearsExperience;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @you.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get you;

  /// No description provided for @youAgreed.
  ///
  /// In en, this message translates to:
  /// **'You agreed. Waiting for the customer.'**
  String get youAgreed;

  /// No description provided for @youAreAvailable.
  ///
  /// In en, this message translates to:
  /// **'You are available for jobs'**
  String get youAreAvailable;

  /// No description provided for @youAreMember.
  ///
  /// In en, this message translates to:
  /// **'You are a {plan} member'**
  String youAreMember(Object plan);

  /// No description provided for @youAreOffline.
  ///
  /// In en, this message translates to:
  /// **'You are offline'**
  String get youAreOffline;

  /// No description provided for @youEarned.
  ///
  /// In en, this message translates to:
  /// **'You earned'**
  String get youEarned;

  /// No description provided for @youPay.
  ///
  /// In en, this message translates to:
  /// **'You pay {amount}'**
  String youPay(Object amount);

  /// No description provided for @yourBadges.
  ///
  /// In en, this message translates to:
  /// **'Your badges'**
  String get yourBadges;

  /// No description provided for @yourInviteCode.
  ///
  /// In en, this message translates to:
  /// **'Your invite code'**
  String get yourInviteCode;

  /// No description provided for @yourLevelIs.
  ///
  /// In en, this message translates to:
  /// **'Your level'**
  String get yourLevelIs;

  /// No description provided for @yourOffer.
  ///
  /// In en, this message translates to:
  /// **'Your offer'**
  String get yourOffer;

  /// No description provided for @yourPhoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Your phone number'**
  String get yourPhoneNumber;

  /// No description provided for @yourPlan.
  ///
  /// In en, this message translates to:
  /// **'Your plan'**
  String get yourPlan;

  /// No description provided for @yourPrice.
  ///
  /// In en, this message translates to:
  /// **'Your price'**
  String get yourPrice;

  /// No description provided for @yourVoiceNote.
  ///
  /// In en, this message translates to:
  /// **'Your voice note'**
  String get yourVoiceNote;

  /// No description provided for @supportChat.
  ///
  /// In en, this message translates to:
  /// **'Help / support chat'**
  String get supportChat;

  /// No description provided for @supportChatHint.
  ///
  /// In en, this message translates to:
  /// **'Chat with the KaamNow team'**
  String get supportChatHint;

  /// No description provided for @supportChatEmpty.
  ///
  /// In en, this message translates to:
  /// **'How can we help?'**
  String get supportChatEmpty;

  /// No description provided for @supportChatIntro.
  ///
  /// In en, this message translates to:
  /// **'Write to the KaamNow team about a job, a payment or the app. We reply here.'**
  String get supportChatIntro;

  /// No description provided for @supportChatWaiting.
  ///
  /// In en, this message translates to:
  /// **'Sent. The KaamNow team will reply here soon.'**
  String get supportChatWaiting;

  /// No description provided for @supportChatClosed.
  ///
  /// In en, this message translates to:
  /// **'This chat was closed. Write again if you still need help.'**
  String get supportChatClosed;

  /// No description provided for @supportTeam.
  ///
  /// In en, this message translates to:
  /// **'KaamNow support'**
  String get supportTeam;

  /// No description provided for @tabAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get tabAbout;

  /// No description provided for @aboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About KaamNow'**
  String get aboutTitle;

  /// No description provided for @aboutTagline.
  ///
  /// In en, this message translates to:
  /// **'Trusted local workers, booked in minutes.'**
  String get aboutTagline;

  /// No description provided for @aboutHowItWorks.
  ///
  /// In en, this message translates to:
  /// **'How it works'**
  String get aboutHowItWorks;

  /// No description provided for @aboutCustomerStep1.
  ///
  /// In en, this message translates to:
  /// **'Post the job you need done. Add photos or a voice note.'**
  String get aboutCustomerStep1;

  /// No description provided for @aboutCustomerStep2.
  ///
  /// In en, this message translates to:
  /// **'Workers near you send offers. Compare price, rating and arrival time.'**
  String get aboutCustomerStep2;

  /// No description provided for @aboutCustomerStep3.
  ///
  /// In en, this message translates to:
  /// **'Accept an offer, chat or call your worker, and pay when the job is done.'**
  String get aboutCustomerStep3;

  /// No description provided for @aboutWorkerStep1.
  ///
  /// In en, this message translates to:
  /// **'Switch on as available and see jobs near you.'**
  String get aboutWorkerStep1;

  /// No description provided for @aboutWorkerStep2.
  ///
  /// In en, this message translates to:
  /// **'Send an offer with your price and when you can arrive.'**
  String get aboutWorkerStep2;

  /// No description provided for @aboutWorkerStep3.
  ///
  /// In en, this message translates to:
  /// **'Do the job well, get paid and grow your rating.'**
  String get aboutWorkerStep3;

  /// No description provided for @aboutSafetyTitle.
  ///
  /// In en, this message translates to:
  /// **'Safe and private'**
  String get aboutSafetyTitle;

  /// No description provided for @aboutSafetyBody.
  ///
  /// In en, this message translates to:
  /// **'Workers are checked with their CNIC. Your exact address and phone number are only shared with the worker you book.'**
  String get aboutSafetyBody;

  /// No description provided for @aboutHelpTitle.
  ///
  /// In en, this message translates to:
  /// **'Need help?'**
  String get aboutHelpTitle;

  /// No description provided for @aboutHelpBody.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong with a booking? Tell us and the KaamNow team will look into it.'**
  String get aboutHelpBody;

  /// No description provided for @aboutReportProblem.
  ///
  /// In en, this message translates to:
  /// **'Report a problem'**
  String get aboutReportProblem;

  /// No description provided for @signedInAs.
  ///
  /// In en, this message translates to:
  /// **'Signed in as {role}'**
  String signedInAs(Object role);

  /// No description provided for @roleCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get roleCustomer;

  /// No description provided for @roleWorker.
  ///
  /// In en, this message translates to:
  /// **'Worker'**
  String get roleWorker;

  /// No description provided for @roleAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get roleAdmin;

  /// No description provided for @myAccount.
  ///
  /// In en, this message translates to:
  /// **'My account'**
  String get myAccount;

  /// No description provided for @shortcuts.
  ///
  /// In en, this message translates to:
  /// **'Shortcuts'**
  String get shortcuts;

  /// No description provided for @voiceMessage.
  ///
  /// In en, this message translates to:
  /// **'Voice message'**
  String get voiceMessage;

  /// No description provided for @recordVoiceMessage.
  ///
  /// In en, this message translates to:
  /// **'Record a voice message'**
  String get recordVoiceMessage;

  /// No description provided for @sendVoiceMessage.
  ///
  /// In en, this message translates to:
  /// **'Send voice message'**
  String get sendVoiceMessage;

  /// No description provided for @cancelRecording.
  ///
  /// In en, this message translates to:
  /// **'Cancel recording'**
  String get cancelRecording;

  /// No description provided for @accountNotActiveYet.
  ///
  /// In en, this message translates to:
  /// **'Your account is not active yet'**
  String get accountNotActiveYet;

  /// No description provided for @approvalStepDetails.
  ///
  /// In en, this message translates to:
  /// **'Send your CNIC, services and location'**
  String get approvalStepDetails;

  /// No description provided for @approvalStepTest.
  ///
  /// In en, this message translates to:
  /// **'Pass the skills test'**
  String get approvalStepTest;

  /// No description provided for @approvalStepAdmin.
  ///
  /// In en, this message translates to:
  /// **'Approval by a KaamNow admin'**
  String get approvalStepAdmin;

  /// No description provided for @jobsAfterApproval.
  ///
  /// In en, this message translates to:
  /// **'You can see and accept jobs once an admin approves your account.'**
  String get jobsAfterApproval;

  /// No description provided for @checkAgain.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get checkAgain;

  /// No description provided for @howWasService.
  ///
  /// In en, this message translates to:
  /// **'How was {name}\'s service?'**
  String howWasService(Object name);

  /// No description provided for @rateServiceHint.
  ///
  /// In en, this message translates to:
  /// **'Your stars and review help other customers choose a good worker.'**
  String get rateServiceHint;

  /// No description provided for @reviewCommentLabel.
  ///
  /// In en, this message translates to:
  /// **'Write a review (optional)'**
  String get reviewCommentLabel;

  /// No description provided for @reviewCommentHint.
  ///
  /// In en, this message translates to:
  /// **'Was the work good? On time? Polite?'**
  String get reviewCommentHint;

  /// No description provided for @ratingWord1.
  ///
  /// In en, this message translates to:
  /// **'Very bad'**
  String get ratingWord1;

  /// No description provided for @ratingWord2.
  ///
  /// In en, this message translates to:
  /// **'Bad'**
  String get ratingWord2;

  /// No description provided for @ratingWord3.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ratingWord3;

  /// No description provided for @ratingWord4.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get ratingWord4;

  /// No description provided for @ratingWord5.
  ///
  /// In en, this message translates to:
  /// **'Excellent'**
  String get ratingWord5;

  /// No description provided for @youReviewedThis.
  ///
  /// In en, this message translates to:
  /// **'You reviewed this job. Thank you!'**
  String get youReviewedThis;

  /// No description provided for @brandTagline.
  ///
  /// In en, this message translates to:
  /// **'Instant service'**
  String get brandTagline;

  /// No description provided for @homeHeroHighlight.
  ///
  /// In en, this message translates to:
  /// **'help'**
  String get homeHeroHighlight;

  /// No description provided for @categoryCardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Hire verified {category} workers near you.'**
  String categoryCardSubtitle(Object category);

  /// No description provided for @findCategoryWorkers.
  ///
  /// In en, this message translates to:
  /// **'Find {category} workers'**
  String findCategoryWorkers(Object category);

  /// No description provided for @categoryCardHint.
  ///
  /// In en, this message translates to:
  /// **'Get offers from nearby workers in minutes'**
  String get categoryCardHint;

  /// No description provided for @aboutHeroTitle.
  ///
  /// In en, this message translates to:
  /// **'How KaamNow works'**
  String get aboutHeroTitle;

  /// No description provided for @aboutHeroHighlight.
  ///
  /// In en, this message translates to:
  /// **'KaamNow'**
  String get aboutHeroHighlight;

  /// No description provided for @aboutForCustomers.
  ///
  /// In en, this message translates to:
  /// **'For customers'**
  String get aboutForCustomers;

  /// No description provided for @aboutForWorkers.
  ///
  /// In en, this message translates to:
  /// **'For workers'**
  String get aboutForWorkers;

  /// No description provided for @aboutStepsTitle.
  ///
  /// In en, this message translates to:
  /// **'3 simple steps'**
  String get aboutStepsTitle;

  /// No description provided for @aboutStepsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'From posting a job to getting it done, all in one place.'**
  String get aboutStepsSubtitle;

  /// No description provided for @aboutCustomerTag1.
  ///
  /// In en, this message translates to:
  /// **'Post a job'**
  String get aboutCustomerTag1;

  /// No description provided for @aboutCustomerTag2.
  ///
  /// In en, this message translates to:
  /// **'Compare offers'**
  String get aboutCustomerTag2;

  /// No description provided for @aboutCustomerTag3.
  ///
  /// In en, this message translates to:
  /// **'Book and pay'**
  String get aboutCustomerTag3;

  /// No description provided for @aboutWorkerTag1.
  ///
  /// In en, this message translates to:
  /// **'Go online'**
  String get aboutWorkerTag1;

  /// No description provided for @aboutWorkerTag2.
  ///
  /// In en, this message translates to:
  /// **'Send offers'**
  String get aboutWorkerTag2;

  /// No description provided for @aboutWorkerTag3.
  ///
  /// In en, this message translates to:
  /// **'Get paid'**
  String get aboutWorkerTag3;

  /// No description provided for @trustTitle.
  ///
  /// In en, this message translates to:
  /// **'Built for trust, speed and fair prices'**
  String get trustTitle;

  /// No description provided for @trustSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Why customers and workers in Lahore use KaamNow.'**
  String get trustSubtitle;

  /// No description provided for @trustVerifiedTitle.
  ///
  /// In en, this message translates to:
  /// **'CNIC-checked workers'**
  String get trustVerifiedTitle;

  /// No description provided for @trustVerifiedBody.
  ///
  /// In en, this message translates to:
  /// **'Workers are checked with their CNIC and approved by the KaamNow team before they can send offers.'**
  String get trustVerifiedBody;

  /// No description provided for @trustPriceTitle.
  ///
  /// In en, this message translates to:
  /// **'You choose the price'**
  String get trustPriceTitle;

  /// No description provided for @trustPriceBody.
  ///
  /// In en, this message translates to:
  /// **'Nearby workers send offers. Compare price, rating and arrival time, then pick the one that suits you.'**
  String get trustPriceBody;

  /// No description provided for @trustTrackTitle.
  ///
  /// In en, this message translates to:
  /// **'Live tracking and chat'**
  String get trustTrackTitle;

  /// No description provided for @trustTrackBody.
  ///
  /// In en, this message translates to:
  /// **'Follow your worker on the map, and chat or send voice messages until the job is done.'**
  String get trustTrackBody;

  /// No description provided for @faqTitle.
  ///
  /// In en, this message translates to:
  /// **'Frequently asked questions'**
  String get faqTitle;

  /// No description provided for @faqSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Quick answers about booking, payment and help.'**
  String get faqSubtitle;

  /// No description provided for @faqPayQ.
  ///
  /// In en, this message translates to:
  /// **'How do I pay?'**
  String get faqPayQ;

  /// No description provided for @faqPayA.
  ///
  /// In en, this message translates to:
  /// **'Pay your worker in cash when the job is done, or pay online with JazzCash or Easypaisa.'**
  String get faqPayA;

  /// No description provided for @faqJoinQ.
  ///
  /// In en, this message translates to:
  /// **'Is it free to join as a worker?'**
  String get faqJoinQ;

  /// No description provided for @faqJoinA.
  ///
  /// In en, this message translates to:
  /// **'Yes. Joining is free and there is no registration fee. KaamNow takes {percent}% of the worker\'s price on each completed job.'**
  String faqJoinA(String percent);

  /// No description provided for @faqCancelQ.
  ///
  /// In en, this message translates to:
  /// **'Can I cancel a booking?'**
  String get faqCancelQ;

  /// No description provided for @faqCancelA.
  ///
  /// In en, this message translates to:
  /// **'Yes, from the booking page. A late cancellation may carry a small fee.'**
  String get faqCancelA;

  /// No description provided for @faqHelpQ.
  ///
  /// In en, this message translates to:
  /// **'What if something goes wrong?'**
  String get faqHelpQ;

  /// No description provided for @faqHelpA.
  ///
  /// In en, this message translates to:
  /// **'Open Support chat or Report a problem from this page, and the KaamNow team will look into it.'**
  String get faqHelpA;

  /// No description provided for @ctaReadyTitle.
  ///
  /// In en, this message translates to:
  /// **'Ready to get the job done?'**
  String get ctaReadyTitle;

  /// No description provided for @ctaReadyBody.
  ///
  /// In en, this message translates to:
  /// **'Post your job now and get offers from verified workers near you.'**
  String get ctaReadyBody;

  /// No description provided for @ctaWorkerTitle.
  ///
  /// In en, this message translates to:
  /// **'Ready for your next job?'**
  String get ctaWorkerTitle;

  /// No description provided for @ctaWorkerBody.
  ///
  /// In en, this message translates to:
  /// **'Go online and send offers to customers near you.'**
  String get ctaWorkerBody;

  /// No description provided for @onlineNow.
  ///
  /// In en, this message translates to:
  /// **'KaamNow team online'**
  String get onlineNow;

  /// No description provided for @openIt.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get openIt;

  /// No description provided for @offerAnswerWithin.
  ///
  /// In en, this message translates to:
  /// **'Answer within {time}'**
  String offerAnswerWithin(Object time);

  /// No description provided for @offerCustomerHas.
  ///
  /// In en, this message translates to:
  /// **'Customer has {time} left to answer'**
  String offerCustomerHas(Object time);

  /// No description provided for @offerExpiredSendAgain.
  ///
  /// In en, this message translates to:
  /// **'The customer did not answer in time, so your offer disappeared. Send it again if you still want this job.'**
  String get offerExpiredSendAgain;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyPolicy;

  /// No description provided for @termsOfUse.
  ///
  /// In en, this message translates to:
  /// **'Terms of use'**
  String get termsOfUse;

  /// No description provided for @registerAgree.
  ///
  /// In en, this message translates to:
  /// **'By creating an account you confirm that you are 18 or older and agree to the terms of use and the privacy policy.'**
  String get registerAgree;

  /// No description provided for @workerFeeHint.
  ///
  /// In en, this message translates to:
  /// **'Joining is free: there is no registration fee. KaamNow takes {percent}% of your price on each completed job.'**
  String workerFeeHint(String percent);

  /// No description provided for @deleteMyAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete my account'**
  String get deleteMyAccount;

  /// No description provided for @deleteAccountIntro.
  ///
  /// In en, this message translates to:
  /// **'This closes your KaamNow account straight away and signs you out on every device. It cannot be undone.'**
  String get deleteAccountIntro;

  /// No description provided for @deleteAccountGoes.
  ///
  /// In en, this message translates to:
  /// **'What is deleted'**
  String get deleteAccountGoes;

  /// No description provided for @deleteGoes1.
  ///
  /// In en, this message translates to:
  /// **'Your phone number, email, photo and password'**
  String get deleteGoes1;

  /// No description provided for @deleteGoes2.
  ///
  /// In en, this message translates to:
  /// **'Saved addresses, emergency contacts, favourites and alerts'**
  String get deleteGoes2;

  /// No description provided for @deleteGoes3.
  ///
  /// In en, this message translates to:
  /// **'Job photos, voice notes, chats and the exact address on old jobs'**
  String get deleteGoes3;

  /// No description provided for @deleteGoes4.
  ///
  /// In en, this message translates to:
  /// **'Worker profile, work photos and packages. Any credit, membership or plan is lost'**
  String get deleteGoes4;

  /// No description provided for @deleteAccountStays.
  ///
  /// In en, this message translates to:
  /// **'What we keep'**
  String get deleteAccountStays;

  /// No description provided for @deleteStays1.
  ///
  /// In en, this message translates to:
  /// **'Booking and payment records with your name and, for workers, the CNIC number: 6 years. Only KaamNow staff can see them. Other people see “Deleted user”'**
  String get deleteStays1;

  /// No description provided for @deleteStays2.
  ///
  /// In en, this message translates to:
  /// **'Workers\' CNIC photos and certificates: 90 days, in case of a late complaint'**
  String get deleteStays2;

  /// No description provided for @deleteStays3.
  ///
  /// In en, this message translates to:
  /// **'Reviews, without your name. Closed complaints and SOS alerts: 6 years'**
  String get deleteStays3;

  /// No description provided for @deleteAccountLoginFirst.
  ///
  /// In en, this message translates to:
  /// **'To make sure it is you, log in first.'**
  String get deleteAccountLoginFirst;

  /// No description provided for @deleteAccountHelp.
  ///
  /// In en, this message translates to:
  /// **'Need help? Contact us: {email} or {phone}'**
  String deleteAccountHelp(String email, String phone);

  /// No description provided for @deleteAccountFinishFirst.
  ///
  /// In en, this message translates to:
  /// **'Please finish this first'**
  String get deleteAccountFinishFirst;

  /// No description provided for @deleteAccountPassword.
  ///
  /// In en, this message translates to:
  /// **'Enter your password to confirm'**
  String get deleteAccountPassword;

  /// No description provided for @deleteAccountConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get deleteAccountConfirmTitle;

  /// No description provided for @deleteAccountCannotUndo.
  ///
  /// In en, this message translates to:
  /// **'This cannot be undone.'**
  String get deleteAccountCannotUndo;

  /// No description provided for @deleteForever.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteForever;

  /// No description provided for @deleteAccountDone.
  ///
  /// In en, this message translates to:
  /// **'Your account is deleted'**
  String get deleteAccountDone;

  /// No description provided for @deleteAccountDoneHint.
  ///
  /// In en, this message translates to:
  /// **'Thank you for using KaamNow. You can sign up again any time with the same phone number.'**
  String get deleteAccountDoneHint;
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
      <String>['en', 'ur'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ur':
      return AppLocalizationsUr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
