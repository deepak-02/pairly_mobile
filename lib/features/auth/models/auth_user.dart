import 'package:equatable/equatable.dart';

import '../../../utils/input_validators.dart';

/// Immutable authenticated identity passed between AuthRepository, AuthBloc, and router.
class AuthUser extends Equatable {
  const AuthUser({
    required this.uid,
    required this.email,
    this.dateOfBirth,
    required this.profileComplete,
  });

  final String uid;
  final String email;
  final DateTime? dateOfBirth;
  final bool profileComplete;

  factory AuthUser.fromBackend(
    Map<String, dynamic> json, {
    String fallbackEmail = '',
  }) {
    return AuthUser(
      uid: (json['uid'] as String?) ?? '',
      email: (json['email'] as String?) ?? fallbackEmail,
      dateOfBirth: InputValidators.parseIsoDate(json['dob']),
      profileComplete: json['profileComplete'] == true,
    );
  }

  /// Returns a copy of AuthUser with updated onboarding status or fields.
  AuthUser copyWith({DateTime? dateOfBirth, bool? profileComplete}) {
    return AuthUser(
      uid: uid,
      email: email,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      profileComplete: profileComplete ?? this.profileComplete,
    );
  }

  @override
  List<Object?> get props => [uid, email, dateOfBirth, profileComplete];
}
