import 'package:equatable/equatable.dart';
import 'package:massar/app/core/media/photo_picker.dart';

abstract class EditProfileEvent extends Equatable {
  const EditProfileEvent();

  @override
  List<Object> get props => [];
}

class NameSubmittedEvent extends EditProfileEvent {
  final String name;
  const NameSubmittedEvent(this.name);

  @override
  List<Object> get props => [name];
}

/// Opens the photo chooser ([source]: gallery or camera).
class PhotoPickRequestedEvent extends EditProfileEvent {
  final PhotoSource source;
  const PhotoPickRequestedEvent(this.source);

  @override
  List<Object> get props => [source];
}

/// Drops the photo that was picked (before it is saved).
class PhotoRemovedEvent extends EditProfileEvent {
  const PhotoRemovedEvent();
}
