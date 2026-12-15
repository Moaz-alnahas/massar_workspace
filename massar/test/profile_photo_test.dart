import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:massar/app/core/auth/auth_user.dart';
import 'package:massar/app/core/media/photo_picker.dart';
import 'package:massar/app/core/network/dio_service.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/core/secure_storage/secure_storage.dart';
import 'package:massar/app/screens/profile/bloc/profile_bloc.dart';
import 'package:massar/app/screens/profile_photo/bloc/profile_photo_bloc.dart';
import 'package:massar/app/screens/profile_photo/bloc/profile_photo_event.dart';
import 'package:massar/app/screens/profile_photo/bloc/profile_photo_state.dart';

import 'helpers/app_test_helpers.dart';

void main() {
  late FakeAuthRepository repo;
  late FakePhotoPicker picker;
  late ProfilePhotoBloc bloc;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    await secureStorage.saveSession('tok', testUser());
    repo = FakeAuthRepository();
    picker = FakePhotoPicker();
    bloc = ProfilePhotoBloc(authRepository: repo, photoPicker: picker);
  });

  tearDown(() => bloc.close());

  Future<ProfilePhotoState> settled() =>
      bloc.stream.firstWhere((s) => !s.isBusy);

  test('a picked photo is uploaded, saved and shown by every ProfileBloc',
      () async {
    final header = ProfileBloc();
    addTearDown(header.close);

    final states = <ProfilePhotoState>[];
    final sub = bloc.stream.listen(states.add);
    addTearDown(sub.cancel);

    bloc.add(const ProfilePhotoPickRequested(PhotoSource.camera));
    final done = await settled();

    expect(picker.requests, [PhotoSource.camera]);
    expect(repo.uploadAvatarCalls.single.filename, 'me.jpg');
    expect(states.first.status, NetworkStatus.inProgress);
    expect(states.first.preview, isNotNull,
        reason: 'the picked photo shows while it uploads');
    expect(done.status, NetworkStatus.success);
    expect(done.action, ProfilePhotoAction.upload);

    final saved = jsonDecode((await secureStorage.getUser())!);
    expect(saved['profile_image'], '/storage/profiles/new.jpg');

    await Future<void>.delayed(Duration.zero);
    expect(header.state.imageUrl, '/storage/profiles/new.jpg',
        reason: 'the header avatar follows the saved user');
  });

  test('backing out of the chooser uploads nothing', () async {
    picker.next = null;
    bloc.add(const ProfilePhotoPickRequested(PhotoSource.gallery));
    await Future<void>.delayed(const Duration(milliseconds: 10));

    expect(repo.uploadAvatarCalls, isEmpty);
    expect(bloc.state.status, NetworkStatus.initial);
  });

  test('a refused camera permission is reported, not thrown', () async {
    picker.throws = true;
    bloc.add(const ProfilePhotoPickRequested(PhotoSource.camera));
    final state = await bloc.stream.first;

    expect(state.status, NetworkStatus.failure);
    expect(state.errorMessage, 'Could not open the photo');
  });

  test('a failed upload shows the server message and drops the preview',
      () async {
    repo.onUploadAvatar =
        (_) async => throw const ApiException('Could not save the photo. Please try again.');
    bloc.add(const ProfilePhotoPickRequested(PhotoSource.gallery));
    final state = await settled();

    expect(state.status, NetworkStatus.failure);
    expect(state.errorMessage, 'Could not save the photo. Please try again.');
    expect(state.preview, isNull);
  });

  test('delete removes the photo and saves the user without it', () async {
    await secureStorage.saveSession(
      'tok',
      AuthUser(id: 4, name: 'QA', profileImage: '/storage/profiles/old.jpg'),
    );

    bloc.add(const ProfilePhotoDeleteRequested());
    final state = await settled();

    expect(repo.deleteAvatarCalls, 1);
    expect(state.status, NetworkStatus.success);
    expect(state.action, ProfilePhotoAction.delete);
    final saved = jsonDecode((await secureStorage.getUser())!);
    expect(saved['profile_image'], isNull);
  });
}
