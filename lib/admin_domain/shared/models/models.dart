import 'package:flutter/material.dart';

class Speciality {
  final String id;
  final String name;
  final String? icon;
  final String? color;
  final int sortOrder;
  final bool isActive;

  const Speciality({
    required this.id,
    required this.name,
    this.icon,
    this.color,
    this.sortOrder = 0,
    this.isActive = true,
  });

  factory Speciality.fromJson(Map<String, dynamic> j) => Speciality(
    id: (j['id'] ?? '').toString(),
    name: j['name'] ?? 'Unknown',
    icon: j['icon'],
    color: j['color'],
    sortOrder: (j['sort_order'] as num?)?.toInt() ?? 0,
    isActive: j['is_active'] ?? true,
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'icon': icon,
    'color': color,
    'sort_order': sortOrder,
    'is_active': isActive,
  };
}

class DoctorEducation {
  final String? id;
  final String doctorId;
  final String degree;
  final String institution;
  final int? year;
  final int sortOrder;

  const DoctorEducation({
    this.id,
    required this.doctorId,
    required this.degree,
    required this.institution,
    this.year,
    this.sortOrder = 0,
  });

  factory DoctorEducation.fromJson(Map<String, dynamic> j) => DoctorEducation(
    id: j['id']?.toString(),
    doctorId: (j['doctor_id'] ?? '').toString(),
    degree: j['degree'] ?? 'N/A',
    institution: j['institution'] ?? 'N/A',
    year: (j['year'] as num?)?.toInt(),
    sortOrder: (j['sort_order'] as num?)?.toInt() ?? 0,
  );

  Map<String, dynamic> toJson() => {
    'doctor_id': doctorId,
    'degree': degree,
    'institution': institution,
    'year': year,
    'sort_order': sortOrder,
  };

  DoctorEducation copyWith({String? degree, String? institution, int? year}) =>
      DoctorEducation(
        id: id,
        doctorId: doctorId,
        degree: degree ?? this.degree,
        institution: institution ?? this.institution,
        year: year ?? this.year,
        sortOrder: sortOrder,
      );
}

enum DoctorStatus { active, inactive, on_leave }

class Doctor {
  final String? id;
  final String name;
  final String? photoUrl;
  final String? specialityId;
  final Speciality? speciality;
  final double fee;
  final String? bio;
  final int? experienceYears;
  final String? gender;
  final String? phone;
  final String? email;
  final DoctorStatus status;
  final List<DoctorEducation> education;
  final double? avgRating;
  final int? totalAppointments;
  final DateTime? createdAt;

  const Doctor({
    this.id,
    required this.name,
    this.photoUrl,
    this.specialityId,
    this.speciality,
    required this.fee,
    this.bio,
    this.experienceYears,
    this.gender,
    this.phone,
    this.email,
    this.status = DoctorStatus.active,
    this.education = const [],
    this.avgRating,
    this.totalAppointments,
    this.createdAt,
  });

  factory Doctor.fromJson(Map<String, dynamic> j) => Doctor(
    id: j['id']?.toString(),
    name: j['name'] ?? 'Unknown',
    photoUrl: j['photo_url'],
    specialityId: j['speciality_id']?.toString(),
    speciality: j['specialities'] != null ? Speciality.fromJson(j['specialities'] as Map<String, dynamic>) : null,
    fee: (j['fee'] as num?)?.toDouble() ?? 0.0,
    bio: j['bio'],
    experienceYears: (j['experience_years'] as num?)?.toInt(),
    gender: j['gender'],
    phone: j['phone'],
    email: j['email'],
    status: DoctorStatus.values.firstWhere(
          (e) => e.name == (j['status'] ?? 'active'),
      orElse: () => DoctorStatus.active,
    ),
    education: (j['doctor_education'] as List<dynamic>?)
        ?.map((e) => DoctorEducation.fromJson(e as Map<String, dynamic>))
        .toList() ?? [],
    avgRating: (j['avg_rating'] as num?)?.toDouble(),
    totalAppointments: (j['total_appointments'] as num?)?.toInt(),
    createdAt: j['created_at'] != null ? DateTime.tryParse(j['created_at']!) : null,
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'photo_url': photoUrl,
    'speciality_id': specialityId,
    'fee': fee,
    'bio': bio,
    'experience_years': experienceYears,
    'gender': gender,
    'phone': phone,
    'email': email,
    'status': status.name,
  };
}

enum SlotStatus { available, booked, blocked }

class TimeSlot {
  final String? id;
  final String doctorId;
  final DateTime slotDate;
  final String startTime;
  final String endTime;
  final SlotStatus status;
  final String? blockedReason;
  final DateTime? createdAt;

  const TimeSlot({
    this.id,
    required this.doctorId,
    required this.slotDate,
    required this.startTime,
    required this.endTime,
    this.status = SlotStatus.available,
    this.blockedReason,
    this.createdAt,
  });

