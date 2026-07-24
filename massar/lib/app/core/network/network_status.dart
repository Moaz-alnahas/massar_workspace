/// Enum representing the submission status of a form.
enum NetworkStatus {
  /// The form has not yet been submitted.
  initial,

  /// The form is in the process of being submitted.
  inProgress,

  /// The form has been submitted successfully.
  success,

  /// The form submission failed.
  failure,

  /// The form submission has been canceled.
  canceled
}

extension NetworkStatusX on NetworkStatus {
  /// Indicates whether the form has not yet been submitted.
  bool get isInitial => this == NetworkStatus.initial;

  /// Indicates whether the form is in the process of being submitted.
  bool get isInProgress => this == NetworkStatus.inProgress;

  /// Indicates whether the form has been submitted successfully.
  bool get isSuccess => this == NetworkStatus.success;

  /// Indicates whether the form submission failed.
  bool get isFailure => this == NetworkStatus.failure;

  /// Indicates whether the form submission has been canceled.
  bool get isCanceled => this == NetworkStatus.canceled;

  /// Indicates whether the form is either in progress or has been submitted
  /// successfully.
  ///
  /// This is useful for showing a loading indicator or disabling the submit
  /// button to prevent duplicate submissions.
  bool get isInProgressOrSuccess => isInProgress || isSuccess;
}
