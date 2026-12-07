class UserProfile {
  final String name;
  final String email;
  final String city;
  final String style;
  const UserProfile(this.name, this.email, this.city, this.style);
  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
    json['name'] as String, json['email'] as String,
    json['city'] as String? ?? '', json['style'] as String? ?? '',
  );
}
