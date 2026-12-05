import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:bunkkerrs/models/app_user.dart';
import 'package:bunkkerrs/screens/choose_handle_screen.dart';
import 'package:bunkkerrs/screens/main_shell.dart';
import 'package:bunkkerrs/screens/search_screen.dart';
import 'package:bunkkerrs/screens/social_connections_screen.dart';
import 'package:bunkkerrs/screens/user_profile_screen.dart';
import 'package:bunkkerrs/services/auth_service.dart';
import 'package:bunkkerrs/services/block_service.dart';
import 'package:bunkkerrs/services/match_service.dart';
import 'package:bunkkerrs/services/social_service.dart';
import 'package:bunkkerrs/theme/app_theme.dart';
import 'package:bunkkerrs/widgets/onboarding_router.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  const verifiedUserNoHandle = AppUser(
    id: 'u-p1-no-handle',
    name: 'Aarav Sharma',
    email: 'aarav@du.ac.in',
    college: 'Delhi University',
    year: '2nd',
    isVerified: true,
    verificationStatus: 'approved',
  );

  final verifiedUserWithHandle = verifiedUserNoHandle.copyWith(
    handle: 'aarav.sharma',
  );

  test(
    'Bunkkerrs ID validation enforces format, normalization, and reserved names',
    () async {
      expect(SocialService.normalizeHandle('  @Riya.Exe  '), 'riya.exe');
      expect(SocialService.validateHandleFormat('@riya.exe'), isNull);
      expect(SocialService.validateHandleFormat('backbench_king'), isNull);

      expect(SocialService.validateHandleFormat('ab'), 'handle_invalid');
      expect(SocialService.validateHandleFormat('a' * 21), 'handle_invalid');
      expect(SocialService.validateHandleFormat('.riya'), 'handle_invalid');
      expect(SocialService.validateHandleFormat('riya_'), 'handle_invalid');
      expect(SocialService.validateHandleFormat('riya..exe'), 'handle_invalid');
      expect(SocialService.validateHandleFormat('admin'), 'handle_invalid');
      expect(SocialService.validateHandleFormat('support'), 'handle_invalid');
      expect(SocialService.validateHandleFormat('bunkkerrs'), 'handle_invalid');
    },
  );

  test(
    'SocialService enforces handle uniqueness, 14-day cooldown, follow approval, 7-day decline cooldown, and blocking',
    () async {
      await const AuthService().logout();
      const social = SocialService();
      const blocks = BlockService();

      // Handle check & 14-day cooldown
      final taken = await social.checkHandleAvailable('taken.user');
      expect(taken.available, isFalse);
      expect(taken.reason, 'handle_taken');

      final set1 = await social.setHandle('@Aarav.Dev');
      expect(set1, 'aarav.dev');

      await expectLater(
        () => social.setHandle('aarav.new'),
        throwsA(isA<PostgrestException>()),
      );

      // Default follow approval ON -> follow creates requested state
      final followResult = await social.followUser('st-03');
      expect(followResult, FollowState.requested);

      final outgoing = await social.getOutgoingFollowRequests();
      expect(outgoing.any((u) => u.id == 'st-03'), isTrue);

      await social.cancelFollowRequest('st-03');
      final outgoingAfterCancel = await social.getOutgoingFollowRequests();
      expect(outgoingAfterCancel.any((u) => u.id == 'st-03'), isFalse);

      // Disable approval -> valid follow auto-accepts
      await social.setFollowApproval(false);
      final autoAcceptResult = await social.followUser('st-04');
      expect(autoAcceptResult, FollowState.following);

      final following = await social.getFollowing('local-user');
      expect(following.any((u) => u.id == 'st-04'), isTrue);

      await social.unfollowUser('st-04');
      final followingAfterUnfollow = await social.getFollowing('local-user');
      expect(followingAfterUnfollow.any((u) => u.id == 'st-04'), isFalse);

      // Incoming follow request accept + remove follower + 7-day decline cooldown
      final incoming = await social.getIncomingFollowRequests();
      expect(incoming.any((u) => u.id == 'st-02'), isTrue);

      await social.respondFollowRequest('st-02', accept: true);
      final followers = await social.getFollowers('local-user');
      expect(followers.any((u) => u.id == 'st-02'), isTrue);

      await social.removeFollower('st-02');
      final followersAfterRemove = await social.getFollowers('local-user');
      expect(followersAfterRemove.any((u) => u.id == 'st-02'), isFalse);

      await social.respondFollowRequest('st-05', accept: false);
      await expectLater(
        () => social.followUser('st-05'),
        throwsA(isA<PostgrestException>()),
      );

      // Search excludes blocked users
      final initialSearch = await social.searchUsers('Riya');
      expect(initialSearch.any((u) => u.id == 'st-01'), isTrue);

      await blocks.blockUser(MatchService.dummyStudents.first);
      final searchAfterBlock = await social.searchUsers('Riya');
      expect(searchAfterBlock.any((u) => u.id == 'st-01'), isFalse);
      expect(await social.getPublicProfile('st-01'), isNull);
    },
  );

  test(
    'Mandatory username onboarding gates approved users lacking a handle',
    () {
      expect(
        resolvePostAuthScreen(verifiedUserNoHandle),
        isA<ChooseHandleScreen>(),
      );
      expect(resolvePostAuthScreen(verifiedUserWithHandle), isA<MainShell>());
    },
  );

  testWidgets(
    'SearchScreen, SocialConnectionsScreen, and UserProfileScreen render cleanly across mobile & tablet sizes',
    (WidgetTester tester) async {
      await tester.runAsync(() => const AuthService().logout());

      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: SearchScreen(currentUser: verifiedUserWithHandle),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Search verified campus students'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Riya');
      await tester.pump(const Duration(milliseconds: 550));
      await tester.pumpAndSettle();
      expect(find.text('Riya Malhotra'), findsOneWidget);

      await tester.tap(find.text('Riya Malhotra'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(find.text('Follows you'), findsNothing);
      expect(find.text('Followers'), findsOneWidget);

      // Tablet responsiveness on SocialConnectionsScreen
      tester.view.physicalSize = const Size(900, 700);
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          theme: AppTheme.lightTheme,
          home: SocialConnectionsScreen(
            targetUserId: verifiedUserWithHandle.id,
            targetUserName: 'Aarav',
            currentUser: verifiedUserWithHandle,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(find.textContaining('Requests (1)'), findsOneWidget);
      expect(find.textContaining('Sent (0)'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          theme: AppTheme.lightTheme,
          home: UserProfileScreen(
            userId: 'st-01',
            currentUser: verifiedUserWithHandle,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(find.text('Riya Malhotra'), findsOneWidget);
    },
  );
}
