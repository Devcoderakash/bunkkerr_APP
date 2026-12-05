# Bunkkerrs App — Overall UI/UX Audit

> **Scope:** Full-app audit across all 21 screens, 19 shared widgets, theme tokens, accessibility semantics, responsive breakpoints, light/dark polarity, motion performance, and user flows in `lib/`.
> **Design Baseline:** Obsidian-glass Dark Theme (`#0A0914` canvas + `#D4FF33` neon lime / `#6842F5` royal violet) paired with Pastel Lavender Light Theme (`#F8F6FF`), built with `Space Grotesk` + `Plus Jakarta Sans`.

---

## 1. Executive Scorecard

| Dimension | Score | Summary |
| :--- | :---: | :--- |
| **Visual Identity & Craft** | **8.5 / 10** | Cohesive purple/lime glassmorphic language, crisp 3D emoji badges, smooth `flutter_animate` transitions, and well-spaced Bento Home layout. |
| **Dark / Light Mode Polarity** | **6.5 / 10** | Strong `AppThemeContext` helpers exist, but multiple older screens & cards hardcode `AppColors.surface`, `AppColors.textPrimary`, `AppColors.textSecondary`, or `AppColors.errorSurface`. |
| **Layout & Responsiveness** | **7.5 / 10** | `ResponsiveCenter` and narrow 360px layouts hold well; fixed `mainAxisExtent` grids on Matches & tablet Events risk clipping at larger OS font scales (`textScaler > 1.2`). |
| **Touch Targets & Accessibility** | **7.0 / 10** | Primary CTAs respect `>= 48px` height and wrap key buttons in `Semantics`; several secondary action buttons, compact icon buttons, and card tiles dip to `44px` or rely on `GestureDetector`. |
| **Performance & Rendering** | **7.0 / 10** | Per-card `BackdropFilter` inside scrolling `ListView`s (`Events`, `Chats`, `Seniors`, `Connections`) creates heavy offscreen GPU blur passes. |
| **End-to-End UX Flows** | **8.0 / 10** | Good inline states (loading, empty, error + Retry), keyboard-aware chat composer (`Enter` sends & keeps focus), and Ask a Senior Supabase Realtime integration. Minor consistency gaps in loading skeletons, search debounce, and Report confirmation. |

---

## 2. Priority Findings (Verified in Codebase)

### P0 — Contrast, Readability & Visual Bugs

