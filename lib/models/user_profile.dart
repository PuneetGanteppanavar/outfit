/// User gender for profile avatar (male / female icons).
enum ProfileGender { male, female }

/// Persisted profile fields shown on the Profile tab.
class UserProfile {
  const UserProfile({
    this.firstName = '',
    this.phone = '',
    this.gender = ProfileGender.male,
  });

  final String firstName;
  final String phone;
  final ProfileGender gender;

  UserProfile copyWith({
    String? firstName,
    String? phone,
    ProfileGender? gender,
  }) {
    return UserProfile(
      firstName: firstName ?? this.firstName,
      phone: phone ?? this.phone,
      gender: gender ?? this.gender,
    );
  }

  Map<String, dynamic> toJson() => {
        'firstName': firstName,
        'phone': phone,
        'gender': gender.name,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      firstName: json['firstName'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      gender: ProfileGender.values.firstWhere(
        (g) => g.name == json['gender'],
        orElse: () => ProfileGender.male,
      ),
    );
  }

  /// Firestore document map (may include `updatedAt` and other fields).
  factory UserProfile.fromFirestoreMap(Map<String, dynamic> data) {
    return UserProfile.fromJson(Map<String, dynamic>.from(data));
  }
}
