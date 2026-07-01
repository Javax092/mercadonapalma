import 'package:pocketbase/pocketbase.dart';

class AppUser {
  const AppUser({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    required this.active,
    this.companyId,
  });

  final String id;
  final String email;
  final String name;
  final String role;
  final bool active;
  final String? companyId;

  bool get isOwner => role == 'owner';
  bool get isManager => role == 'manager';
  bool get isEmployee => role == 'employee';
  bool get isViewer => role == 'viewer';
  bool get canManageProducts => isOwner || isManager;
  bool get canManageUsers => isOwner;
  bool get canRegisterMovements => !isViewer;
  bool get isDemo => email == 'demo@mercadonapalma.com';

  factory AppUser.fromRecord(RecordModel record) {
    final data = record.data;
    return AppUser(
      id: record.id,
      email: data['email']?.toString() ?? '',
      name: data['name']?.toString() ?? '',
      role: data['role']?.toString() ?? 'employee',
      active: data['active'] == true,
      companyId: data['company']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'name': name,
        'company': companyId,
        'role': role,
        'active': active,
      };

  AppUser copyWith({
    String? id,
    String? email,
    String? name,
    String? role,
    bool? active,
    String? companyId,
  }) {
    return AppUser(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      role: role ?? this.role,
      active: active ?? this.active,
      companyId: companyId ?? this.companyId,
    );
  }
}
