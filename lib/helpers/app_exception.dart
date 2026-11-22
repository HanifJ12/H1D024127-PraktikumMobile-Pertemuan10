class AppException implements Exception {
  final Object? _message;
  final String? _prefix;

  AppException([this._message, this._prefix]);

  @override
  String toString() {
    return '${_prefix ?? ''}${_message ?? ''}';
  }
}

class FetchDataException extends AppException {
  FetchDataException([String? message])
    : super(message, 'Error During Communication: ');
}

class BadRequestException extends AppException {
  BadRequestException([Object? message]) : super(message, 'Invalid Request: ');
}

class UnauthorisedException extends AppException {
  UnauthorisedException([Object? message]) : super(message, 'Unauthorised: ');
}

class UnprocessableEntityException extends AppException {
  UnprocessableEntityException([Object? message])
    : super(message, 'Unprocessable Entity: ');
}

class InvalidInputException extends AppException {
  InvalidInputException([String? message]) : super(message, 'Invalid Input: ');
}
