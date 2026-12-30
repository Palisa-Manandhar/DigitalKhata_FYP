class Customer {
  const Customer({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.active,
    this.createdAt,
    this.address,
    this.email,
    this.notes,
  });
  factory Customer.fromJson(Map<String, dynamic> j) => Customer(
    id: j['id'],
    fullName: j['fullName'],
    phone: j['phone'],
    active: j['isActive'],
    createdAt: j['createdAt'] == null
        ? null
        : DateTime.parse(j['createdAt']).toLocal(),
    address: j['address'],
    email: j['email'],
    notes: j['notes'],
  );
  final String id, fullName, phone;
  final String? address, email, notes;
  final DateTime? createdAt;
  final bool active;
}

typedef CustomerPage = ({List<Customer> items, int total, int activeCount});
typedef CustomerQuery = ({String search, String status, int page});
