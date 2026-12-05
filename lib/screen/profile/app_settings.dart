import 'package:flutter/foundation.dart';

/// App version shown in Profile → About the Application.
/// Keep in sync with `version:` in pubspec.yaml.
const String kAppVersion = '1.0.0';
const String kAppBuild = '1';

/// Language + notification preferences. Lives in memory for the app session.
class AppSettings extends ChangeNotifier {
  AppSettings._();
  static final AppSettings instance = AppSettings._();

  /// Translate a key. Falls back to English, then to the key itself.
  String t(String key) => _strings[key] ?? key;

  // ── NOTIFICATION PREFERENCES ──
  bool pushEnabled = true; // master switch
  bool bookingUpdates = true; // confirmed / declined / refund alerts
  bool reminders = true; // appointment reminder alarms

  bool get allowBookingPush => pushEnabled && bookingUpdates;
  bool get allowReminders => pushEnabled && reminders;

  void setPush(bool v) {
    pushEnabled = v;
    notifyListeners();
  }

  void setBookingUpdates(bool v) {
    bookingUpdates = v;
    notifyListeners();
  }

  void setReminders(bool v) {
    reminders = v;
    notifyListeners();
  }

  // ───────────────────────── STRINGS ─────────────────────────
  static const Map<String, String> _strings = {
    // profile
    'myProfile': 'My Profile',
    'manageInfo': 'Manage personal information',
    'verifiedPatient': 'Verified Patient',
    'setPhoto': 'Set Photo',
    'editProfile': 'Edit Profile',
    'personalDetails': 'Personal Details',
    'firstName': 'First Name',
    'lastName': 'Last Name',
    'accountSettings': 'Account Settings',
    'username': 'Username',
    'contactNumber': 'Contact Number',
    'password': 'Password',
    'changePassword': 'Change Password',
    'changePasswordSub': 'Update your account password',
    'preferences': 'Preferences',
    'language': 'Language',
    'languageSub': 'Choose the app language',
    'english': 'English',
    'filipino': 'Filipino',
    'notifSettings': 'Notification Settings',
    'notifSub': 'Choose which alerts you receive',
    'aboutApp': 'About the Application',
    'appVersion': 'Application Version',
    'aboutClinic': 'About the Clinic',
    'aboutClinicSub': 'Who we are and where to find us',
    'terms': 'Terms and Conditions',
    'termsSub': 'Please read how we handle bookings and data',
    'generalSettings': 'General Settings',
    'darkMode': 'Dark Mode',
    'darkModeSub': 'Switch to dark theme',
    'cancel': 'Cancel',
    'saveChanges': 'SAVE CHANGES',
    'close': 'Close',
    'fieldsEmpty': 'Fields cannot be empty',
    'profileUpdated': 'Profile updated successfully!',
    'updateFailed': 'Failed to update. Error:',
    'connError': 'Connection error. Is the API running?',
    'photoUpdated': 'Profile photo updated.',
    'photoError': 'Could not open the photo picker. Please allow photo access.',
    // change password
    'currentPassword': 'Current password',
    'newPassword': 'New password',
    'confirmPassword': 'Confirm new password',
    'updatePassword': 'UPDATE PASSWORD',
    'passwordChanged': 'Password changed successfully!',
    'pwEnterCurrent': 'Please enter your current password',
    'pwMismatch': 'New passwords do not match',
    'pwWeak': 'New password must be 8+ characters with A–Z, a–z and 0–9',
    'pwSame': 'New password must be different from the current one',
    'pwWrong': 'Current password is incorrect',
    'pwRules': 'Password must have',
    'pwR1': '8+ characters',
    'pwR2': 'A–Z',
    'pwR3': 'a–z',
    'pwR4': '0–9',
    // notifications
    'pushNotifications': 'Push notifications',
    'pushSub': 'Master switch for all alerts',
    'bookingUpdates': 'Booking updates',
    'bookingUpdatesSub': 'Confirmed, declined and refund alerts',
    'reminders': 'Appointment reminders',
    'remindersSub': 'Alarm before your appointment',
    'promos': 'Tips & promotions',
    'promosSub': 'Dental tips and clinic offers',
    'sendTest': 'Send a test notification',
    'testTitle': 'Smile Art Dental Clinic',
    'testBody': 'Notifications are working on this device.',
    'enablePushFirst': 'Turn on push notifications first',
    'testSent': 'Test notification sent',
    // about app
    'versionValue': 'Version',
    'build': 'build',
    // terms
    'termsUpdated': 'Last updated: November 2026',
    't1': '1. Acceptance of Terms',
    't1b':
        'By creating an account or using the Smile Art Dental Clinic app you agree to these Terms and Conditions. If you do not agree, please do not use the app.',
    't2': '2. Appointments & Bookings',
    't2b':
        'Bookings made in the app are requests until they are confirmed by clinic staff. The clinic may reschedule or decline a booking because of dentist availability or emergencies, and you will be notified in the app.',
    't3': '3. Payments & Refunds',
    't3b':
        'Fees shown in the app are for the service you selected. Payments are processed by our payment partner. If the clinic declines a booking, the amount you paid is refunded to your original payment method. Refund time depends on your payment provider.',
    't4': '4. Cancellations & Rescheduling',
    't4b':
        'You may reschedule or cancel from the Calendar page. Please do so as early as possible so the slot can be offered to other patients.',
    't5': '5. Privacy & Your Data',
    't5b':
        'We collect only the information needed to give you care and manage your bookings, such as your name, contact number and appointment history. Your information is kept confidential and is not sold to third parties.',
    't6': '6. Medical Disclaimer',
    't6b':
        'The app helps you book and manage visits. It does not replace professional dental advice, diagnosis or treatment. In an emergency, contact the clinic directly or go to your nearest hospital.',
    't7': '7. Changes to These Terms',
    't7b':
        'We may update these terms from time to time. Continuing to use the app means you accept the updated terms.',
    // about clinic page
    'aboutClinicTitle': 'About Clinic',
    'call': 'Call',
    'email': 'Email',
    'directions': 'Directions',
    'dentalClinic': 'DENTAL CLINIC',
    'aboutUs': 'About Us',
    'contactInfo': 'Contact Information',
    'visitUs': 'Visit Us',
    'callUs': 'Call Us',
    'emailUs': 'Email Us',
    'ourLocation': 'Our Location',
    'openMaps': 'Open in Google Maps',
    'tapDirections':
        'Tap here to view directions to\nGaisano Grand Mall, Liloan',
    'aboutUsBody':
        'At Smile Art Dental x Diagnostics, we are dedicated to creating healthy, confident smiles through high-quality dental care and personalized service. Our clinic was founded with the goal of providing a comfortable and welcoming environment where patients of all ages can receive the treatment they need with trust and ease. We believe that dental health plays a vital role in overall well-being. That’s why our team is committed to using modern technology, safe procedures, and evidence-based practices to deliver effective and long-lasting results. Whether you’re visiting for a routine check-up, cosmetic enhancement, or specialized treatment, we ensure every patient receives attentive and compassionate care. Our skilled dental professionals take the time to understand your needs, explain procedures clearly, and guide you through every step of your dental journey. We aim to build lasting relationships with our patients by promoting preventive care and educating you on maintaining your oral health. At Smile Art Dental x Diagnostics, your smile is our priority.',
  };
}
