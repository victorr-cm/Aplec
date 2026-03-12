class UserModel {
  final int id;
  final String email;
  final String? username;
  final String? avatar;

  UserModel({
    required this.id,
    required this.email,
    this.username,
    this.avatar,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'],
      email: json['email'],
      username: json['username'],
      avatar: json['avatar'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'username': username,
      'avatar': avatar,
    };
  }
}
