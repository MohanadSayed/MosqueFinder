import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mosquefinder_app/core/config/supabase_config.dart';
import 'package:mosquefinder_app/data/repositories/favorites_repository_impl.dart';
import 'package:mosquefinder_app/domain/entities/mosque.dart';
import 'package:mosquefinder_app/services/mosque_service.dart';
import 'package:mosquefinder_app/services/user_session_service.dart';
import 'package:mosquefinder_app/ui/features/mosque_discovery/view_models/mosque_view_model.dart';
import 'package:mosquefinder_app/ui/screens/auth/reset_password_screen.dart';

void main() {
  group('SupabaseConfig', () {
    test(
      'normalizes /rest/v1/ suffix and exposes configured defaults & reset redirect URL',
      () {
        expect(
          SupabaseConfig.normalizeUrl(
            'https://ohozbjmiiejmlndilqze.supabase.co/rest/v1/',
          ),
          'https://ohozbjmiiejmlndilqze.supabase.co',
        );
        expect(SupabaseConfig.isConfigured, isTrue);
        expect(SupabaseConfig.url, 'https://ohozbjmiiejmlndilqze.supabase.co');
        expect(
          SupabaseConfig.resetPasswordRedirectUrl,
          'mosquefinder://reset-password',
        );
      },
    );
  });

  group('Password recovery helpers & screen', () {
    test(
      'isRecoveryUriInput distinguishes links from OTP codes and updatePassword validates length',
      () async {
        expect(
          UserSessionService.isRecoveryUriInput(
            'mosquefinder://reset-password?code=abc123',
          ),
          isTrue,
        );
        expect(
          UserSessionService.isRecoveryUriInput(
            'http://localhost:3000/?code=abc123',
          ),
          isTrue,
        );
        expect(UserSessionService.isRecoveryUriInput('123456'), isFalse);

        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final service = UserSessionService(prefs);

        final shortRes = await service.updatePassword('123');
        expect(shortRes.success, isFalse);
        expect(shortRes.errorMessage, contains('at least 6'));
      },
    );

    testWidgets(
      'ResetPasswordScreen validates mismatching passwords in ready mode',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final service = UserSessionService(prefs);

        await tester.pumpWidget(
          MaterialApp(
            home: ResetPasswordScreen(
              isSessionReady: true,
              sessionService: service,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Create New Password'), findsOneWidget);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'New Password'),
          'newpass123',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Confirm New Password'),
          'different123',
        );
        await tester.tap(find.text('Update Password'));
        await tester.pumpAndSettle();

        expect(find.text('Passwords do not match'), findsOneWidget);
      },
    );
  });

  group('Account persistence across logout/login', () {
    test(
      'preserves profile photo and full favorite mosques after logout and re-login',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();

        final sessionService = UserSessionService(prefs);
        final favoritesRepo = FavoritesRepositoryImpl(prefs);
        final vm = MosqueViewModel(MosqueService(Dio()), favoritesRepo);
        await vm.init();

        final sampleBytes = Uint8List.fromList([
          137,
          80,
          78,
          71,
          13,
          10,
          26,
          10,
        ]);

        // 1. Register user 1 with a profile photo
        final reg = await sessionService.registerWithResult(
          name: 'Mohanad',
          email: 'mohanad@example.com',
          password: 'password123',
          avatarBytes: sampleBytes,
          avatarExtension: 'png',
        );
        expect(reg.success, isTrue);
        expect(reg.session?.photoUrl, startsWith('data:image/png;base64,'));
        await vm.switchUser(reg.session!.email);

        // 2. Favorite a mosque that is NOT in the default famous list
        const neighborhoodMosque = Mosque(
          id: 'osm_547744252',
          name: 'El-Madina',
          address: 'منطقة ع، حدائق الأهرام',
          latitude: 29.9522707,
          longitude: 31.0903631,
          distanceKm: 0.4,
          isOpen: true,
          facilities: ['Size: Medium'],
        );
        await vm.toggleFavorite(neighborhoodMosque);
        expect(vm.favoriteMosques.length, 1);
        expect(vm.favoriteMosques.first.name, 'El-Madina');

        // 3. Sign out
        await sessionService.clearSession();
        await vm.switchUser(null);
        expect((await sessionService.getSession()).isLoggedIn, isFalse);
        expect(vm.favoriteMosques, isEmpty);

        // 4. Sign in as a different user -> should have no favorites from user 1
        final reg2 = await sessionService.registerWithResult(
          name: 'Ahmed',
          email: 'ahmed@example.com',
          password: 'password123',
        );
        expect(reg2.success, isTrue);
        await vm.switchUser(reg2.session!.email);
        expect(vm.favoriteMosques, isEmpty);

        // 5. Sign out user 2, log back into user 1
        await sessionService.clearSession();
        await vm.switchUser(null);

        final wrongPwd = await sessionService.signInWithResult(
          email: 'mohanad@example.com',
          password: 'wrongpassword',
        );
        expect(wrongPwd.success, isFalse);

        final login1 = await sessionService.signInWithResult(
          email: 'mohanad@example.com',
          password: 'password123',
        );
        expect(login1.success, isTrue);
        expect(login1.session?.name, 'Mohanad');
        expect(login1.session?.photoUrl, startsWith('data:image/png;base64,'));

        await vm.switchUser(login1.session!.email);
        expect(vm.favoriteMosques.length, 1);
        expect(vm.favoriteMosques.first.id, 'osm_547744252');
        expect(vm.favoriteMosques.first.name, 'El-Madina');
      },
    );
  });
}
