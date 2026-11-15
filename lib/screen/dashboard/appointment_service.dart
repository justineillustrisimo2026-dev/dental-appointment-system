import 'package:flutter/foundation.dart';

class AppointmentService extends ChangeNotifier {
  // Singleton pattern - ensures there is only ONE instance of this class
  // shared across the entire app.
  AppointmentService._privateConstructor();
  static final AppointmentService instance =
      AppointmentService._privateConstructor();

  // This is our in-memory "database"
  final List<Map<String, dynamic>> _appointments = [];

  // Used by the Dentist Dashboard to get only their patients
  List<Map<String, dynamic>> getForDentist(String dentistId) {
    return _appointments.where((a) => a['dentistId'] == dentistId).toList();
  }

  // Used by the Patient Dashboard/History to see their own appointments
  List<Map<String, dynamic>> getForPatient(String patientName) {
    return _appointments.where((a) => a['patientName'] == patientName).toList();
  }

  // Called by the Patient Services Screen when they pay the downpayment
  void addAppointment(Map<String, dynamic> appointmentData) {
    // Generate a unique ID for the appointment
    appointmentData['id'] = DateTime.now().millisecondsSinceEpoch.toString();

    // Default status is pending until the dentist approves it
    appointmentData['status'] = 'pending';

    _appointments.add(appointmentData);

    // This triggers the UI to update on the Dentist Dashboard instantly
    notifyListeners();
  }

  // Called by the Dentist Dashboard when they click Approve or Decline
  void updateStatus(String appointmentId, String newStatus) {
    final index = _appointments.indexWhere((a) => a['id'] == appointmentId);
    if (index != -1) {
      _appointments[index]['status'] = newStatus;

      // This triggers the UI to update on the Patient Dashboard instantly
      notifyListeners();
    }
  }
}
