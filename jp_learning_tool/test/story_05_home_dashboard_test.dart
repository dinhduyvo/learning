import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jp_learning_tool/core/db/app_database.dart';
import 'package:jp_learning_tool/core/session/session_service.dart';
import 'package:jp_learning_tool/core/settings/display_settings.dart';
import 'package:jp_learning_tool/core/theme/app_theme.dart';
import 'package:jp_learning_tool/features/curriculum/home_screen.dart';
import 'package:jp_learning_tool/features/curriculum/widgets/kanji_writing_sheet.dart';
import 'package:jp_learning_tool/features/curriculum/widgets/vocab_flashcard_sheet.dart';
import 'package:jp_learning_tool/repositories/auth_repository.dart';
import 'package:jp_learning_tool/repositories/curriculum_repository.dart';
import 'package:jp_learning_tool/repositories/study_repository.dart';

import 'helpers/fake_auth_gateway.dart';

Future<AppDatabase> _createSeededDb({
  bool seedDueVocab = false,
  bool seedDueKanji = false,
  bool seedFavorites = false,
}) async {
  final db = AppDatabase(NativeDatabase.memory());
  await db.into(db.users).insert(
        UsersCompanion.insert(
          id: 'u1',
          email: 'tester@example.com',
          displayName: 'Minh',
          targetLevel: const Value('N5'),
        ),
      );
  await db.into(db.lessons).insert(
        LessonsCompanion.insert(
          id: 'n5_01',
          lessonNumber: 1,
          title: 'Bài 1: Chào hỏi & Giới thiệu bản thân',
          description: const Value('Mẫu câu giao tiếp cơ bản hằng ngày'),
          level: 'N5',
          language: const Value('ja'),
        ),
      );
  await db.into(db.lessons).insert(
        LessonsCompanion.insert(
          id: 'b1_01',
          lessonNumber: 1,
          title: 'Bài 1: Daily Routines',
          description: const Value('English B1 starter lesson'),
          level: 'B1',
          language: const Value('en'),
        ),
      );
  await db.into(db.vocabItems).insert(
        VocabItemsCompanion.insert(
          id: 'v1',
          lessonId: 'n5_01',
          word: '私',
          reading: 'わたし',
          meaning: 'Tôi',
          partOfSpeech: const Value('Đại từ'),
          exampleJp: const Value('私はミンです。'),
          exampleVi: const Value('Tôi là Minh.'),
        ),
      );
  await db.into(db.kanjiItems).insert(
        KanjiItemsCompanion.insert(
          id: 'k1',
          lessonId: 'n5_01',
          character: '日',
          onyomi: const Value('ニチ・ジツ'),
          kunyomi: const Value('ひ・か'),
          meaning: 'Ngày, mặt trời',
          strokes: const Value(4),
        ),
      );

  final pastDue = DateTime.now().subtract(const Duration(hours: 2));
  if (seedDueVocab) {
    await db.into(db.srsCards).insert(
          SrsCardsCompanion.insert(
            id: 'srs_v1',
            userId: 'u1',
            itemType: 'vocab',
            itemId: 'v1',
            nextReviewAt: pastDue,
          ),
        );
  }
  if (seedDueKanji) {
    await db.into(db.srsCards).insert(
          SrsCardsCompanion.insert(
            id: 'srs_k1',
            userId: 'u1',
            itemType: 'kanji',
            itemId: 'k1',
            nextReviewAt: pastDue,
          ),
        );
  }
  if (seedFavorites) {
    final studyRepo = StudyRepository(db);
    await studyRepo.setItemFavorite(
      userId: 'u1',
      itemType: 'vocab',
      itemId: 'v1',
      isFavorite: true,
    );
    await studyRepo.setItemFavorite(
      userId: 'u1',
      itemType: 'kanji',
      itemId: 'k1',
      isFavorite: true,
    );
  }
  return db;
}