1. **Hardcoded Light-Mode Colors Inside Dark Mode Surfaces**
   - **`TodayPlanScreen` pull-to-refresh** ([today_plan_screen.dart#L419-L421](file:///Users/akashlodhi/APP/lib/screens/today_plan_screen.dart#L419-L421)): `RefreshIndicator` uses `color: AppColors.accentPurple, backgroundColor: AppColors.surface` (pure white spinner disc in Dark Mode) instead of `context.accentColor` and `context.surfaceColor`.
   - **`ProfileScreen` safety CTA & chevrons** ([profile_screen.dart#L723-L751](file:///Users/akashlodhi/APP/lib/screens/profile_screen.dart#L723-L751), [#L1024-L1027](file:///Users/akashlodhi/APP/lib/screens/profile_screen.dart#L1024-L1027), [#L1201-L1204](file:///Users/akashlodhi/APP/lib/screens/profile_screen.dart#L1201-L1204)): The `"View tips"` pill renders pure white (`AppColors.surface`) with dark ink (`AppColors.textPrimary`), while list chevrons use `AppColors.textSecondary` (`#6B6687`) instead of `context.secondaryText` (`#A9A2C8` in dark mode — reduced contrast against `#161326`).
   - **`TodayPlanHeroCard` plan note input** ([today_plan_hero_card.dart#L223-L238](file:///Users/akashlodhi/APP/lib/widgets/home/today_plan_hero_card.dart#L223-L238)): Inside the dark-mode gradient hero card, the plan note `TextField` forces bright white `fillColor: AppColors.surface` instead of a subtle translucent dark/glass surface.
   - **`StudentCard` declined pill** ([student_card.dart#L188-L190](file:///Users/akashlodhi/APP/lib/widgets/student_card.dart#L188-L190)): Declined status uses `AppColors.errorSurface` (`#FFF1F1`) even in Dark Mode instead of `AppColors.error.withValues(alpha: 0.16)` (which `MyRequestsScreen` and `MentorInboxScreen` already do properly).
   - **Auth & notification icons** ([login_screen.dart#L314](file:///Users/akashlodhi/APP/lib/screens/login_screen.dart#L314), [signup_screen.dart#L211](file:///Users/akashlodhi/APP/lib/screens/signup_screen.dart#L211), [verify_email_screen.dart#L268](file:///Users/akashlodhi/APP/lib/screens/verify_email_screen.dart#L268), [notification_panel.dart#L208](file:///Users/akashlodhi/APP/lib/widgets/notification_panel.dart#L208), [event_card.dart#L89-L125](file:///Users/akashlodhi/APP/lib/widgets/event_card.dart#L89-L125)): Icons hardcode `AppColors.textSecondary` / `AppColors.accentPurple` rather than `context.secondaryText` / `context.accentColor`.

2. **"Alumni year" Label Bug Outside Ask a Senior**
   - Now that `'Alumni'` is a valid year option in Signup and Edit Profile, places displaying `'${student.year} ${AppStrings.yearSuffix}'` render **`"Alumni year"`** instead of `"Alumni"`:
     - [student_card.dart#L148](file:///Users/akashlodhi/APP/lib/widgets/student_card.dart#L148)
     - [connections_screen.dart#L692](file:///Users/akashlodhi/APP/lib/screens/connections_screen.dart#L692)
     - [blocked_users_screen.dart#L253](file:///Users/akashlodhi/APP/lib/screens/blocked_users_screen.dart#L253)

---

### P1 — Typography, Touch Targets & Responsive Sizing

3. **Mixed 4-Font Typography System in `AppTheme`**
   - `_buildTextTheme` and `darkTheme` use **`Space Grotesk`** + **`Plus Jakarta Sans`** ([app_theme.dart#L205-L252](file:///Users/akashlodhi/APP/lib/theme/app_theme.dart#L205-L252), [#L551-L585](file:///Users/akashlodhi/APP/lib/theme/app_theme.dart#L551-L585)), whereas `lightTheme` buttons and inputs still reference **`GoogleFonts.poppins`** and **`GoogleFonts.inter`** ([app_theme.dart#L377-L410](file:///Users/akashlodhi/APP/lib/theme/app_theme.dart#L377-L410)). Switching between Light and Dark modes shifts font metrics and button weight slightly.

4. **Sub-48dp Interactive Touch Targets**
   - **`StudentCard` requested / Message row** ([student_card.dart#L183-L217](file:///Users/akashlodhi/APP/lib/widgets/student_card.dart#L183-L217)): Status container (`height: 44`) and `"Message"` `ElevatedButton` (`height: 44`, `minimumSize: Size(0, 44)`) sit below the 48px minimum target height.
   - **`NotificationBanner` close icon** ([notification_panel.dart#L201-L210](file:///Users/akashlodhi/APP/lib/widgets/notification_panel.dart#L201-L210)): `visualDensity: VisualDensity.compact` shrinks the tap hitbox under `48x48dp`.
   - **`SeniorsScreen` tabs** ([seniors_screen.dart#L379-L396](file:///Users/akashlodhi/APP/lib/screens/seniors_screen.dart#L379-L396)): `Tab(height: 44)` sits slightly under 48px before container padding.
   - **`EditProfileScreen` avatar tap** ([edit_profile_screen.dart#L294-L371](file:///Users/akashlodhi/APP/lib/screens/edit_profile_screen.dart#L294-L371)): Uses raw `GestureDetector` instead of `InkWell`, giving zero press feedback.

5. **Fixed-Height Grid Overflow Risk Under Text Scaling**
   - **`MatchesScreen` 2-column grid** ([matches_screen.dart#L460-L465](file:///Users/akashlodhi/APP/lib/screens/matches_screen.dart#L460-L465)): Uses `mainAxisExtent: 286`. On a 360px viewport (~158px card width), increasing system accessibility font size (`textScaler > 1.2`) compresses text lines inside `StudentCard` against the fixed `286px` ceiling.
   - **`EventsScreen` tablet grid** ([events_screen.dart#L413-L418](file:///Users/akashlodhi/APP/lib/screens/events_screen.dart#L413-L418)): Uses fixed `mainAxisExtent: 214`, creating similar clipping pressure for multi-line titles or badges under large font scales.

---

### P2 — Performance, Feedback & Journey Consistency

6. **Heavy `BackdropFilter` Blur Stack on Scrollable Lists**
   - [glass_container.dart#L78-L93](file:///Users/akashlodhi/APP/lib/widgets/glass_container.dart#L78-L93) wraps every instance in `BackdropFilter(ImageFilter.blur)`. List screens rendering 8–20 `GlassContainer` cards simultaneously (`EventsScreen`, `ChatsScreen`, `SeniorsScreen`, `ConnectionsScreen`, `MatchesScreen`) force repeated offscreen compositing passes per frame, which can cause scroll jank on lower-end Android GPUs.
   - *Recommendation:* Keep live `BackdropFilter` on overlays (floating bottom nav in `MainShell`, modals/sheets, floating notification banner), and use an opaque/gradient tinted glass card without `BackdropFilter` (`enableBlur: false` opt-in) inside long scroll lists.

7. **Events Search Fires Without Debounce**
   - [events_screen.dart#L240](file:///Users/akashlodhi/APP/lib/screens/events_screen.dart#L240) triggers `_loadEvents` synchronously on every keystroke (`onChanged`), unlike [seniors_screen.dart#L114-L120](file:///Users/akashlodhi/APP/lib/screens/seniors_screen.dart#L114-L120) which uses a 400ms debounce timer. Typing rapidly dispatches redundant Supabase queries.

8. **One-Tap Report Without Confirmation**
   - Tapping `"Report"` in `PopupMenuButton` inside [matches_screen.dart#L191](file:///Users/akashlodhi/APP/lib/screens/matches_screen.dart#L191), [senior_profile_screen.dart#L139](file:///Users/akashlodhi/APP/lib/screens/senior_profile_screen.dart#L139), [question_detail_screen.dart#L261](file:///Users/akashlodhi/APP/lib/screens/question_detail_screen.dart#L261), and the flag icon in `QuestionDetailScreen` submits a report immediately with no confirmation or reason selection, whereas `"Block"` right below it confirms cleanly. Because Ask a Senior auto-hides content at 3 distinct reports, accidental mis-taps carry moderation weight.

9. **Inconsistent Loading & Realtime Feedback Across Sections**
   - **Skeletons vs Spinners:** `TodayPlanScreen` and `SeniorsScreen` render shimmer/card placeholders while loading; `ChatsScreen`, `EventsScreen`, `MatchesScreen`, `MentorInboxScreen`, and `ConnectionsScreen` fall back to centered `CircularProgressIndicator`.
   - **Notification Bridge:** Incoming mentor requests appear on the Home banner for approved mentors, and accepted requests update live inside `SeniorProfileScreen` / `MyRequestsScreen`, yet `NotificationService` does not emit an in-app banner alert when a request changes state while the user is on another tab.
   - **Haptics:** Ask a Senior and Home Bento apply `HapticFeedback`, while `ChatScreen` (send), `MatchesScreen` (send buddy request), and `EventsScreen` (bookmark/register) have no haptic cues.

---

## 3. Screen-by-Screen Audit Matrix

| Area / Screen | Strengths | Issues to Fix |
| :--- | :--- | :--- |
| **Onboarding (`Splash`, `Login`, `Signup`, `VerifyEmail`)** | Strong 3D hero visuals, clear email OTP guidance & cooldown timer, `Alumni` year supported. | Replace hardcoded `AppColors.textSecondary` icons (`signup_screen.dart`, `login_screen.dart`, `verify_email_screen.dart`) with `context.secondaryText`; unify button font family in `lightTheme`. |
| **Navigation (`MainShell`)** | Floating obsidian/frosted dock stays sleek (`maxWidth: 460`), `IndexedStack` preserves tab state, unread badge clearly positioned. | Clamp label wrapping / scale down nav labels at `textScaler > 1.25` to protect dock height on <360px devices. |
| **Home (`TodayPlanScreen` & `widgets/home/`)** | Clear hierarchy (Greeting + Streak -> Today's Vibe -> Free Hour / Quest Bento -> Seniors -> Campus Pulse -> Open Jams -> Events -> Safety), shimmer loading, error + Retry. | Fix bright-white `RefreshIndicator` & note `TextField` (`AppColors.surface`) in dark mode; reduce redundant `BackdropFilter` blur on lower scroll cards. |
| **Matches & Connections (`MatchesScreen`, `ConnectionsScreen`, `StudentCard`)** | Clean incoming request banner, filter tabs (`All`, `Buddies`, `Incoming`, `Sent`), clear `Block` confirmation. | Increase `StudentCard` requested/`Message` buttons from `44px` to `48px`; fix `"Alumni year"` formatting; replace `AppColors.errorSurface` with dark-safe tint; allow flexible card height beyond `286px` for large fonts. |
| **Events (`EventsScreen`, `EventDetailScreen`, `EventCard`)** | Girls-only privacy enforcement, crisp category gradients, saved/registered pills, responsive tablet grid. | Add 400ms search debounce in `EventsScreen`; adapt `EventCard` bookmark/location colors via `context`; add subtle haptics on register/bookmark. |
| **Chats (`ChatsScreen`, `ChatScreen`, `MessageBubble`, `ConversationTile`)** | `autofocus`, desktop `Enter`-to-send + Shift+Enter newline safety, retained composer focus, unread counters, clean dark-mode bubbles. | Add subtle send haptic; replace `CircularProgressIndicator` in `ChatsScreen` with skeleton tiles; disable `BackdropFilter` per row in long chat lists. |
| **Ask a Senior (`Seniors`, `SeniorProfile`, `QuestionDetail`, `AskQuestion`, `BecomeMentor`, `MentorInbox`, `MyRequests`)** | Real Supabase RPCs + Realtime stream, phone & banned-word checks, safe 3-report auto-hide, `"Female seniors only"` strictly gated, `"Mentoring opens in 3rd year."` gate, `"Available now"` toggle, min 48px CTAs & Semantics. | Raise `Tab(height: 44)` to `48`; add a quick Report confirmation/reason bottom sheet; emit `NotificationService` in-app banner on live request acceptance/incoming request. |
| **Profile & Safety (`ProfileScreen`, `EditProfileScreen`, `BlockedUsersScreen`, `NotificationPanel`)** | Complete profile editing including photo upload + email + gender + `Alumni`, live dark-mode switch, safety tips modal, notification panel. | Replace remaining `AppColors.surface`/`textPrimary`/`textSecondary` in `ProfileScreen` & `NotificationPanel`; swap compact close button hitbox to 48px; fix `"Alumni year"` in `BlockedUsersScreen`; use `InkWell` on `EditProfileScreen` photo target. |

---

## 4. Recommended Remediation Roadmap

1. **Quick Wins (< 1 hour, highest polish impact):**
   - Extract a shared `formatAcademicYear(String year)` helper (`year == 'Alumni' ? 'Alumni' : '$year year'`) and use it in `StudentCard`, `ConnectionsScreen`, and `BlockedUsersScreen`.
   - Unify `lightTheme` button/input text styles in `lib/theme/app_theme.dart` to `Space Grotesk` & `Plus Jakarta Sans`.
   - Sweep remaining `AppColors.surface` / `textPrimary` / `textSecondary` / `errorSurface` occurrences in `TodayPlanScreen`, `TodayPlanHeroCard`, `ProfileScreen`, `StudentCard`, `EventCard`, `NotificationPanel`, and auth screens to `context.*` adaptive tokens.
   - Bump `StudentCard` buttons (`44 -> 48`), `SeniorsScreen` tabs (`44 -> 48`), and `NotificationBanner` close target to `48x48dp`.
2. **Performance & Stability (1–2 hours):**
   - Add an `enableBlur` parameter (default `false` for repeating list items, `true` for nav dock / sheets / banners) on `GlassContainer`.
   - Add a 400ms search debounce to `EventsScreen` matching `SeniorsScreen`.
   - Replace fixed `mainAxisExtent` grid delegates or increase adaptive height dynamically with `MediaQuery.textScalerOf(context)`.
3. **Delight & Trust Upgrades (2–3 hours):**
   - Add an optional 1-tap Report reason confirmation sheet before calling `report_content` / `report`.
   - Pipe live `mentor_requests` Supabase Realtime transitions into `NotificationService` so students/mentors get an instant in-app banner when accepted or messaged.
   - Standardize skeleton loaders across `ChatsScreen`, `EventsScreen`, and `MatchesScreen`.
