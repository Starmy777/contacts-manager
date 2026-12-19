import 'package:equatable/equatable.dart';

enum ContactStatus { synced, pending, failed, local }

class Contact extends Equatable {
  final ContactStatus status;
  final String city, state, country, gender;
  final int? age;
  String get displayName => name.trim().isEmpty ? 'Unnamed contact' : name;
  @override
  List<Object?> get props => [
    id,
    name,
    email,
    phone,
    address,
    city,
    state,
    country,
    gender,
    age,
    status,
  ];

  final int? id;
  final String name;
  final String email;
  final String phone;
  final String? address;

  const Contact({
    this.id,
    this.city = '',
    this.state = '',
    this.country = '',
    this.gender = '',
    this.age,
    this.status = ContactStatus.synced,
    required this.name,
    required this.email,
    required this.phone,
    this.address,
  });
}
