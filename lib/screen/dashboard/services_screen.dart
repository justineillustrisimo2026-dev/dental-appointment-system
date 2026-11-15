// ignore_for_file: deprecated_member_use, strict_top_level_inference, use_super_parameters

import 'dart:async';
import 'dart:math';
import 'package:dentalclinicsystem/screen/dashboard/appointment_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import 'app_theme.dart';
import 'down_payment.dart';
import 'ui_helpers.dart';
// ── ADDED IMPORT ──
import '../screen/dashboard/appointment_service.dart';

// ══════════════════════════════════════════════════════════════════════════
// DATA MODELS
// ══════════════════════════════════════════════════════════════════════════
class ClinicService {
  final String id, name, description, price, duration, imagePath;
  const ClinicService(
    this.id,
    this.name,
    this.description,
    this.price,
    this.duration,
    this.imagePath,
  );

  int get amount => int.tryParse(price.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

  int get downPayment => min(
    amount,
    max(kMinDownPayment, ((amount * kDownPaymentRate) / 10).round() * 10),
  );
}

class DentistInfo {
  final String id, name, specialty, bio, imagePath;
  final List<String> services;
  const DentistInfo(
    this.id,
    this.name,
    this.specialty,
    this.bio,
    this.services,
    this.imagePath,
  );
}

// ══════════════════════════════════════════════════════════════════════════
// GLOBAL ALARM SCHEDULER
// ══════════════════════════════════════════════════════════════════════════
class AppointmentAlarmCenter {
  static final Map<String, Timer> _timers = <String, Timer>{};
  static Timer? _loop;

  static void cancelAll() {
    for (final Timer t in _timers.values) {
      t.cancel();
    }
    _timers.clear();
    _loop?.cancel();
  }

  static void scheduleAlarm({
    required BuildContext context,
    required String appointmentKey,
    required String serviceName,
    required String dentistName,
    required DateTime appointmentDateTime,
    required String displayTime,
    required int leadMinutes,
    required bool isDarkMode,
    bool triggerImmediateDemo = false,
  }) {
    _timers[appointmentKey]?.cancel();
    final DateTime now = DateTime.now();
    Duration delay = triggerImmediateDemo
        ? const Duration(seconds: 5)
        : appointmentDateTime
              .subtract(Duration(minutes: leadMinutes))
              .difference(now);

    if (!triggerImmediateDemo && delay.isNegative) {
      if (!appointmentDateTime.isAfter(now)) return;
      delay = const Duration(seconds: 5);
    }

    _timers[appointmentKey] = Timer(delay, () {
      if (!context.mounted) return;
      _ring(
        context,
        appointmentKey,
        serviceName,
        dentistName,
        appointmentDateTime,
        displayTime,
        isDarkMode,
      );
    });
  }

