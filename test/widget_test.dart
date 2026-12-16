import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yourdo/data/mock_quest_data.dart';
import 'package:yourdo/data/quest_repository.dart';
import 'package:yourdo/data/seed_pandoer_data.dart';
import 'package:yourdo/main.dart';
import 'package:yourdo/models/quest.dart';
import 'package:yourdo/models/quest_category.dart';
import 'package:yourdo/models/quest_glyph.dart';
import 'package:yourdo/screens/all_categories_page.dart';
import 'package:yourdo/screens/category_quests_page.dart';
import 'package:yourdo/screens/media_viewer_page.dart';
import 'package:yourdo/screens/post_detail_page.dart';
import 'package:yourdo/services/app_preferences_service.dart';
import 'package:yourdo/services/auth_service.dart';
import 'package:yourdo/services/connectivity_service.dart';
import 'package:yourdo/services/post_interaction_service.dart';
import 'package:yourdo/services/quest_history_service.dart';
import 'package:yourdo/theme/app_theme.dart';
import 'package:yourdo/widgets/post_skeleton.dart';
import 'package:yourdo/widgets/profile_tab_bar.dart';
import 'package:yourdo/widgets/quest_group_block.dart';

void main() {
  testWidgets('Home feed shows dummy posts and loads more on scroll', (
    tester,
  ) async {
    await tester.pumpWidget(const YourDoApp(startAuthenticated: true));

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();

    expect(find.text('pandoer'), findsWidgets);
    expect(find.text('Animasi Tradisional Phenakistoscope'), findsOneWidget);

    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.textContaining('(#1)'),
      500,
      scrollable: scrollable,
    );
    expect(find.text('Rizky Pratama'), findsWidgets);
    expect(find.textContaining('(#1)'), findsOneWidget);

    final images = tester.widgetList<Image>(find.byType(Image));
    final networkUrls = images
        .map((image) {
          final provider = image.image;
          return provider is ResizeImage ? provider.imageProvider : provider;
        })
        .whereType<NetworkImage>()
        .map((image) => image.url)
        .toSet();

    expect(
      networkUrls,
      contains('https://picsum.photos/seed/post0/600/400'),
    );

    // Gulir sampai ke bagian bawah untuk memicu infinite scroll (+5 post baru)
    await tester.scrollUntilVisible(
      find.textContaining('(#10)'),
      500,
      scrollable: scrollable,
    );
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.textContaining('(#15)'),
      500,
      scrollable: scrollable,
    );
    expect(find.textContaining('(#15)'), findsOneWidget);
  });

  testWidgets('Tapping a Home author opens that user profile', (tester) async {
    await tester.pumpWidget(const YourDoApp(startAuthenticated: true));

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('pandoer').first);
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Lagi seru-serunya kuliah, magang kreatif, dan ngumpulin momen bareng temen. Gas terus!',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Quest page shows core sections', (tester) async {
    await tester.pumpWidget(const YourDoApp(startAuthenticated: true));

    await tester.tap(find.text('Quests'));
    await tester.pumpAndSettle();

    expect(find.text('Browse categories'), findsOneWidget);
    expect(find.text('Recommended for you'), findsOneWidget);
    expect(find.text('Discover'), findsOneWidget);
    expect(find.text('Quests'), findsWidgets);
  });

  testWidgets('Show more toggles to Show less and collapses again', (
    tester,
  ) async {
    const category = QuestCategory(
      id: 'test',
      name: 'Test',
      color: Color(0xFF1F5EFF),
      glyph: QuestGlyph.clapperboard,
    );
    const quests = [
      Quest(
        id: 'q1',
        title: 'Quest one',
        categoryId: 'test',
        achievementLabel: 'ONE',
        description: 'First',
        glyph: QuestGlyph.clapperboard,
      ),
      Quest(
        id: 'q2',
        title: 'Quest two',
        categoryId: 'test',
        achievementLabel: 'TWO',
        description: 'Second',
        glyph: QuestGlyph.clapperboard,
      ),
      Quest(
        id: 'q3',
        title: 'Quest three',
        categoryId: 'test',
        achievementLabel: 'THREE',
        description: 'Third',
        glyph: QuestGlyph.clapperboard,
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: QuestGroupBlock(
            description: 'Test group',
            quests: quests,
            categoryOf: (_) => category,
            onQuestTap: (_) {},
            initialVisibleCount: 2,
          ),
        ),
      ),
    );

    expect(find.text('Quest one'), findsOneWidget);
    expect(find.text('Quest two'), findsOneWidget);
    expect(find.text('Quest three'), findsNothing);
    expect(find.text('Show more'), findsOneWidget);
    expect(find.text('Show less'), findsNothing);

    await tester.tap(find.text('Show more'));
    await tester.pumpAndSettle();

    expect(find.text('Quest three'), findsOneWidget);
    expect(find.text('Show less'), findsOneWidget);
    expect(find.text('Show more'), findsNothing);

    await tester.tap(find.text('Show less'));
    await tester.pumpAndSettle();

    expect(find.text('Quest three'), findsNothing);
    expect(find.text('Show more'), findsOneWidget);
    expect(find.text('Show less'), findsNothing);
  });

  testWidgets('New user profile starts empty and counts taken quests dynamically', (
    tester,
  ) async {
    QuestHistoryService.clearForTest();
    await tester.pumpWidget(const YourDoApp());

    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();

    final username = 'fresh_${DateTime.now().millisecondsSinceEpoch}';
    await tester.enterText(
      find.widgetWithText(TextField, 'Email/username'),
      username,
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Password'),
      'rahasia123',
    );
    await tester.tap(find.text('SIGN UP'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1400));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    expect(find.text('Quest taken'), findsOneWidget);
    expect(find.text('0'), findsWidgets);
    expect(
      find.text(
        'Belum ada quest yang diambil. Ambil quest untuk melihat rekap badge bulananmu!',
      ),
      findsOneWidget,
    );
    expect(find.text('No posts yet.'), findsOneWidget);

    // Record quests in two different months for this user
    final userId = AuthService().currentUser!.id;
    final movieQuest = MockQuestData.quests.firstWhere(
      (q) => q.id == 'q_watch_movie',
    );
    final designQuest = MockQuestData.quests.firstWhere(
      (q) => q.id == 'q_motion',
    );

    await QuestHistoryService.recordQuestTaken(
      userId: userId,
      quest: movieQuest,
      takenAt: DateTime(2026, 9, 10),
    );
    await QuestHistoryService.recordQuestTaken(
      userId: userId,
      quest: movieQuest,
      takenAt: DateTime(2026, 9, 15),
    );
    await QuestHistoryService.recordQuestTaken(
      userId: userId,
      quest: designQuest,
      takenAt: DateTime(2026, 10, 5),
    );
    AuthService.refreshProfile();
    await tester.pumpAndSettle();

    expect(find.text('3'), findsOneWidget);
    // Default hanya menampilkan bulan terbaru (October 2026)
    expect(find.text('October 2026'), findsWidgets);
    expect(find.text('DESIGNER'), findsOneWidget);
    expect(find.text('Made 1 design'), findsOneWidget);
    expect(find.text('MOVIE WATCHER'), findsNothing);

    // Pindah bulan ke September 2026 lewat dropdown
    await tester.tap(find.byKey(const Key('recap_month_dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('September 2026').last);
    await tester.pumpAndSettle();

    expect(find.text('MOVIE WATCHER'), findsOneWidget);
    expect(find.text('Watched 2 movies'), findsOneWidget);
    expect(find.text('DESIGNER'), findsNothing);

    // Check Quests tab shows real taken quests
    final questsTab = find.descendant(
      of: find.byType(ProfileTabBar),
      matching: find.text('Quests'),
    );
    await tester.ensureVisible(questsTab);
    await tester.pumpAndSettle();
    await tester.tap(questsTab);
    await tester.pumpAndSettle();

    expect(find.text('Watch a movie'), findsOneWidget);
    expect(find.text('2 quests'), findsOneWidget);
    expect(find.text('Create a motion graphic'), findsOneWidget);
  });

  test('Catalog contains all 6 categories, subcategories, and expected badges', () {
    expect(MockQuestData.categories.length, 6);
    final badges = MockQuestData.quests.map((q) => q.achievementLabel).toSet();
    expect(
      badges,
      containsAll([
        'MOVIE WATCHER',
        'CINEMA EXPLORER',
        'GENRE EXPLORER',
        'DIRECTOR DISCOVERER',
        'SERIES STARTER',
        'SEASON FINISHER',
        'SERIES BINGER',
        'GENRE HOPPER',
        'ALBUM LISTENER',
        'ARTIST DISCOVERER',
        'TIME TRAVELER',
        'MUSIC EXPLORER',
        'DISCOGRAPHY DIVER',
        'PODCAST LISTENER',
        'GAME DISCOVERER',
        'GAME FINISHER',
        'INDIE EXPLORER',
        'RETRO EXPLORER',
        'BODY BUILDER',
        'WALKER',
        'RUNNER',
        'SPORTS PLAYER',
        'STRETCHER',
        'NATURE LOVER',
        'HIKER',
        'TRAVELER',
        'ATTRACTION EXPLORER',
        'CONCERT GOER',
        'PARTYGOER',
        'HOST',
        'TEAM PLAYER',
        'ROMANTIC',
        'LIVE AUDIENCE',
        'CRAFTPERSON',
        'ILLUSTRATOR',
        'PHOTOGRAPHER',
        'CONTENT CREATOR',
        'FILMMAKER',
        'WRITER',
        'MUSIC DEVELOPER',
        'DESIGNER',
        'KNOWLEDGE SEEKER',
        'BOOK READER',
        'ACADEMIA',
        'LANGUAGE LEARNER',
        'COURSE TAKER',
        'SKILL BUILDER',
      ]),
    );
  });

  testWidgets('Login starts empty and validates required fields', (tester) async {
    await tester.pumpWidget(const YourDoApp());

    expect(find.text('Login'), findsOneWidget);
    expect(find.text('Email/username'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);

    await tester.tap(find.text('LOGIN'));
    await tester.pump();

    expect(find.text('Username wajib diisi'), findsOneWidget);
    expect(find.text('Password wajib diisi'), findsOneWidget);
  });

  testWidgets('Login shows error for wrong credentials', (tester) async {
    await tester.pumpWidget(const YourDoApp());

    await tester.enterText(find.widgetWithText(TextField, 'Email/username'), 'demo');
    await tester.enterText(find.widgetWithText(TextField, 'Password'), 'salah');
    await tester.tap(find.text('LOGIN'));
    await tester.pump();

    expect(find.text('Memproses login...'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1000));
    await tester.pump();

    expect(find.text('Username atau password salah'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
  });

  testWidgets('Login succeeds and opens the app home', (tester) async {
    await tester.pumpWidget(const YourDoApp());

    await tester.enterText(find.widgetWithText(TextField, 'Email/username'), 'demo');
    await tester.enterText(find.widgetWithText(TextField, 'Password'), 'password123');
    await tester.tap(find.text('LOGIN'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1400));
    await tester.pump();

    // Saat baru masuk ke Home page, skeleton loading tampil selama ~400 ms
    expect(find.byType(PostSkeletonList), findsOneWidget);

    await tester.pumpAndSettle();

    expect(find.text('pandoer'), findsWidgets);
  });

  testWidgets('Sign up page is reachable from login', (tester) async {
    await tester.pumpWidget(const YourDoApp());

    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();

    expect(find.text('Sign up'), findsWidgets);
    expect(find.text('SIGN UP'), findsOneWidget);
    expect(find.text('Already have an account? '), findsOneWidget);
  });

  testWidgets('Sign up persists local user for logout and re-login', (
    tester,
  ) async {
    await tester.pumpWidget(const YourDoApp());

    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();

    final username = 'user_${DateTime.now().millisecondsSinceEpoch}';
    await tester.enterText(
      find.widgetWithText(TextField, 'Email/username'),
      username,
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Password'),
      'rahasia123',
    );
    await tester.tap(find.text('SIGN UP'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1400));
    await tester.pumpAndSettle();

    expect(find.text('pandoer'), findsWidgets);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Logout'));
    await tester.pumpAndSettle();

    expect(find.text('Keluar dari akun?'), findsOneWidget);
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();

    expect(find.text('Login'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Email/username'),
      username,
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Password'),
      'rahasia123',
    );
    await tester.tap(find.text('LOGIN'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1400));
    await tester.pumpAndSettle();

    expect(find.text('pandoer'), findsWidgets);
  });

  testWidgets('Editing profile updates display name and bio across profile and posts', (
    tester,
  ) async {
    await tester.pumpWidget(const YourDoApp(startAuthenticated: true));

    await tester.tap(find.text('Profile'));
    await tester.pump();
    expect(find.byType(PostSkeletonList), findsOneWidget);
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.edit_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Edit Profile'), findsOneWidget);

    final dialogFields = find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(dialogFields.first, 'Ivander Putra');
    await tester.enterText(dialogFields.last, 'Bio baru Ivander');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('Ivander Putra'), findsWidgets);
    expect(find.text('Bio baru Ivander'), findsOneWidget);
    expect(find.text('Profil berhasil diperbarui'), findsOneWidget);
  });

  testWidgets('Profile username is automatically formatted from email', (
    tester,
  ) async {
    expect(
      AuthService.formatUsernameFromEmail('rawang.hs12@gmail.com'),
      '@rawang.hs',
    );

    await tester.pumpWidget(const YourDoApp());

    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();

    final email = 'rawang.hs${DateTime.now().millisecondsSinceEpoch}@gmail.com';
    await tester.enterText(
      find.widgetWithText(TextField, 'Email/username'),
      email,
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Password'),
      'rahasia123',
    );
    await tester.tap(find.text('SIGN UP'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1400));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    expect(find.text('@rawang.hs'), findsOneWidget);
    expect(find.textContaining('@rawang.hs'), findsWidgets);
  });

  testWidgets('Splash screen shows YourDo logo, zooms, and enters Login', (
    tester,
  ) async {
    await tester.pumpWidget(const YourDoApp(showSplash: true));

    expect(find.text('YourDo'), findsOneWidget);
    expect(find.text('Login'), findsNothing);

    await tester.pump(const Duration(milliseconds: 750));
    await tester.pumpAndSettle();

    expect(find.text('Login'), findsOneWidget);
  });

  testWidgets('CategoryQuestsPage shows in-category search bar and filters quests', (
    tester,
  ) async {
    const repo = QuestRepository();
    final mediaCategory = repo.categories.first;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: CategoryQuestsPage(
          category: mediaCategory,
          repository: repo,
        ),
      ),
    );

    expect(find.byKey(const Key('category_quest_search_field')), findsOneWidget);
    expect(find.text('Watch a movie'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('category_quest_search_field')),
      'podcast',
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('Listen to a podcast'), findsOneWidget);
    expect(find.text('Watch a movie'), findsNothing);
  });

  testWidgets('Offline UX displays offline banner when device is offline', (
    tester,
  ) async {
    ConnectivityService.setOfflineForTest(true);
    addTearDown(() => ConnectivityService.setOfflineForTest(false));

    await tester.pumpWidget(const YourDoApp(startAuthenticated: true));
    await tester.pumpAndSettle();

    expect(
      find.text('Mode Offline — Quest & profil tetap tersimpan lokal'),
      findsOneWidget,
    );
  });

  testWidgets('Search UX filters quests by badge/title and shows reset empty state', (
    tester,
  ) async {
    AppPreferencesService.resetForTest(hasSeenOnboarding: true);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: const AllCategoriesPage(repository: QuestRepository()),
      ),
    );

    await tester.enterText(
      find.byKey(const Key('quest_search_field')),
      'blender',
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('Make a 3D model in Blender'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('quest_search_field')),
      'tidak_ada_sama_sekali_xyz',
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('Quest tidak ditemukan'), findsOneWidget);
    await tester.tap(find.text('Reset Pencarian'));
    await tester.pumpAndSettle();

    expect(find.text('Media & Entertainment'), findsWidgets);
  });

  testWidgets('Home search icon opens SearchUsersPage and finds registered users', (
    tester,
  ) async {
    final uniqueName = 'budi_${DateTime.now().millisecondsSinceEpoch}';
    final uniqueDisplay = 'Budi $uniqueName';
    await tester.runAsync(() async {
      final auth = AuthService();
      await auth.signUp(username: uniqueName, password: 'password123');
      await auth.updateProfile(displayName: uniqueDisplay, bio: 'Suka hiking');
      final budiId = auth.currentUser!.id;
      await QuestHistoryService.recordQuestTaken(
        userId: budiId,
        quest: MockQuestData.quests.firstWhere((q) => q.id == 'q_hike'),
        takenAt: DateTime(2026, 11, 12),
      );
    });

    await tester.pumpWidget(const YourDoApp(startAuthenticated: true));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('home_search_users_button')));
    await tester.pumpAndSettle();

    expect(find.text('Cari Pengguna'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('user_search_field')),
      uniqueDisplay,
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text(uniqueDisplay), findsWidgets);
    expect(find.text('1 quest'), findsOneWidget);

    await tester.tap(find.text(uniqueDisplay).last);
    await tester.pumpAndSettle();

    expect(find.text('Suka hiking'), findsOneWidget);
    expect(find.text('HIKER'), findsOneWidget);
    expect(find.text('November 2026'), findsWidgets);
  });

  testWidgets('Seeded @pandoer account logs in with 7 quests, recap, and posts', (
    tester,
  ) async {
    await tester.pumpWidget(const YourDoApp());

    await tester.enterText(
      find.widgetWithText(TextField, 'Email/username'),
      'pandoer@gmail.com',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Password'),
      '123456',
    );
    await tester.tap(find.text('LOGIN'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1400));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    expect(find.text('@pandoer'), findsWidgets);
    expect(find.text('7'), findsOneWidget);
    expect(find.text('Animasi Tradisional Phenakistoscope'), findsOneWidget);
    expect(find.text('Nonton Mickey 17'), findsOneWidget);

    // Buka tab Quests dan ketuk kategori quest untuk masuk halaman detail
    final questsTab = find.descendant(
      of: find.byType(ProfileTabBar),
      matching: find.text('Quests'),
    );
    await tester.ensureVisible(questsTab);
    await tester.pumpAndSettle();
    await tester.tap(questsTab);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Create a motion graphic'));
    await tester.pumpAndSettle();

    expect(find.text('Riwayat Pengambilan'), findsOneWidget);
    expect(find.text('Postingan Terkait'), findsOneWidget);
  });

  testWidgets('PostDetailPage shows real 0 likes/comments initially and updates on real user action', (
    tester,
  ) async {
    PostInteractionService.clearForTest();
    await tester.runAsync(() async {
      await AuthService().login(
        username: 'pandoer@gmail.com',
        password: '123456',
      );
    });

    final post = SeedPandoerData.posts.first;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: PostDetailPage(post: post),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('0 Likes'), findsOneWidget);
    expect(find.text('0 Komentar'), findsOneWidget);
    expect(find.text('Belum ada komentar'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('comment_input_field')),
      'Keren banget animasinya!',
    );
    await tester.tap(find.byKey(const Key('send_comment_button')));
    await tester.pumpAndSettle();

    expect(find.text('1 Komentar'), findsOneWidget);
    expect(find.text('Keren banget animasinya!'), findsOneWidget);

    await tester.ensureVisible(find.text('0 Likes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('0 Likes'));
    await tester.pumpAndSettle();
    expect(find.text('1 Likes'), findsOneWidget);

    await tester.ensureVisible(find.text('Likes (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Likes (1)'));
    await tester.pumpAndSettle();
    expect(find.text('@pandoer'), findsWidgets);
  });

  testWidgets('Profile Activity button opens engagement page and tapping post media opens full-screen viewer', (
    tester,
  ) async {
    PostInteractionService.clearForTest();
    await tester.runAsync(() async {
      await AuthService().login(
        username: 'pandoer@gmail.com',
        password: '123456',
      );
    });

    await tester.pumpWidget(const YourDoApp(startAuthenticated: true));
    await tester.pumpAndSettle();

    // Tap first post image on Home to open full-screen MediaViewerPage
    await tester.tap(find.byType(Image).first);
    await tester.pumpAndSettle();

    expect(find.byType(MediaViewerPage), findsOneWidget);
    expect(find.text('1 / 2'), findsOneWidget);

    await tester.tap(find.byKey(const Key('media_viewer_close')));
    await tester.pumpAndSettle();
    expect(find.byType(MediaViewerPage), findsNothing);

    // Go to Profile and open Aktivitas & Engagement page
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('profile_activity_button')));
    await tester.pumpAndSettle();

    expect(find.text('Aktivitas & Engagement'), findsOneWidget);
    expect(find.text('Total Likes'), findsOneWidget);
    expect(find.text('Belum ada interaksi'), findsOneWidget);
  });
}
