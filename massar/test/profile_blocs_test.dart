import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:massar/app/core/media/photo_picker.dart';
import 'package:massar/app/core/network/dio_service.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/core/secure_storage/secure_storage.dart';
import 'package:massar/app/screens/change_password/bloc/change_password_bloc.dart';
import 'package:massar/app/screens/change_password/bloc/change_password_event.dart';
import 'package:massar/app/screens/edit_profile/bloc/edit_profile_bloc.dart';
import 'package:massar/app/screens/edit_profile/bloc/edit_profile_event.dart';
import 'package:massar/app/screens/profile/bloc/profile_bloc.dart';
import 'package:massar/app/screens/profile/bloc/profile_event.dart';

import 'helpers/app_test_helpers.dart';

void main() {
  late FakeAuthRepository repo;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    repo = FakeAuthRepository();
  });

  // --------------------------------------------------------------- edit name

  group('EditProfileBloc', () {
    late EditProfileBloc bloc;

    setUp(() => bloc = EditProfileBloc(authRepository: repo));
    tearDown(() => bloc.close());

    Future<void> submit(String name) async {
      bloc.add(NameSubmittedEvent(name));
      await bloc.stream.firstWhere((s) => !s.status.isInProgress);
    }

    test('an empty or blank name is refused without calling the API', () async {
      await submit('   ');

      expect(bloc.state.status, NetworkStatus.failure);
      expect(bloc.state.errorMessage, 'Please enter your name');
      expect(repo.updateNameCalls, isEmpty);
    });

    test('a name longer than the API accepts (255) is refused locally', () async {
      await submit('x' * 256);

      expect(bloc.state.errorMessage, 'The name is too long');
      expect(repo.updateNameCalls, isEmpty);
    });

    test('success: sends the trimmed name and saves the updated user', () async {
      await secureStorage.saveSession('tok', testUser());

      await submit('  Moaz Alnahas ');

      expect(repo.updateNameCalls.single, 'Moaz Alnahas');
      expect(bloc.state.status, NetworkStatus.success);
      expect(bloc.state.errorMessage, isNull);

      final saved = jsonDecode((await secureStorage.getUser())!);
      expect(saved['name'], 'Moaz Alnahas');
      expect(await secureStorage.getToken(), 'tok',
          reason: 'the session itself is untouched');
    });

    test('a name that is taken shows the server\'s field error', () async {
      repo.onUpdateName = (_) async => throw const ApiException(
            'Validation failed',
            statusCode: 422,
            data: {
              'status': false,
              'message': 'Validation failed',
              'data': {
                'name': ['The name has already been taken.'],
              },
            },
          );
      await secureStorage.saveSession('tok', testUser());

      await submit('Taken');

      expect(bloc.state.status, NetworkStatus.failure);
      expect(bloc.state.errorMessage, 'The name has already been taken.');
      expect(jsonDecode((await secureStorage.getUser())!)['name'],
          'QA Test User',
          reason: 'nothing is saved when the server refuses');
    });

    test('other failures show the message without the "Exception:" prefix',
        () async {
      repo.onUpdateName = (_) async => throw Exception('Unauthenticated.');

      await submit('Moaz');

      expect(bloc.state.errorMessage, 'Unauthenticated.');
    });

    test('retrying after a failure clears the old error', () async {
      await submit('');
      expect(bloc.state.errorMessage, isNotNull);

      bloc.add(const NameSubmittedEvent('Moaz'));
      final states = await bloc.stream
          .firstWhere((s) => s.status.isInProgress)
          .then((s) => s);

      expect(states.errorMessage, isNull);
    });

    group('photo', () {
      late FakePhotoPicker picker;
      late EditProfileBloc withPicker;

      setUp(() {
        picker = FakePhotoPicker();
        withPicker = EditProfileBloc(authRepository: repo, photoPicker: picker);
      });
      tearDown(() => withPicker.close());

      Future<void> pick(PhotoSource source) async {
        withPicker.add(PhotoPickRequestedEvent(source));
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);
      }

      Future<void> save(String name) async {
        withPicker.add(NameSubmittedEvent(name));
        await withPicker.stream.firstWhere((s) => !s.status.isInProgress);
      }

      test('a picked photo is held until saved, and asked from the source chosen',
          () async {
        await pick(PhotoSource.camera);

        expect(picker.requests, [PhotoSource.camera]);
        expect(withPicker.state.photo, same(picker.next));
        expect(withPicker.state.errorMessage, isNull);
      });

      test('backing out of the chooser keeps the photo that was there',
          () async {
        await pick(PhotoSource.gallery);
        final first = withPicker.state.photo;

        picker.next = null;
        await pick(PhotoSource.gallery);

        expect(withPicker.state.photo, same(first));
      });

      test('a photo can be removed again', () async {
        await pick(PhotoSource.gallery);
        withPicker.add(const PhotoRemovedEvent());
        await Future<void>.delayed(Duration.zero);

        expect(withPicker.state.photo, isNull);
      });

      test('a chooser that fails (permission denied) shows a message', () async {
        picker.throws = true;

        await pick(PhotoSource.gallery);

        expect(withPicker.state.photo, isNull);
        expect(withPicker.state.status, NetworkStatus.failure);
        expect(withPicker.state.errorMessage, 'Could not open the photo');
      });

      test('saving with a photo sends the name and photo together and saves '
          'the user with the new image', () async {
        await secureStorage.saveSession('tok', testUser());
        await pick(PhotoSource.gallery);

        await save('  Moaz ');

        expect(repo.updateNameCalls, isEmpty, reason: 'the photo path is used');
        expect(repo.updateWithPhotoCalls.single.name, 'Moaz');
        expect(repo.updateWithPhotoCalls.single.photo, same(picker.next));
        expect(withPicker.state.status, NetworkStatus.success);

        final saved = jsonDecode((await secureStorage.getUser())!);
        expect(saved['profile_image'], '/storage/profiles/test.jpg');
        expect(saved['name'], 'Moaz');
      });

      test('saving without a photo still uses the plain name update', () async {
        await secureStorage.saveSession('tok', testUser());

        await save('Moaz');

        expect(repo.updateNameCalls.single, 'Moaz');
        expect(repo.updateWithPhotoCalls, isEmpty);
      });

      test('an empty name is refused even with a photo, and nothing is sent',
          () async {
        await pick(PhotoSource.gallery);

        await save('  ');

        expect(withPicker.state.errorMessage, 'Please enter your name');
        expect(repo.updateWithPhotoCalls, isEmpty);
        expect(withPicker.state.photo, isNotNull,
            reason: 'the photo stays so the user only fixes the name');
      });

      test('a refused photo shows the server message and keeps the photo',
          () async {
        repo.onUpdateWithPhoto = (_, __) async => throw const ApiException(
              'Validation failed',
              statusCode: 422,
              data: {
                'status': false,
                'message': 'Validation failed',
                'data': {
                  'image': ['The image field must be an image.'],
                },
              },
            );
        await secureStorage.saveSession('tok', testUser());
        await pick(PhotoSource.gallery);

        await save('Moaz');

        expect(withPicker.state.errorMessage, 'The image field must be an image.');
        expect(withPicker.state.photo, isNotNull);
        expect(jsonDecode((await secureStorage.getUser())!)['name'],
            'QA Test User');
      });

      test('without a picker the bloc offers no camera and ignores picking',
          () async {
        expect(bloc.supportsCamera, isFalse);

        bloc.add(const PhotoPickRequestedEvent(PhotoSource.gallery));
        await Future<void>.delayed(Duration.zero);

        expect(bloc.state.photo, isNull);
      });
    });
  });

  // ---------------------------------------------------------- change password

  group('ChangePasswordBloc', () {
    late ChangePasswordBloc bloc;

    setUp(() => bloc = ChangePasswordBloc(authRepository: repo));
    tearDown(() => bloc.close());

    Future<void> submit(String current, String next, String confirm) async {
      bloc.add(PasswordSubmittedEvent(
        currentPassword: current,
        newPassword: next,
        confirmation: confirm,
      ));
      await bloc.stream.firstWhere((s) => !s.status.isInProgress);
    }

    test('any empty field is refused locally', () async {
      await submit('old-pass', '', '');

      expect(bloc.state.errorMessage, 'Please fill in all the fields');
      expect(repo.changePasswordCalls, isEmpty);
    });

    test('a new password under 6 characters is refused locally', () async {
      await submit('old-pass', '12345', '12345');

      expect(bloc.state.errorMessage,
          'Password must be at least 6 characters');
      expect(repo.changePasswordCalls, isEmpty);
    });

    test('a confirmation that does not match is refused locally', () async {
      await submit('old-pass', 'new-pass-1', 'new-pass-2');

      expect(bloc.state.errorMessage, 'The new passwords do not match');
      expect(repo.changePasswordCalls, isEmpty);
    });

    test('success: the three values reach the API', () async {
      await submit('old-pass', 'new-pass-1', 'new-pass-1');

      expect(bloc.state.status, NetworkStatus.success);
      expect(repo.changePasswordCalls.single,
          (oldPassword: 'old-pass', newPassword: 'new-pass-1', confirmation: 'new-pass-1'));
    });

    test('a wrong current password shows the server message', () async {
      repo.onChangePassword = (_, __) async => throw const ApiException(
          'Current password is incorrect',
          statusCode: 400);

      await submit('wrong', 'new-pass-1', 'new-pass-1');

      expect(bloc.state.status, NetworkStatus.failure);
      expect(bloc.state.errorMessage, 'Current password is incorrect');
    });

    test('a 422 shows the first field error', () async {
      repo.onChangePassword = (_, __) async => throw const ApiException(
            'Validation failed',
            statusCode: 422,
            data: {
              'status': false,
              'message': 'Validation failed',
              'data': {
                'new_password': [
                  'The new password field must be at least 6 characters.',
                ],
              },
            },
          );

      await submit('old-pass', 'new-pass-1', 'new-pass-1');

      expect(bloc.state.errorMessage,
          'The new password field must be at least 6 characters.');
    });

    test('a 422 without details falls back to the general message', () async {
      repo.onChangePassword = (_, __) async =>
          throw const ApiException('Validation failed', statusCode: 422);

      await submit('old-pass', 'new-pass-1', 'new-pass-1');

      expect(bloc.state.errorMessage, 'Validation failed');
    });
  });

  // ---------------------------------------------------------- profile header

  group('ProfileBloc / ProfileState', () {
    test('reads the saved user', () async {
      await secureStorage.saveSession('tok', testUser());
      final bloc = ProfileBloc();
      addTearDown(bloc.close);

      bloc.add(const ProfileLoadedEvent());
      final state = await bloc.stream.firstWhere((s) => s.user != null);

      expect(state.displayName, 'QA Test User');
      expect(state.editableName, 'QA Test User');
    });

    test('nothing saved: no user, no crash', () async {
      final bloc = ProfileBloc();
      addTearDown(bloc.close);

      bloc.add(const ProfileLoadedEvent());
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(bloc.state.user, isNull);
      expect(bloc.state.displayName, '');
    });

    test('an unreadable saved user is ignored', () async {
      await secureStorage.setUser('{not json');
      final bloc = ProfileBloc();
      addTearDown(bloc.close);

      bloc.add(const ProfileLoadedEvent());
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(bloc.state.user, isNull);
    });

    test('a phone account\'s placeholder name is shown as its number instead',
        () async {
      await secureStorage.setUser(jsonEncode({
        'id': 9,
        'name': 'user_963981174823',
        'email': null,
        'phone': '963981174823',
      }));
      final bloc = ProfileBloc();
      addTearDown(bloc.close);

      bloc.add(const ProfileLoadedEvent());
      final state = await bloc.stream.firstWhere((s) => s.user != null);

      expect(state.displayName, '+963981174823');
      expect(state.editableName, '',
          reason: 'the edit field must not start with the placeholder');
    });

    test('reloading after the name changed shows the new name', () async {
      await secureStorage.saveSession('tok', testUser());
      final bloc = ProfileBloc();
      addTearDown(bloc.close);
      bloc.add(const ProfileLoadedEvent());
      await bloc.stream.firstWhere((s) => s.user != null);

      await secureStorage.setUser(jsonEncode(
          testUser().toJson()..['name'] = 'Moaz Alnahas'));
      bloc.add(const ProfileLoadedEvent());
      final state =
          await bloc.stream.firstWhere((s) => s.displayName == 'Moaz Alnahas');

      expect(state.user!.email, 'qa@example.com');
    });
  });
}
