enum AccountRole { customer, admin }

class Account {
  final String uid, name, phone;
  final AccountRole role;
  const Account({
    required this.uid,
    required this.name,
    required this.phone,
    required this.role,
  });
  bool get isAdmin => role == AccountRole.admin;
  Map<String, dynamic> toMap() => {
    'uid': uid,
    'name': name,
    'phone': phone,
    'role': role.name,
  };
  factory Account.fromMap(Map<String, dynamic> map) => Account(
    uid: map['uid'] as String,
    name: map['name'] as String,
    phone: map['phone'] as String,
    role: AccountRole.values.byName(map['role'] as String),
  );
}
