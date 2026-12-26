import 'package:fe_sekty/data/models/user_profile_model.dart';
import 'package:fe_sekty/data/services/auth_repository.dart';
import 'package:fe_sekty/data/services/profile_repository.dart';
import 'package:fe_sekty/data/services/session_store.dart';
import 'package:fe_sekty/ui/screens/home/profile/profile_screen.dart';
import 'package:fe_sekty/utils/helpers/validators.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// مستخدم الجلسة في الاختبارات (بدل بيانات ثابتة جوه الشاشة)
const UserProfile _mona = UserProfile(
  id: 'user_mona',
  firstName: 'Mona',
  lastName: 'Adel',
  email: 'mona.adel@cu.edu.eg',
  phone: '1000000000',
);

Future<void> _pumpProfile(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const MaterialApp(home: ProfileScreen()));
  await tester.pumpAndSettle();
}

Finder get _phoneField => find.byKey(const ValueKey('profile_phone_field'));

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    MockAuthRepository.reset();
    SessionStore.instance.reset();
  });

  group('Phone validation', () {
    test('accepts common Egyptian formats', () {
      for (final input in ['010 0000 0000', '01012345678', '+20 101 234 5678', '1512345678']) {
        expect(Validators.profilePhone(input), isNull, reason: input);
      }
      expect(Validators.normalizeEgyptianPhone('010 1234 5678'), '1012345678');
      expect(Validators.normalizeEgyptianPhone('+201012345678'), '1012345678');
    });

    test('rejects empty, short and non-mobile numbers', () {
      expect(Validators.profilePhone(''), isNotNull);
      expect(Validators.profilePhone('010 123'), isNotNull);
      expect(Validators.profilePhone('013 1234 5678'), isNotNull);
      expect(Validators.profilePhone('010 1234 56789'), isNotNull);
    });

    test('formats 10 digits like the design', () {
      expect(UserProfile.formatPhone('1000000000'), '010 0000 0000');
    });
  });

  group('Session', () {
    test('sign in derives the name from the email', () async {
      await const MockAuthRepository().signIn(
        email: 'youssef.hassan@uni.edu.eg',
        password: 'x',
      );
      final UserProfile user = SessionStore.instance.user!;
      expect(user.fullName, 'Youssef Hassan');
      expect(user.initials, 'YH');
      expect(user.phone, isEmpty);
    });

    test('sign in after register returns the registered user', () async {
      const repo = MockAuthRepository();
      await repo.register(
        firstName: 'Mona',
        lastName: 'Adel',
        phone: '1012345678',
        email: 'mona.adel@cu.edu.eg',
        password: 'x',
      );
      SessionStore.instance.end();
      await repo.signIn(email: 'Mona.Adel@cu.edu.eg', password: 'x');
      expect(SessionStore.instance.user!.phone, '1012345678');
    });

    test('profile repository needs a signed-in user', () async {
      expect(
        () => ProfileRepository.instance.getProfile(),
        throwsA(isA<NotSignedInException>()),
      );
    });
  });

  group('ProfileScreen', () {
    testWidgets('shows the signed-in user with no back button', (tester) async {
      SessionStore.instance.start(_mona);
      await _pumpProfile(tester);

      expect(find.text('MA'), findsOneWidget); // الحروف الأولى من الاسم
      expect(find.text('Mona Adel'), findsOneWidget);
      expect(find.text('mona.adel@cu.edu.eg'), findsOneWidget);
      expect(find.text('010 0000 0000'), findsOneWidget);
      // العناوين فوق الخانات
      expect(find.text('University email'), findsOneWidget);
      expect(find.text('Phone number'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back), findsNothing);
      expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
      // القلم عند الصورة والتليفون بس، مش جنب الاسم
      expect(find.byIcon(Icons.edit_outlined), findsNWidgets(2));
      // الإيميل للقراءة بس
      final EditableText email = tester.widget(
        find.descendant(
          of: find.byKey(const ValueKey('profile_email_field')),
          matching: find.byType(EditableText),
        ),
      );
      expect(email.readOnly, isTrue);
    });

    testWidgets('not signed in shows a sign-in prompt', (tester) async {
      await _pumpProfile(tester);
      expect(find.text("You're not signed in"), findsOneWidget);
      expect(find.text('Sign in'), findsOneWidget);
    });

    testWidgets('Save appears only after the phone changes', (tester) async {
      SessionStore.instance.start(_mona);
      await _pumpProfile(tester);
      expect(find.text('Save'), findsNothing);

      await tester.enterText(_phoneField, '011 2233 4455');
      await tester.pump();
      expect(find.text('Save'), findsOneWidget);

      await tester.enterText(_phoneField, '01000000000'); // نفس الرقم بشكل تاني
      await tester.pump();
      expect(find.text('Save'), findsNothing);
    });

    testWidgets('invalid phone shows an error and is not saved', (tester) async {
      SessionStore.instance.start(_mona);
      await _pumpProfile(tester);

      await tester.enterText(_phoneField, '013 1234');
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.textContaining('valid Egyptian mobile number'), findsOneWidget);
      expect(SessionStore.instance.user!.phone, '1000000000');
    });

    testWidgets('valid phone is saved to the shared session', (tester) async {
      SessionStore.instance.start(_mona);
      await _pumpProfile(tester);

      await tester.enterText(_phoneField, '+20 112 233 4455');
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Phone number updated.'), findsOneWidget);
      expect(find.text('011 2233 4455'), findsOneWidget);
      expect(find.text('Save'), findsNothing);
      // محفوظ في الجلسة المشتركة ← أي شاشة تانية تشوفه
      expect(SessionStore.instance.user!.phone, '1122334455');

      // فتح Profile من جديد (زي الرجوع من تاب تاني) ← نفس الرقم
      await tester.pumpWidget(const SizedBox());
      await _pumpProfile(tester);
      expect(find.text('011 2233 4455'), findsOneWidget);
    });

    testWidgets('changing the photo keeps initials as fallback', (tester) async {
      SessionStore.instance.start(_mona);
      await _pumpProfile(tester);

      await tester.tap(find.bySemanticsLabel('Change profile photo'));
      await tester.pumpAndSettle();
      expect(find.text('Profile photo'), findsOneWidget);

      await tester.tap(find.text('Choose from gallery'));
      await tester.pumpAndSettle();

      expect(find.text('Profile photo updated.'), findsOneWidget);
      expect(SessionStore.instance.user!.photoUrl, isNotNull);
      expect(find.text('MA'), findsOneWidget);
    });
  });
}
