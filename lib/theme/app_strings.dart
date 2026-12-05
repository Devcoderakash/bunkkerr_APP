/// Centralized user-facing English copy for the entire Bunkkerrs app.
abstract final class AppStrings {
  // Brand & common
  static const String appName = 'Bunkkerrs';
  static const String brandHandle = 'bunkkerrs';
  static const String tagline = 'Skip class. Not the people.';
  static const String madeForCampus = 'Made for campus life';
  static const String retry = 'Retry';
  static const String cancel = 'Cancel';
  static const String comingSoon = 'Coming soon';
  static const String yearSuffix = 'Year';

  /// Formats an academic year cleanly ("Alumni" stays "Alumni", numbers become "3rd Year").
  static String formatAcademicYear(String year) {
    final trimmed = year.trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.toLowerCase() == 'alumni') return 'Alumni';
    return '$trimmed $yearSuffix';
  }

  // Bottom navigation
  static const String navHome = 'Home';
  static const String navEvents = 'Events';
  static const String navChats = 'Chats';
  static const String navProfile = 'Profile';

  // Auth & Splash
  static const String welcomeBack = 'Welcome back';
  static const String loginSubtitle = 'Sign in to see who is around today.';
  static const String collegeEmailHint = 'Email address';
  static const String passwordHint = 'Password';
  static const String forgotPassword = 'Forgot password?';
  static const String forgotPasswordComingSoon =
      'Password reset is coming soon.';
  static const String loginButton = 'Sign in';
  static const String loginError = 'Could not sign in. Please try again.';
  static const String newHerePrompt = 'New here? ';
  static const String createAccountLink = 'Create account';

  static const String joinTitle = 'Join Bunkkerrs';
  static const String signupSubtitle = 'Set up your campus card in seconds.';
  static const String fullNameHint = 'Full name';
  static const String collegeNameHint = 'College name';
  static const String yearHint = 'Year';
  static const String genderLabel = 'Gender';
  static const String genderRequiredError = 'Pick an option to continue';
  static const String genderSafetyNote =
      'Used only to keep our community safe, including girls-only spaces.';
  static const String createAccountButton = 'Create account';
  static const String signupError =
      'Could not create your account. Please try again.';
  static const String alreadyHaveAccountPrompt = 'Already have an account? ';

  static const String emailRequiredError = 'Please enter your email';
  static const String emailInvalidError = 'Please enter a valid email with @';
  static const String passwordRequiredError = 'Please enter your password';
  static const String passwordLengthError =
      'Password must be at least 6 characters';
  static String fieldRequiredError(String label) => 'Please enter your $label';
  static const String yearRequiredError = 'Please select your year';

  // Plans
  static const String planBunkLabel = 'Bunk';
  static const String planBunkSubtitle = 'Skipping class';
  static const String planBunkPulse = 'skipping class';

  static const String planStudyLabel = 'Study';
  static const String planStudySubtitle = 'Locking in';
  static const String planStudyPulse = 'locking in';

  static const String planCanteenLabel = 'Canteen';
  static const String planCanteenSubtitle = 'Snack run';
  static const String planCanteenPulse = 'grabbing snacks';

  static const String planChillLabel = 'Chill';
  static const String planChillSubtitle = 'Just vibes';
  static const String planChillPulse = 'just vibing';

  static const String planLibraryLabel = 'Library';
  static const String planLibrarySubtitle = 'Quiet hours';
  static const String planLibraryPulse = 'in the library';

  // Home bento screen
  static String heyGreeting(String name) => 'Hey, $name';
  static String greetingMorning(String name) => 'Good morning, $name';
  static String greetingAfternoon(String name) => 'Good afternoon, $name';
  static String greetingEvening(String name) => 'Good evening, $name';
  static String streakDaysLabel(int days) => '$days day streak';
  static const String homeSearchTooltip = 'Search campus';
  static const String homeSearchHint = 'Search seniors, events, or clubs...';
  static const String todaysProgressTitle = "Today's progress";
  static const String streakCardTitle = 'Streak flame';
  static const String recentlyActiveTitle = 'Recently active';
  static const String dayNoVibeTitle = 'Nothing logged for this day';
  static const String dayNoVibeSubtitle =
      'Switch back to today to set your vibe or join a jam.';
  static const String backToTodayButton = 'Back to today';
  static const String promoQuestTitle = 'Keep your streak alive';
  static const String promoQuestSubtitle =
      'Finish today’s quick quest for +1 bonus streak.';
  static const String promoSeniorTitle = 'Need advice on exams or placements?';
  static const String promoSeniorSubtitle =
      'Chat 1-on-1 with verified seniors on campus.';

  static const String todaysVibeEyebrow = "Today's vibe";
  static const String todaysPlanEyebrow = "Today's plan";
  static const String whatsTheVibeToday = "What's the vibe today?";
  static const String pickVibeSubtitle =
      'Pick your plan and find people nearby.';
  static const String noteHint = 'Add a note (e.g. After 3rd period)';
  static const String setMyVibeButton = 'Set my vibe';
  static String todaysPlanLabel(String label) => "Today's plan: $label";
  static String studentsSameVibe(int count) =>
      '$count ${count == 1 ? 'student' : 'students'} on the same vibe';
  static const String seeMatchesButton = 'See matches';
  static const String changePlanButton = 'Change';
  static const String homeLoadError = 'Could not load your feed right now.';
  static const String planSaveError =
      'Could not save your vibe. Please try again.';
  static const String planClearError =
      'Could not update your plan. Please try again.';

  static const String freeHourTitle = 'Free hour?';
  static const String freeHourSubtitle = 'Jump into same-vibe matches';
  static const String findBuddyNow = 'Find a buddy now';
  static const String setPlanFirstHint =
      'Pick your vibe above first to find matches.';

  static const String dailyQuestTitle = 'Daily quest';
  static const String markDoneButton = 'Mark done';
  static const String questDoneLabel = 'Done';
  static String questCompletedToast(int streakDays) =>
      'Quest complete! $streakDays day streak 🔥';

  static const String campusPulseTitle = 'Campus pulse';
  static const String liveBadge = 'Live';
  static String campusPulseCount(int count, String phrase) => '$count $phrase';

  static const String openJamsTitle = 'Open jams';
  static const String createJamButton = '+ Create jam';
  static const String createJamTitle = 'Host an open jam';
  static const String createJamSubtitle =
      'Drop a quick vibe, spot & time for verified students nearby.';
  static const String jamTitleLabel = 'What are we doing?';
  static const String jamTitleHint = 'e.g. Iced latte & UI critique';
  static const String jamTimeLabel = 'When & where?';
  static const String jamTimeHint = 'e.g. 5:00 PM • Main Canteen';
  static const String jamSpotsLabel = 'Open spots';
  static const String createJamSubmit = 'Post open jam';
  static const String noOpenJams = 'No open jams right now.';
  static String spotsLeft(int spots) =>
      '$spots ${spots == 1 ? 'spot' : 'spots'} left';
  static const String joinButton = 'Join';
  static const String joinedButton = 'Joined';
  static String jamJoinedToast(String title) => 'Saved your spot for $title';
  static String jamLeftToast(String title) => 'Left $title';
  static String jamCreatedToast(String title) => 'Posted open jam: $title';

  static const String happeningSoonTitle = 'Happening soon';
  static const String seeAllButton = 'See all';
  static const String noUpcomingEvents = 'No upcoming events yet.';

  static const String askSeniorTitle = 'Ask a senior';
  static const String askSeniorSubtitle =
      "Stuck on something? Seniors have been there.";

  static const String safetyStripText = 'Your safety comes first';
  static const String safetyTipsLink = 'Safety tips';

  // Matches
  static const String matchesTitle = 'Matches';
  static const String matchesHeadline = 'People on your vibe';
  static String matchesSubtitle(String planLabel, String countSuffix) =>
      "Today's plan: $planLabel$countSuffix";
  static String studentCount(int count) =>
      count == 1 ? '1 student' : '$count students';
  static const String girlsOnlyMode = 'Girls-only mode';
  static const String matchesEmpty = 'No matches yet. Check back in a bit.';
  static const String matchesLoadError = 'Could not load matches.';
  static const String sendBuddyRequest = 'Send buddy request';
  static const String requestSent = 'Request sent';
  static const String messageButton = 'Message';
  static String buddyRequestSentToast(String name) =>
      'Buddy request sent to $name';
  static const String buddyRequestError = 'Could not send buddy request.';
  static const String chatStartError = 'Could not start chat.';
  static const String keepItRespectful = 'Keep it friendly and respectful';
  static const String incomingRequestsTitle = 'Buddy requests';
  static const String acceptButton = 'Accept';
  static const String declineButton = 'Decline';
  static const String requestAcceptedStatus = 'Connected';
  static const String requestDeclinedStatus = 'Declined';
  static String buddyAcceptedToast(String name) =>
      'You and $name are now buddies 🎉';
  static String buddyDeclinedToast(String name) =>
      'Declined request from $name';
  static const String buddyRespondError = 'Could not update buddy request.';
  static const String reportMenuItem = 'Report';
  static const String blockMenuItem = 'Block';
  static String reportStudentToast(String name) =>
      '$name reported. Thanks for keeping Bunkkerrs safe.';
  static String blockStudentTitle(String name) => 'Block $name?';
  static const String blockStudentBody =
      'They will no longer show up in your Matches or Chats.';
  static String studentBlockedToast(String name) => '$name blocked';
  static const String blockError = 'Could not block user.';

  // Events
  static const String eventsTitle = 'Events';
  static const String eventsSubtitle = 'Hackathons, fests & clubs on campus';
  static String eventsListedCount(int count) => '$count listed';
  static const String allEventsTab = 'All events';
  static const String myEventsTab = 'My events';
  static const String searchEventsHint = 'Search events or clubs...';
  static const String allCategoryFilter = 'All';
  static const String eventsLoadError = 'Could not load events.';
  static const String bookmarkError = 'Could not update bookmark.';
  static const String removeBookmarkTooltip = 'Remove bookmark';
  static const String saveEventTooltip = 'Save event';
  static const String freeBadge = 'Free';
  static const String onlineTag = 'Online';
  static const String girlsOnlyTag = 'Girls-only';
  static const String registeredBadge = 'Registered';
  static String goingCount(int count) => '$count going';
  static const String noFilteredEventsTitle = 'No events match this filter';
  static const String noFilteredEventsSubtitle =
      'Try another keyword or reset your filters.';
  static const String resetFilters = 'Reset filters';

  // Event detail
  static const String aboutTitle = 'About';
  static String organizerRegistered(String organizer, int count) =>
      '$organizer • $count registered';
  static String onlineVenue(String venue) => 'Online ($venue)';
  static const String paymentDemoNotice =
      'Payments will be added later (demo mode).';
  static const String registerButton = 'Register now';
  static const String registeredButton = 'Registered';
  static const String cancelRegistration = 'Cancel registration';
  static const String cancelRegistrationTitle = 'Cancel registration?';
  static String cancelRegistrationBody(String title) =>
      'Drop your spot for "$title"?';
  static const String keepSpotButton = 'Keep spot';
  static String registeredToast(String title) => 'Registered for $title 🎉';
  static const String registrationError =
      'Registration failed. Please try again.';
  static const String cancelRegistrationError =
      'Could not cancel registration.';

  // Chats & Chat
  static const String chatsTitle = 'Chats';
  static const String chatsSubtitle = 'Direct messages with campus buddies';
  static String unreadBadge(int count) => '$count unread';
  static const String chatsLoadError = 'Could not load chats.';
  static const String chatOpenError = 'Could not open chat.';
  static const String chatsEmptyTitle = 'No chats yet';
  static const String chatsEmptySubtitle =
      'Send a buddy request in Matches to start talking.';
  static String sayHiPreview(String firstName) => 'Say hi to $firstName';
  static const String chatSafetyBanner =
      'Keep personal details private. If something feels off, report it.';
  static const String messagesLoadError = 'Could not load messages.';
  static const String messageSendError = 'Could not send message.';
  static const String messageInputHint = 'Write a message...';
  static const String typingIndicator = 'typing...';
  static const String reportChatToast =
      'Report submitted. Thanks for keeping Bunkkerrs safe.';
  static const String blockChatBody =
      'This chat will be removed and they will no longer show in Matches or Chats.';

  // Profile, Edit profile, Blocked users & Safety sheet
  static const String editProfileButton = 'Edit Profile';
  static const String editProfileRowTitle = 'Edit profile';
  static const String editProfileRowSubtitle =
      'Update your info, add a bio & more';
  static const String connectionsStat = 'Connections';
  static const String eventsJoinedStat = 'Events Joined';
  static const String dayStreakStat = 'Day Streak';
  static const String staySafeTitle = 'Stay safe on campus';
  static const String staySafeSubtitle =
      'Read our safety tips and community guidelines.';
  static const String viewTipsButton = 'View tips';
  static String blockedUsersRowTitle(int count) => 'Blocked users: $count';
  static const String blockedUsersRowSubtitle = 'Manage your blocked users';
  static const String safetyTipsRowTitle = 'Safety tips';
  static const String safetyTipsSubtitleDefault = 'Stay safe, always';
  static const String safetyTipsSubtitleGirlsOnly =
      'Girls-only mode available • Stay safe, always';
  static const String darkModeTitle = 'Dark mode';
  static const String darkModeSubtitle = 'Switch to dark theme';
  static const String darkModeComingSoon = 'Dark mode is coming soon.';
  static const String moreSectionTitle = 'More';
  static const String needHelpLink = 'Need help?';
  static const String logoutTitle = 'Log out';
  static const String logoutSubtitle = 'Sign out from your account';
  static const String logoutConfirmBody = 'Are you sure you want to log out?';
  static const String logoutError = 'Could not log out. Please try again.';
  static const String footerCommunity = 'Made for the college community 💜';
  static const String profileSyncError = 'Could not refresh profile.';
  static const String defaultBioTagline = 'Skip class. Not the people.';

  static const String pickYourVibe = 'Pick your vibe';
  static const String nameEmptyError = 'Name cannot be empty';
  static const String collegeEmptyError = 'College name cannot be empty';
  static const String bioLabel = 'Bio';
  static const String bioHint = 'Write a quick line about yourself...';
  static const String interestsLabel = 'Interests';
  static String interestsSelectedCount(int count, int max) =>
      '$count/$max selected';
  static String maxInterestsHint(int max) =>
      'You can pick up to $max interests.';
  static const String emailLabel = 'Email';
  static const String preferNotToSay = 'Prefer not to say';
  static const String contactSupport = 'Contact support to change';
  static const String saveButton = 'Save changes';
  static const String profileUpdatedToast = 'Profile updated ✅';
  static const String profileUpdateError = 'Could not update your profile.';

  static const String blockedUsersTitle = 'Blocked users';
  static const String blockedUsersLoadError = 'Could not load blocked users.';
  static const String noBlockedUsersTitle = 'No blocked users';
  static const String noBlockedUsersSubtitle = "You're all good.";
  static const String unblockButton = 'Unblock';
  static String unblockTitle(String name) => 'Unblock $name?';
  static const String unblockBody =
      'Once unblocked, they may appear in your Matches again.';
  static String unblockedToast(String name) => '$name unblocked';
  static const String unblockError = 'Could not unblock user.';

  static const String gotItButton = 'Got it';

  // Connections
  static const String connectionsTitle = 'Connections';
  static const String connectionsSubtitle =
      'Your campus buddies and pending buddy requests';
  static const String connectionsRowSubtitle =
      'View buddies, incoming & sent requests';
  static const String connectedTab = 'Buddies';
  static const String incomingTab = 'Incoming';
  static const String sentTab = 'Sent';
  static const String noConnectionsTitle = 'No buddies connected yet';
  static const String noConnectionsSubtitle =
      'Pick a vibe on Home and send a buddy request to start connecting.';
  static const String noIncomingConnectionsTitle = 'No incoming requests';
  static const String noIncomingConnectionsSubtitle =
      'When someone sends you a buddy request, it shows up here.';
  static const String noSentConnectionsTitle = 'No sent requests';
  static const String noSentConnectionsSubtitle =
      'Requests you send in Matches appear here until accepted.';
  static const String removeConnectionButton = 'Remove';
  static const String removeConnectionTitle = 'Remove buddy connection?';
  static const String removeConnectionBody =
      'They will be removed from your connected buddies list.';
  static String connectionRemovedToast(String name) =>
      'Removed $name from connections';
  static const String connectionsLoadError = 'Could not load connections.';

  // Profile photo & full editing
  static const String profilePhotoLabel = 'Profile photo';
  static const String changePhotoLabel = 'Change photo';
  static const String pickFromGalleryLabel = 'Choose from gallery';
  static const String takePhotoLabel = 'Take a photo';
  static const String removePhotoLabel = 'Remove current photo';
  static const String photoUpdatedToast = 'Photo ready — tap Save changes!';
  static const String photoPickerError =
      'Could not pick that photo. Please try another image.';
  static const String emailConfirmationPendingToast =
      'Saved! Check your new email inbox to confirm the address change.';
  static const String avatarColumnPendingToast =
      'Profile saved! Run the latest supabase/schema.sql update to sync photo uploads remotely.';

  // Notifications
  static const String notificationsTitle = 'Notifications';
  static const String markAllReadButton = 'Mark all read';
  static const String clearNotificationsButton = 'Clear all';
  static const String noNotificationsTitle = "You're all caught up";
  static const String noNotificationsSubtitle =
      'New chats, buddy requests, and campus updates will appear here.';

  // Email verification & auth recovery
  static const String verifyEmailTitle = 'Confirm your email';
  static const String verifyEmailSubtitle =
      'We sent a verification link to your inbox. Open it to activate your Bunkkerrs account.';
  static const String verifyEmailStep1 =
      'Open your mail app and check Inbox (or Spam / Promotions).';
  static const String verifyEmailStep2 =
      'Tap "Confirm my Bunkkerrs email" in the message OR enter the 6-digit code below.';
  static const String verifyEmailStep3 =
      'Verify directly here or tap the link to jump straight into Bunkkerrs.';
  static const String otpCodeHint = '6-digit verification code';
  static const String verifyCodeButton = 'Verify & activate';
  static const String otpLengthError =
      'Enter the 6-digit verification code from your email.';
  static const String otpInvalidError =
      'That code is invalid or expired. Try resending a fresh confirmation email.';
  static const String emailConfirmedWelcome =
      'Email confirmed! Welcome to Bunkkerrs.';
  static const String resendEmailButton = 'Resend confirmation email';
  static String resendEmailCooldown(int seconds) =>
      'Resend again in ${seconds}s';
  static const String resendEmailSuccess =
      'Confirmation email resent! Check your inbox.';
  static const String backToSignInButton = "I've confirmed — Sign in";
  static const String alreadyRegisteredError =
      'An account with this email already exists. Try signing in instead.';
  static const String emailRateLimitError =
      'Too many verification emails were requested right now. Please wait a few minutes and try again, or check your inbox if you already got a message.';
  static const String invalidCredentialsError =
      'Incorrect email or password. Please check and try again.';
  static const String forgotPasswordDialogTitle = 'Reset your password';
  static const String forgotPasswordDialogBody =
      'Enter your registered email and we will send you a password reset link.';
  static const String sendResetLinkButton = 'Send reset link';
  static const String forgotPasswordSent =
      'Password reset link sent! Check your email inbox.';

  // Ask a Senior
  static const String exploreButton = 'Explore';
  static const String seniorsTitle = 'Ask a Senior';
  static const String mentorsTab = 'Mentors';
  static const String qaTab = 'Q&A';
  static const String searchSeniorsHint = 'Search seniors, branch, or topic...';
  static const String femaleSeniorsOnly = 'Female seniors only';
  static const String verifiedSeniorBadge = 'Verified senior';
  static String helpedJuniors(int count) =>
      'Helped $count ${count == 1 ? 'junior' : 'juniors'}';
  static const String availableNow = 'Available now';
  static const String viewProfile = 'View profile';
  static const String noSeniorsEmpty =
      'No seniors match your filters right now.';
  static const String seniorsLoadError = 'Could not load seniors right now.';
  static const String askQuestionButton = 'Ask a question';
  static const String askQuestionTitle = 'Ask a question';
  static const String questionTopicLabel = 'Pick a topic';
  static const String questionTitleLabel = 'Question title';
  static const String questionTitleHint = 'What would you like help with?';
  static const String questionDetailsLabel = 'Details';
  static const String questionDetailsHint =
      'Share quick context so seniors can give practical advice...';
  static const String postQuestionButton = 'Post question';
  static const String questionPostedToast = 'Question posted';
  static const String noQuestionsEmpty =
      'No questions in this topic yet. Be the first to ask!';
  static const String questionsLoadError =
      'Could not load questions right now.';
  static String answersCountLabel(int count) =>
      '$count ${count == 1 ? 'answer' : 'answers'}';
  static const String noAnswersEmpty =
      'No answers yet. A senior will reply soon.';
  static const String writeAnswerLabel = 'Your answer';
  static const String writeAnswerHint =
      'Share helpful, practical advice for juniors...';
  static const String postAnswerButton = 'Post answer';
  static const String answerPostedToast = 'Answer posted';
  static const String canHelpWithTitle = 'Can help with';
  static const String availabilityLabel = 'Availability';
  static const String seniorSafetyNote =
      'Seniors are volunteers. Never share personal details or money.';
  static const String requestChatButton = 'Request a chat';
  static const String requestChatHint = 'What do you need help with?';
  static const String sendRequestButton = 'Send request';
  static const String requestSentBanner =
      "Request sent. We'll let you know when they accept.";
  static const String openChatButton = 'Open chat';
  static const String requestDeclinedBanner = "This request wasn't accepted.";
  static const String myRequestsTitle = 'My requests';
  static const String noOutgoingRequestsEmpty = 'No requests sent yet.';
  static const String mentorInboxTitle = 'Mentor inbox';
  static const String noIncomingRequestsEmpty = 'No requests yet.';
  static const String acceptRequestButton = 'Accept';
  static const String declineRequestButton = 'Decline';
  static const String statusPending = 'Pending';
  static const String statusAccepted = 'Accepted';
  static const String statusDeclined = 'Declined';
  static const String becomeMentorTitle = 'Become a mentor';
  static const String becomeMentorSubtitle =
      'Guide juniors with placements, coding & college life';
  static const String mentoringOpensThirdYear = 'Mentoring opens in 3rd year.';
  static const String mentoringEligibilityHint =
      'Once you reach 3rd year, 4th year, or Alumni status, you can volunteer as a campus mentor.';
  static const String mentorBranchLabel = 'Branch / stream';
  static const String mentorBranchHint = 'e.g. CSE, ECE, Mechanical';
  static const String mentorAvailabilityLabel = 'When are you usually free?';
  static const String mentorAvailabilityHint = 'e.g. Weekday evenings';
  static const String mentorTopicsPrompt =
      'Pick 1 to 4 topics you can help with';
  static const String mentorBioHint =
      'Tell juniors what you can help them with...';
  static const String applyButton = 'Apply';
  static const String updateApplicationButton = 'Update & re-apply';
  static const String mentorApplicationSent =
      "Application sent. We'll verify your college ID before you go live.";
  static const String mentorApprovedBanner = "You're a verified senior";
  static const String mentorRejectedBanner =
      'Not approved this time. You can update and re-apply.';
  static const String availableNowToggle = 'Available now';
  static const String openMentorInbox = 'Open mentor inbox';
  static const String bannedWordError = 'Please keep it respectful.';
  static const String phoneNumberBlockedError =
      "Please don't share phone numbers here.";
  static const String rateLimitedError =
      "You've hit today's limit. Try again tomorrow.";
  static const String blockedActionError = "This action isn't available.";
  static const String notAMentorError = 'Only verified seniors can do this.';
  static const String duplicateRequestError =
      "You've already sent a request to this senior.";
  static const String seniorNetworkError = 'Check your internet and try again.';
  static String seniorReportToast(String name) =>
      '$name reported. Thanks for keeping Bunkkerrs safe.';
  static const String contentReportedToast =
      'Report submitted. Thanks for keeping Bunkkerrs safe.';
  static const String blockSeniorBody =
      'They will no longer show up in Ask a Senior, Answers, or Chats.';

  // Student Verification & Phase 1 Errors
  static const String collegeEmailRequiredNote =
      'Use any personal or college email to get started.';
  static const String collegeNotSupportedError =
      "Your college isn't on Bunkkerrs yet. Join the waitlist.";
  static const String notVerifiedError = 'Your account is under review.';
  static const String enrollmentTakenError =
      'This enrollment number is already registered. Contact support if this is a mistake.';
  static const String alreadyVerifiedError = "You're already verified.";
  static const String handleTakenError = 'That ID is taken.';
  static const String handleInvalidError = 'Use 3-20 letters, numbers, . or _';
  static const String handleCooldownError =
      'You can change your ID once every 14 days.';
  static const String requestCooldownError =
      "You can't send a request to this person right now.";
  static const String networkError = 'Check your internet and try again.';
  static const String genericRetryError =
      'Something went wrong. Please try again.';

  static const String collegeDetailsTitle = 'Verify student ID';
  static const String collegeDetailsSubtitle =
      'One quick check to keep your campus safe.';
  static const String collegeLockedLabel = 'Your college';
  static const String collegeLockedHelper =
      'From your signup profile (verified with your student ID)';
  static const String enrollmentNumberLabel = 'Enrollment number';
  static const String enrollmentNumberHint = 'e.g. 2023CS104';
  static const String enrollmentHelper =
      '5–20 characters: letters, numbers, - or /';
  static const String enrollmentInvalidError =
      'Use 5–20 characters (letters, numbers, - or /).';
  static const String idCardPhotoTitle = 'College ID card photo';
  static const String idCardSafetyNote =
      'Show only your name, college and enrollment number. Cover your address, phone, blood group and signature.';
  static const String takePhotoButton = 'Camera';
  static const String chooseGalleryButton = 'Gallery';
  static const String changePhotoButton = 'Change photo';
  static const String pickIdPhotoError = 'Please add a photo of your ID card.';
  static const String photoTooLargeError =
      'Photo is too large. Please pick a clearer, closer shot under 1.5 MB.';
  static const String exifStrippedNote = 'Location & EXIF data removed';
  static const String submitVerificationButton = 'Submit for review';
  static const String browseForNowButton = 'Look around for now';
  static const String verificationSubmittedToast =
      'Submitted! We will review your ID soon.';

  static const String verificationStatusTitle = 'Verification status';
  static const String statusPendingTitle = 'Your ID is in the queue';
  static const String statusPendingSubtitle =
      'Under review. This usually takes 24 to 48 hours.';
  static const String statusRejectedTitle = 'Verification needs another try';
  static const String statusRejectedDefaultReason =
      'Your ID photo could not be verified. Please upload a clearer photo.';
  static const String resubmitButton = 'Resubmit';
  static const String statusApprovedTitle = "You're verified! 🎉";
  static const String statusApprovedSubtitle =
      'Welcome to your campus space. You can now connect, join jams, and message.';
  static const String continueHomeButton = 'Go to Home';
  static const String browseWhileWaitingButton = 'Look around while you wait';
  static const String statusNeedSubmitTitle = 'Verify your college ID';
  static const String statusNeedSubmitSubtitle =
      'Add your enrollment number and ID photo to unlock chatting and requests.';
  static const String uploadIdButton = 'Verify now';

  static const String homePendingReviewBanner =
      "Your account is under review. You can look around, but you can't follow, join or message yet.";
  static const String verifyStudentRowTitle = 'Student verification';
  static const String verifyStudentPendingSubtitle =
      'Under review (24–48 hrs) • Tap to check';
  static const String verifyStudentRejectedSubtitle =
      'Needs resubmission • Tap to update';
  static const String verifyStudentUnverifiedSubtitle =
      'Verify your ID card to unlock all actions';

  // Phase 1 Social Foundation (Bunkkerrs ID, Follows, Search, Other Profile)
  static const String chooseHandleTitle = 'Claim your Bunkkerrs ID';
  static const String changeHandleTitle = 'Change Bunkkerrs ID';
  static const String chooseHandleSubtitle =
      'Pick a unique @username for campus search and mentions.';
  static const String handleFieldLabel = 'Bunkkerrs ID';
  static const String handleFieldHint = 'e.g. riya.exe or akash_dev';
  static const String handleRulesHint =
      '3–20 lowercase letters, numbers, . or _ (no starting/ending . or _, no ..)';
  static const String handleAvailableLabel = 'Available';
  static const String handleSaveButton = 'Save Bunkkerrs ID';
  static const String handleUpdatedToast = 'Bunkkerrs ID updated!';
  static const String followButton = 'Follow';
  static const String requestedButton = 'Requested';
  static const String followingButton = 'Following';
  static const String followBackButton = 'Follow back';
  static const String followsYouBadge = 'Follows you';
  static const String unfollowButton = 'Unfollow';
  static const String removeFollowerButton = 'Remove';
  static const String approveFollowersTitle = 'Approve followers manually';
  static const String approveFollowersSubtitle =
      'When ON, new followers must wait for your approval.';
  static const String followersLabel = 'Followers';
  static const String followingLabel = 'Following';
  static const String followRequestsTab = 'Requests';
  static const String sentRequestsTab = 'Sent';
  static const String socialHubTitle = 'Social & Requests';
  static const String noFollowersYet = 'No followers yet.';
  static const String noFollowingYet = 'Not following anyone yet.';
  static const String noIncomingFollowRequests = 'No pending follow requests.';
  static const String noOutgoingFollowRequests = 'No outgoing follow requests.';
  static const String globalSearchTitle = 'Discover Campus';
  static const String globalSearchHint = 'Search students, @IDs, branch, seniors...';
  static const String globalSearchPrompt =
      'Search by @username, student name, or branch.';
  static const String globalSearchEmpty = 'No verified students matched that query.';
  static const String branchLabel = 'Branch / Department';
  static const String branchHint = 'e.g. CSE, ECE, Design';
  static const String auraTitlePlaceholder = 'Campus Explorer';
  static const String auraPreviewLabel = 'Aura preview';
  static const String storyHighlightsTitle = 'Story highlights';
  static const String storyHighlightsPlaceholder =
      'Your saved campus highlights will appear here in Phase 2.';
  static const String accountInfoTitle = 'Account information';
}
