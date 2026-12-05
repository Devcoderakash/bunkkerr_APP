import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:bunkkerrs/models/app_user.dart';
import 'package:bunkkerrs/models/message.dart';
import 'package:bunkkerrs/models/story.dart';
import 'package:bunkkerrs/models/vibe.dart';
import 'package:bunkkerrs/screens/create_story_screen.dart';
import 'package:bunkkerrs/screens/story_viewer_screen.dart';
import 'package:bunkkerrs/screens/vibe_match_screen.dart';
import 'package:bunkkerrs/services/auth_service.dart';
import 'package:bunkkerrs/services/chat_service.dart';
import 'package:bunkkerrs/services/story_service.dart';
import 'package:bunkkerrs/services/vibe_service.dart';
import 'package:bunkkerrs/theme/app_theme.dart';
import 'package:bunkkerrs/widgets/home/current_vibe_card.dart';
import 'package:bunkkerrs/widgets/home/story_row.dart';
import 'package:bunkkerrs/widgets/message_bubble.dart';

const _verifiedFemale = AppUser(
  id: 'me',
  name: 'Riya Sharma',
  email: 'riya@du.ac.in',
  college: 'Delhi University',
  year: '2nd',
  branch: 'CSE',
  gender: 'Female',
  isVerified: true,
  verificationStatus: 'approved',
  handle: 'riya.exe',
  emojiAvatar: '🦋',
);