  static void _ring(
    BuildContext context,
    String key,
    String service,
    String dentist,
    DateTime dt,
    String displayTime,
    bool dk,
  ) {
    void buzz() {
      HapticFeedback.heavyImpact();
      SystemSound.play(SystemSoundType.alert);
    }

    _loop?.cancel();
    buzz();
    _loop = Timer.periodic(const Duration(milliseconds: 900), (_) => buzz());

    final Color ink = AppTheme.txt(dk),
        muted = AppTheme.txtMuted(dk),
        bdr = AppTheme.bdr(dk);
    final Color inner = AppTheme.innerSurface(dk);

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dc) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: boxDec(
            c: AppTheme.cardBg(dk),
            r: 28,
            b: kGold,
            bw: 2,
            s: <BoxShadow>[
              BoxShadow(
                color: kGold.withOpacity(0.35),
                blurRadius: 30,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 76,
                height: 76,
                decoration: boxDec(
                  g: AppTheme.goldGradient,
                  shape: BoxShape.circle,
                  s: <BoxShadow>[
                    BoxShadow(
                      color: kGold.withOpacity(0.4),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.alarm_on_rounded,
                  color: Colors.white,
                  size: 40,
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: boxDec(c: kGold.withOpacity(0.12), r: 20),
                child: Text(
                  "UPCOMING APPOINTMENT ALARM",
                  style: tStyle(10.5, 9, c: kGold, ls: 1.1),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                service,
                textAlign: TextAlign.center,
                style: tStyle(21, 9, c: ink),
              ),
              const SizedBox(height: 4),
              Text(
                dentist,
                textAlign: TextAlign.center,
                style: tStyle(14, 7, c: muted),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: boxDec(c: inner, b: bdr),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    const Icon(
                      Icons.event_available_rounded,
                      color: kGold,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        "${DateFormat('EEE, MMM d, yyyy').format(dt)} • $displayTime",
                        style: tStyle(13, 8, c: ink),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                "Please arrive 10 minutes early for your dental procedure.",
                textAlign: TextAlign.center,
                style: tStyle(12, 5, c: muted),
              ),
              const SizedBox(height: 22),
              Row(
                children: <Widget>[
                  Expanded(
                    child: goldBtn(
                      "Snooze",
                      () {
                        _loop?.cancel();
                        Navigator.pop(dc);
                        scheduleAlarm(
                          context: context,
                          appointmentKey: key,
                          serviceName: service,
                          dentistName: dentist,
                          appointmentDateTime: dt,
                          displayTime: displayTime,
                          leadMinutes: 0,
                          isDarkMode: dk,
                          triggerImmediateDemo: true,
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              "Alarm snoozed for 5 seconds.",
                              style: tStyle(14, 7),
                            ),
                            backgroundColor: kGold,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      filled: false,
                      fill: inner,
                      fg: ink,
                      border: bdr,
                      h: 48,
                      r: 14,
                      fs: 13.5,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: goldBtn(
                      "I'm Ready",
                      () {
                        _loop?.cancel();
                        Navigator.pop(dc);
                      },
                      h: 48,
                      r: 14,
                      fs: 13.5,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════
// MAIN SCREEN
// ══════════════════════════════════════════════════════════════════════════
class ServicesScreen extends StatefulWidget {
  final List<Map<String, dynamic>> appointments;
  final Function(Map<String, dynamic>) onBookAppointment;
  final VoidCallback onGoHome;
  final String patientName, firstName, lastName, contactNo;
  final bool isDarkMode;

  const ServicesScreen({
    super.key,
    required this.appointments,
    required this.onBookAppointment,
    required this.onGoHome,
    required this.patientName,
    required this.firstName,
    required this.lastName,
    required this.contactNo,
    required this.isDarkMode,
  });

  @override
  State<ServicesScreen> createState() => ServicesScreenState();
}

class ServicesScreenState extends State<ServicesScreen>
    with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  late final AnimationController _fadeCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 350),
  );
  late final Animation<double> _fadeAnim = CurvedAnimation(
    parent: _fadeCtrl,
    curve: Curves.easeOut,
  );
  late final AnimationController _pulseCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..repeat(reverse: true);
  final TextEditingController _fullNameCtrl = TextEditingController();
  final TextEditingController _ageCtrl = TextEditingController();
  final TextEditingController _contactCtrl = TextEditingController();

  int _currentStep = 0;
  String _searchQuery = '';
  bool _isAlarmEnabled = true;
  int _selectedAlarmLeadMinutes = 60;
  bool _runDemoAlarmOnSubmit = true;
  PayMethod _method = kPayMethods.first;
  Map<String, dynamic>? _receipt;

  static const List<Map<String, dynamic>> _alarmLeadOptions =
      <Map<String, dynamic>>[
        <String, dynamic>{'label': '15 mins before', 'minutes': 15},
        <String, dynamic>{'label': '30 mins before', 'minutes': 30},
        <String, dynamic>{'label': '1 hour before', 'minutes': 60},
        <String, dynamic>{'label': '1 day before', 'minutes': 1440},
      ];

  static const List<String> _steps = <String>[
    "Service",
    "Schedule",
    "Dentist",
    "Details",
    "Review & Pay",
    "Status",
  ];
  static const List<String> _titles = <String>[
    "What brings you in?",
    "Pick a date & time",
    "Choose your dentist",
    "Patient Information",
    "Review & pay",
    "Booking Sent",
  ];

  bool get dk => widget.isDarkMode;
  Color get bg => AppTheme.bg(dk);
  Color get cardBg => AppTheme.cardBg(dk);
  Color get innerSurface => AppTheme.innerSurface(dk);
  Color get ink => AppTheme.txt(dk);
  Color get inkMuted => AppTheme.txtMuted(dk);
  Color get bdr => AppTheme.bdr(dk);
  LinearGradient get goldGradient => AppTheme.goldGradient;
  List<BoxShadow> get profileShadow => AppTheme.profileShadow(dk);

  final List<ClinicService> _allServices = const <ClinicService>[
    ClinicService(
      "consultation",
      "Consultation",
      "Discuss oral health concerns with the dentist.",
      "₱500",
      "30 mins",
      "assets/consultation1.jpg",
    ),
    ClinicService(
      "xray",
      "Panoramic X-ray",
      "Full mouth X-ray imaging.",
      "₱800",
      "15 mins",
      "assets/xray.jpg",
    ),
    ClinicService(
      "extraction",
      "Tooth Extraction",
      "Remove a damaged or problematic tooth.",
      "₱500",
      "45 mins",
      "assets/extraction.jpg",
    ),
    ClinicService(
      "cleaning",
      "Cleaning",
      "Oral Prophylaxis — professional teeth cleaning.",
      "₱600",
      "45 mins",
      "assets/cleaning.jpg",
    ),
    ClinicService(
      "filling",
      "Dental Filling",
      "Remove cavity and fill tooth with material.",
      "₱500",
      "1 hour",
      "assets/filling.jpg",
    ),
    ClinicService(
      "braces",
      "Braces Installation",
      "Install orthodontic braces.",
      "₱35,000",
      "2 hours",
      "assets/braces.jpg",
    ),
    ClinicService(
      "adjustment",
      "Braces Adjustment",
      "Monthly braces tightening.",
      "₱500",
      "30 mins",
      "assets/adjustment.jpg",
    ),
    ClinicService(
      "rootcanal",
      "Root Canal Treatment",
      "Remove infected pulp and fill root canal.",
      "₱5,000",
      "1–2 hours",
      "assets/rootcanal.jpg",
    ),
    ClinicService(
      "bleaching",
      "Teeth Bleaching",
      "Professional teeth whitening.",
      "₱3,000",
      "1 hour",
      "assets/bleaching.jpg",
    ),
    ClinicService(
      "wisdom",
      "Wisdom Tooth Extraction",
      "Third molar surgical extraction.",
      "₱2,500",
      "1 hour",
      "assets/wisdom.jpg",
    ),
    ClinicService(
      "dentures",
      "Dentures",
      "Removable replacement for missing teeth.",
      "₱15,000",
      "Multiple visits",
      "assets/dentures.jpg",
    ),
    ClinicService(
      "crown",
      "Dental Crown/Jacket",
      "A cap placed over a damaged tooth.",
      "₱8,000",
      "2 visits",
      "assets/crown.jpg",
    ),
    ClinicService(
      "bridge",
      "Dental Bridge",
      "Replace missing teeth using adjacent teeth as anchors.",
      "₱12,000",
      "2 visits",
      "assets/bridge.jpg",
    ),
  ];

  final List<DentistInfo> _dentists = const <DentistInfo>[
    DentistInfo(
      "lerah",
      "Dr. Lerah Mapula",
      "Orthodontist & Endodontist",
      "Highly skilled specialist handling all comprehensive dental procedures from basic care to complex surgeries and orthodontics.",
      <String>[
        "Consultation",
        "Panoramic X-ray",
        "Tooth Extraction",
        "Cleaning",
        "Dental Filling",
        "Braces Installation",
        "Braces Adjustment",
        "Root Canal Treatment",
        "Teeth Bleaching",
        "Dentures",
        "Dental Crown/Jacket",
        "Dental Bridge",
      ],
      "assets/lerah.png",
    ),
    DentistInfo(
      "justine",
      "Dr. Justine Illustrisimo",
      "General Dentist",
      "Dedicated to providing exceptional general dental care, cleanings, and restorative treatments.",
      <String>[
        "Consultation",
        "Panoramic X-ray",
        "Tooth Extraction",
        "Cleaning",
        "Dental Filling",
        "Teeth Bleaching",
        "Dentures",
        "Dental Crown/Jacket",
        "Dental Bridge",
      ],
      "assets/justine.png",
    ),
    DentistInfo(
      "riana",
      "Dr. Riana Jane Pepito",
      "Oral Surgeon",
      "Provides comprehensive dental care with a gentle touch, focusing on patient comfort and long-term oral health.",
      <String>[
        "Consultation",
        "Panoramic X-ray",
        "Tooth Extraction",
        "Cleaning",
        "Dental Filling",
        "Teeth Bleaching",
        "Wisdom Tooth Extraction",
        "Dentures",
        "Dental Crown/Jacket",
        "Dental Bridge",
      ],
      "assets/riana.png",
    ),
  ];

  final List<String> _timeSlots = List<String>.generate(18, (int i) {
    final int m = 600 + i * 30, h = m ~/ 60;
    return '${(h % 12 == 0 ? 12 : h % 12).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')} ${h < 12 ? 'AM' : 'PM'}';
  });

  ClinicService? selectedService;
  DateTime? selectedDate;
  String? selectedTime;
  DentistInfo? selectedDentist;
  int _calendarMonthOffset = 0;

  @override
  void initState() {
    super.initState();
    _fadeCtrl.forward();
    final String name = "${widget.firstName} ${widget.lastName}".trim();
    _fullNameCtrl.text = (name == "User Member" || name == "Not provided")
        ? ""
        : name;
    _contactCtrl.text = widget.contactNo == "Not provided"
        ? ""
        : widget.contactNo;
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    _pulseCtrl.dispose();
    _pageController.dispose();
    _fullNameCtrl.dispose();
    _ageCtrl.dispose();
    _contactCtrl.dispose();
    super.dispose();
  }

  void _snack(
    String msg, {
    bool err = false,
    IconData? icon,
    bool clear = false,
  }) {
    final ScaffoldMessengerState sm = ScaffoldMessenger.of(context);
    if (clear) sm.clearSnackBars();
    sm.showSnackBar(
      SnackBar(
        content: icon == null
            ? Text(msg, style: tStyle(14, 7))
            : Row(
                children: <Widget>[
                  Icon(icon, color: Colors.white, size: 18),
                  const SizedBox(width: 10),
                  Expanded(child: Text(msg, style: tStyle(12.5, 7))),
                ],
              ),
        backgroundColor: err ? Colors.redAccent.shade200 : kGold,
        behavior: SnackBarBehavior.floating,
        shape: err
            ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
            : null,
      ),
    );
  }

  String _normalizeDateKey(dynamic raw) {
    if (raw is DateTime) return DateFormat('yyyy-MM-dd').format(raw);
    if (raw is String) {
      final DateTime? p = DateTime.tryParse(raw);
      return p != null ? DateFormat('yyyy-MM-dd').format(p) : raw.trim();
    }
    return '';
  }

  String _timeToStorage(String display) {
    final String s = display.trim(), up = s.toUpperCase();
    if (!up.contains('AM') && !up.contains('PM')) {
      final List<String> p = s.split(':');
      return p.length >= 2
          ? '${p[0].padLeft(2, '0')}:${p[1].padLeft(2, '0')}'
          : s;
    }
    try {
      final List<String> parts = s.split(RegExp(r'\s+')),
          tp = parts[0].split(':');
      int h = int.parse(tp[0]);
      final String period = parts[1].toUpperCase();
      if (period == 'PM' && h != 12) h += 12;
      if (period == 'AM' && h == 12) h = 0;
      return '${h.toString().padLeft(2, '0')}:${tp[1]}';
    } catch (_) {
      return display;
    }
  }

  DateTime _combineDateAndTime(DateTime date, String display) {
    final List<String> p = _timeToStorage(display).split(':');
    return DateTime(
      date.year,
      date.month,
      date.day,
      int.tryParse(p[0]) ?? 10,
      p.length > 1 ? (int.tryParse(p[1]) ?? 0) : 0,
    );
  }

  List<Map<String, dynamic>> _getActiveAppointmentsAt(
    DateTime date,
    String display,
  ) {
    final String dKey = _normalizeDateKey(date), tKey = _timeToStorage(display);
    return widget.appointments.where((Map<String, dynamic> a) {
      final String st = (a['status'] ?? '').toString().trim().toLowerCase();
      if (st == 'cancelled' || st == 'rejected') return false;
      return _normalizeDateKey(a['date']) == dKey &&
          _timeToStorage((a['time'] ?? '').toString()) == tKey;
    }).toList();
  }

  bool _isTimeSlotBooked(DateTime date, String display) {
    final DateTime now = DateTime.now();
    if (DateUtils.isSameDay(date, now) &&
        _combineDateAndTime(date, display).isBefore(now))
      return true;
    return _getActiveAppointmentsAt(date, display).isNotEmpty;
  }

  bool _isDentistBookedAtSelectedSlot(DentistInfo d) {
    if (selectedDate == null || selectedTime == null) return false;
    return _getActiveAppointmentsAt(selectedDate!, selectedTime!).any(
      (Map<String, dynamic> a) =>
          (a['doctor'] ?? '').toString().trim().toLowerCase() ==
          d.name.trim().toLowerCase(),
    );
  }

  String get _selectedAlarmLabel =>
      (_alarmLeadOptions.firstWhere(
            (Map<String, dynamic> o) =>
                o['minutes'] == _selectedAlarmLeadMinutes,
            orElse: () => _alarmLeadOptions[2],
          )['label'])
          as String;

  void setInitialService(String serviceId) {
    final ClinicService s = _allServices.firstWhere(
      (ClinicService e) => e.id == serviceId,
      orElse: () => _allServices.first,
    );
    setState(() {
      _currentStep = 0;
      selectedService = s;
      selectedDate = selectedTime = selectedDentist = null;
      _calendarMonthOffset = 0;
      _searchQuery = '';
      _receipt = null;
    });
    if (_pageController.hasClients) _pageController.jumpToPage(0);
    _fadeCtrl.forward(from: 0);
  }

  void _nextStep() {
    if (_currentStep == 1 &&
        selectedDate != null &&
        selectedTime != null &&
        _isTimeSlotBooked(selectedDate!, selectedTime!)) {
      HapticFeedback.vibrate();
      _snack(
        "This date and time slot is already booked. Please choose another time.",
        err: true,
      );
      setState(() => selectedTime = null);
      return;
    }
    _go(1);
  }

  void _prevStep() => _go(-1);

  void _go(int dir) {
    HapticFeedback.lightImpact();
    _fadeCtrl.forward(from: 0);
    final Duration d = const Duration(milliseconds: 400);
    dir > 0
        ? _pageController.nextPage(duration: d, curve: Curves.easeInOut)
        : _pageController.previousPage(duration: d, curve: Curves.easeInOut);
    setState(() => _currentStep += dir);
  }

  bool get _canGoNext {
    switch (_currentStep) {
      case 0:
        return selectedService != null;
      case 1:
        return selectedDate != null &&
            selectedTime != null &&
            !_isTimeSlotBooked(selectedDate!, selectedTime!);
      case 2:
        return selectedDentist != null &&
            !_isDentistBookedAtSelectedSlot(selectedDentist!);
      case 3:
        return _fullNameCtrl.text.trim().isNotEmpty &&
            _ageCtrl.text.trim().isNotEmpty &&
            _contactCtrl.text.trim().length == 11 &&
            _contactCtrl.text.startsWith('09');
    }
    return false;
  }

  DateTime get _displayMonth {
    final DateTime n = DateTime.now();
    return DateTime(n.year, n.month + _calendarMonthOffset, 1);
  }

  List<ClinicService> get _filteredServices {
    if (selectedService != null) return <ClinicService>[selectedService!];
    if (_searchQuery.isEmpty) return _allServices;
    return _allServices
        .where(
          (ClinicService s) =>
              s.name.toLowerCase().contains(_searchQuery.toLowerCase()),
        )
        .toList();
  }

  void _resetBooking() {
    setState(() {
      _currentStep = 0;
      selectedService = selectedDate = selectedTime = selectedDentist = null;
      _calendarMonthOffset = 0;
      _searchQuery = '';
      _receipt = null;
      _ageCtrl.clear();
    });
    if (_pageController.hasClients) _pageController.jumpToPage(0);
  }

  // ════════════════════════════════════════════════════════════════════════
  // DOWN PAYMENT + SUBMIT (CONNECTED TO SERVICE)
  // ════════════════════════════════════════════════════════════════════════
  Future<void> _submitBooking() async {
    final ClinicService? svc = selectedService;
    final DentistInfo? doc = selectedDentist;
    final DateTime? date = selectedDate;
    final String? time = selectedTime;
    if (svc == null || doc == null || date == null || time == null) return;

    if (_isTimeSlotBooked(date, time) || _isDentistBookedAtSelectedSlot(doc)) {
      HapticFeedback.vibrate();
      _snack(
        "Double-booking prevented: ${DateFormat('MMM d').format(date)} at $time is already booked.",
        err: true,
      );
      return;
    }

    final Map<String, dynamic>? pay =
        await showModalBottomSheet<Map<String, dynamic>>(
          context: context,
          isScrollControlled: true,
          isDismissible: false,
          enableDrag: false,
          backgroundColor: Colors.transparent,
          builder: (_) => PaymentSheet(
            method: _method,
            amount: svc.downPayment,
            service: svc.name,
            payer: _fullNameCtrl.text.trim(),
            dk: dk,
          ),
        );
    if (pay == null || !mounted) return;

    HapticFeedback.mediumImpact();
    final String storageTime = _timeToStorage(time);

    // Create the exact map of data we want to save
    final Map<String, dynamic> bookingData = {
      'service': svc.name,
      'doctor': doc.name,
      'dentistId': doc.id, // Used to route to the correct Dentist Dashboard!
      'date': date,
      'time': storageTime,
      'status': 'pending',
      'price': svc.price,
      'duration': svc.duration,
      'specialty': doc.specialty,
      'patientName': _fullNameCtrl.text.trim(),
      'patientAge': _ageCtrl.text.trim(),
      'patientContact': _contactCtrl.text.trim(),
      'alarmEnabled': _isAlarmEnabled,
      'alarmLeadMinutes': _selectedAlarmLeadMinutes,
      'alarmLabel': _selectedAlarmLabel,
      'downPayment': svc.downPayment,
      'balance': svc.amount - svc.downPayment,
      'paymentMethod': pay['method'],
      'paymentRef': pay['ref'],
      'paymentStatus': pay['status'],
      'paidAt': pay['paidAt'],
    };

    // 1. Send to parent (existing logic)
    widget.onBookAppointment(bookingData);

    // 2. Send to our shared AppointmentService (NEW!)
    AppointmentService.instance.addAppointment(bookingData);

    if (_isAlarmEnabled) {
      AppointmentAlarmCenter.scheduleAlarm(
        context: context,
        appointmentKey: "${_normalizeDateKey(date)}_$storageTime",
        serviceName: svc.name,
        dentistName: doc.name,
        appointmentDateTime: _combineDateAndTime(date, time),
        displayTime: time,
        leadMinutes: _selectedAlarmLeadMinutes,
        isDarkMode: dk,
        triggerImmediateDemo: _runDemoAlarmOnSubmit,
      );
    }
    setState(() => _receipt = pay);
    _nextStep();
  }

  // ════════════════════════════════════════════════════════════════════════
  // UI — layout & styling only. All booking logic lives above this line.
  // ════════════════════════════════════════════════════════════════════════
  static const List<String> _stepShort = <String>[
    "Service",
    "Date",
    "Dentist",
    "Details",
    "Payment",
    "Done",
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: bg,
    body: Column(
      children: <Widget>[
        _buildHeader(),
        Expanded(
          child: FadeTransition(
            opacity: _fadeAnim,
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              children: <Widget>[
                _step1Service(),
                _step2Schedule(),
                _step3Dentist(),
                _step4PatientInfo(),
                _step5Confirm(),
                _step6Success(),
              ],
            ),
          ),
        ),
        if (_currentStep < 4) _buildBottomBar(),
      ],
    ),
  );

  // ── HEADER (title + progress stepper + "your choices so far") ───────────
  Widget _buildHeader() => Container(
    decoration: BoxDecoration(
      color: cardBg,
      boxShadow: profileShadow,
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(26)),
    ),
    padding: EdgeInsets.only(
      top: MediaQuery.of(context).padding.top + 12,
      left: 20,
      right: 20,
      bottom: 14,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          children: <Widget>[
            if (_currentStep > 0 && _currentStep < 5)
              GestureDetector(
                onTap: _prevStep,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: boxDec(c: innerSurface, r: 12, b: bdr),
                  child: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 18,
                    color: ink,
                  ),
                ),
              )
            else
              const SizedBox(width: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(_titles[_currentStep], style: tStyle(19, 9, c: ink)),
                  const SizedBox(height: 2),
                  Text(
                    "Step ${_currentStep + 1} of 6  •  ${_steps[_currentStep]}",
                    style: tStyle(12, 6, c: inkMuted),
                  ),
                ],
              ),
            ),
            Container(
              width: 36,
              height: 36,
              decoration: boxDec(g: goldGradient, r: 11),
              child: const Icon(
                Icons.medical_services_rounded,
                color: Colors.white,
                size: 19,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildStepIndicator(),
        _buildSelectionStrip(),
      ],
    ),
  );

  Widget _buildStepIndicator() => Row(
    children: List<Widget>.generate(6, (int i) {
      final bool done = _currentStep > i;
      final bool cur = _currentStep == i;
      final bool lit = done || cur;
      return Expanded(
        child: Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Container(
                    height: 2.5,
                    color: i == 0
                        ? Colors.transparent
                        : (_currentStep >= i ? kGold : bdr),
                  ),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: cur ? 30 : 26,
                  height: cur ? 30 : 26,
                  decoration: boxDec(
                    g: lit ? goldGradient : null,
                    c: lit ? null : innerSurface,
                    shape: BoxShape.circle,
                    b: lit ? null : bdr,
                    s: cur
                        ? <BoxShadow>[
                            BoxShadow(
                              color: kGold.withOpacity(0.4),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : <BoxShadow>[],
                  ),
                  child: Center(
                    child: done
                        ? const Icon(
                            Icons.check_rounded,
                            color: Colors.white,
                            size: 15,
                          )
                        : Text(
                            "${i + 1}",
                            style: tStyle(
                              12,
                              9,
                              c: cur ? Colors.white : inkMuted,
                            ),
                          ),
                  ),
                ),
                Expanded(
                  child: Container(
                    height: 2.5,
                    color: i == 5
                        ? Colors.transparent
                        : (_currentStep > i ? kGold : bdr),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              _stepShort[i],
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: tStyle(10, cur ? 8 : 6, c: lit ? kGold : inkMuted),
            ),
          ],
        ),
      );
    }),
  );

  Widget _miniChip(IconData icon, String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: boxDec(c: innerSurface, r: 20, b: kGold.withOpacity(0.3)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 13, color: kGold),
        const SizedBox(width: 5),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 170),
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tStyle(11.5, 7, c: ink),
          ),
        ),
      ],
    ),
  );

