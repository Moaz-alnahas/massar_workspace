// import 'package:warraq/app/core/resource/app_string.dart';

// import 'failure.dart';
// import 'package:dio/dio.dart';

// class ErrorHandler implements Exception {
//   late Failure failure;

//   ErrorHandler.handle(dynamic error) {
//     if (error is DioException) {
//       // dio error so its an error from response of the API or from dio itself
//       failure = DataSource.CONNECT_TIMEOUT.getFailure();
//     } else {
//       // default error
//       failure = DataSource.DEFAULT.getFailure();
//     }
//   }
// }

// // Failure _handleError(DioException error) {
// //   switch (error.type) {
// //     case DioException.connectionTimeout:
// //       return DataSource.CONNECT_TIMEOUT.getFailure();
// //     case DioException.sendTimeout:
// //       return DataSource.SEND_TIMEOUT.getFailure();
// //     case DioException.receiveTimeout:
// //       return DataSource.RECIEVE_TIMEOUT.getFailure();
// //     case DioException.badResponse:
// //       if (error.response != null &&
// //           error.response?.statusCode != null &&
// //           error.response?.statusMessage != null) {
// //         return Failure(error.response?.statusCode ?? 0,
// //             error.response?.statusMessage ?? "");
// //       } else {
// //         return DataSource.DEFAULT.getFailure();
// //       }
// //     default:
// //       return DataSource.DEFAULT.getFailure();
// //   }
// // }

// enum DataSource {
//   // ignore: constant_identifier_names
//   SUCCESS,
//   // ignore: constant_identifier_names
//   NO_CONTENT,
//   // ignore: constant_identifier_names
//   BAD_REQUEST,
//   // ignore: constant_identifier_names
//   FORBIDDEN,
//   // ignore: constant_identifier_names
//   UNAUTORISED,
//   // ignore: constant_identifier_names
//   NOT_FOUND,
//   // ignore: constant_identifier_names
//   INTERNAL_SERVER_ERROR,
//   // ignore: constant_identifier_names
//   CONNECT_TIMEOUT,
//   // ignore: constant_identifier_names
//   CANCEL,
//   // ignore: constant_identifier_names
//   RECIEVE_TIMEOUT,
//   // ignore: constant_identifier_names
//   SEND_TIMEOUT,
//   // ignore: constant_identifier_names
//   CACHE_ERROR,
//   // ignore: constant_identifier_names
//   NO_INTERNET_CONNECTION,
//   // ignore: constant_identifier_names
//   DEFAULT
// }

// extension DataSourceExtension on DataSource {
//   Failure getFailure() {
//     switch (this) {
//       case DataSource.SUCCESS:
//         return Failure(ResponseCode.SUCCESS, " ResponseMessage.SUCCESS.tr()");
//       case DataSource.NO_CONTENT:
//         return Failure(
//             ResponseCode.NO_CONTENT, "ResponseMessage.NO_CONTENT.tr()");
//       case DataSource.BAD_REQUEST:
//         return Failure(
//             ResponseCode.BAD_REQUEST, "ResponseMessage.BAD_REQUEST.tr()");
//       case DataSource.FORBIDDEN:
//         return Failure(
//             ResponseCode.FORBIDDEN, " ResponseMessage.FORBIDDEN.tr()");
//       case DataSource.UNAUTORISED:
//         return Failure(
//             ResponseCode.UNAUTORISED, "ResponseMessage.UNAUTORISED.tr()");
//       case DataSource.NOT_FOUND:
//         return Failure(
//             ResponseCode.NOT_FOUND, " ResponseMessage.NOT_FOUND.tr()");
//       case DataSource.INTERNAL_SERVER_ERROR:
//         return Failure(ResponseCode.INTERNAL_SERVER_ERROR,
//             "      ResponseMessage.INTERNAL_SERVER_ERROR.tr()");
//       case DataSource.CONNECT_TIMEOUT:
//         return Failure(ResponseCode.CONNECT_TIMEOUT,
//             " ResponseMessage.CONNECT_TIMEOUT.tr()");
//       case DataSource.CANCEL:
//         return Failure(ResponseCode.CANCEL, " ResponseMessage.CANCEL.tr()");
//       case DataSource.RECIEVE_TIMEOUT:
//         return Failure(ResponseCode.RECIEVE_TIMEOUT,
//             "ResponseMessage.RECIEVE_TIMEOUT.tr()");
//       case DataSource.SEND_TIMEOUT:
//         return Failure(
//             ResponseCode.SEND_TIMEOUT, "ResponseMessage.SEND_TIMEOUT.tr()");
//       case DataSource.CACHE_ERROR:
//         return Failure(
//             ResponseCode.CACHE_ERROR, "ResponseMessage.CACHE_ERROR.tr()");
//       case DataSource.NO_INTERNET_CONNECTION:
//         return Failure(ResponseCode.NO_INTERNET_CONNECTION,
//             " ResponseMessage.NO_INTERNET_CONNECTION.tr()");
//       case DataSource.DEFAULT:
//         return Failure(ResponseCode.DEFAULT, " ResponseMessage.DEFAULT.tr()");
//     }
//   }
// }

