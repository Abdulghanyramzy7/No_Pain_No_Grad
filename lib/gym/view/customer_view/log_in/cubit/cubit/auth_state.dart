part of 'auth_cubit.dart';

@immutable
sealed class AuthState {}

final class AuthInitial extends AuthState {}

final class AuthLoadingState extends AuthState {}

final class AuthSuccessState extends AuthState {
  AuthSuccessState({required this.role, required this.memberId});

  final String role;
  final String memberId;
}

final class AuthLogoutState extends AuthState {}

final class AuthErrorState extends AuthState {
  final String message;
  AuthErrorState(this.message);
}