  Widget _buildSelectionStrip() {
    if (_currentStep == 0 || _currentStep >= 5) return const SizedBox.shrink();
    final List<Widget> chips = <Widget>[];
    if (selectedService != null) {
      chips.add(
        _miniChip(Icons.medical_services_rounded, selectedService!.name),
      );
    }
    if (selectedDate != null) {
      final String d = DateFormat('MMM d').format(selectedDate!);
      chips.add(
        _miniChip(
          Icons.calendar_today_rounded,
          selectedTime != null ? "$d  •  $selectedTime" : d,
        ),
      );
    }
    if (selectedDentist != null) {
      chips.add(_miniChip(Icons.person_rounded, selectedDentist!.name));
    }
    if (chips.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: <Widget>[
            for (final Widget c in chips)
              Padding(padding: const EdgeInsets.only(right: 8), child: c),
          ],
        ),
      ),
    );
  }

  // ── BOTTOM BAR (back + context-aware continue button) ───────────────────
  String _nextLabel() {
    switch (_currentStep) {
      case 0:
        return "Next: Date & Time";
      case 1:
        return "Next: Choose Dentist";
      case 2:
        return "Next: Your Details";
      default:
        return "Next: Review & Pay";
    }
  }

  String _nextHint() {
    switch (_currentStep) {
      case 0:
        return "Select a service to continue";
      case 1:
        if (selectedDate == null) return "Pick a date on the calendar";
        if (selectedTime == null) return "Pick an available time slot";
        return "That slot is already taken — choose another time";
      case 2:
        if (selectedDentist == null) return "Choose an available dentist";
        return "That dentist is booked at this time — choose another";
      default:
        return "Complete all fields (contact: 11 digits starting with 09)";
    }
  }

  Widget _buildBottomBar() {
    final bool ok = _canGoNext;
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.of(context).padding.bottom + 12,
      ),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: ok
                ? const SizedBox(key: ValueKey<String>('hint-ok'), height: 0)
                : Padding(
                    key: const ValueKey<String>('hint-no'),
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        const Icon(
                          Icons.info_outline_rounded,
                          size: 15,
                          color: kGold,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            _nextHint(),
                            textAlign: TextAlign.center,
                            style: tStyle(12, 7, c: inkMuted),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
          Row(
            children: <Widget>[
              if (_currentStep > 0) ...<Widget>[
                GestureDetector(
                  onTap: _prevStep,
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: boxDec(c: innerSurface, r: 16, b: bdr),
                    child: Icon(Icons.arrow_back_rounded, color: ink, size: 22),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: AnimatedOpacity(
                  opacity: ok ? 1.0 : 0.45,
                  duration: const Duration(milliseconds: 200),
                  child: GestureDetector(
                    onTap: ok ? _nextStep : null,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      height: 56,
                      decoration: BoxDecoration(
                        gradient: ok
                            ? goldGradient
                            : LinearGradient(
                                colors: dk
                                    ? <Color>[innerSurface, innerSurface]
                                    : <Color>[
                                        Colors.grey.shade300,
                                        Colors.grey.shade400,
                                      ],
                              ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: ok
                            ? <BoxShadow>[
                                BoxShadow(
                                  color: AppTheme.goldDeep.withOpacity(0.35),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ]
                            : <BoxShadow>[],
                      ),
                      child: Center(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Text(
                              _nextLabel(),
                              style: tStyle(15, 8, c: Colors.white),
                            ),
                            const SizedBox(width: 8),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── SHARED SMALL WIDGETS ────────────────────────────────────────────────
  Widget _stepIntro(IconData icon, String title, String sub) => Container(
    padding: const EdgeInsets.all(14),
    decoration: boxDec(c: cardBg, r: 20, b: bdr, s: profileShadow),
    child: Row(
      children: <Widget>[
        Container(
          width: 44,
          height: 44,
          decoration: boxDec(g: goldGradient, r: 14),
          child: Icon(icon, color: Colors.white, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(title, style: tStyle(15, 8, c: ink)),
              const SizedBox(height: 2),
              Text(sub, style: tStyle(12, 5, c: inkMuted, h: 1.4)),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _numberedLabel(int n, String title, {String? trailing}) => Padding(
    padding: const EdgeInsets.only(left: 2, bottom: 10),
    child: Row(
      children: <Widget>[
        Container(
          width: 26,
          height: 26,
          decoration: boxDec(g: goldGradient, shape: BoxShape.circle),
          child: Center(
            child: Text("$n", style: tStyle(12.5, 9, c: Colors.white)),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(title, style: tStyle(16, 8, c: ink)),
        ),
        if (trailing != null) Text(trailing, style: tStyle(11.5, 7, c: kGold)),
      ],
    ),
  );

  Widget _legendDot(String label, Color fill, {Color? border}) => Row(
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      Container(
        width: 12,
        height: 12,
        decoration: boxDec(c: fill, r: 4, b: border),
      ),
      const SizedBox(width: 5),
      Text(label, style: tStyle(11, 6, c: inkMuted)),
    ],
  );

  // ── STEP 1 · SERVICE ────────────────────────────────────────────────────
  Widget _step1Service() => ListView(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
    children: <Widget>[
      _stepIntro(
        Icons.medical_services_rounded,
        "Choose a service",
        "Tap the treatment you need. A small down payment reserves your slot — the balance is paid at the clinic.",
      ),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        decoration: boxDec(c: innerSurface, b: bdr, s: profileShadow),
        child: Row(
          children: <Widget>[
            const Icon(Icons.search_rounded, color: kGold, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                onChanged: (String v) => setState(() => _searchQuery = v),
                decoration: InputDecoration(
                  hintText: "Search services...",
                  hintStyle: tStyle(14, 4, c: inkMuted),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                ),
                style: tStyle(14, 6, c: ink),
              ),
            ),
            if (_searchQuery.isNotEmpty)
              GestureDetector(
                onTap: () => setState(() => _searchQuery = ''),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: boxDec(c: cardBg, r: 8, b: bdr),
                  child: Icon(Icons.close_rounded, color: inkMuted, size: 18),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      if (selectedService != null)
        Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: boxDec(c: innerSurface, r: 14, b: kGold.withOpacity(0.4)),
          child: Row(
            children: <Widget>[
              Container(
                width: 24,
                height: 24,
                decoration: boxDec(c: kGold, r: 8),
                child: const Icon(
                  Icons.check_rounded,
                  color: Colors.white,
                  size: 16,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  "${selectedService!.name} — ${selectedService!.price}",
                  style: tStyle(13, 7, c: kGold),
                ),
              ),
              GestureDetector(
                onTap: () =>
                    setState(() => selectedService = selectedDentist = null),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: boxDec(c: kGold.withOpacity(0.1), r: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(
                        Icons.swap_horiz_rounded,
                        size: 15,
                        color: kGold,
                      ),
                      const SizedBox(width: 4),
                      Text("Change", style: tStyle(11.5, 8, c: kGold)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        )
      else if (_filteredServices.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Text(
            "${_filteredServices.length} services available",
            style: tStyle(12.5, 7, c: inkMuted),
          ),
        ),
      if (_filteredServices.isEmpty)
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 60),
            child: Column(
              children: <Widget>[
                Icon(
                  Icons.search_off_rounded,
                  size: 64,
                  color: inkMuted.withOpacity(0.3),
                ),
                const SizedBox(height: 16),
                Text("No services found", style: tStyle(16, 7, c: inkMuted)),
              ],
            ),
          ),
        )
      else
        ..._filteredServices.map(_serviceCard),
    ],
  );

  Widget _serviceCard(ClinicService s) {
    final bool sel = selectedService?.id == s.id;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() {
          if (selectedService?.id != s.id) selectedDentist = null;
          selectedService = s;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: boxDec(
          c: cardBg,
          r: 20,
          b: sel ? kGold.withOpacity(0.6) : bdr,
          bw: sel ? 2 : 1,
          s: profileShadow,
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 66,
              height: 66,
              decoration: boxDec(
                r: 16,
                b: sel ? kGold : bdr,
                bw: sel ? 2 : 1,
                s: sel
                    ? <BoxShadow>[
                        BoxShadow(
                          color: kGold.withOpacity(0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : <BoxShadow>[],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.asset(
                  s.imagePath,
                  fit: BoxFit.cover,
                  errorBuilder: (BuildContext c, Object e, StackTrace? st) =>
                      Container(
                        color: innerSurface,
                        child: Icon(
                          Icons.image_not_supported_rounded,
                          color: inkMuted.withOpacity(0.5),
                          size: 22,
                        ),
                      ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(s.name, style: tStyle(15, 8, c: sel ? kGold : ink)),
                  const SizedBox(height: 3),
                  Text(
                    s.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: tStyle(11.5, 5, c: inkMuted, h: 1.35),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: boxDec(c: kGold.withOpacity(0.1), r: 8),
                        child: Text(s.price, style: tStyle(13, 9, c: kGold)),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            Icons.access_time_rounded,
                            size: 13,
                            color: inkMuted,
                          ),
                          const SizedBox(width: 4),
                          Text(s.duration, style: tStyle(11.5, 6, c: inkMuted)),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              sel
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: sel ? kGold : inkMuted.withOpacity(0.5),
              size: 24,
            ),
          ],
        ),
      ),
    );
  }

  // ── STEP 2 · DATE, TIME & REMINDER ──────────────────────────────────────
  Widget _step2Schedule() => ListView(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
    children: <Widget>[
      _stepIntro(
        Icons.event_available_rounded,
        "Pick a date & time",
        "Open Monday to Saturday. Time slots run from 10:00 AM to 6:30 PM; booked slots are marked in red.",
      ),
      const SizedBox(height: 18),
      _numberedLabel(1, "Choose a date"),
      _buildCalendar(),
      const SizedBox(height: 22),
      _numberedLabel(
        2,
        "Choose a time",
        trailing: selectedDate == null ? "Select a date first" : null,
      ),
      _buildTimePicker(),
      const SizedBox(height: 22),
      _numberedLabel(3, "Appointment reminder"),
      _buildAlarmConfiguratorCard(),
    ],
  );

  Widget _monthArrow(IconData icon, bool enabled, VoidCallback onTap) =>
      GestureDetector(
        onTap: enabled ? onTap : null,
        child: Container(
          width: 40,
          height: 40,
          decoration: boxDec(
            c: enabled ? innerSurface : innerSurface.withOpacity(0.5),
            r: 12,
            b: enabled ? kGold.withOpacity(0.3) : bdr,
          ),
          child: Icon(icon, color: enabled ? kGold : inkMuted, size: 22),
        ),
      );

  Widget _buildCalendar() {
    final DateTime display = _displayMonth, today = DateTime.now();
    final int daysInMonth = DateUtils.getDaysInMonth(
      display.year,
      display.month,
    );
    final int firstWeekday = display.weekday % 7;
    return Container(
      decoration: boxDec(c: cardBg, r: 24, b: bdr, s: profileShadow),
      padding: const EdgeInsets.all(20),
      child: Column(
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              _monthArrow(
                Icons.chevron_left_rounded,
                _calendarMonthOffset > 0,
                () => setState(() => _calendarMonthOffset--),
              ),
              GestureDetector(
                onTap: _showMonthYearPicker,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: boxDec(
                    c: innerSurface,
                    r: 12,
                    b: kGold.withOpacity(0.3),
                  ),
                  child: Column(
                    children: <Widget>[
                      Text(
                        DateFormat('MMMM').format(display),
                        style: tStyle(16, 8, c: ink),
                      ),
                      Text("${display.year}", style: tStyle(12, 6, c: kGold)),
                    ],
                  ),
                ),
              ),
              _monthArrow(
                Icons.chevron_right_rounded,
                _calendarMonthOffset < 12,
                () => setState(() => _calendarMonthOffset++),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: <String>["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"]
                .map(
                  (String d) => Expanded(
                    child: Center(
                      child: Text(d, style: tStyle(12, 8, c: inkMuted)),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 12),
          GridView.builder(
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisExtent: 44,
              mainAxisSpacing: 6,
            ),
            itemCount: firstWeekday + daysInMonth,
            itemBuilder: (BuildContext context, int index) {
              if (index < firstWeekday) return const SizedBox();
              final int day = index - firstWeekday + 1;
              final DateTime date = DateTime(display.year, display.month, day);
              final bool disabled =
                  date.isBefore(DateTime(today.year, today.month, today.day)) ||
                  date.weekday == DateTime.sunday;
              final bool isSel =
                  selectedDate != null &&
                  DateUtils.isSameDay(selectedDate, date);
              final bool isToday = DateUtils.isSameDay(today, date);
              return GestureDetector(
                onTap: disabled
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        setState(() {
                          selectedDate = date;
                          selectedTime = null;
                        });
                      },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.all(2),
                  decoration: boxDec(
                    g: isSel ? goldGradient : null,
                    c: isSel
                        ? null
                        : (isToday ? innerSurface : Colors.transparent),
                    r: 12,
                    b: isToday && !isSel ? kGold.withOpacity(0.5) : null,
                    bw: 2,
                    s: isSel
                        ? <BoxShadow>[
                            BoxShadow(
                              color: kGold.withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : <BoxShadow>[],
                  ),
                  child: Center(
                    child: Text(
                      "$day",
                      style: tStyle(
                        14,
                        isSel || isToday ? 8 : 6,
                        c: isSel
                            ? Colors.white
                            : (disabled ? inkMuted.withOpacity(0.4) : ink),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          if (selectedDate != null) ...<Widget>[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: boxDec(
                c: innerSurface,
                r: 12,
                b: kGold.withOpacity(0.3),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Icon(
                    Icons.calendar_today_rounded,
                    size: 14,
                    color: kGold,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    DateFormat('EEEE, MMMM d, yyyy').format(selectedDate!),
                    style: tStyle(13, 7, c: kGold),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showMonthYearPicker() => showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (BuildContext ctx) => Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(width: 40, height: 4, decoration: boxDec(c: bdr, r: 2)),
          const SizedBox(height: 20),
          Text("Select Month & Year", style: tStyle(18, 8, c: ink)),
          const SizedBox(height: 20),
          SizedBox(
            height: 200,
            child: ListView.builder(
              itemCount: 13,
              itemBuilder: (BuildContext _, int i) {
                final DateTime now = DateTime.now(),
                    d = DateTime(now.year, now.month + i, 1);
                final bool cur = _calendarMonthOffset == i;
                return ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: boxDec(
                      c: innerSurface,
                      r: 12,
                      b: cur ? kGold.withOpacity(0.5) : null,
                    ),
                    child: Icon(
                      cur ? Icons.check_rounded : Icons.calendar_today_rounded,
                      color: cur ? kGold : inkMuted,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    DateFormat('MMMM yyyy').format(d),
                    style: tStyle(15, 7, c: cur ? kGold : ink),
                  ),
                  onTap: () {
                    setState(() => _calendarMonthOffset = i);
                    Navigator.pop(ctx);
                  },
                );
              },
            ),
          ),
        ],
      ),
    ),
  );

  // ── TIME SLOTS (grouped Morning / Afternoon) ────────────────────────────
  Widget _buildTimePicker() {
    final List<String> morning = _timeSlots
        .where((String t) => t.endsWith('AM'))
        .toList();
    final List<String> afternoon = _timeSlots
        .where((String t) => t.endsWith('PM'))
        .toList();
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: boxDec(c: cardBg, r: 24, b: bdr, s: profileShadow),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _slotGroup("Morning", Icons.wb_sunny_outlined, morning),
          const SizedBox(height: 18),
          _slotGroup("Afternoon", Icons.wb_cloudy_outlined, afternoon),
          const SizedBox(height: 16),
          Container(height: 1, color: bdr),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: <Widget>[
              _legendDot("Available", cardBg, border: bdr),
              _legendDot("Selected", kGold),
              _legendDot("Booked", Colors.redAccent.withOpacity(0.35)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _slotGroup(String label, IconData icon, List<String> slots) {
    final int free = selectedDate == null
        ? slots.length
        : slots
              .where((String t) => !_isTimeSlotBooked(selectedDate!, t))
              .length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Icon(icon, size: 18, color: kGold),
            const SizedBox(width: 8),
            Text(label, style: tStyle(14, 8, c: ink)),
            const Spacer(),
            Text(
              selectedDate == null ? "${slots.length} slots" : "$free open",
              style: tStyle(11.5, 7, c: inkMuted),
            ),
          ],
        ),
        const SizedBox(height: 10),
        GridView.builder(
          padding: EdgeInsets.zero,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisExtent: 48,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
          ),
          itemCount: slots.length,
          itemBuilder: (BuildContext context, int i) => _timeSlotTile(slots[i]),
        ),
      ],
    );
  }

  Widget _timeSlotTile(String t) {
    final bool booked =
        selectedDate != null && _isTimeSlotBooked(selectedDate!, t);
    final bool sel = selectedTime == t && !booked;
    final Color red = Colors.redAccent.shade200;
    return GestureDetector(
      onTap: () {
        if (selectedDate == null) {
          HapticFeedback.vibrate();
          _snack(
            "Please select an appointment date on the calendar first.",
            clear: true,
          );
        } else if (booked) {
          HapticFeedback.vibrate();
          _snack(
            "$t on ${DateFormat('MMM d').format(selectedDate!)} is already booked. Please choose another slot.",
            err: true,
            icon: Icons.block_rounded,
            clear: true,
          );
        } else {
          HapticFeedback.selectionClick();
          setState(() => selectedTime = t);
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: boxDec(
          g: sel ? goldGradient : null,
          c: sel
              ? null
              : (booked ? Colors.redAccent.withOpacity(0.08) : innerSurface),
          r: 14,
          b: sel ? kGold : (booked ? Colors.redAccent.withOpacity(0.35) : bdr),
          bw: sel ? 2 : 1,
          s: sel
              ? <BoxShadow>[
                  BoxShadow(
                    color: kGold.withOpacity(0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ]
              : <BoxShadow>[],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Text(
              t,
              style: tStyle(
                12.5,
                8,
                c: sel ? Colors.white : (booked ? red : ink),
                d: booked ? TextDecoration.lineThrough : null,
              ),
            ),
            if (booked) Text("BOOKED", style: tStyle(8.5, 9, c: red, ls: 0.6)),
          ],
        ),
      ),
    );
  }

  // ── STEP 3 · DENTIST ────────────────────────────────────────────────────
  Widget _step3Dentist() {
    final String when = (selectedDate != null && selectedTime != null)
        ? "${DateFormat('EEE, MMM d').format(selectedDate!)} at $selectedTime"
        : "your chosen time";
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      children: <Widget>[
        _stepIntro(
          Icons.groups_rounded,
          "Choose your dentist",
          selectedService != null
              ? "Specialists for ${selectedService!.name} on $when."
              : "Select an available specialist for $when.",
        ),
        const SizedBox(height: 16),
        ..._dentists.map(_dentistCard),
      ],
    );
  }

  Widget _dentistCard(DentistInfo d) {
    final bool canPerform =
        selectedService == null || d.services.contains(selectedService!.name);
    final bool bookedAtSlot = _isDentistBookedAtSelectedSlot(d);
    final bool available = canPerform && !bookedAtSlot;
    final bool sel = selectedDentist?.id == d.id && available;

    final List<String> shown = List<String>.from(d.services);
    if (selectedService != null && shown.remove(selectedService!.name))
      shown.insert(0, selectedService!.name);

    final Color red = Colors.redAccent.shade200;
    final String badge = sel
        ? "Selected"
        : (bookedAtSlot
              ? "Booked at $selectedTime"
              : (!canPerform ? "Unavailable" : "Available"));

    return GestureDetector(
      onTap: () {
        if (available) {
          HapticFeedback.selectionClick();
          setState(() => selectedDentist = d);
        } else {
          HapticFeedback.vibrate();
          _snack(
            bookedAtSlot
                ? "${d.name} is already booked on ${DateFormat('MMM d').format(selectedDate!)} at $selectedTime."
                : "${d.name} does not perform ${selectedService!.name}.",
            err: true,
            icon: Icons.error_outline_rounded,
          );
        }
      },
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 300),
        opacity: available ? 1.0 : 0.5,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(16),
          decoration: boxDec(
            c: cardBg,
            r: 24,
            b: sel ? kGold.withOpacity(0.6) : bdr,
            bw: sel ? 2 : 1,
            s: profileShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  Container(
                    width: 72,
                    height: 72,
                    decoration: boxDec(
                      r: 20,
                      b: sel ? kGold : bdr,
                      bw: sel ? 2 : 1,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Image.asset(
                        d.imagePath,
                        fit: BoxFit.cover,
                        errorBuilder:
                            (BuildContext c, Object e, StackTrace? st) =>
                                Container(
                                  color: innerSurface,
                                  child: Icon(
                                    Icons.person_rounded,
                                    color: inkMuted.withOpacity(0.5),
                                    size: 28,
                                  ),
                                ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(d.name, style: tStyle(16, 9, c: ink)),
                        const SizedBox(height: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: boxDec(c: kGold.withOpacity(0.1), r: 8),
                          child: Text(
                            d.specialty,
                            style: tStyle(11.5, 7, c: kGold),
                          ),
                        ),
                        const SizedBox(height: 7),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 3,
                          ),
                          decoration: sel
                              ? boxDec(g: goldGradient, r: 20)
                              : boxDec(
                                  c: (available ? Colors.green : red)
                                      .withOpacity(0.12),
                                  r: 20,
                                ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                sel
                                    ? Icons.check_rounded
                                    : (available
                                          ? Icons.circle
                                          : Icons.block_rounded),
                                size: sel ? 13 : (available ? 8 : 12),
                                color: sel
                                    ? Colors.white
                                    : (available ? Colors.green.shade600 : red),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                badge,
                                style: tStyle(
                                  10.5,
                                  8,
                                  c: sel
                                      ? Colors.white
                                      : (available
                                            ? Colors.green.shade600
                                            : red),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(d.bio, style: tStyle(12, 5, c: inkMuted, h: 1.5)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: <Widget>[
                  ...shown.take(3).map((String sv) {
                    final bool m = selectedService?.name == sv;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: boxDec(
                        g: m ? goldGradient : null,
                        c: m ? null : innerSurface,
                        r: 8,
                        b: m ? null : bdr,
                      ),
                      child: Text(
                        sv,
                        style: tStyle(11, 7, c: m ? Colors.white : inkMuted),
                      ),
                    );
                  }),
                  if (shown.length > 3)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: boxDec(c: innerSurface, r: 8, b: bdr),
                      child: Text(
                        "+${shown.length - 3} more",
                        style: tStyle(11, 7, c: inkMuted),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── STEP 4 · PATIENT DETAILS ────────────────────────────────────────────
  Widget _step4PatientInfo() {
    final bool badPhone =
        _contactCtrl.text.isNotEmpty &&
        (!_contactCtrl.text.startsWith('09') || _contactCtrl.text.length != 11);
    final List<TextInputFormatter> digits = <TextInputFormatter>[
      FilteringTextInputFormatter.digitsOnly,
    ];
    void rebuild() => setState(() {});
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      children: <Widget>[
        _stepIntro(
          Icons.badge_rounded,
          "Who is this appointment for?",
          "We'll use these details to confirm your booking.",
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: boxDec(c: cardBg, r: 24, b: bdr, s: profileShadow),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _buildSectionHeader("Personal Details"),
              const SizedBox(height: 20),
              inputField(
                dk,
                "Full Name",
                Icons.person_outline_rounded,
                _fullNameCtrl,
                f: <TextInputFormatter>[
                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z\s\-\.]')),
                ],
                onChanged: rebuild,
              ),
              inputField(
                dk,
                "Age",
                Icons.cake_outlined,
                _ageCtrl,
                kb: TextInputType.number,
                f: <TextInputFormatter>[
                  ...digits,
                  LengthLimitingTextInputFormatter(3),
                ],
                onChanged: rebuild,
              ),
              inputField(
                dk,
                "Contact Number",
                Icons.phone_outlined,
                _contactCtrl,
                hint: "e.g., 09123456789",
                kb: TextInputType.phone,
                f: <TextInputFormatter>[
                  ...digits,
                  LengthLimitingTextInputFormatter(11),
                ],
                onChanged: rebuild,
              ),
              if (badPhone)
                Padding(
                  padding: const EdgeInsets.only(left: 12, top: 4),
                  child: Text(
                    "Must be exactly 11 digits and start with '09'",
                    style: tStyle(11, 7, c: Colors.redAccent.shade200),
                  ),
                ),
            ],
          ),
        ),
        if (selectedService != null) ...<Widget>[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: boxDec(
              c: innerSurface,
              r: 20,
              b: kGold.withOpacity(0.3),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _buildSectionHeader("Your booking so far"),
                const SizedBox(height: 6),
                _kv("Service", selectedService!.name, bold: true),
                if (selectedDate != null && selectedTime != null)
                  _kv(
                    "When",
                    "${DateFormat('EEE, MMM d, yyyy').format(selectedDate!)} • $selectedTime",
                  ),
                if (selectedDentist != null)
                  _kv("Dentist", selectedDentist!.name),
                _kv(
                  "Down payment due",
                  peso(selectedService!.downPayment),
                  vc: kGold,
                  bold: true,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildAlarmConfiguratorCard() => Container(
    padding: const EdgeInsets.all(18),
    decoration: boxDec(
      c: cardBg,
      r: 22,
      b: _isAlarmEnabled ? kGold.withOpacity(0.45) : bdr,
      s: profileShadow,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Container(
              width: 42,
              height: 42,
              decoration: boxDec(
                g: _isAlarmEnabled ? goldGradient : null,
                c: _isAlarmEnabled ? null : innerSurface,
                r: 12,
              ),
              child: Icon(
                _isAlarmEnabled
                    ? Icons.alarm_on_rounded
                    : Icons.alarm_off_rounded,
                color: _isAlarmEnabled ? Colors.white : inkMuted,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    "Appointment Alarm Reminder",
                    style: tStyle(15, 8, c: ink),
                  ),
                  Text(
                    "Notify & ring before your scheduled visit",
                    style: tStyle(12, 5, c: inkMuted),
                  ),
                ],
              ),
            ),
            Switch(
              value: _isAlarmEnabled,
              activeColor: kGold,
              onChanged: (bool v) {
                HapticFeedback.selectionClick();
                setState(() => _isAlarmEnabled = v);
              },
            ),
          ],
        ),
        if (_isAlarmEnabled) ...<Widget>[
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _alarmLeadOptions.map((Map<String, dynamic> o) {
              final bool on = _selectedAlarmLeadMinutes == o['minutes'];
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(
                    () => _selectedAlarmLeadMinutes = o['minutes'] as int,
                  );
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: boxDec(
                    g: on ? goldGradient : null,
                    c: on ? null : innerSurface,
                    r: 12,
                    b: on ? kGold : bdr,
                  ),
                  child: Text(
                    o['label'] as String,
                    style: tStyle(11.5, 8, c: on ? Colors.white : ink),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ],
    ),
  );

  // ── REVIEW HELPERS ──────────────────────────────────────────────────────
  Widget _kv(String k, String v, {Color? vc, bool bold = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(k, style: tStyle(12.5, 6, c: inkMuted)),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            v,
            textAlign: TextAlign.right,
            style: tStyle(13, bold ? 9 : 8, c: vc ?? ink),
          ),
        ),
      ],
    ),
  );

  Widget _infoCard(String title, IconData icon, List<Widget> rows) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(16),
    decoration: boxDec(c: cardBg, r: 20, b: bdr, s: profileShadow),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Container(
              width: 32,
              height: 32,
              decoration: boxDec(
                c: innerSurface,
                r: 10,
                b: kGold.withOpacity(0.3),
              ),
              child: Icon(icon, size: 17, color: kGold),
            ),
            const SizedBox(width: 10),
            Text(title, style: tStyle(14.5, 8, c: ink)),
          ],
        ),
        const SizedBox(height: 10),
        Container(height: 1, color: bdr),
        const SizedBox(height: 4),
        ...rows,
      ],
    ),
  );

  // ── STEP 5 · REVIEW & PAY ───────────────────────────────────────────────
  Widget _step5Confirm() {
    final ClinicService? s = selectedService;
    final int dp = s?.downPayment ?? 0;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: AppTheme.goldGradient,
            borderRadius: BorderRadius.circular(24),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: kGold.withOpacity(0.3),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: boxDec(c: Colors.white.withOpacity(0.2), r: 14),
                child: const Icon(
                  Icons.receipt_long_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      "Appointment Summary",
                      style: tStyle(17, 9, c: Colors.white),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "Please review your details before paying",
                      style: tStyle(12, 5, c: Colors.white.withOpacity(0.85)),
                    ),
                  ],
                ),
              ),
              AnimatedBuilder(
                animation: _pulseCtrl,
                builder: (BuildContext c, Widget? w) => Transform.scale(
                  scale: 1 + (_pulseCtrl.value * 0.1),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: boxDec(c: Colors.white, r: 14),
                    child: const Icon(
                      Icons.shield_rounded,
                      color: kGold,
                      size: 24,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _infoCard("Treatment", Icons.medical_services_outlined, <Widget>[
          _kv("Service", s?.name ?? "—", bold: true),
          _kv("Price", s?.price ?? "—", vc: kGold),
          _kv("Duration", s?.duration ?? "—"),
        ]),
        _infoCard("Appointment", Icons.event_available_rounded, <Widget>[
          _kv(
            "Date",
            selectedDate != null
                ? DateFormat('EEE, MMM d, yyyy').format(selectedDate!)
                : "—",
            bold: true,
          ),
          _kv("Time", selectedTime ?? "—", bold: true),
          _kv("Dentist", selectedDentist?.name ?? "—"),
          _kv("Specialty", selectedDentist?.specialty ?? "—"),
          _kv(
            "Alarm Reminder",
            _isAlarmEnabled ? _selectedAlarmLabel : "Disabled",
            vc: _isAlarmEnabled ? kGold : null,
          ),
        ]),
        _infoCard("Patient", Icons.badge_outlined, <Widget>[
          _kv("Name", _fullNameCtrl.text.trim()),
          _kv("Age", "${_ageCtrl.text.trim()} yrs"),
          _kv("Contact", _contactCtrl.text.trim()),
        ]),
        _buildPaymentCard(),
        if (_isAlarmEnabled) ...<Widget>[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: boxDec(c: cardBg, r: 18, b: kGold.withOpacity(0.3)),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeColor: kGold,
              title: Text(
                "Ring 5-Second Demo Alarm After Booking",
                style: tStyle(13, 8, c: ink),
              ),
              subtitle: Text(
                "Triggers the live alarm popup in 5s to demonstrate the reminder feature.",
                style: tStyle(11.5, 5, c: inkMuted),
              ),
              value: _runDemoAlarmOnSubmit,
              onChanged: (bool v) => setState(() => _runDemoAlarmOnSubmit = v),
            ),
          ),
        ],
        const SizedBox(height: 20),
        goldBtn(
          "Pay ${peso(dp)} & Submit Booking",
          _submitBooking,
          icon: Icons.lock_rounded,
          s: <BoxShadow>[
            BoxShadow(
              color: kGold.withOpacity(0.5),
              blurRadius: 25,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(Icons.lock_outline_rounded, size: 13, color: inkMuted),
            const SizedBox(width: 6),
            Text(
              "Your slot is reserved once the down payment is made",
              style: tStyle(11.5, 6, c: inkMuted),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPaymentCard() {
    final ClinicService? s = selectedService;
    final int total = s?.amount ?? 0, dp = s?.downPayment ?? 0;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: boxDec(
        c: cardBg,
        r: 22,
        b: kGold.withOpacity(0.45),
        s: profileShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _buildSectionHeader("Down Payment"),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: boxDec(
              c: innerSurface,
              r: 16,
              b: kGold.withOpacity(0.3),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 42,
                  height: 42,
                  decoration: boxDec(g: goldGradient, r: 12),
                  child: const Icon(
                    Icons.account_balance_wallet_outlined,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        "Due Now (${(kDownPaymentRate * 100).round()}%)",
                        style: tStyle(12.5, 7, c: inkMuted),
                      ),
                      Text(peso(dp), style: tStyle(24, 9, c: kGold)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          _kv("Service Total", peso(total)),
          _kv("Balance at Clinic", peso(total - dp)),
          const SizedBox(height: 8),
          Container(height: 1, color: bdr),
          const SizedBox(height: 14),
          _buildSectionHeader("Payment Method"),
          const SizedBox(height: 10),
          ...kPayMethods.map((PayMethod m) {
            final bool on = _method.id == m.id;
            return GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _method = m);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: boxDec(
                  c: innerSurface,
                  r: 16,
                  b: on ? kGold : bdr,
                  bw: on ? 2 : 1,
                ),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 42,
                      height: 42,
                      decoration: boxDec(
                        g: on ? goldGradient : null,
                        c: on ? null : cardBg,
                        r: 12,
                        b: on ? null : bdr,
                      ),
                      child: Icon(
                        m.icon,
                        color: on ? Colors.white : inkMuted,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            m.name,
                            style: tStyle(14, 8, c: on ? kGold : ink),
                          ),
                          Text(m.hint, style: tStyle(11.5, 5, c: inkMuted)),
                        ],
                      ),
                    ),
                    Icon(
                      on
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: on ? kGold : inkMuted,
                      size: 22,
                    ),
                  ],
                ),
              ),
            );
          }),
          Text(
            "Your down payment is deducted from your total bill. The remaining balance is paid at the clinic.",
            style: tStyle(11.5, 5, c: inkMuted, h: 1.5),
          ),
        ],
      ),
    );
  }

  // ── STEP 6 · DONE ───────────────────────────────────────────────────────
  Widget _step6Success() {
    final Map<String, dynamic>? r = _receipt;
    final ClinicService? s = selectedService;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Container(
              decoration: boxDec(c: cardBg, r: 28, b: bdr, s: profileShadow),
              child: Column(
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
                    decoration: BoxDecoration(
                      gradient: goldGradient,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(27),
                      ),
                    ),
                    child: Column(
                      children: <Widget>[
                        AnimatedBuilder(
                          animation: _pulseCtrl,
                          builder: (BuildContext c, Widget? w) =>
                              Transform.scale(
                                scale: 1 + (_pulseCtrl.value * 0.06),
                                child: Container(
                                  width: 76,
                                  height: 76,
                                  decoration: boxDec(
                                    c: Colors.white,
                                    shape: BoxShape.circle,
                                    s: <BoxShadow>[
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.12),
                                        blurRadius: 18,
                                        offset: const Offset(0, 6),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.check_rounded,
                                    color: kGold,
                                    size: 44,
                                  ),
                                ),
                              ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          "Booking Submitted!",
                          style: tStyle(22, 9, c: Colors.white),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _isAlarmEnabled
                              ? "Alarm Active ($_selectedAlarmLabel)"
                              : "Pending Dentist Approval",
                          style: tStyle(
                            12.5,
                            6,
                            c: Colors.white.withOpacity(0.9),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      children: <Widget>[
                        Text(
                          "Your down payment was received and your time slot is now reserved. Your appointment alarm reminder is set for $_selectedAlarmLabel.",
                          textAlign: TextAlign.center,
                          style: tStyle(13.5, 4, c: inkMuted, h: 1.5),
                        ),
                        if (selectedService != null &&
                            selectedDate != null &&
                            selectedTime != null &&
                            selectedDentist != null) ...<Widget>[
                          const SizedBox(height: 18),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: boxDec(
                              c: innerSurface,
                              r: 16,
                              b: kGold.withOpacity(0.3),
                            ),
                            child: Column(
                              children: <Widget>[
                                _kv(
                                  "Service",
                                  selectedService!.name,
                                  bold: true,
                                ),
                                _kv(
                                  "Date",
                                  DateFormat(
                                    'EEE, MMM d, yyyy',
                                  ).format(selectedDate!),
                                ),
                                _kv("Time", selectedTime!),
                                _kv("Dentist", selectedDentist!.name),
                              ],
                            ),
                          ),
                        ],
                        if (r != null && s != null) ...<Widget>[
                          const SizedBox(height: 18),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: _buildSectionHeader("Payment Receipt"),
                          ),
                          const SizedBox(height: 8),
                          _confirmRow(
                            Icons.confirmation_number_outlined,
                            "Reference",
                            r['ref'] as String,
                          ),
                          _confirmRow(
                            Icons.account_balance_wallet_outlined,
                            "Method",
                            r['method'] as String,
                          ),
                          _confirmRow(
                            Icons.check_circle_outline_rounded,
                            "Down Payment Paid",
                            peso(r['amount'] as int),
                            valColor: kGold,
                            highlight: true,
                          ),
                          _confirmRow(
                            Icons.storefront_outlined,
                            "Balance at Clinic",
                            peso(s.amount - (r['amount'] as int)),
                          ),
                          _confirmRow(
                            Icons.schedule_rounded,
                            "Paid On",
                            DateFormat(
                              'MMM d, yyyy • h:mm a',
                            ).format(r['paidAt'] as DateTime),
                          ),
                        ],
                        const SizedBox(height: 18),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: kGold,
                            side: const BorderSide(color: kGold),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () {
                            if (selectedDate == null ||
                                selectedTime == null ||
                                s == null ||
                                selectedDentist == null)
                              return;
                            _snack("Ringing appointment alarm in 3 seconds...");
                            Timer(const Duration(seconds: 3), () {
                              if (!mounted) return;
                              AppointmentAlarmCenter.scheduleAlarm(
                                context: context,
                                appointmentKey: 'manual_test_alarm',
                                serviceName: s.name,
                                dentistName: selectedDentist!.name,
                                appointmentDateTime: _combineDateAndTime(
                                  selectedDate!,
                                  selectedTime!,
                                ),
                                displayTime: selectedTime!,
                                leadMinutes: 0,
                                isDarkMode: dk,
                                triggerImmediateDemo: true,
                              );
                            });
                          },
                          icon: const Icon(Icons.notifications_active_rounded),
                          label: Text(
                            "Test Alarm Reminder Now",
                            style: tStyle(13, 8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            goldBtn("Book Another Appointment", () {
              HapticFeedback.lightImpact();
              _resetBooking();
            }),
            const SizedBox(height: 12),
            goldBtn(
              "Back to Home",
              () {
                HapticFeedback.lightImpact();
                _resetBooking();
                widget.onGoHome();
              },
              filled: false,
              fill: innerSurface,
              fg: ink,
              border: bdr,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) => Row(
    children: <Widget>[
      Container(
        width: 4,
        height: 18,
        decoration: boxDec(g: goldGradient, r: 2),
      ),
      const SizedBox(width: 8),
      Text(title, style: tStyle(14, 8, c: ink)),
    ],
  );

  Widget _confirmRow(
    IconData icon,
    String label,
    String val, {
    Color? valColor,
    bool highlight = false,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: <Widget>[
        Container(
          width: 40,
          height: 40,
          decoration: boxDec(
            c: highlight ? innerSurface : innerSurface.withOpacity(0.5),
            r: 12,
            b: highlight ? kGold.withOpacity(0.3) : null,
          ),
          child: Icon(icon, size: 18, color: highlight ? kGold : inkMuted),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            label,
            style: tStyle(13, highlight ? 7 : 6, c: highlight ? ink : inkMuted),
          ),
        ),
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: boxDec(
              c: valColor != null ? valColor.withOpacity(0.1) : innerSurface,
              r: 10,
            ),
            child: Text(
              val,
              textAlign: TextAlign.right,
              style: tStyle(13, 8, c: valColor ?? ink),
            ),
          ),
        ),
      ],
    ),
  );
}
