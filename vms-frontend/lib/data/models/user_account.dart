/// Immutable representation of the signed-in user's account details.
class UserAccount {
  const UserAccount({
    required this.id,
    required this.username,
    this.email,
  });

  final int id;
  final String username;
  final String? email;

  factory UserAccount.fromJson(Map<String, dynamic> json) {
    return UserAccount(
      id: (json['id'] as num).toInt(),
      username: json['username'] as String,
      email: json['email'] as String?,
    );
  }
}

