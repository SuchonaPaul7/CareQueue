import 'package:flutter/material.dart';

class PatientProfile {
  final String id;
  final String name;
  final String phone;
  final String email;
  final String address;
  final String age;
  final String gender;
  final String avatarUrl;

  PatientProfile({
    required this.id,
    required this.name,
    required this.phone,
    required this.email,
    required this.address,
    required this.age,
    required this.gender,
    required this.avatarUrl,
  });

  factory PatientProfile.fromMap(Map<String, dynamic> map) {
    return PatientProfile(
      id: (map['id'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      phone: (map['phone'] ?? '').toString(),
      email: (map['email'] ?? '').toString(),
      address: (map['address'] ?? '').toString(),
      age: (map['age'] ?? '').toString(),
      gender: (map['gender'] ?? 'Not Provided').toString(),
      avatarUrl: (map['avatar_url'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'email': email,
      'address': address,
      'age': age,
      'gender': gender,
      'avatar_url': avatarUrl,
    };
  }
}

class RefundTransaction {
  final String id;
  final String doctorName;
  final String department;
  final double amount;
  final String status;

  RefundTransaction({
    required this.id,
    required this.doctorName,
    required this.department,
    required this.amount,
    required this.status,
  });

  factory RefundTransaction.fromMap(Map<String, dynamic> map) {
    final doctorData = map['doctors'] as Map<String, dynamic>?;
    final specialtyData = doctorData?['specialities'] as Map<String, dynamic>?;
    final scheduleData = map['doctor_schedules'] as Map<String, dynamic>?;

    String parsedDept = 'General Medicine';
    if (specialtyData != null && specialtyData['name'] != null) {
      parsedDept = specialtyData['name'].toString();
    } else if (doctorData != null && doctorData['dept'] != null) {
      parsedDept = doctorData['dept'].toString();
    } else if (scheduleData != null && scheduleData['dept'] != null) {
      parsedDept = scheduleData['dept'].toString();
    } else if (map['department'] != null) {
      parsedDept = map['department'].toString();
    } else if (map['dept'] != null) {
      parsedDept = map['dept'].toString();
    }

    String parsedAmount = '0';
    if (map['amount_paid'] != null) {
      parsedAmount = map['amount_paid'].toString();
    } else if (map['amount'] != null) {
      parsedAmount = map['amount'].toString();
    }

    return RefundTransaction(
      id: map['id']?.toString() ?? '',
      doctorName: doctorData != null ? doctorData['name']?.toString() ?? 'Specialist' : 'Specialist',
      department: parsedDept,
      amount: double.tryParse(parsedAmount) ?? 0.0,

      status: map['payment_status']?.toString() ?? map['status']?.toString() ?? 'SETTLED',
    );
  }
}