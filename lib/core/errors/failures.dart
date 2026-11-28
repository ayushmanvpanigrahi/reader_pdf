library;

import 'package:equatable/equatable.dart';

/// Base class for all domain and core failures in the application.
abstract class Failure extends Equatable {
  final String message;
  final String? code;
  final dynamic details;

  const Failure(this.message, {this.code, this.details});

  @override
  List<Object?> get props => [message, code, details];
}

class ServerFailure extends Failure {
  final int? statusCode;

  const ServerFailure(
    super.message, {
    this.statusCode,
    super.code,
    super.details,
  });

  @override
  List<Object?> get props => [...super.props, statusCode];
}

class NetworkFailure extends Failure {
  const NetworkFailure(super.message, {super.code, super.details});
}

class DatabaseFailure extends Failure {
  const DatabaseFailure(super.message, {super.code, super.details});
}

class StorageFailure extends Failure {
  const StorageFailure(super.message, {super.code, super.details});
}

class ValidationFailure extends Failure {
  const ValidationFailure(super.message, {super.code, super.details});
}

class AuthFailure extends Failure {
  const AuthFailure(super.message, {super.code, super.details});
}

class NotFoundFailure extends Failure {
  const NotFoundFailure(super.message, {super.code, super.details});
}

class UnexpectedFailure extends Failure {
  const UnexpectedFailure(super.message, {super.code, super.details});
}