// class ResponseCode {
//   // ignore: constant_identifier_names
//   static const int SUCCESS = 200;
//   // success with data
//   // ignore: constant_identifier_names
//   static const int NO_CONTENT = 201; // success with no data (no content)
//   // ignore: constant_identifier_names
//   static const int BAD_REQUEST = 400; // failure, API rejected request
//   // ignore: constant_identifier_names
//   static const int UNAUTORISED = 401; // failure, user is not authorised
//   // ignore: constant_identifier_names
//   static const int FORBIDDEN = 403; //  failure, API rejected request
//   // ignore: constant_identifier_names
//   static const int INTERNAL_SERVER_ERROR = 500; // failure, crash in server side
//   // ignore: constant_identifier_names
//   static const int NOT_FOUND = 404; // failure, not found

//   // local status code
//   // ignore: constant_identifier_names
//   static const int CONNECT_TIMEOUT = -1;
//   // ignore: constant_identifier_names
//   static const int CANCEL = -2;
//   // ignore: constant_identifier_names
//   static const int RECIEVE_TIMEOUT = -3;
//   // ignore: constant_identifier_names
//   static const int SEND_TIMEOUT = -4;
//   // ignore: constant_identifier_names
//   static const int CACHE_ERROR = -5;
//   // ignore: constant_identifier_names
//   static const int NO_INTERNET_CONNECTION = -6;
//   // ignore: constant_identifier_names
//   static const int DEFAULT = -7;
// }

// class ResponseMessage {
//   // ignore: constant_identifier_names
//   static const String SUCCESS = AppStrings.success; // success with data
//   // ignore: constant_identifier_names
//   static const String NO_CONTENT =
//       AppStrings.success; // success with no data (no content)
//   // ignore: constant_identifier_names
//   static const String BAD_REQUEST =
//       AppStrings.badRequestError; // failure, API rejected request
//   // ignore: constant_identifier_names
//   static const String UNAUTORISED =
//       AppStrings.unauthorizedError; // failure, user is not authorised
//   // ignore: constant_identifier_names
//   static const String FORBIDDEN =
//       AppStrings.forbiddenError; //  failure, API rejected request
//   // ignore: constant_identifier_names
//   static const String INTERNAL_SERVER_ERROR =
//       AppStrings.internalServerError; // failure, crash in server side
//   // ignore: constant_identifier_names
//   static const String NOT_FOUND =
//       AppStrings.notFoundError; // failure, crash in server side

//   // local status code
//   // ignore: constant_identifier_names
//   static const String CONNECT_TIMEOUT = AppStrings.timeoutError;
//   // ignore: constant_identifier_names
//   static const String CANCEL = AppStrings.defaultError;
//   // ignore: constant_identifier_names
//   static const String RECIEVE_TIMEOUT = AppStrings.timeoutError;
//   // ignore: constant_identifier_names
//   static const String SEND_TIMEOUT = AppStrings.timeoutError;
//   // ignore: constant_identifier_names
//   static const String CACHE_ERROR = AppStrings.cacheError;
//   // ignore: constant_identifier_names
//   static const String NO_INTERNET_CONNECTION = AppStrings.noInternetError;
//   // ignore: constant_identifier_names
//   static const String DEFAULT = AppStrings.defaultError;
// }

// class ApiInternalStatus {
//   // ignore: constant_identifier_names
//   static const bool SUCCESS = true;
//   // ignore: constant_identifier_names
//   static const int FAILURE = 0;
// }
