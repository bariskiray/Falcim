// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get commonContinue => 'Continue';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonSave => 'Save';

  @override
  String get commonClose => 'Close';

  @override
  String get commonDone => 'Done';

  @override
  String get commonBack => 'Back';

  @override
  String get commonHome => 'Home';

  @override
  String get commonRetry => 'Try again';

  @override
  String get creditsGet => 'Get Credits';

  @override
  String get langTurkish => 'Türkçe';

  @override
  String get langEnglish => 'English';

  @override
  String get splashTagline => 'Let your cup speak';

  @override
  String splashAuthError(String message) {
    return 'Couldn\'t connect: $message';
  }

  @override
  String get splashConnError => 'Couldn\'t connect. Check your internet.';

  @override
  String get onbWelcomeTitle => 'Welcome!';

  @override
  String get onbWelcomeSubtitle =>
      'Let your fortune teller greet you by name. What should we call you?';

  @override
  String get onbNameHint => 'Your name';

  @override
  String get onbBirthdayOptional => 'Your birth date (optional)';

  @override
  String get onbBirthdayTitle => 'Your birth date';

  @override
  String get onbBirthdaySubtitle =>
      'Let your stars shape the reading. Leave it blank if you like.';

  @override
  String get onbBirthdayDay => 'Day';

  @override
  String get onbBirthdayMonth => 'Month';

  @override
  String get onbBirthdayYear => 'Year';

  @override
  String get onbBirthdayClear => 'Clear';

  @override
  String get onbAboutTitle => 'Let\'s get to know you';

  @override
  String get onbAboutSubtitle =>
      'So your reading fits you. (Leave blank if you like)';

  @override
  String get onbRelationshipLabel => 'Your relationship status';

  @override
  String get onbTopicsLabel => 'What are you most curious about in your cup?';

  @override
  String get onbConsentTitle => 'One last thing';

  @override
  String get onbConsentSubtitle => 'What to know before we open your cup:';

  @override
  String get onbConsentInfo1 =>
      'Falcım is for entertainment. Readings are not health, legal, or investment advice.';

  @override
  String get onbConsentInfo2 =>
      'Your cup photos are used only to create your reading and are deleted within 30 days.';

  @override
  String get onbConsentInfo3 =>
      'A gift credit is ready — your first reading is on us!';

  @override
  String get onbConsentCheckbox =>
      'I\'ve read and understood. Readings are for entertainment, and I consent to my personal data being processed for this purpose.';

  @override
  String get onbContinue => 'Continue';

  @override
  String get onbCupReady => 'My Cup Is Ready ☕';

  @override
  String get onbSaveError => 'Couldn\'t save, please try again.';

  @override
  String get onbRelSingle => 'Single';

  @override
  String get onbRelRelationship => 'In a relationship';

  @override
  String get onbRelMarried => 'Married';

  @override
  String get onbRelComplicated => 'It\'s complicated 💫';

  @override
  String get topicLove => '❤️ Love';

  @override
  String get topicCareer => '💼 Career';

  @override
  String get topicMoney => '🪙 Money & Luck';

  @override
  String get topicWellbeing => '🌿 Wellbeing';

  @override
  String get topicTravel => '✈️ Travel';

  @override
  String get topicFamily => '🏠 Family';

  @override
  String get homeGreeting => 'Hello 👋';

  @override
  String homeGreetingNamed(String name) {
    return 'Hello, $name 👋';
  }

  @override
  String get homeSubtitle => 'What\'s in your cup today?';

  @override
  String get homeChooseFalci => 'Choose Your Fortune Teller';

  @override
  String get homeFalcilarError => 'Couldn\'t load fortune tellers';

  @override
  String get homeReadMyCup => 'Read My Cup';

  @override
  String get homeRecentReadings => 'Your Recent Readings';

  @override
  String get statusReady => 'Ready';

  @override
  String get statusPreparing => 'Preparing...';

  @override
  String get statusCupUnreadable => 'Couldn\'t read the cup';

  @override
  String get statusError => 'Error';

  @override
  String get capTitle => 'Show Your Cup';

  @override
  String get capPrepareTitle => 'Prepare your cup ✨';

  @override
  String get capStep1 =>
      'Finish your coffee and turn the cup upside down on the saucer.';

  @override
  String get capStep2 =>
      'Wait a few minutes for it to cool so the grounds form patterns.';

  @override
  String get capStep3 => 'Open the cup and take clear photos in good light.';

  @override
  String get capSlot1Title => 'Inside the cup';

  @override
  String get capSlot1Hint => 'The angle where the grounds show';

  @override
  String get capSlot2Title => 'Cup from the side';

  @override
  String get capSlot2Hint => 'For the patterns on the rim';

  @override
  String get capSlot3Title => 'Saucer';

  @override
  String get capSlot3Hint => 'Grounds stuck to the saucer';

  @override
  String get capTakePhoto => 'Take a photo';

  @override
  String get capChooseGallery => 'Choose from gallery';

  @override
  String get capPhotoError =>
      'Couldn\'t get the photo. Check camera permission.';

  @override
  String get capSubmitError => 'Couldn\'t send, please try again.';

  @override
  String get capChooseType => 'Choose reading type';

  @override
  String get capStandardTitle => 'Standard Reading';

  @override
  String get capStandardSubtitle => 'Written & short · 1 question';

  @override
  String get capBadgeFree => 'Free';

  @override
  String get capDailyUsedHint => 'Today\'s free reading is used';

  @override
  String get capPremiumTitle => 'Premium Reading';

  @override
  String get capPremiumSubtitle =>
      'Voiced narration · 3 questions · extend with credits';

  @override
  String get capBadge1Credit => '1 credit';

  @override
  String get capNoCreditHint =>
      'No credit for premium. You can get credits after you send.';

  @override
  String get capSendPremium => 'Send My Premium Reading 🔮';

  @override
  String get capSendStandard => 'Send My Standard Reading 📜';

  @override
  String get capRequiredPhoto =>
      'A photo of the inside of the cup is required.';

  @override
  String get readingTitle => 'Your Reading';

  @override
  String get readingErrorTitle => 'Something went wrong';

  @override
  String get readingErrorMsg => 'We couldn\'t reach your reading. Try again?';

  @override
  String get readingNotFoundTitle => 'Reading not found';

  @override
  String get readingNotFoundMsg => 'We couldn\'t reach this reading.';

  @override
  String get readingRejectedTitle => 'Couldn\'t read the cup';

  @override
  String get readingRejectedMsg =>
      'I couldn\'t see a coffee cup in the photo. Your credit has been refunded.';

  @override
  String get readingRefunded => 'Your reading credit was refunded.';

  @override
  String get readingNewPhoto => 'Take a New Photo';

  @override
  String get readingNoCreditTitle => 'You\'re out of credits';

  @override
  String get readingNoCreditMsg =>
      'Check out the credit packs for a premium reading.';

  @override
  String get readingDailyUsedTitle => 'You\'ve used today\'s free reading';

  @override
  String get readingDailyUsedMsg =>
      'A new standard reading awaits you tomorrow. Today, if you like, you can get a Premium reading (voiced, 3 questions).';

  @override
  String get readingGetPremium => 'Get a Premium Reading';

  @override
  String get readingFailedTitle =>
      'Your fortune teller couldn\'t focus on the cup';

  @override
  String get readingFailedMsg =>
      'A technical issue occurred. Your credit was refunded; please try again shortly.';

  @override
  String get readingYourFalci => 'Your fortune teller';

  @override
  String readingLookingAtCup(String name) {
    return '$name is reading your cup';
  }

  @override
  String get readingTooLong =>
      'This is taking longer than usual. You can wait, or come back later from \"Your Recent Readings\" — your reading will be here when it\'s ready.';

  @override
  String get ritualPhrase1 => 'She takes your cup in her hands...';

  @override
  String get ritualPhrase2 => 'The grounds slowly begin to speak...';

  @override
  String get ritualPhrase3 => 'She turns the cup, studying the patterns...';

  @override
  String get ritualPhrase4 => 'Symbols start to appear...';

  @override
  String get ritualPhrase5 => 'She reads the fortune clinging to the saucer...';

  @override
  String get ritualPhrase6 => 'One last look at the bottom...';

  @override
  String playerStarting(String name) {
    return '\"$name\" is starting to speak...';
  }

  @override
  String get playerVoiceMuted =>
      '🔇 Your fortune teller\'s voice is quiet today — read your reading below:';

  @override
  String get playerAskQuestion => 'Ask Your Fortune Teller';

  @override
  String get playerSummary => 'Your Reading Summary';

  @override
  String get playerSymbolsTitle => 'What Appears in Your Cup';

  @override
  String get playerDailyGift => 'Reading of the day 🎁';

  @override
  String get playerSpeaking => 'speaking';

  @override
  String get playerVoiced => 'voiced';

  @override
  String get playerPlay => 'Play';

  @override
  String get playerPause => 'Pause';

  @override
  String get sectionGeneral => 'General Outlook';

  @override
  String get sectionLove => 'Love';

  @override
  String get sectionCareerMoney => 'Career & Money';

  @override
  String get sectionNearFuture => 'Near Future';

  @override
  String get upsellTitle => 'Premium reading';

  @override
  String get upsellBody =>
      'Let your fortune teller narrate this reading aloud and ask three questions — extend it further with credits if you like. The voiced experience is in Premium readings.';

  @override
  String get upsellButton => 'Get a Premium Reading · 1 credit';

  @override
  String get qTitle => 'Ask Your Fortune Teller';

  @override
  String qRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You have $count questions left for this reading',
      one: 'You have 1 question left for this reading',
    );
    return '$_temp0';
  }

  @override
  String get qEachExtraCredit => 'Each extra question costs a credit';

  @override
  String get qExtraInPremium => 'Extra questions are in Premium readings';

  @override
  String get qEmptyHint =>
      'Tap the mic and ask your question out loud:\n\"What\'s ahead for my love life?\"\n\"Will that job work out?\"';

  @override
  String get qThinking => 'Your fortune teller is thinking...';

  @override
  String get qListening => 'Listening... tap when you\'re done';

  @override
  String get qTapToAsk => 'Tap and ask';

  @override
  String get qMicPermission =>
      'Microphone permission is required. You can allow it in Settings.';

  @override
  String get qErrPremiumRequired =>
      'A standard reading includes 1 question. For voiced answers and 3 questions, get a Premium reading.';

  @override
  String get qErrNoCredit =>
      'You don\'t have credits for an extra question. Check out the credit packs.';

  @override
  String get qErrCouldntResolve => 'Couldn\'t work that out — try again?';

  @override
  String get qErrSomething => 'Something went wrong — try again?';

  @override
  String get payTitle => 'Get Credits';

  @override
  String get payRestore => 'Restore';

  @override
  String get payCurrentCredits => 'Your current credits';

  @override
  String get payInfoLine =>
      '1 credit = 1 voice reading · 3 questions included. Your written reading is free every day.';

  @override
  String get payWatchAd => 'Watch an ad, earn +1 written reading';

  @override
  String get payTwicePerDay =>
      'Up to twice a day · voice readings need credits';

  @override
  String get payPacks => 'Credit Packs';

  @override
  String get payComingSoon =>
      'Purchases will be available soon. For now, you can earn credits by watching ads and with your daily free reading.';

  @override
  String get payMostPopular => 'Most popular';

  @override
  String get payPurchaseSuccess =>
      'Purchase successful! Your credits will be added shortly.';

  @override
  String get payPurchaseError => 'Couldn\'t complete the purchase — try again?';

  @override
  String get payAdNotReady => 'The ad isn\'t ready yet — try again shortly.';

  @override
  String get payAdThanks =>
      'Thanks! Your extra written reading will be added shortly.';

  @override
  String payBonusFal(int count) {
    return '+$count extra written readings';
  }

  @override
  String payPerCredit(String price) {
    return '$price per credit';
  }

  @override
  String paySubPerWeek(String price) {
    return '$price / week';
  }

  @override
  String payTrialDays(int count) {
    return '$count days free';
  }

  @override
  String payTrialWeeks(int count) {
    return '$count weeks free';
  }

  @override
  String payTrialMonths(int count) {
    return '$count months free';
  }

  @override
  String get payTrialGeneric => 'Free trial';

  @override
  String get payAutoRenewNotice =>
      'Subscriptions renew automatically. You\'ll be charged when you confirm the purchase, and again at the same price within 24 hours before each period ends. You can cancel any time in your device\'s account settings.';

  @override
  String get payTerms => 'Terms of Use';

  @override
  String get payPrivacy => 'Privacy Policy';

  @override
  String get payRestoreLong => 'Restore Purchases';

  @override
  String get payRestoreDone => 'Your subscription has been restored.';

  @override
  String get payRestoreNone => 'No active subscription found to restore.';

  @override
  String get payRestoreError => 'Restore didn\'t complete — want to try again?';

  @override
  String payPackTitle(int count) {
    return '$count Readings';
  }

  @override
  String payPackDiscount(int percent) {
    return '$percent% off';
  }

  @override
  String get paySubsTitle => 'Falcım Premium';

  @override
  String get paySubsInfo =>
      'Credits top up automatically every period and ads disappear — better value than one-off packs.';

  @override
  String paySubCreditsWeek(int count) {
    return '$count credits / week';
  }

  @override
  String paySubCreditsMonth(int count) {
    return '$count credits / month';
  }

  @override
  String get paySubBestValue => 'Best value';

  @override
  String get payPremiumActive => 'You\'re a Premium member ✨';

  @override
  String get payPremiumPerk =>
      'Your subscription is active — credits top up automatically each period.';

  @override
  String get profTitle => 'Profile';

  @override
  String profCredits(int count) {
    return 'Credits: $count';
  }

  @override
  String get profHistory => 'Your Past Readings';

  @override
  String get profEditName => 'Change your name';

  @override
  String get profDeleteTitle => 'Delete your account?';

  @override
  String get profDeleteBody =>
      'All your readings, photos, and credits will be PERMANENTLY deleted. This cannot be undone.';

  @override
  String get profDeleteConfirm => 'Yes, delete';

  @override
  String get profDeleteError => 'Couldn\'t delete, please try again.';

  @override
  String get profDeleteAccount => 'Delete My Account';

  @override
  String get profPrivacy => 'Privacy & Data';

  @override
  String get profPrivacyBody =>
      'Your cup photos are processed only to create your reading and are deleted from our systems within 30 days. Your profile details (name, birth date, relationship status) are used to personalize your reading; they are not shared with third parties for marketing. To generate readings, your photos and profile context are sent to our AI service providers.\n\nYou can use the app without identifying yourself. If you choose to protect your account (Apple, Google, or email), your address is stored only to recognize your account and restore it on a new device; it is not used for marketing and is not shared with third parties.\n\nWhen you delete your account, all of your data is permanently deleted.\n\nThe full text will be added before release.';

  @override
  String get profEntertainment => 'For Entertainment';

  @override
  String get profEntertainmentBody =>
      'All readings in Falcım are generated by AI for entertainment. The content is not professional advice on health, legal, financial, or any other matters, and should not be the basis for real-life decisions.';

  @override
  String get profLanguage => 'Language';

  @override
  String get profChooseLanguage => 'Choose language';

  @override
  String get histLoadError => 'Couldn\'t load readings';

  @override
  String get histEmptyTitle => 'No readings yet';

  @override
  String get histEmptySubtitle =>
      'Send your first cup — your fortune teller is waiting.';

  @override
  String get homeCoffeeTitle => 'Coffee Reading';

  @override
  String get homeCoffeeSub => 'The signs in your cup';

  @override
  String get homeTarotTitle => 'Tarot Reading';

  @override
  String get homeTarotSub => 'Guidance of the cards';

  @override
  String get tarotIntroTitle => 'Tarot Reading';

  @override
  String get tarotFalciWillRead => 'will lay the cards for you';

  @override
  String get tarotChooseSpread => 'Choose your spread';

  @override
  String get tarotSpreadSingle => 'Card of the Day';

  @override
  String get tarotSpreadSingleSub => 'One card · today\'s message';

  @override
  String get tarotSpreadThree => 'Three Cards';

  @override
  String get tarotSpreadThreeSub => 'Past · Present · Future';

  @override
  String get tarotSpreadLove => 'Love Spread';

  @override
  String get tarotSpreadLoveSub => 'You · Your partner · The relationship';

  @override
  String get tarotIntentionLabel => 'Your intention (optional)';

  @override
  String get tarotIntentionHint =>
      'Write the question or the topic you want to focus on...';

  @override
  String tarotCardCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cards',
      one: '1 card',
    );
    return '$_temp0';
  }

  @override
  String get tarotStartDraw => 'Shuffle the Cards';

  @override
  String get tarotDrawTitle => 'Pick Your Cards';

  @override
  String tarotDrawInstruction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hold your intention and pick $count cards',
      one: 'Hold your intention and pick your card',
    );
    return '$_temp0';
  }

  @override
  String get tarotDrawDone => 'Your cards are ready';

  @override
  String tarotDrawProgress(int picked, int total) {
    return '$picked/$total chosen';
  }

  @override
  String get tarotTapToPick => 'Tap the cards to choose';

  @override
  String get tarotReveal => 'Let the Reader Read the Cards';

  @override
  String tarotReadingCards(String name) {
    return '$name is laying your cards';
  }

  @override
  String get tarotRitual1 => 'The cards are shuffled with your intention...';

  @override
  String get tarotRitual2 => 'Each card settles into its place...';

  @override
  String get tarotRitual3 => 'The symbols begin to speak to one another...';

  @override
  String get tarotRitual4 => 'The story of your spread takes shape...';

  @override
  String get tarotNewSpread => 'Draw a New Spread';

  @override
  String get tarotSynthesis => 'Synthesis';

  @override
  String get tarotAdvice => 'Advice';

  @override
  String get tarotCardMeanings => 'Your Cards';

  @override
  String get tarotReversed => 'Reversed';

  @override
  String get tarotUpright => 'Upright';

  @override
  String get tarotReversedShort => 'Rev';

  @override
  String get tarotPosDay => 'Card of the Day';

  @override
  String get tarotPosPast => 'Past';

  @override
  String get tarotPosPresent => 'Present';

  @override
  String get tarotPosFuture => 'Future';

  @override
  String get tarotPosYou => 'You';

  @override
  String get tarotPosPartner => 'Your partner';

  @override
  String get tarotPosRelationship => 'The relationship';

  @override
  String get acctTitle => 'Protect Your Account';

  @override
  String get acctSignInTitle => 'Sign In';

  @override
  String get acctProtectHeadline =>
      'Your readings and credits live on this phone only';

  @override
  String get acctProtectBody =>
      'Protect your account and your credits and reading history follow you when you change phones or reinstall the app. No password — one tap is enough.';

  @override
  String get acctSignInHeadline => 'Back to your account';

  @override
  String get acctSignInBody =>
      'Sign in to the account you protected earlier and get your credits and readings back.';

  @override
  String get acctContinueApple => 'Continue with Apple';

  @override
  String get acctContinueGoogle => 'Continue with Google';

  @override
  String get acctContinueEmail => 'Continue with email';

  @override
  String get acctEmailHint => 'Your email address';

  @override
  String get acctEmailPlaceholder => 'you@example.com';

  @override
  String get acctSendCode => 'Send Code';

  @override
  String get acctCodeTitle => 'Enter the code';

  @override
  String acctCodeSent(String email) {
    return 'We sent a 6-digit code to $email.';
  }

  @override
  String get acctCodeHint => '6-digit code';

  @override
  String acctCodeSecond(String email) {
    return 'Almost there: enter the code sent to $email as well to finish the change.';
  }

  @override
  String get acctVerify => 'Verify';

  @override
  String get acctResend => 'Resend code';

  @override
  String acctResendIn(int seconds) {
    return 'Resend code (${seconds}s)';
  }

  @override
  String get acctChangeEmail => 'Change address';

  @override
  String get acctHaveAccount => 'I already have an account';

  @override
  String get acctProtectInstead => 'I\'ll protect a new account';

  @override
  String get acctProtectSuccess =>
      'Your account is protected — your readings are yours now.';

  @override
  String get acctSignInSuccess => 'Welcome back! You\'re in your account.';

  @override
  String get acctErrIdentityTaken =>
      'This account already exists. Sign in to continue.';

  @override
  String get acctErrNoAccount =>
      'No account is registered with this address. Protect your account first.';

  @override
  String get acctErrNoProviderAccount =>
      'No Falcım account was created with this login. Switch below to protect a new account.';

  @override
  String get acctErrInvalidCode => 'The code is wrong or has expired.';

  @override
  String get acctErrRateLimited =>
      'Too many attempts. Try again in a few minutes.';

  @override
  String get acctErrEmailInvalid => 'Enter a valid email address.';

  @override
  String get acctErrGeneric => 'Something went wrong, please try again.';

  @override
  String get acctSwitchWarnTitle => 'This device\'s account will be lost';

  @override
  String acctSwitchWarnBody(int credits, int fortunes) {
    return 'The unprotected account on this phone has $credits credits and $fortunes readings. If you sign in to another account, you will never reach them again.';
  }

  @override
  String get acctSwitchWarnConfirm => 'Sign in anyway';

  @override
  String get acctCardProtectTitle => 'Protect Your Account';

  @override
  String get acctCardProtectSub =>
      'Your credits and readings live on this phone only';

  @override
  String get acctCardProtectedTitle => 'Your account is protected';

  @override
  String get acctCardProtectedSub => 'Your readings and credits are safe';

  @override
  String get acctSignOut => 'Sign Out';

  @override
  String get acctSignOutTitle => 'Sign out?';

  @override
  String get acctSignOutBody =>
      'Your account is protected; you can sign back in with the same method any time.';

  @override
  String get acctAfterPurchaseTitle => 'Shall we protect your credits?';

  @override
  String get acctAfterPurchaseBody =>
      'The credits you just bought live only on this phone. Protect your account and they follow you to a new phone.';

  @override
  String get acctLater => 'Later';

  @override
  String get acctProviderApple => 'Apple';

  @override
  String get acctProviderGoogle => 'Google';

  @override
  String get acctProviderEmail => 'Email';

  @override
  String get acctManageTitle => 'Your sign-in methods';

  @override
  String get acctManageHeadline => 'How you sign in';

  @override
  String get acctManageBody =>
      'Link more than one method and you can still get in if you ever lose one.';

  @override
  String get acctManageOnlyMethod => 'Your only sign-in method';

  @override
  String get acctManageAdd => 'Add another method';

  @override
  String get acctManageSuccess => 'Sign-in method added.';

  @override
  String get acctAddEmail => 'Add email';

  @override
  String get acctChangeEmailAddress => 'Change your email address';

  @override
  String get acctUnlink => 'Remove';

  @override
  String acctUnlinkTitle(String provider) {
    return 'Remove $provider?';
  }

  @override
  String get acctUnlinkBody =>
      'You will not be able to sign in with this method any more. Your other linked methods keep working.';

  @override
  String get acctUnlinkSuccess => 'Connection removed.';

  @override
  String get acctErrLastIdentity =>
      'This is your only sign-in method — remove it and you will not be able to get back in.';

  @override
  String get disclaimer =>
      'Falcım is for entertainment; its content is not advice for your real-life decisions.';
}