  factory TimeSlot.fromJson(Map<String, dynamic> j) => TimeSlot(
    id: j['id']?.toString(),
    doctorId: (j['doctor_id'] ?? '').toString(),
    slotDate: DateTime.tryParse(j['slot_date'] ?? '') ?? DateTime.now(),
    startTime: j['start_time'] ?? '09:00',
    endTime: j['end_time'] ?? '17:00',
    status: SlotStatus.values.firstWhere(
          (e) => e.name == (j['status'] ?? 'available'),
      orElse: () => SlotStatus.available,
    ),
    blockedReason: j['blocked_reason'],
    createdAt: j['created_at'] != null ? DateTime.tryParse(j['created_at']!) : null,
  );
}

enum AppointmentStatus { pending, confirmed, completed, cancelled, no_show }

class Appointment {
  final String? id;
  final String patientId;
  final String doctorId;
  final String slotId;
  final AppointmentStatus status;
  final String? notes;
  final Doctor? doctor;
  final TimeSlot? slot;
  final String? patientName;
  final DateTime? createdAt;

  const Appointment({
    this.id,
    required this.patientId,
    required this.doctorId,
    required this.slotId,
    this.status = AppointmentStatus.pending,
    this.notes,
    this.doctor,
    this.slot,
    this.patientName,
    this.createdAt,
  });

  factory Appointment.fromJson(Map<String, dynamic> j) => Appointment(
    id: j['id']?.toString(),
    patientId: (j['patient_id'] ?? '').toString(),
    doctorId: (j['doctor_id'] ?? '').toString(),
    slotId: (j['slot_id'] ?? '').toString(),
    status: AppointmentStatus.values.firstWhere(
          (e) => e.name == (j['status'] ?? 'pending'),
      orElse: () => AppointmentStatus.pending,
    ),
    notes: j['notes'],
    doctor: j['doctors'] != null ? Doctor.fromJson(j['doctors'] as Map<String, dynamic>) : null,
    slot: j['time_slots'] != null ? TimeSlot.fromJson(j['time_slots'] as Map<String, dynamic>) : null,
    patientName: j['patient_name'] ?? 'Unknown Patient',
    createdAt: j['created_at'] != null ? DateTime.tryParse(j['created_at']!) : null,
  );
}

enum ReviewStatus { pending, approved, hidden }

class Review {
  final String? id;
  final String doctorId;
  final String patientId;
  final int rating;
  final String? comment;
  final ReviewStatus status;
  final String? patientName;
  final Doctor? doctor;
  final DateTime? createdAt;

  const Review({
    this.id,
    required this.doctorId,
    required this.patientId,
    required this.rating,
    this.comment,
    this.status = ReviewStatus.pending,
    this.patientName,
    this.doctor,
    this.createdAt,
  });

  factory Review.fromJson(Map<String, dynamic> j) => Review(
    id: j['id']?.toString(),
    doctorId: (j['doctor_id'] ?? '').toString(),
    patientId: (j['patient_id'] ?? '').toString(),
    rating: (j['rating'] as num?)?.toInt() ?? 0,
    comment: j['comment'],
    status: ReviewStatus.values.firstWhere(
          (e) => e.name == (j['status'] ?? 'approved'),
      orElse: () => ReviewStatus.approved,
    ),
    patientName: j['patient_name'],
    doctor: j['doctors'] != null ? Doctor.fromJson(j['doctors'] as Map<String, dynamic>) : null,
    createdAt: j['created_at'] != null ? DateTime.tryParse(j['created_at']!) : null,
  );
}

class DoctorSchedule {
  final String? id;
  final String doctorId;
  final int dayOfWeek;
  final String startTime;
  final String endTime;
  final bool isActive;

  const DoctorSchedule({
    this.id,
    required this.doctorId,
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
    this.isActive = true,
  });

  factory DoctorSchedule.fromJson(Map<String, dynamic> j) => DoctorSchedule(
    id: j['id']?.toString(),
    doctorId: (j['doctor_id'] ?? '').toString(),
    dayOfWeek: (j['day_of_week'] as num?)?.toInt() ?? 0,
    startTime: j['start_time'] ?? '09:00',
    endTime: j['end_time'] ?? '17:00',
    isActive: j['is_active'] ?? true,
  );
}

class DashboardStats {
  final int todayAppointments;
  final int totalDoctors;
  final int activeDoctors;
  final int pendingAppointments;
  final int completedToday;
  final int cancelledToday;

  const DashboardStats({
    this.todayAppointments = 0,
    this.totalDoctors = 0,
    this.activeDoctors = 0,
    this.pendingAppointments = 0,
    this.completedToday = 0,
    this.cancelledToday = 0,
  });
}