import 'package:flutter/foundation.dart';

/// App version shown in Profile → About the Application.
/// Keep in sync with `version:` in pubspec.yaml.
const String kAppVersion = '1.0.0';
const String kAppBuild = '1';

/// Language + notification preferences. Lives in memory for the app session.
class AppSettings extends ChangeNotifier {
  AppSettings._();
  static final AppSettings instance = AppSettings._();

  // ── LANGUAGE ('en' or 'fil') ──
  String language = 'en';
  bool get isFilipino => language == 'fil';

  void setLanguage(String code) {
    if (language == code) return;
    language = code;
    notifyListeners();
  }

  /// Translate a key. Falls back to English, then to the key itself.
  String t(String key) =>
      (_strings[language]?[key]) ?? (_strings['en']?[key]) ?? key;

  // ── NOTIFICATION PREFERENCES ──
  bool pushEnabled = true; // master switch
  bool bookingUpdates = true; // confirmed / declined / refund alerts
  bool reminders = true; // appointment reminder alarms
  bool promos = false; // tips & promotions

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

  void setPromos(bool v) {
    promos = v;
    notifyListeners();
  }

  // ───────────────────────── STRINGS ─────────────────────────
  static const Map<String, Map<String, String>> _strings = {
    'en': {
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
      'photoError':
          'Could not open the photo picker. Please allow photo access.',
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
    },
    'fil': {
      'myProfile': 'Aking Profile',
      'manageInfo': 'Pamahalaan ang personal na impormasyon',
      'verifiedPatient': 'Beripikadong Pasyente',
      'setPhoto': 'Ilagay ang Larawan',
      'editProfile': 'I-edit ang Profile',
      'personalDetails': 'Personal na Detalye',
      'firstName': 'Pangalan',
      'lastName': 'Apelyido',
      'accountSettings': 'Mga Setting ng Account',
      'username': 'Username',
      'contactNumber': 'Numero ng Contact',
      'password': 'Password',
      'changePassword': 'Palitan ang Password',
      'changePasswordSub': 'I-update ang password ng iyong account',
      'preferences': 'Mga Kagustuhan',
      'language': 'Wika',
      'languageSub': 'Piliin ang wika ng app',
      'english': 'English',
      'filipino': 'Filipino',
      'notifSettings': 'Mga Setting ng Notification',
      'notifSub': 'Piliin ang mga alerto na matatanggap mo',
      'aboutApp': 'Tungkol sa Application',
      'appVersion': 'Bersyon ng Application',
      'aboutClinic': 'Tungkol sa Klinika',
      'aboutClinicSub': 'Sino kami at kung saan kami matatagpuan',
      'terms': 'Mga Tuntunin at Kundisyon',
      'termsSub':
          'Basahin kung paano namin pinangangasiwaan ang booking at datos',
      'generalSettings': 'Pangkalahatang Setting',
      'darkMode': 'Dark Mode',
      'darkModeSub': 'Lumipat sa madilim na tema',
      'cancel': 'Kanselahin',
      'saveChanges': 'I-SAVE ANG PAGBABAGO',
      'close': 'Isara',
      'fieldsEmpty': 'Hindi maaaring walang laman ang mga field',
      'profileUpdated': 'Matagumpay na na-update ang profile!',
      'updateFailed': 'Hindi na-update. Error:',
      'connError': 'Error sa koneksyon. Tumatakbo ba ang API?',
      'photoUpdated': 'Na-update na ang larawan sa profile.',
      'photoError':
          'Hindi mabuksan ang photo picker. Pakiallow ang access sa larawan.',
      'currentPassword': 'Kasalukuyang password',
      'newPassword': 'Bagong password',
      'confirmPassword': 'Kumpirmahin ang bagong password',
      'updatePassword': 'I-UPDATE ANG PASSWORD',
      'passwordChanged': 'Matagumpay na napalitan ang password!',
      'pwEnterCurrent': 'Pakilagay ang kasalukuyan mong password',
      'pwMismatch': 'Hindi magkapareho ang mga bagong password',
      'pwWeak':
          'Ang bagong password ay dapat 8+ karakter na may A–Z, a–z at 0–9',
      'pwSame': 'Dapat iba ang bagong password sa kasalukuyan',
      'pwWrong': 'Mali ang kasalukuyang password',
      'pwRules': 'Dapat may',
      'pwR1': '8+ karakter',
      'pwR2': 'A–Z',
      'pwR3': 'a–z',
      'pwR4': '0–9',
      'pushNotifications': 'Push notifications',
      'pushSub': 'Pangunahing switch para sa lahat ng alerto',
      'bookingUpdates': 'Update sa booking',
      'bookingUpdatesSub': 'Mga alerto sa kumpirmado, tinanggihan at refund',
      'reminders': 'Paalala sa appointment',
      'remindersSub': 'Alarm bago ang iyong appointment',
      'promos': 'Tips at promo',
      'promosSub': 'Mga tip sa ngipin at alok ng klinika',
      'sendTest': 'Magpadala ng test notification',
      'testTitle': 'Smile Art Dental Clinic',
      'testBody': 'Gumagana ang mga notification sa device na ito.',
      'enablePushFirst': 'I-on muna ang push notifications',
      'testSent': 'Naipadala ang test notification',
      'versionValue': 'Bersyon',
      'build': 'build',
      'termsUpdated': 'Huling na-update: Nobyembre 2026',
      't1': '1. Pagtanggap sa mga Tuntunin',
      't1b':
          'Sa paggawa ng account o paggamit ng Smile Art Dental Clinic app, sumasang-ayon ka sa mga Tuntunin at Kundisyong ito. Kung hindi ka sang-ayon, huwag gamitin ang app.',
      't2': '2. Mga Appointment at Booking',
      't2b':
          'Ang mga booking sa app ay mga kahilingan lamang hanggang makumpirma ng staff ng klinika. Maaaring ilipat o tanggihan ng klinika ang booking dahil sa availability ng dentista o emergency, at aabisuhan ka sa app.',
      't3': '3. Bayad at Refund',
      't3b':
          'Ang mga bayad na makikita sa app ay para sa serbisyong pinili mo. Pinoproseso ang bayad ng aming payment partner. Kapag tinanggihan ng klinika ang booking, ibabalik ang ibinayad mo sa orihinal mong paraan ng pagbabayad. Depende sa iyong payment provider ang tagal ng refund.',
      't4': '4. Pagkansela at Paglipat ng Iskedyul',
      't4b':
          'Maaari kang maglipat ng iskedyul o magkansela sa Calendar page. Gawin ito nang maaga upang maialok ang slot sa ibang pasyente.',
      't5': '5. Privacy at Iyong Datos',
      't5b':
          'Kinokolekta lamang namin ang impormasyong kailangan para sa iyong pangangalaga at pamamahala ng booking, tulad ng pangalan, numero ng contact at kasaysayan ng appointment. Pinananatiling kumpidensyal ang iyong impormasyon at hindi ibinebenta sa ibang partido.',
      't6': '6. Paalala sa Medikal',
      't6b':
          'Tumutulong ang app sa pag-book at pamamahala ng iyong mga pagbisita. Hindi nito pinapalitan ang propesyonal na payo, diagnosis o gamutan sa ngipin. Kung emergency, makipag-ugnayan sa klinika o pumunta sa pinakamalapit na ospital.',
      't7': '7. Mga Pagbabago sa Tuntuning Ito',
      't7b':
          'Maaari naming i-update ang mga tuntuning ito paminsan-minsan. Ang patuloy na paggamit ng app ay nangangahulugang tinatanggap mo ang mga na-update na tuntunin.',
      'aboutClinicTitle': 'Tungkol sa Klinika',
      'dentalClinic': 'DENTAL CLINIC',
      'aboutUs': 'Tungkol sa Amin',
      'contactInfo': 'Impormasyon sa Pakikipag-ugnayan',
      'visitUs': 'Bisitahin Kami',
      'callUs': 'Tawagan Kami',
      'emailUs': 'I-email Kami',
      'ourLocation': 'Aming Lokasyon',
      'openMaps': 'Buksan sa Google Maps',
      'tapDirections':
          'Pindutin dito para makita ang direksyon papunta sa\nGaisano Grand Mall, Liloan',
      'aboutUsBody':
          'Sa Smile Art Dental x Diagnostics, nakatuon kami sa paglikha ng malulusog at kumpiyansang ngiti sa pamamagitan ng de-kalidad na pangangalaga sa ngipin at personal na serbisyo. Itinatag ang aming klinika upang magbigay ng komportable at magiliw na lugar kung saan matatanggap ng mga pasyente sa lahat ng edad ang gamutang kailangan nila nang may tiwala at kapanatagan. Naniniwala kaming mahalaga ang kalusugan ng ngipin sa kabuuang kalusugan. Kaya gumagamit ang aming team ng makabagong teknolohiya, ligtas na pamamaraan, at mga praktis na batay sa ebidensya para sa epektibo at pangmatagalang resulta. Regular na check-up man, pagpapaganda, o espesyal na gamutan, tinitiyak naming nakatatanggap ang bawat pasyente ng maasikaso at mapagmalasakit na pangangalaga. Maglalaan ng oras ang aming mga dentista upang maunawaan ang iyong pangangailangan, ipaliwanag nang malinaw ang mga pamamaraan, at gabayan ka sa bawat hakbang. Layunin naming bumuo ng pangmatagalang ugnayan sa aming mga pasyente sa pamamagitan ng preventive care at pagtuturo kung paano pangalagaan ang kalusugan ng ngipin. Sa Smile Art Dental x Diagnostics, ang iyong ngiti ang aming prayoridad.',
    },
  };
}