Widget _buildHome({
  required User user,
  required AuthRepository authRepo,
  required CurriculumRepository curriculumRepo,
  required StudyRepository studyRepo,
  double textScale = 1.0,
}) {
  return DisplaySettingsScope(
    controller: DisplaySettingsController(),
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
        ),
        child: child!,
      ),
      home: HomeScreen(
        user: user,
        authRepository: authRepo,
        curriculumRepository: curriculumRepo,
        studyRepository: studyRepo,
        onLoggedOut: () {},
        themeMode: ThemeMode.light,
        onToggleTheme: () {},
      ),
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
      'REQ-16 (OKR-3): Lesson 01 is visible above the fold on 390x844 with due Kanji & Favorites',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = await _createSeededDb(
      seedDueVocab: true,
      seedDueKanji: true,
      seedFavorites: true,
    );
    addTearDown(db.close);

    final user = await (db.select(db.users)).getSingle();
    await tester.pumpWidget(
      _buildHome(
        user: user,
        authRepo: AuthRepository(db, SessionService(), gateway: FakeAuthGateway()),
        curriculumRepo: CurriculumRepository(db),
        studyRepo: StudyRepository(db),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ôn viết Kanji (1 chữ đến hạn)'), findsOneWidget);
    expect(find.text('Từ vựng (1)'), findsOneWidget);

    final lesson01Finder = find.text('Chào hỏi & Giới thiệu bản thân');
    expect(lesson01Finder, findsOneWidget);
    final rect = tester.getRect(lesson01Finder);
    expect(rect.top, greaterThanOrEqualTo(0));
    expect(rect.bottom, lessThanOrEqualTo(844));
  });

  testWidgets(
      'REQ-16a (OKR-3): Tapping "Cần ôn: X thẻ" opens VocabFlashcardSheet and refreshes on return',
      (tester) async {
    final db = await _createSeededDb(seedDueVocab: true);
    addTearDown(db.close);

    final user = await (db.select(db.users)).getSingle();
    await tester.pumpWidget(
      _buildHome(
        user: user,
        authRepo: AuthRepository(db, SessionService(), gateway: FakeAuthGateway()),
        curriculumRepo: CurriculumRepository(db),
        studyRepo: StudyRepository(db),
      ),
    );
    await tester.pumpAndSettle();

    final dueBadge = find.text('Cần ôn: 1 thẻ');
    expect(dueBadge, findsOneWidget);

    final inkWell = tester.getSize(
      find.ancestor(of: dueBadge, matching: find.byType(InkWell)).first,
    );
    expect(inkWell.width, greaterThanOrEqualTo(48));
    expect(inkWell.height, greaterThanOrEqualTo(48));

    await tester.tap(dueBadge);
    await tester.pumpAndSettle();

    expect(find.byType(VocabFlashcardSheet), findsOneWidget);
    expect(find.text('Ôn tập từ vựng đến hạn'), findsOneWidget);

    // Rate card so it is no longer due, then return to Home
    await tester.tap(find.text('Chạm để lật thẻ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đã thuộc'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xong'));
    await tester.pumpAndSettle();

    expect(find.byType(VocabFlashcardSheet), findsNothing);
    expect(find.text('Cần ôn: 1 thẻ'), findsNothing);
  });

  testWidgets(
      'REQ-16a fallback: Tapping "Cần ôn: X thẻ" with 0 due vocab & due Kanji > 0 opens KanjiWritingSheet',
      (tester) async {
    final db = await _createSeededDb(seedDueKanji: true);
    addTearDown(db.close);

    final user = await (db.select(db.users)).getSingle();
    await tester.pumpWidget(
      _buildHome(
        user: user,
        authRepo: AuthRepository(db, SessionService(), gateway: FakeAuthGateway()),
        curriculumRepo: CurriculumRepository(db),
        studyRepo: StudyRepository(db),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cần ôn: 1 thẻ'));
    await tester.pumpAndSettle();

    expect(find.byType(KanjiWritingSheet), findsOneWidget);
  });

  testWidgets(
      'REQ-16b / INV-1 / INV-3: 4 labeled status filter chips have >= 48dp targets & zero overflow at 360x640 1.3x',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final errors = <FlutterErrorDetails>[];
    final prevOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      errors.add(details);
      prevOnError?.call(details);
    };
    addTearDown(() => FlutterError.onError = prevOnError);

    final db = await _createSeededDb();
    addTearDown(db.close);

    final user = await (db.select(db.users)).getSingle();
    await tester.pumpWidget(
      _buildHome(
        user: user,
        authRepo: AuthRepository(db, SessionService(), gateway: FakeAuthGateway()),
        curriculumRepo: CurriculumRepository(db),
        studyRepo: StudyRepository(db),
        textScale: 1.3,
      ),
    );
    await tester.pumpAndSettle();

    expect(errors, isEmpty);
    expect(find.text('Tất cả (1)'), findsOneWidget);
    expect(find.text('Đang học (0)'), findsOneWidget);
    expect(find.text('Hoàn thành (0)'), findsOneWidget);
    expect(find.text('Chưa học (1)'), findsOneWidget);

    for (final label in [
      'Tất cả (1)',
      'Đang học (0)',
      'Hoàn thành (0)',
      'Chưa học (1)',
    ]) {
      final size = tester.getSize(
        find.ancestor(of: find.text(label), matching: find.byType(InkWell)).first,
      );
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    }
  });

  testWidgets(
      'REQ-17 / REQ-17a / INV-1: AppBar separates profile settings & course switcher, and localizes greeting for CEFR',
      (tester) async {
    final db = await _createSeededDb();
    addTearDown(db.close);

    final user = await (db.select(db.users)).getSingle();
    await tester.pumpWidget(
      _buildHome(
        user: user,
        authRepo: AuthRepository(db, SessionService(), gateway: FakeAuthGateway()),
        curriculumRepo: CurriculumRepository(db),
        studyRepo: StudyRepository(db),
      ),
    );
    await tester.pumpAndSettle();

    // JLPT N5 greeting
    expect(find.text('こんにちは, Minh'), findsOneWidget);
    expect(find.text('Đang học: JLPT N5'), findsOneWidget);

    // Avatar button >= 48x48dp opens Profile Settings
    final avatarFinder = find.text('M');
    final avatarTapTarget =
        find.ancestor(of: avatarFinder, matching: find.byType(InkWell)).first;
    final avatarSize = tester.getSize(avatarTapTarget);
    expect(avatarSize.width, greaterThanOrEqualTo(48));
    expect(avatarSize.height, greaterThanOrEqualTo(48));

    await tester.tap(avatarTapTarget);
    await tester.pumpAndSettle();
    expect(find.text('Chế độ tối'), findsOneWidget);
    expect(find.text('Đăng xuất'), findsOneWidget);

    // Dismiss Profile Settings sheet
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    // Course indicator >= 48x48dp opens Course Switcher
    final courseFinder = find.text('Đang học: JLPT N5');
    final courseTapTarget =
        find.ancestor(of: courseFinder, matching: find.byType(InkWell)).first;
    final courseSize = tester.getSize(courseTapTarget);
    expect(courseSize.width, greaterThanOrEqualTo(48));
    expect(courseSize.height, greaterThanOrEqualTo(48));

    await tester.tap(courseTapTarget);
    await tester.pumpAndSettle();
    expect(find.text('Chọn khóa học'), findsOneWidget);

    // Switch to CEFR B1
    await tester.tap(find.text('CEFR B1'));
    await tester.pumpAndSettle();

    expect(find.text('Hello, Minh'), findsOneWidget);
    expect(find.text('Đang học: CEFR B1'), findsOneWidget);
  });
}
