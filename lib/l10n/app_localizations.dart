import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_tr.dart';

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
    Locale('tr'),
  ];

  /// No description provided for @commonContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get commonContinue;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// No description provided for @commonDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get commonDone;

  /// No description provided for @commonBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get commonBack;

  /// No description provided for @commonHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get commonHome;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get commonRetry;

  /// No description provided for @creditsGet.
  ///
  /// In en, this message translates to:
  /// **'Get Credits'**
  String get creditsGet;

  /// No description provided for @langTurkish.
  ///
  /// In en, this message translates to:
  /// **'Türkçe'**
  String get langTurkish;

  /// No description provided for @langEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get langEnglish;

  /// No description provided for @splashTagline.
  ///
  /// In en, this message translates to:
  /// **'Let your cup speak'**
  String get splashTagline;

  /// No description provided for @splashAuthError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t connect: {message}'**
  String splashAuthError(String message);

  /// No description provided for @splashConnError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t connect. Check your internet.'**
  String get splashConnError;

  /// No description provided for @onbWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome!'**
  String get onbWelcomeTitle;

  /// No description provided for @onbWelcomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Let your fortune teller greet you by name. What should we call you?'**
  String get onbWelcomeSubtitle;

  /// No description provided for @onbNameHint.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get onbNameHint;

  /// No description provided for @onbBirthdayOptional.
  ///
  /// In en, this message translates to:
  /// **'Your birth date (optional)'**
  String get onbBirthdayOptional;

  /// No description provided for @onbBirthdayTitle.
  ///
  /// In en, this message translates to:
  /// **'Your birth date'**
  String get onbBirthdayTitle;

  /// No description provided for @onbBirthdaySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Let your stars shape the reading. Leave it blank if you like.'**
  String get onbBirthdaySubtitle;

  /// No description provided for @onbBirthdayDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get onbBirthdayDay;

  /// No description provided for @onbBirthdayMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get onbBirthdayMonth;

  /// No description provided for @onbBirthdayYear.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get onbBirthdayYear;

  /// No description provided for @onbBirthdayClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get onbBirthdayClear;

  /// No description provided for @onbAboutTitle.
  ///
  /// In en, this message translates to:
  /// **'Let\'s get to know you'**
  String get onbAboutTitle;

  /// No description provided for @onbAboutSubtitle.
  ///
  /// In en, this message translates to:
  /// **'So your reading fits you. (Leave blank if you like)'**
  String get onbAboutSubtitle;

  /// No description provided for @onbRelationshipLabel.
  ///
  /// In en, this message translates to:
  /// **'Your relationship status'**
  String get onbRelationshipLabel;

  /// No description provided for @onbTopicsLabel.
  ///
  /// In en, this message translates to:
  /// **'What are you most curious about in your cup?'**
  String get onbTopicsLabel;

  /// No description provided for @onbConsentTitle.
  ///
  /// In en, this message translates to:
  /// **'One last thing'**
  String get onbConsentTitle;

  /// No description provided for @onbConsentSubtitle.
  ///
  /// In en, this message translates to:
  /// **'What to know before we open your cup:'**
  String get onbConsentSubtitle;

  /// No description provided for @onbConsentInfo1.
  ///
  /// In en, this message translates to:
  /// **'Falcım is for entertainment. Readings are not health, legal, or investment advice.'**
  String get onbConsentInfo1;

  /// No description provided for @onbConsentInfo2.
  ///
  /// In en, this message translates to:
  /// **'Your cup photos are used only to create your reading and are deleted within 30 days.'**
  String get onbConsentInfo2;

  /// No description provided for @onbConsentInfo3.
  ///
  /// In en, this message translates to:
  /// **'A gift credit is ready — your first reading is on us!'**
  String get onbConsentInfo3;

  /// No description provided for @onbConsentCheckbox.
  ///
  /// In en, this message translates to:
  /// **'I\'ve read and understood. Readings are for entertainment, and I consent to my personal data being processed for this purpose.'**
  String get onbConsentCheckbox;

  /// No description provided for @onbContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get onbContinue;

  /// No description provided for @onbCupReady.
  ///
  /// In en, this message translates to:
  /// **'My Cup Is Ready ☕'**
  String get onbCupReady;

  /// No description provided for @onbSaveError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save, please try again.'**
  String get onbSaveError;

  /// No description provided for @onbRelSingle.
  ///
  /// In en, this message translates to:
  /// **'Single'**
  String get onbRelSingle;

  /// No description provided for @onbRelRelationship.
  ///
  /// In en, this message translates to:
  /// **'In a relationship'**
  String get onbRelRelationship;

  /// No description provided for @onbRelMarried.
  ///
  /// In en, this message translates to:
  /// **'Married'**
  String get onbRelMarried;

  /// No description provided for @onbRelComplicated.
  ///
  /// In en, this message translates to:
  /// **'It\'s complicated 💫'**
  String get onbRelComplicated;

  /// No description provided for @topicLove.
  ///
  /// In en, this message translates to:
  /// **'❤️ Love'**
  String get topicLove;

  /// No description provided for @topicCareer.
  ///
  /// In en, this message translates to:
  /// **'💼 Career'**
  String get topicCareer;

  /// No description provided for @topicMoney.
  ///
  /// In en, this message translates to:
  /// **'🪙 Money & Luck'**
  String get topicMoney;

  /// No description provided for @topicWellbeing.
  ///
  /// In en, this message translates to:
  /// **'🌿 Wellbeing'**
  String get topicWellbeing;

  /// No description provided for @topicTravel.
  ///
  /// In en, this message translates to:
  /// **'✈️ Travel'**
  String get topicTravel;

  /// No description provided for @topicFamily.
  ///
  /// In en, this message translates to:
  /// **'🏠 Family'**
  String get topicFamily;

  /// No description provided for @homeGreeting.
  ///
  /// In en, this message translates to:
  /// **'Hello 👋'**
  String get homeGreeting;

  /// No description provided for @homeGreetingNamed.
  ///
  /// In en, this message translates to:
  /// **'Hello, {name} 👋'**
  String homeGreetingNamed(String name);

  /// No description provided for @homeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'What\'s in your cup today?'**
  String get homeSubtitle;

  /// No description provided for @homeChooseFalci.
  ///
  /// In en, this message translates to:
  /// **'Choose Your Fortune Teller'**
  String get homeChooseFalci;

  /// No description provided for @homeFalcilarError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load fortune tellers'**
  String get homeFalcilarError;

  /// No description provided for @homeReadMyCup.
  ///
  /// In en, this message translates to:
  /// **'Read My Cup'**
  String get homeReadMyCup;

  /// No description provided for @homeRecentReadings.
  ///
  /// In en, this message translates to:
  /// **'Your Recent Readings'**
  String get homeRecentReadings;

  /// No description provided for @statusReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get statusReady;

  /// No description provided for @statusPreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing...'**
  String get statusPreparing;

  /// No description provided for @statusCupUnreadable.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read the cup'**
  String get statusCupUnreadable;

  /// No description provided for @statusError.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get statusError;

  /// No description provided for @capTitle.
  ///
  /// In en, this message translates to:
  /// **'Show Your Cup'**
  String get capTitle;

  /// No description provided for @capPrepareTitle.
  ///
  /// In en, this message translates to:
  /// **'Prepare your cup ✨'**
  String get capPrepareTitle;

  /// No description provided for @capStep1.
  ///
  /// In en, this message translates to:
  /// **'Finish your coffee and turn the cup upside down on the saucer.'**
  String get capStep1;

  /// No description provided for @capStep2.
  ///
  /// In en, this message translates to:
  /// **'Wait a few minutes for it to cool so the grounds form patterns.'**
  String get capStep2;

  /// No description provided for @capStep3.
  ///
  /// In en, this message translates to:
  /// **'Open the cup and take clear photos in good light.'**
  String get capStep3;

  /// No description provided for @capSlot1Title.
  ///
  /// In en, this message translates to:
  /// **'Inside the cup'**
  String get capSlot1Title;

  /// No description provided for @capSlot1Hint.
  ///
  /// In en, this message translates to:
  /// **'The angle where the grounds show'**
  String get capSlot1Hint;

  /// No description provided for @capSlot2Title.
  ///
  /// In en, this message translates to:
  /// **'Cup from the side'**
  String get capSlot2Title;

  /// No description provided for @capSlot2Hint.
  ///
  /// In en, this message translates to:
  /// **'For the patterns on the rim'**
  String get capSlot2Hint;

  /// No description provided for @capSlot3Title.
  ///
  /// In en, this message translates to:
  /// **'Saucer'**
  String get capSlot3Title;

  /// No description provided for @capSlot3Hint.
  ///
  /// In en, this message translates to:
  /// **'Grounds stuck to the saucer'**
  String get capSlot3Hint;

  /// No description provided for @capTakePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get capTakePhoto;

  /// No description provided for @capChooseGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get capChooseGallery;

  /// No description provided for @capPhotoError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t get the photo. Check camera permission.'**
  String get capPhotoError;

  /// No description provided for @capSubmitError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send, please try again.'**
  String get capSubmitError;

  /// No description provided for @capChooseType.
  ///
  /// In en, this message translates to:
  /// **'Choose reading type'**
  String get capChooseType;

  /// No description provided for @capStandardTitle.
  ///
  /// In en, this message translates to:
  /// **'Standard Reading'**
  String get capStandardTitle;

  /// No description provided for @capStandardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Written & short · 1 question'**
  String get capStandardSubtitle;

  /// No description provided for @capBadgeFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get capBadgeFree;

  /// No description provided for @capDailyUsedHint.
  ///
  /// In en, this message translates to:
  /// **'Today\'s free reading is used'**
  String get capDailyUsedHint;

  /// No description provided for @capPremiumTitle.
  ///
  /// In en, this message translates to:
  /// **'Premium Reading'**
  String get capPremiumTitle;

  /// No description provided for @capPremiumSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Voiced narration · 3 questions · extend with credits'**
  String get capPremiumSubtitle;

  /// No description provided for @capBadge1Credit.
  ///
  /// In en, this message translates to:
  /// **'1 credit'**
  String get capBadge1Credit;

  /// No description provided for @capNoCreditHint.
  ///
  /// In en, this message translates to:
  /// **'No credit for premium. You can get credits after you send.'**
  String get capNoCreditHint;

  /// No description provided for @capSendPremium.
  ///
  /// In en, this message translates to:
  /// **'Send My Premium Reading 🔮'**
  String get capSendPremium;

  /// No description provided for @capSendStandard.
  ///
  /// In en, this message translates to:
  /// **'Send My Standard Reading 📜'**
  String get capSendStandard;

  /// No description provided for @capRequiredPhoto.
  ///
  /// In en, this message translates to:
  /// **'A photo of the inside of the cup is required.'**
  String get capRequiredPhoto;

  /// No description provided for @readingTitle.
  ///
  /// In en, this message translates to:
  /// **'Your Reading'**
  String get readingTitle;

  /// No description provided for @readingErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get readingErrorTitle;

  /// No description provided for @readingErrorMsg.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t reach your reading. Try again?'**
  String get readingErrorMsg;

  /// No description provided for @readingNotFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Reading not found'**
  String get readingNotFoundTitle;

  /// No description provided for @readingNotFoundMsg.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t reach this reading.'**
  String get readingNotFoundMsg;

  /// No description provided for @readingRejectedTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read the cup'**
  String get readingRejectedTitle;

  /// No description provided for @readingRejectedMsg.
  ///
  /// In en, this message translates to:
  /// **'I couldn\'t see a coffee cup in the photo. Your credit has been refunded.'**
  String get readingRejectedMsg;

  /// No description provided for @readingRefunded.
  ///
  /// In en, this message translates to:
  /// **'Your reading credit was refunded.'**
  String get readingRefunded;

  /// No description provided for @readingNewPhoto.
  ///
  /// In en, this message translates to:
  /// **'Take a New Photo'**
  String get readingNewPhoto;

  /// No description provided for @readingNoCreditTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'re out of credits'**
  String get readingNoCreditTitle;

  /// No description provided for @readingNoCreditMsg.
  ///
  /// In en, this message translates to:
  /// **'Check out the credit packs for a premium reading.'**
  String get readingNoCreditMsg;

  /// No description provided for @readingDailyUsedTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'ve used today\'s free reading'**
  String get readingDailyUsedTitle;

  /// No description provided for @readingDailyUsedMsg.
  ///
  /// In en, this message translates to:
  /// **'A new standard reading awaits you tomorrow. Today, if you like, you can get a Premium reading (voiced, 3 questions).'**
  String get readingDailyUsedMsg;

  /// No description provided for @readingGetPremium.
  ///
  /// In en, this message translates to:
  /// **'Get a Premium Reading'**
  String get readingGetPremium;

  /// No description provided for @readingFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Your fortune teller couldn\'t focus on the cup'**
  String get readingFailedTitle;

  /// No description provided for @readingFailedMsg.
  ///
  /// In en, this message translates to:
  /// **'A technical issue occurred. Your credit was refunded; please try again shortly.'**
  String get readingFailedMsg;

  /// No description provided for @readingYourFalci.
  ///
  /// In en, this message translates to:
  /// **'Your fortune teller'**
  String get readingYourFalci;

  /// No description provided for @readingLookingAtCup.
  ///
  /// In en, this message translates to:
  /// **'{name} is reading your cup'**
  String readingLookingAtCup(String name);

  /// No description provided for @readingTooLong.
  ///
  /// In en, this message translates to:
  /// **'This is taking longer than usual. You can wait, or come back later from \"Your Recent Readings\" — your reading will be here when it\'s ready.'**
  String get readingTooLong;

  /// No description provided for @ritualPhrase1.
  ///
  /// In en, this message translates to:
  /// **'She takes your cup in her hands...'**
  String get ritualPhrase1;

  /// No description provided for @ritualPhrase2.
  ///
  /// In en, this message translates to:
  /// **'The grounds slowly begin to speak...'**
  String get ritualPhrase2;

  /// No description provided for @ritualPhrase3.
  ///
  /// In en, this message translates to:
  /// **'She turns the cup, studying the patterns...'**
  String get ritualPhrase3;

  /// No description provided for @ritualPhrase4.
  ///
  /// In en, this message translates to:
  /// **'Symbols start to appear...'**
  String get ritualPhrase4;

  /// No description provided for @ritualPhrase5.
  ///
  /// In en, this message translates to:
  /// **'She reads the fortune clinging to the saucer...'**
  String get ritualPhrase5;

  /// No description provided for @ritualPhrase6.
  ///
  /// In en, this message translates to:
  /// **'One last look at the bottom...'**
  String get ritualPhrase6;

  /// No description provided for @playerStarting.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" is starting to speak...'**
  String playerStarting(String name);

  /// No description provided for @playerVoiceMuted.
  ///
  /// In en, this message translates to:
  /// **'🔇 Your fortune teller\'s voice is quiet today — read your reading below:'**
  String get playerVoiceMuted;

  /// No description provided for @playerAskQuestion.
  ///
  /// In en, this message translates to:
  /// **'Ask Your Fortune Teller'**
  String get playerAskQuestion;

  /// No description provided for @playerSummary.
  ///
  /// In en, this message translates to:
  /// **'Your Reading Summary'**
  String get playerSummary;

  /// No description provided for @playerSymbolsTitle.
  ///
  /// In en, this message translates to:
  /// **'What Appears in Your Cup'**
  String get playerSymbolsTitle;

  /// No description provided for @playerDailyGift.
  ///
  /// In en, this message translates to:
  /// **'Reading of the day 🎁'**
  String get playerDailyGift;

  /// No description provided for @playerSpeaking.
  ///
  /// In en, this message translates to:
  /// **'speaking'**
  String get playerSpeaking;

  /// No description provided for @playerVoiced.
  ///
  /// In en, this message translates to:
  /// **'voiced'**
  String get playerVoiced;

  /// No description provided for @playerPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get playerPlay;

  /// No description provided for @playerPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get playerPause;

  /// No description provided for @sectionGeneral.
  ///
  /// In en, this message translates to:
  /// **'General Outlook'**
  String get sectionGeneral;

  /// No description provided for @sectionLove.
  ///
  /// In en, this message translates to:
  /// **'Love'**
  String get sectionLove;

  /// No description provided for @sectionCareerMoney.
  ///
  /// In en, this message translates to:
  /// **'Career & Money'**
  String get sectionCareerMoney;

  /// No description provided for @sectionNearFuture.
  ///
  /// In en, this message translates to:
  /// **'Near Future'**
  String get sectionNearFuture;

  /// No description provided for @upsellTitle.
  ///
  /// In en, this message translates to:
  /// **'Premium reading'**
  String get upsellTitle;

  /// No description provided for @upsellBody.
  ///
  /// In en, this message translates to:
  /// **'Let your fortune teller narrate this reading aloud and ask three questions — extend it further with credits if you like. The voiced experience is in Premium readings.'**
  String get upsellBody;

  /// No description provided for @upsellButton.
  ///
  /// In en, this message translates to:
  /// **'Get a Premium Reading · 1 credit'**
  String get upsellButton;

  /// No description provided for @qTitle.
  ///
  /// In en, this message translates to:
  /// **'Ask Your Fortune Teller'**
  String get qTitle;

  /// No description provided for @qRemaining.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{You have 1 question left for this reading} other{You have {count} questions left for this reading}}'**
  String qRemaining(int count);

  /// No description provided for @qEachExtraCredit.
  ///
  /// In en, this message translates to:
  /// **'Each extra question costs a credit'**
  String get qEachExtraCredit;

  /// No description provided for @qExtraInPremium.
  ///
  /// In en, this message translates to:
  /// **'Extra questions are in Premium readings'**
  String get qExtraInPremium;

  /// No description provided for @qEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the mic and ask your question out loud:\n\"What\'s ahead for my love life?\"\n\"Will that job work out?\"'**
  String get qEmptyHint;

  /// No description provided for @qThinking.
  ///
  /// In en, this message translates to:
  /// **'Your fortune teller is thinking...'**
  String get qThinking;

  /// No description provided for @qListening.
  ///
  /// In en, this message translates to:
  /// **'Listening... tap when you\'re done'**
  String get qListening;

  /// No description provided for @qTapToAsk.
  ///
  /// In en, this message translates to:
  /// **'Tap and ask'**
  String get qTapToAsk;

  /// No description provided for @qMicPermission.
  ///
  /// In en, this message translates to:
  /// **'Microphone permission is required. You can allow it in Settings.'**
  String get qMicPermission;

  /// No description provided for @qErrPremiumRequired.
  ///
  /// In en, this message translates to:
  /// **'A standard reading includes 1 question. For voiced answers and 3 questions, get a Premium reading.'**
  String get qErrPremiumRequired;

  /// No description provided for @qErrNoCredit.
  ///
  /// In en, this message translates to:
  /// **'You don\'t have credits for an extra question. Check out the credit packs.'**
  String get qErrNoCredit;

  /// No description provided for @qErrCouldntResolve.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t work that out — try again?'**
  String get qErrCouldntResolve;

  /// No description provided for @qErrSomething.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong — try again?'**
  String get qErrSomething;

  /// No description provided for @payTitle.
  ///
  /// In en, this message translates to:
  /// **'Get Credits'**
  String get payTitle;

  /// No description provided for @payRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get payRestore;

  /// No description provided for @payCurrentCredits.
  ///
  /// In en, this message translates to:
  /// **'Your current credits'**
  String get payCurrentCredits;

  /// No description provided for @payInfoLine.
  ///
  /// In en, this message translates to:
  /// **'1 credit = 1 voice reading · 3 questions included. Your written reading is free every day.'**
  String get payInfoLine;

  /// No description provided for @payWatchAd.
  ///
  /// In en, this message translates to:
  /// **'Watch an ad, earn +1 written reading'**
  String get payWatchAd;

  /// No description provided for @payTwicePerDay.
  ///
  /// In en, this message translates to:
  /// **'Up to twice a day · voice readings need credits'**
  String get payTwicePerDay;

  /// No description provided for @payPacks.
  ///
  /// In en, this message translates to:
  /// **'Credit Packs'**
  String get payPacks;

  /// No description provided for @payComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Purchases will be available soon. For now, you can earn credits by watching ads and with your daily free reading.'**
  String get payComingSoon;

  /// No description provided for @payMostPopular.
  ///
  /// In en, this message translates to:
  /// **'Most popular'**
  String get payMostPopular;

  /// No description provided for @payPurchaseSuccess.
  ///
  /// In en, this message translates to:
  /// **'Purchase successful! Your credits will be added shortly.'**
  String get payPurchaseSuccess;

  /// No description provided for @payPurchaseError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t complete the purchase — try again?'**
  String get payPurchaseError;

  /// No description provided for @payAdNotReady.
  ///
  /// In en, this message translates to:
  /// **'The ad isn\'t ready yet — try again shortly.'**
  String get payAdNotReady;

  /// No description provided for @payAdThanks.
  ///
  /// In en, this message translates to:
  /// **'Thanks! Your extra written reading will be added shortly.'**
  String get payAdThanks;

  /// No description provided for @payBonusFal.
  ///
  /// In en, this message translates to:
  /// **'+{count} extra written readings'**
  String payBonusFal(int count);

  /// No description provided for @payPerCredit.
  ///
  /// In en, this message translates to:
  /// **'{price} per credit'**
  String payPerCredit(String price);

  /// No description provided for @paySubPerWeek.
  ///
  /// In en, this message translates to:
  /// **'{price} / week'**
  String paySubPerWeek(String price);

  /// No description provided for @payTrialDays.
  ///
  /// In en, this message translates to:
  /// **'{count} days free'**
  String payTrialDays(int count);

  /// No description provided for @payTrialWeeks.
  ///
  /// In en, this message translates to:
  /// **'{count} weeks free'**
  String payTrialWeeks(int count);

  /// No description provided for @payTrialMonths.
  ///
  /// In en, this message translates to:
  /// **'{count} months free'**
  String payTrialMonths(int count);

  /// No description provided for @payTrialGeneric.
  ///
  /// In en, this message translates to:
  /// **'Free trial'**
  String get payTrialGeneric;

  /// No description provided for @payAutoRenewNotice.
  ///
  /// In en, this message translates to:
  /// **'Subscriptions renew automatically. You\'ll be charged when you confirm the purchase, and again at the same price within 24 hours before each period ends. You can cancel any time in your device\'s account settings.'**
  String get payAutoRenewNotice;

  /// No description provided for @payTerms.
  ///
  /// In en, this message translates to:
  /// **'Terms of Use'**
  String get payTerms;

  /// No description provided for @payPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get payPrivacy;

  /// No description provided for @payRestoreLong.
  ///
  /// In en, this message translates to:
  /// **'Restore Purchases'**
  String get payRestoreLong;

  /// No description provided for @payRestoreDone.
  ///
  /// In en, this message translates to:
  /// **'Your subscription has been restored.'**
  String get payRestoreDone;

  /// No description provided for @payRestoreNone.
  ///
  /// In en, this message translates to:
  /// **'No active subscription found to restore.'**
  String get payRestoreNone;

  /// No description provided for @payRestoreError.
  ///
  /// In en, this message translates to:
  /// **'Restore didn\'t complete — want to try again?'**
  String get payRestoreError;

  /// No description provided for @payPackTitle.
  ///
  /// In en, this message translates to:
  /// **'{count} Readings'**
  String payPackTitle(int count);

  /// No description provided for @payPackDiscount.
  ///
  /// In en, this message translates to:
  /// **'{percent}% off'**
  String payPackDiscount(int percent);

  /// No description provided for @paySubsTitle.
  ///
  /// In en, this message translates to:
  /// **'Falcım Premium'**
  String get paySubsTitle;

  /// No description provided for @paySubsInfo.
  ///
  /// In en, this message translates to:
  /// **'Credits top up automatically every period and ads disappear — better value than one-off packs.'**
  String get paySubsInfo;

  /// No description provided for @paySubCreditsWeek.
  ///
  /// In en, this message translates to:
  /// **'{count} credits / week'**
  String paySubCreditsWeek(int count);

  /// No description provided for @paySubCreditsMonth.
  ///
  /// In en, this message translates to:
  /// **'{count} credits / month'**
  String paySubCreditsMonth(int count);

  /// No description provided for @paySubBestValue.
  ///
  /// In en, this message translates to:
  /// **'Best value'**
  String get paySubBestValue;

  /// No description provided for @payPremiumActive.
  ///
  /// In en, this message translates to:
  /// **'You\'re a Premium member ✨'**
  String get payPremiumActive;

  /// No description provided for @payPremiumPerk.
  ///
  /// In en, this message translates to:
  /// **'Your subscription is active — credits top up automatically each period.'**
  String get payPremiumPerk;

  /// No description provided for @profTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profTitle;

  /// No description provided for @profCredits.
  ///
  /// In en, this message translates to:
  /// **'Credits: {count}'**
  String profCredits(int count);

  /// No description provided for @profHistory.
  ///
  /// In en, this message translates to:
  /// **'Your Past Readings'**
  String get profHistory;

  /// No description provided for @profEditName.
  ///
  /// In en, this message translates to:
  /// **'Change your name'**
  String get profEditName;

  /// No description provided for @profDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get profDeleteTitle;

  /// No description provided for @profDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'All your readings, photos, and credits will be PERMANENTLY deleted. This cannot be undone.'**
  String get profDeleteBody;

  /// No description provided for @profDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Yes, delete'**
  String get profDeleteConfirm;

  /// No description provided for @profDeleteError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete, please try again.'**
  String get profDeleteError;

  /// No description provided for @profDeleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete My Account'**
  String get profDeleteAccount;

  /// No description provided for @profPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy & Data'**
  String get profPrivacy;

  /// No description provided for @profPrivacyBody.
  ///
  /// In en, this message translates to:
  /// **'Your cup photos are processed only to create your reading and are deleted from our systems within 30 days. Your profile details (name, birth date, relationship status) are used to personalize your reading; they are not shared with third parties for marketing. To generate readings, your photos and profile context are sent to our AI service providers.\n\nYou can use the app without identifying yourself. If you choose to protect your account (Apple, Google, or email), your address is stored only to recognize your account and restore it on a new device; it is not used for marketing and is not shared with third parties.\n\nWhen you delete your account, all of your data is permanently deleted.\n\nThe full text will be added before release.'**
  String get profPrivacyBody;

  /// No description provided for @profEntertainment.
  ///
  /// In en, this message translates to:
  /// **'For Entertainment'**
  String get profEntertainment;

  /// No description provided for @profEntertainmentBody.
  ///
  /// In en, this message translates to:
  /// **'All readings in Falcım are generated by AI for entertainment. The content is not professional advice on health, legal, financial, or any other matters, and should not be the basis for real-life decisions.'**
  String get profEntertainmentBody;

  /// No description provided for @profLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get profLanguage;

  /// No description provided for @profChooseLanguage.
  ///
  /// In en, this message translates to:
  /// **'Choose language'**
  String get profChooseLanguage;

  /// No description provided for @histLoadError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load readings'**
  String get histLoadError;

  /// No description provided for @histEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No readings yet'**
  String get histEmptyTitle;

  /// No description provided for @histEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Send your first cup — your fortune teller is waiting.'**
  String get histEmptySubtitle;

  /// No description provided for @homeCoffeeTitle.
  ///
  /// In en, this message translates to:
  /// **'Coffee Reading'**
  String get homeCoffeeTitle;

  /// No description provided for @homeCoffeeSub.
  ///
  /// In en, this message translates to:
  /// **'The signs in your cup'**
  String get homeCoffeeSub;

  /// No description provided for @homeTarotTitle.
  ///
  /// In en, this message translates to:
  /// **'Tarot Reading'**
  String get homeTarotTitle;

  /// No description provided for @homeTarotSub.
  ///
  /// In en, this message translates to:
  /// **'Guidance of the cards'**
  String get homeTarotSub;

  /// No description provided for @tarotIntroTitle.
  ///
  /// In en, this message translates to:
  /// **'Tarot Reading'**
  String get tarotIntroTitle;

  /// No description provided for @tarotFalciWillRead.
  ///
  /// In en, this message translates to:
  /// **'will lay the cards for you'**
  String get tarotFalciWillRead;

  /// No description provided for @tarotChooseSpread.
  ///
  /// In en, this message translates to:
  /// **'Choose your spread'**
  String get tarotChooseSpread;

  /// No description provided for @tarotSpreadSingle.
  ///
  /// In en, this message translates to:
  /// **'Card of the Day'**
  String get tarotSpreadSingle;

  /// No description provided for @tarotSpreadSingleSub.
  ///
  /// In en, this message translates to:
  /// **'One card · today\'s message'**
  String get tarotSpreadSingleSub;

  /// No description provided for @tarotSpreadThree.
  ///
  /// In en, this message translates to:
  /// **'Three Cards'**
  String get tarotSpreadThree;

  /// No description provided for @tarotSpreadThreeSub.
  ///
  /// In en, this message translates to:
  /// **'Past · Present · Future'**
  String get tarotSpreadThreeSub;

  /// No description provided for @tarotSpreadLove.
  ///
  /// In en, this message translates to:
  /// **'Love Spread'**
  String get tarotSpreadLove;

  /// No description provided for @tarotSpreadLoveSub.
  ///
  /// In en, this message translates to:
  /// **'You · Your partner · The relationship'**
  String get tarotSpreadLoveSub;

  /// No description provided for @tarotIntentionLabel.
  ///
  /// In en, this message translates to:
  /// **'Your intention (optional)'**
  String get tarotIntentionLabel;

  /// No description provided for @tarotIntentionHint.
  ///
  /// In en, this message translates to:
  /// **'Write the question or the topic you want to focus on...'**
  String get tarotIntentionHint;

  /// No description provided for @tarotCardCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 card} other{{count} cards}}'**
  String tarotCardCount(int count);

  /// No description provided for @tarotStartDraw.
  ///
  /// In en, this message translates to:
  /// **'Shuffle the Cards'**
  String get tarotStartDraw;

  /// No description provided for @tarotDrawTitle.
  ///
  /// In en, this message translates to:
  /// **'Pick Your Cards'**
  String get tarotDrawTitle;

  /// No description provided for @tarotDrawInstruction.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Hold your intention and pick your card} other{Hold your intention and pick {count} cards}}'**
  String tarotDrawInstruction(int count);

  /// No description provided for @tarotDrawDone.
  ///
  /// In en, this message translates to:
  /// **'Your cards are ready'**
  String get tarotDrawDone;

  /// No description provided for @tarotDrawProgress.
  ///
  /// In en, this message translates to:
  /// **'{picked}/{total} chosen'**
  String tarotDrawProgress(int picked, int total);

  /// No description provided for @tarotTapToPick.
  ///
  /// In en, this message translates to:
  /// **'Tap the cards to choose'**
  String get tarotTapToPick;

  /// No description provided for @tarotReveal.
  ///
  /// In en, this message translates to:
  /// **'Let the Reader Read the Cards'**
  String get tarotReveal;

  /// No description provided for @tarotReadingCards.
  ///
  /// In en, this message translates to:
  /// **'{name} is laying your cards'**
  String tarotReadingCards(String name);

  /// No description provided for @tarotRitual1.
  ///
  /// In en, this message translates to:
  /// **'The cards are shuffled with your intention...'**
  String get tarotRitual1;

  /// No description provided for @tarotRitual2.
  ///
  /// In en, this message translates to:
  /// **'Each card settles into its place...'**
  String get tarotRitual2;

  /// No description provided for @tarotRitual3.
  ///
  /// In en, this message translates to:
  /// **'The symbols begin to speak to one another...'**
  String get tarotRitual3;

  /// No description provided for @tarotRitual4.
  ///
  /// In en, this message translates to:
  /// **'The story of your spread takes shape...'**
  String get tarotRitual4;

  /// No description provided for @tarotNewSpread.
  ///
  /// In en, this message translates to:
  /// **'Draw a New Spread'**
  String get tarotNewSpread;

  /// No description provided for @tarotSynthesis.
  ///
  /// In en, this message translates to:
  /// **'Synthesis'**
  String get tarotSynthesis;

  /// No description provided for @tarotAdvice.
  ///
  /// In en, this message translates to:
  /// **'Advice'**
  String get tarotAdvice;

  /// No description provided for @tarotCardMeanings.
  ///
  /// In en, this message translates to:
  /// **'Your Cards'**
  String get tarotCardMeanings;

  /// No description provided for @tarotReversed.
  ///
  /// In en, this message translates to:
  /// **'Reversed'**
  String get tarotReversed;

  /// No description provided for @tarotUpright.
  ///
  /// In en, this message translates to:
  /// **'Upright'**
  String get tarotUpright;

  /// No description provided for @tarotReversedShort.
  ///
  /// In en, this message translates to:
  /// **'Rev'**
  String get tarotReversedShort;

  /// No description provided for @tarotPosDay.
  ///
  /// In en, this message translates to:
  /// **'Card of the Day'**
  String get tarotPosDay;

  /// No description provided for @tarotPosPast.
  ///
  /// In en, this message translates to:
  /// **'Past'**
  String get tarotPosPast;

  /// No description provided for @tarotPosPresent.
  ///
  /// In en, this message translates to:
  /// **'Present'**
  String get tarotPosPresent;

  /// No description provided for @tarotPosFuture.
  ///
  /// In en, this message translates to:
  /// **'Future'**
  String get tarotPosFuture;

  /// No description provided for @tarotPosYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get tarotPosYou;

  /// No description provided for @tarotPosPartner.
  ///
  /// In en, this message translates to:
  /// **'Your partner'**
  String get tarotPosPartner;

  /// No description provided for @tarotPosRelationship.
  ///
  /// In en, this message translates to:
  /// **'The relationship'**
  String get tarotPosRelationship;

  /// No description provided for @acctTitle.
  ///
  /// In en, this message translates to:
  /// **'Protect Your Account'**
  String get acctTitle;

  /// No description provided for @acctSignInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get acctSignInTitle;

  /// No description provided for @acctProtectHeadline.
  ///
  /// In en, this message translates to:
  /// **'Your readings and credits live on this phone only'**
  String get acctProtectHeadline;

  /// No description provided for @acctProtectBody.
  ///
  /// In en, this message translates to:
  /// **'Protect your account and your credits and reading history follow you when you change phones or reinstall the app. No password — one tap is enough.'**
  String get acctProtectBody;

  /// No description provided for @acctSignInHeadline.
  ///
  /// In en, this message translates to:
  /// **'Back to your account'**
  String get acctSignInHeadline;

  /// No description provided for @acctSignInBody.
  ///
  /// In en, this message translates to:
  /// **'Sign in to the account you protected earlier and get your credits and readings back.'**
  String get acctSignInBody;

  /// No description provided for @acctContinueApple.
  ///
  /// In en, this message translates to:
  /// **'Continue with Apple'**
  String get acctContinueApple;

  /// No description provided for @acctContinueGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get acctContinueGoogle;

  /// No description provided for @acctContinueEmail.
  ///
  /// In en, this message translates to:
  /// **'Continue with email'**
  String get acctContinueEmail;

  /// No description provided for @acctEmailHint.
  ///
  /// In en, this message translates to:
  /// **'Your email address'**
  String get acctEmailHint;

  /// No description provided for @acctEmailPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'you@example.com'**
  String get acctEmailPlaceholder;

  /// No description provided for @acctSendCode.
  ///
  /// In en, this message translates to:
  /// **'Send Code'**
  String get acctSendCode;

  /// No description provided for @acctCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the code'**
  String get acctCodeTitle;

  /// No description provided for @acctCodeSent.
  ///
  /// In en, this message translates to:
  /// **'We sent a 6-digit code to {email}.'**
  String acctCodeSent(String email);

  /// No description provided for @acctCodeHint.
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get acctCodeHint;

  /// No description provided for @acctCodeSecond.
  ///
  /// In en, this message translates to:
  /// **'Almost there: enter the code sent to {email} as well to finish the change.'**
  String acctCodeSecond(String email);

  /// No description provided for @acctVerify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get acctVerify;

  /// No description provided for @acctResend.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get acctResend;

  /// No description provided for @acctResendIn.
  ///
  /// In en, this message translates to:
  /// **'Resend code ({seconds}s)'**
  String acctResendIn(int seconds);

  /// No description provided for @acctChangeEmail.
  ///
  /// In en, this message translates to:
  /// **'Change address'**
  String get acctChangeEmail;

  /// No description provided for @acctHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'I already have an account'**
  String get acctHaveAccount;

  /// No description provided for @acctProtectInstead.
  ///
  /// In en, this message translates to:
  /// **'I\'ll protect a new account'**
  String get acctProtectInstead;

  /// No description provided for @acctProtectSuccess.
  ///
  /// In en, this message translates to:
  /// **'Your account is protected — your readings are yours now.'**
  String get acctProtectSuccess;

  /// No description provided for @acctSignInSuccess.
  ///
  /// In en, this message translates to:
  /// **'Welcome back! You\'re in your account.'**
  String get acctSignInSuccess;

  /// No description provided for @acctErrIdentityTaken.
  ///
  /// In en, this message translates to:
  /// **'This account already exists. Sign in to continue.'**
  String get acctErrIdentityTaken;

  /// No description provided for @acctErrNoAccount.
  ///
  /// In en, this message translates to:
  /// **'No account is registered with this address. Protect your account first.'**
  String get acctErrNoAccount;

  /// No description provided for @acctErrNoProviderAccount.
  ///
  /// In en, this message translates to:
  /// **'No Falcım account was created with this login. Switch below to protect a new account.'**
  String get acctErrNoProviderAccount;

  /// No description provided for @acctErrInvalidCode.
  ///
  /// In en, this message translates to:
  /// **'The code is wrong or has expired.'**
  String get acctErrInvalidCode;

  /// No description provided for @acctErrRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again in a few minutes.'**
  String get acctErrRateLimited;

  /// No description provided for @acctErrEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get acctErrEmailInvalid;

  /// No description provided for @acctErrGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong, please try again.'**
  String get acctErrGeneric;

  /// No description provided for @acctSwitchWarnTitle.
  ///
  /// In en, this message translates to:
  /// **'This device\'s account will be lost'**
  String get acctSwitchWarnTitle;

  /// No description provided for @acctSwitchWarnBody.
  ///
  /// In en, this message translates to:
  /// **'The unprotected account on this phone has {credits} credits and {fortunes} readings. If you sign in to another account, you will never reach them again.'**
  String acctSwitchWarnBody(int credits, int fortunes);

  /// No description provided for @acctSwitchWarnConfirm.
  ///
  /// In en, this message translates to:
  /// **'Sign in anyway'**
  String get acctSwitchWarnConfirm;

  /// No description provided for @acctCardProtectTitle.
  ///
  /// In en, this message translates to:
  /// **'Protect Your Account'**
  String get acctCardProtectTitle;

  /// No description provided for @acctCardProtectSub.
  ///
  /// In en, this message translates to:
  /// **'Your credits and readings live on this phone only'**
  String get acctCardProtectSub;

  /// No description provided for @acctCardProtectedTitle.
  ///
  /// In en, this message translates to:
  /// **'Your account is protected'**
  String get acctCardProtectedTitle;

  /// No description provided for @acctCardProtectedSub.
  ///
  /// In en, this message translates to:
  /// **'Your readings and credits are safe'**
  String get acctCardProtectedSub;

  /// No description provided for @acctSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get acctSignOut;

  /// No description provided for @acctSignOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get acctSignOutTitle;

  /// No description provided for @acctSignOutBody.
  ///
  /// In en, this message translates to:
  /// **'Your account is protected; you can sign back in with the same method any time.'**
  String get acctSignOutBody;

  /// No description provided for @acctAfterPurchaseTitle.
  ///
  /// In en, this message translates to:
  /// **'Shall we protect your credits?'**
  String get acctAfterPurchaseTitle;

  /// No description provided for @acctAfterPurchaseBody.
  ///
  /// In en, this message translates to:
  /// **'The credits you just bought live only on this phone. Protect your account and they follow you to a new phone.'**
  String get acctAfterPurchaseBody;

  /// No description provided for @acctLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get acctLater;

  /// No description provided for @acctProviderApple.
  ///
  /// In en, this message translates to:
  /// **'Apple'**
  String get acctProviderApple;

  /// No description provided for @acctProviderGoogle.
  ///
  /// In en, this message translates to:
  /// **'Google'**
  String get acctProviderGoogle;

  /// No description provided for @acctProviderEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get acctProviderEmail;

  /// No description provided for @acctManageTitle.
  ///
  /// In en, this message translates to:
  /// **'Your sign-in methods'**
  String get acctManageTitle;

  /// No description provided for @acctManageHeadline.
  ///
  /// In en, this message translates to:
  /// **'How you sign in'**
  String get acctManageHeadline;

  /// No description provided for @acctManageBody.
  ///
  /// In en, this message translates to:
  /// **'Link more than one method and you can still get in if you ever lose one.'**
  String get acctManageBody;

  /// No description provided for @acctManageOnlyMethod.
  ///
  /// In en, this message translates to:
  /// **'Your only sign-in method'**
  String get acctManageOnlyMethod;

  /// No description provided for @acctManageAdd.
  ///
  /// In en, this message translates to:
  /// **'Add another method'**
  String get acctManageAdd;

  /// No description provided for @acctManageSuccess.
  ///
  /// In en, this message translates to:
  /// **'Sign-in method added.'**
  String get acctManageSuccess;

  /// No description provided for @acctAddEmail.
  ///
  /// In en, this message translates to:
  /// **'Add email'**
  String get acctAddEmail;

  /// No description provided for @acctChangeEmailAddress.
  ///
  /// In en, this message translates to:
  /// **'Change your email address'**
  String get acctChangeEmailAddress;

  /// No description provided for @acctUnlink.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get acctUnlink;

  /// No description provided for @acctUnlinkTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {provider}?'**
  String acctUnlinkTitle(String provider);

  /// No description provided for @acctUnlinkBody.
  ///
  /// In en, this message translates to:
  /// **'You will not be able to sign in with this method any more. Your other linked methods keep working.'**
  String get acctUnlinkBody;

  /// No description provided for @acctUnlinkSuccess.
  ///
  /// In en, this message translates to:
  /// **'Connection removed.'**
  String get acctUnlinkSuccess;

  /// No description provided for @acctErrLastIdentity.
  ///
  /// In en, this message translates to:
  /// **'This is your only sign-in method — remove it and you will not be able to get back in.'**
  String get acctErrLastIdentity;

  /// No description provided for @disclaimer.
  ///
  /// In en, this message translates to:
  /// **'Falcım is for entertainment; its content is not advice for your real-life decisions.'**
  String get disclaimer;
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
      <String>['en', 'tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'tr':
      return AppLocalizationsTr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
