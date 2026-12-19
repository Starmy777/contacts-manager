import 'package:equatable/equatable.dart';

class ContactModel extends Equatable {
  final int id;
  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final String image;
  final int age;
  final String gender;
  final String address;
  final String city;
  final String state;
  final String country;

  const ContactModel({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    required this.image,
    required this.age,
    required this.gender,
    required this.address,
    required this.city,
    required this.state,
    required this.country,
  });

  String get fullName => '$firstName $lastName';

  factory ContactModel.fromJson(Map<String, dynamic> json) {
    final rawAddress = json['address'];

    final addressText = rawAddress is Map
        ? rawAddress['address']?.toString() ?? ''
        : rawAddress?.toString() ?? '';

    return ContactModel(
      id: json['id'] ?? 0,
      firstName: json['firstName'] ?? '',
      lastName: json['lastName'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone'] ?? '',
      image: json['image'] ?? '',
      age: json['age'] ?? 0,
      gender: json['gender'] ?? '',
      address: addressText,
      city: rawAddress is Map ? rawAddress['city']?.toString() ?? '' : '',
      state: rawAddress is Map ? rawAddress['state']?.toString() ?? '' : '',
      country: rawAddress is Map ? rawAddress['country']?.toString() ?? '' : '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'firstName': firstName,
    'lastName': lastName,
    'email': email,
    'phone': phone,
    'image': image,
    'age': age,
    'gender': gender,
    'address': {
      'address': address,
      'city': city,
      'state': state,
      'country': country,
    },
  };
  @override
  List<Object> get props => [
    id,
    firstName,
    lastName,
    email,
    phone,
    image,
    age,
    gender,
    address,
    city,
    state,
    country,
  ];
}
