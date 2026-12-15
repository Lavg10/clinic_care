class AttendanceRecord {
  final String loggedDate;
  final String loggedTime;
  final String status;

  AttendanceRecord({
    required this.loggedDate,
    required this.loggedTime,
    required this.status,
  });

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) {
    return AttendanceRecord(
      loggedDate: json['logged_date'],
      loggedTime: json['logged_time'],
      status: json['status'],
    );
  }
}