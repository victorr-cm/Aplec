class UserModel {
  final int id;
  final String email;
  final String? username;
  final String? avatar;

  final String? bio;
  final String? birthDate;
  final String? locationText;
  final double? locationLat;
  final double? locationLon;

  UserModel({
    required this.id,
    required this.email,
    this.username,
    this.avatar,
    this.bio,
    this.birthDate,
    this.locationText,
    this.locationLat,
    this.locationLon,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'],
      email: json['email'],
      username: json['username'],
      avatar: json['avatar'],
      bio: json['bio'],
      birthDate: json['birth_date'],
      locationText: json['location_text'],
      locationLat: json['location_lat'] != null
          ? double.tryParse(json['location_lat'].toString())
          : null,
      locationLon: json['location_lon'] != null
          ? double.tryParse(json['location_lon'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'username': username,
      'avatar': avatar,
      'bio': bio,
      'birth_date': birthDate,
      'location_text': locationText,
      'location_lat': locationLat,
      'location_lon': locationLon,
    };
  }
}
