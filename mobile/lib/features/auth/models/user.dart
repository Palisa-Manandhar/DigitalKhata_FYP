enum Role {
  owner('/shopkeeper', 'Shopkeeper'),
  customer('/customer', 'Customer'),
  admin('/admin', 'Admin');

  const Role(this.path, this.label);
  final String path, label;
}

class User {
  User.fromJson(Map<String, dynamic> json)
    : id = json['id'],
      fullName = json['fullName'],
      phone = json['phone'],
      email = json['email'],
      status = json['status'],
      role = Role.values.byName(json['role'].toString().toLowerCase()),
      shopName = json['store']?['name'],
      profileCompleted =
          json['store']?['profileCompleted'] ??
          json['profileCompleted'] ??
          false,
      shopAddress = json['store']?['address'];
  final String id, fullName, phone, status;
  final String? email, shopName, shopAddress;
  final Role role;
  final bool profileCompleted;
  User withStore(Map<String, dynamic> store) => User.fromJson({
    'id': id,
    'fullName': fullName,
    'phone': phone,
    'email': email,
    'status': status,
    'role': role.name,
    'store': store,
  });
}