const _verifiedMale = AppUser(
  id: 'me',
  name: 'Aarav Sharma',
  email: 'aarav@du.ac.in',
  college: 'Delhi University',
  year: '2nd',
  branch: 'CSE',
  gender: 'Male',
  isVerified: true,
  verificationStatus: 'approved',
  handle: 'aarav.campus',
  emojiAvatar: '😎',
);

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() async {
    await const AuthService().logout();
    const StoryService().reset();
    const VibeService().reset();
    const ChatService().reset();
  });

  test(
    'Stories enforce text limits, banned words, girls-only eligibility, 5/day limit, duplicate guard, views, reactions, and owner-only viewer list',
    () async {
      // Sign in verified user in offline/dummy mode
      final user = await const AuthService().login(
        'aarav@du.ac.in',
        'password123',
      );
      const stories = StoryService();

      // Banned term / phone number rejection
      await expectLater(
        () => stories.createStory(
          text: 'Call me 9876543210 right now',
          gradient: StoryGradient.violetPulse,
          mood: StoryMood.chilling,
          audience: StoryAudience.college,
        ),
        throwsStateError,
      );
      await expectLater(
        () => stories.createStory(
          text: 'whatsapp me for notes',
          gradient: StoryGradient.violetPulse,
          mood: StoryMood.chilling,
          audience: StoryAudience.college,
        ),
        throwsStateError,
      );

      // Over 200 char rejection
      await expectLater(
        () => stories.createStory(
          text: 'a' * 201,
          gradient: StoryGradient.oceanSky,
          mood: StoryMood.lockedIn,
          audience: StoryAudience.college,
        ),
        throwsStateError,
      );

      // Girls-only blocked for male account (_DummyAuthService sets Male)
      await expectLater(
        () => stories.createStory(
          text: 'Girls chai meetup at 4 PM',
          gradient: StoryGradient.sunsetPeach,
          mood: StoryMood.hungry,
          audience: StoryAudience.girlsOnly,
        ),
        throwsStateError,
      );

      // Valid creation + duplicate check
      final s1 = await stories.createStory(
        text: 'Library 2nd floor sprint till 5 PM',
        gradient: StoryGradient.violetPulse,
        mood: StoryMood.lockedIn,
        audience: StoryAudience.college,
      );
      expect(s1.mood, StoryMood.lockedIn);
      expect(s1.audience, StoryAudience.college);

      await expectLater(
        () => stories.createStory(
          text: 'Library 2nd floor sprint till 5 PM',
          gradient: StoryGradient.mintGlow,
          mood: StoryMood.lockedIn,
          audience: StoryAudience.college,
        ),
        throwsStateError,
      );

      // Daily limit = 5 stories/day
      for (var i = 2; i <= 5; i++) {
        await stories.createStory(
          text: 'Campus update #$i',
          gradient: StoryGradient.mintGlow,
          mood: StoryMood.exploring,
          audience: StoryAudience.followers,
        );
      }
      await expectLater(
        () => stories.createStory(
          text: 'Campus update #6 exceeds limit',
          gradient: StoryGradient.berryRose,
          mood: StoryMood.bored,
          audience: StoryAudience.college,
        ),
        throwsStateError,
      );

      // Owner can read viewer list; reaction toggles cleanly (1 reaction per user)
      final viewers = await stories.getViewers(s1.id);
      expect(viewers, isEmpty);

      final r1 = await stories.reactToStory(s1.id, '🔥');
      expect(r1, '🔥');
      final r2 = await stories.reactToStory(s1.id, '💜');
      expect(r2, '💜');
      final r3 = await stories.reactToStory(s1.id, '💜');
      expect(r3, isNull);

      // Delete own story removes it from user feed
      await stories.deleteStory(s1.id);
      final remaining = await stories.getUserStories(
        user.id,
        currentUserId: user.id,
      );
      expect(remaining.any((s) => s.id == s1.id), isFalse);
    },
  );

  test(
    'Story reply preserves story reference inside shared conversation and Vibe set/update/clear works without fake matches',
    () async {
      await const AuthService().login(
        'aarav@du.ac.in',
        'password123',
      );
      const stories = StoryService();
      const chats = ChatService();
      const vibes = VibeService();

      final peerStory = CampusStory(
        id: 'peer-story-1',
        authorId: 'st-04',
        authorName: 'Ananya Verma',
        authorHandle: 'ananya.du',
        authorEmoji: '✨',
        authorCollege: 'SRCC, DU',
        authorYear: '2nd',
        authorVerified: true,
        text: 'Library coffee run in 15 mins?',
        gradient: StoryGradient.sunsetPeach,
        mood: StoryMood.hungry,
        audience: StoryAudience.college,
        createdAt: DateTime.now(),
        expiresAt: DateTime.now().add(const Duration(hours: 23)),
      );

      final beforeCount = (await chats.getConversations()).length;
      final reply = await stories.replyToStory(
        story: peerStory,
        text: 'Count me in!',
      );
      expect(reply.storyText, 'Library coffee run in 15 mins?');
      expect(reply.storyMood, 'Hungry');

      // Reused existing conversation with st-04 (conv-1), zero duplicates created
      final afterConvs = await chats.getConversations();
      expect(afterConvs.length, beforeCount);
      final msgs = await chats.getMessages(reply.conversationId);
      expect(msgs.last.text, 'Count me in!');
      expect(msgs.last.hasStoryReply, isTrue);
      expect(msgs.last.replyStoryMood, 'Hungry');

      // Vibe set -> update -> clear & Vibe Match no-fallback empty state
      expect(await vibes.getMyVibe(), isNull);
      final v1 = await vibes.setMyVibe(StudentVibeType.studying);
      expect(v1.vibe, StudentVibeType.studying);
      final v2 = await vibes.setMyVibe(
        StudentVibeType.lookingForCompany,
        note: 'Block B lawn',
      );
      expect(v2.vibe, StudentVibeType.lookingForCompany);
      expect(v2.note, 'Block B lawn');
      await vibes.clearMyVibe();
      expect(await vibes.getMyVibe(), isNull);

      final suggestions = await vibes.getVibeMatches();
      expect(suggestions, isEmpty);
    },
  );

  testWidgets(
    'Phase 2 Story Row, Create Story, Story Viewer, Vibe Match empty state & MessageBubble story reply render cleanly on 360x640 and tablet 840x1100',
    (tester) async {
      for (final size in const [Size(360, 640), Size(840, 1100)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;

        // 1. Story Row + Current Vibe Card + Story Reply Bubble
        final sampleReply = Message(
          id: 'msg-r',
          senderId: 'me',
          text: 'On my way!',
          sentAt: DateTime.now(),
          isRead: true,
          replyStoryId: 's-1',
          replyStoryText: 'Coffee break at main canteen?',
          replyStoryMood: 'Hungry',
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    CampusStoryRow(
                      currentUser: _verifiedMale,
                      groups: const [],
                      onAddStory: () {},
                      onOpenGroup: (_) {},
                    ),
                    const SizedBox(height: 12),
                    CurrentVibeCard(
                      activeVibe: UserVibe(
                        vibe: StudentVibeType.exploring,
                        updatedAt: DateTime.now(),
                      ),
                      isUpdating: false,
                      onSelectVibe: (_) {},
                      onClearVibe: () {},
                    ),
                    const SizedBox(height: 12),
                    MessageBubble(message: sampleReply, isMine: true),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Campus stories'), findsOneWidget);
        expect(find.text('No campus stories right now'), findsOneWidget);
        expect(find.text('Replied to story • Hungry'), findsOneWidget);

        // 2. Create Story screen shows Girls Only for verified female and hides it for male
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: const CreateStoryScreen(currentUser: _verifiedFemale),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Girls Only'), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: const CreateStoryScreen(currentUser: _verifiedMale),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Girls Only'), findsNothing);

        // 3. Story Viewer renders reactions & reply bar cleanly
        final viewerGroup = StoryAuthorGroup(
          authorId: 'peer-1',
          authorName: 'Ananya Verma',
          authorHandle: 'ananya.du',
          authorEmoji: '✨',
          authorCollege: 'Delhi University',
          authorVerified: true,
          isOwn: false,
          stories: [
            CampusStory(
              id: 's-view',
              authorId: 'peer-1',
              authorName: 'Ananya Verma',
              authorHandle: 'ananya.du',
              authorEmoji: '✨',
              authorCollege: 'Delhi University',
              authorYear: '2nd',
              authorVerified: true,
              text: 'Chai near block C?',
              gradient: StoryGradient.violetPulse,
              mood: StoryMood.chilling,
              audience: StoryAudience.college,
              createdAt: DateTime.now(),
              expiresAt: DateTime.now().add(const Duration(hours: 20)),
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: StoryViewerScreen(
              groups: [viewerGroup],
              initialGroupIndex: 0,
              currentUser: _verifiedMale,
            ),
          ),
        );
        await tester.pump();
        expect(find.text('Chai near block C?'), findsOneWidget);
        expect(find.text('🔥'), findsOneWidget);

        // 4. Vibe Match screen empty state matches exact prompt message
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: const VibeMatchScreen(currentUser: _verifiedMale),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('Not enough connections yet. Invite your friends.'),
          findsOneWidget,
        );
      }
      tester.view.reset();
    },
  );
}
