// ignore_for_file: unnecessary_underscores, deprecated_member_use
import 'dart:async';
//import 'dart:typed_data'; // ── ADDED FOR MEMORY IMAGE SUPPORT ──
import 'package:dentalclinicsystem/screen/dashboard/appointment_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../profile/profile_screen.dart';
import 'services_screen.dart';
import 'calendar_screen.dart';
import 'history_screen.dart';
import 'about_clinic_screen.dart';
import 'dentist_profile_screen.dart';
import 'service_details_screen.dart';
import 'staff_profile_screen.dart';
import '../auth/login_screen.dart';
// ── NEW IMPORT ADDED HERE ──
import '../screen/dashboard/appointment_service.dart';

// ── MAIN DASHBOARD SCREEN: Hosts the home feed, services, calendar, and profile sections. ──
import 'app_theme.dart';
import 'mock_data.dart';

class DashboardScreen extends StatefulWidget {
  final String patientName, firstName, lastName, contactNo;
  const DashboardScreen({
    super.key,
    required this.patientName,
    required this.firstName,
    required this.lastName,
    required this.contactNo,
  });
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with TickerProviderStateMixin {
  int _idx = 0;
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _scrollCtrl = ScrollController();

  final GlobalKey<ServicesScreenState> _servicesKey =
      GlobalKey<ServicesScreenState>();

  List<Map<String, dynamic>> appointments = [];
  bool isDark = false;
  bool _showFab = false;

  // Controls the search bar state in the App Bar
  bool _isSearchActive = false;

  // ── APP-WIDE PROFILE IMAGE STATE (FOOLPROOF MEMORY BYTES) ──
  Uint8List? _profileImageBytes;

  late AnimationController _heroAnim;
  late AnimationController _fabAnim;
  int _notifCount = 0;

  late PageController _bannerPageCtrl;
  int _currentBanner = 0;
  Timer? _carouselTimer;

  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  String _searchQuery = "";

  // ── DYNAMIC THEME GETTERS ──
  Color get bg => AppTheme.bg(isDark);
  Color get cardBg => AppTheme.cardBg(isDark);
  Color get surface => AppTheme.surface(isDark);
  Color get innerSurface => AppTheme.innerSurface(isDark);
  Color get txt => AppTheme.txt(isDark);
  Color get txtMuted => AppTheme.txtMuted(isDark);
  Color get bdr => AppTheme.bdr(isDark);
  LinearGradient get goldGradient => AppTheme.goldGradient;
  List<BoxShadow> get profileShadow => AppTheme.profileShadow(isDark);

  // ── INITIALIZATION AND DISPOSAL OF CONTROLLERS, FOCUS NODES, AND TIMERS ──
  @override
  void initState() {
    super.initState();

    // ── NEW: LISTEN FOR DENTIST APPROVALS ──
    AppointmentService.instance.addListener(_syncAppointments);
    _syncAppointments(); // Initial sync

    _heroAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();
    _fabAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _scrollCtrl.addListener(() {
      final show = _scrollCtrl.offset > 300;
      if (show != _showFab) {
        setState(() => _showFab = show);
        show ? _fabAnim.forward() : _fabAnim.reverse();
      }
    });

    _searchFocus.addListener(() {
      setState(() {});
    });

    _bannerPageCtrl = PageController(initialPage: 0);
    _carouselTimer = Timer.periodic(const Duration(seconds: 5), (Timer timer) {
      if (_bannerPageCtrl.hasClients && !_searchFocus.hasFocus) {
        int next = _currentBanner + 1;
        // Loops back to the first banner (index 0) after the third banner (index 2)
        if (next > 2) next = 0;
        _bannerPageCtrl.animateToPage(
          next,
          duration: const Duration(milliseconds: 800),
          curve: Curves.fastOutSlowIn,
        );
      }
    });
  }

  @override
  void dispose() {
    // ── NEW: REMOVE LISTENER ──
    AppointmentService.instance.removeListener(_syncAppointments);

    _heroAnim.dispose();
    _fabAnim.dispose();
    _scrollCtrl.dispose();
    _bannerPageCtrl.dispose();
    _carouselTimer?.cancel();
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  // ── NEW: SYNC SERVICE DATA TO LOCAL LIST ──
  void _syncAppointments() {
    final serviceAppts = AppointmentService.instance.getForPatient(
      widget.patientName,
    );
    for (var sa in serviceAppts) {
      final index = appointments.indexWhere((a) => a['id'] == sa['id']);
      if (index == -1) {
        appointments.add(Map<String, dynamic>.from(sa));
      } else {
        // Update the status instantly if the dentist approved/declined
        appointments[index]['status'] = sa['status'];
      }
    }
    if (mounted) setState(() {});
  }

  // ── APPOINTMENT HANDLER: Adds a new booking to the state. ──
  void _addAppt(Map<String, dynamic> a) {
    setState(() => appointments.add(a));
    HapticFeedback.mediumImpact();
  }

  // ── GREETING HELPERS: Dynamic text based on current time. ──
  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String _getSubText() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Ready to shine today?';
    if (hour < 17) return 'Hope your day is going well.';
    return 'Time to wind down.';
  }

  // ── MAIN BUILD METHOD ──
  @override
  Widget build(BuildContext context) {
    return Theme(
      data: ThemeData(brightness: isDark ? Brightness.dark : Brightness.light),
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: bg,
        extendBodyBehindAppBar: true,
        appBar: _appBar(),
        endDrawer: _drawer(),
        body: IndexedStack(
          index: _idx,
          children: [
            _home(),
            ServicesScreen(
              key: _servicesKey,
              appointments: appointments,
              onBookAppointment: (a) => _addAppt(a),
              onGoHome: () => setState(() => _idx = 0),
              patientName: widget.patientName,
              firstName: widget.firstName,
              lastName: widget.lastName,
              contactNo: widget.contactNo,
              isDarkMode: isDark,
            ),
            CalendarScreen(
              appointments: appointments,
              patientName: widget.patientName,
              firstName: widget.firstName,
              lastName: widget.lastName,
              onReschedule: (_, __, ___) => setState(() {}),
            ),
            ProfileScreen(
              patientName: widget.patientName,
              firstName: widget.firstName,
              lastName: widget.lastName,
              contactNo: widget.contactNo,
              profileImageBytes: _profileImageBytes, // Passes memory image down
              onImageChanged: (imageBytes) {
                // Instantly updates the dashboard when photo is picked
                setState(() {
                  _profileImageBytes = imageBytes;
                });
              },
              onThemeChanged: (val) {
                setState(() {
                  isDark = val;
                });
              },
            ),
          ],
        ),
        bottomNavigationBar: _bottomNav(),
      ),
    );
  }

  // ── APP BAR: Top navigation header with profile, search toggle, and notifications. ──
  PreferredSizeWidget _appBar() => PreferredSize(
    preferredSize: const Size.fromHeight(70),
    child: SafeArea(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: Container(
          key: ValueKey<bool>(_isSearchActive),
          height: 70,
          color: bg.withOpacity(0.97),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: (_isSearchActive && _idx == 0)
              ? _buildActiveSearchBar()
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _avatar(
                      '${widget.firstName.isNotEmpty ? widget.firstName[0] : ''}${widget.lastName.isNotEmpty ? widget.lastName[0] : ''}',
                      24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Smile Dental Clinic',
                            style: GoogleFonts.dmSans(
                              color: txtMuted,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            widget.firstName,
                            style: GoogleFonts.dmSans(
                              color: txt,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Search button ONLY displays on the Home feed (idx 0)
                    if (_idx == 0) ...[
                      _iconBtn(Icons.search_rounded, () {
                        setState(() {
                          _isSearchActive = true;
                        });
                        _searchFocus.requestFocus();
                      }),
                      const SizedBox(width: 8),
                    ],
                    _notifButton(),
                    const SizedBox(width: 8),
                    _iconBtn(
                      Icons.menu_rounded,
                      () => _scaffoldKey.currentState?.openEndDrawer(),
                    ),
                  ],
                ),
        ),
      ),
    ),
  );

  // ── AVATAR: Dynamically renders the Memory Image or Initials ──
  Widget _avatar(String initials, double r) => Container(
    width: r * 2,
    height: r * 2,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: innerSurface,
      border: Border.all(color: AppTheme.goldMid.withOpacity(0.4), width: 2),
      boxShadow: [
        BoxShadow(
          color: AppTheme.goldDeep.withOpacity(0.22),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: ClipOval(
      child: _profileImageBytes != null
          ? Image.memory(
              _profileImageBytes!,
              fit: BoxFit.cover,
              width: r * 2,
              height: r * 2,
            )
          : Container(
              decoration: BoxDecoration(gradient: goldGradient),
              child: Center(
                child: Text(
                  initials,
                  style: GoogleFonts.dmSans(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: r * 0.65,
                  ),
                ),
              ),
            ),
    ),
  );

  // ── ICON BUTTON: Reusable square button for app bar actions. ──
  Widget _iconBtn(IconData icon, VoidCallback onTap) => GestureDetector(
    onTap: () {
      HapticFeedback.lightImpact();
      onTap();
    },
    child: Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: bdr),
      ),
      child: Icon(icon, color: AppTheme.goldPrimary, size: 20),
    ),
  );

  // ── NOTIFICATION BUTTON: Bell icon with dynamic unread count badge. ──
  Widget _notifButton() => Stack(
    children: [
      _iconBtn(Icons.notifications_outlined, _showNotifs),
      if (_notifCount > 0)
        Positioned(
          right: 6,
          top: 6,
          child: Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: Colors.redAccent.shade200,
              shape: BoxShape.circle,
              border: Border.all(color: bg, width: 1.5),
            ),
            child: Center(
              child: Text(
                '$_notifCount',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 8,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
    ],
  );

  // ── HOME FEED ──
  Widget _home() => RefreshIndicator(
    onRefresh: () async {
      await Future.delayed(const Duration(milliseconds: 600));
      setState(() {});
    },
    color: AppTheme.goldPrimary,
    child: SingleChildScrollView(
      controller: _scrollCtrl,
      padding: const EdgeInsets.only(top: 86, bottom: 110),
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      child: FadeTransition(
        opacity: CurvedAnimation(parent: _heroAnim, curve: Curves.easeOut),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_searchQuery.isNotEmpty)
              _searchResults()
            else ...[
              const SizedBox(height: 16),
              _heroCarousel(),
              const SizedBox(height: 22),
              _statsRow(),
              const SizedBox(height: 26),
              _upcomingSection(),
              const SizedBox(height: 28),
              _servicesSection(),
              const SizedBox(height: 28),
              _specialistsSection(),
              const SizedBox(height: 28),
              _staffSection(),
              const SizedBox(height: 28),
              _tipsSection(),
            ],
          ],
        ),
      ),
    ),
  );

  // ── SEARCH BAR ──
  Widget _buildActiveSearchBar() {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 46,
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _searchFocus.hasFocus ? AppTheme.goldPrimary : bdr,
                width: _searchFocus.hasFocus ? 1.5 : 1,
              ),
              boxShadow: profileShadow,
            ),
            child: TextField(
              controller: _searchCtrl,
              focusNode: _searchFocus,
              onChanged: (val) =>
                  setState(() => _searchQuery = val.toLowerCase()),
              style: GoogleFonts.dmSans(
                color: txt,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
              decoration: InputDecoration(
                hintText: 'Search services, dentists, staff...',
                hintStyle: GoogleFonts.dmSans(color: txtMuted, fontSize: 14),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AppTheme.goldPrimary,
                  size: 20,
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        _iconBtn(Icons.close_rounded, () {
          setState(() {
            _isSearchActive = false;
            _searchQuery = "";
            _searchCtrl.clear();
            _searchFocus.unfocus();
          });
        }),
      ],
    );
  }

  // ── SEARCH RESULTS SECTION ──
  Widget _searchResults() {
    final filteredServices = MockData.services.where((s) {
      return s['n'].toString().toLowerCase().contains(_searchQuery) ||
          s['desc'].toString().toLowerCase().contains(_searchQuery);
    }).toList();

    final filteredDentists = MockData.dentists.where((d) {
      return d['name']!.toLowerCase().contains(_searchQuery) ||
          d['spec']!.toLowerCase().contains(_searchQuery);
    }).toList();

    final filteredStaff = MockData.staff.where((s) {
      return s['name']!.toLowerCase().contains(_searchQuery) ||
          s['role']!.toLowerCase().contains(_searchQuery);
    }).toList();

    if (filteredServices.isEmpty &&
        filteredDentists.isEmpty &&
        filteredStaff.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(40),
        child: Center(
          child: Column(
            children: [
              Icon(
                Icons.search_off_rounded,
                size: 48,
                color: txtMuted.withOpacity(0.5),
              ),
              const SizedBox(height: 16),
              Text(
                'No results found for "$_searchQuery"',
                style: GoogleFonts.dmSans(color: txtMuted, fontSize: 15),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 10),
          if (filteredServices.isNotEmpty) ...[
            _secTitle('Services'),
            const SizedBox(height: 12),
            ...filteredServices.map(
              (s) => _searchResultItem(
                title: s['n'] as String,
                subtitle: s['dur'] as String,
                icon: Icons.medical_services_outlined,
                onTap: () async {
                  _searchFocus.unfocus();
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          ServiceDetailsScreen(service: s, isDarkMode: isDark),
                    ),
                  );
                  if (result != null && result is String) {
                    _servicesKey.currentState?.setInitialService(result);
                    setState(() {
                      _searchQuery = "";
                      _searchCtrl.clear();
                      _isSearchActive = false;
                      _idx = 1;
                    });
                  }
                },
              ),
            ),
            const SizedBox(height: 20),
          ],
          if (filteredDentists.isNotEmpty) ...[
            _secTitle('Specialists'),
            const SizedBox(height: 12),
            ...filteredDentists.map(
              (d) => _searchResultItem(
                title: d['name']!,
                subtitle: d['spec']!,
                icon: Icons.person_rounded,
                onTap: () {
                  _searchFocus.unfocus();
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          DentistProfileScreen(dentist: d, isDarkMode: isDark),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
          ],
          if (filteredStaff.isNotEmpty) ...[
            _secTitle('Care Team'),
            const SizedBox(height: 12),
            ...filteredStaff.map(
              (s) => _searchResultItem(
                title: s['name']!,
                subtitle: s['role']!,
                icon: Icons.badge_rounded,
                onTap: () {
                  _searchFocus.unfocus();
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          StaffProfileScreen(staff: s, isDarkMode: isDark),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
          ],
        ],
      ),
    );
  }

  Widget _searchResultItem({
    required String title,
    required String subtitle,
    required IconData icon,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap != null
          ? () {
              HapticFeedback.lightImpact();
              onTap();
            }
          : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: bdr),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.goldPrimary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppTheme.goldPrimary, size: 18),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.dmSans(
                      color: txt,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.dmSans(
                      color: txtMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            if (onTap != null)
              const Icon(
                Icons.chevron_right_rounded,
                color: AppTheme.goldPrimary,
                size: 20,
              ),
          ],
        ),
      ),
    );
  }

  // ── HERO CAROUSEL WITH AUTO-SLIDE AND INDICATORS ──
  Widget _heroCarousel() {
    return Column(
      children: [
        SizedBox(
          height: 240,
          child: PageView.builder(
            controller: _bannerPageCtrl,
            physics: const BouncingScrollPhysics(),
            onPageChanged: (idx) => setState(() => _currentBanner = idx),
            itemCount: 3, // Enforced ONLY 3 banners
            itemBuilder: (context, index) => _buildBannerCard(index),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(3, (index) {
            final active = _currentBanner == index;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: active ? 26 : 8,
              height: 8,
              decoration: BoxDecoration(
                gradient: active ? goldGradient : null,
                color: active
                    ? null
                    : (isDark ? Colors.white24 : Colors.grey.shade300),
                borderRadius: BorderRadius.circular(4),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildBannerCard(int index) {
    String title = "";
    String sub = "";
    String btnTxt = "";
    String targetServiceId = "";
    String imagePath = 'assets/Dr_krischelle.png';
    String tag = "";

    // Exactly 3 Banners as requested
    if (index == 0) {
      title = '${_getGreeting()},\n${widget.firstName}!';
      sub = _getSubText();
      btnTxt = 'Book Appointment';
      imagePath = 'assets/Dr_krischelle.png';
      tag = 'WELCOME';
    } else if (index == 1) {
      title = 'Achieve\nPerfect Alignment';
      sub = 'Explore our modern braces options for a confident look.';
      btnTxt = 'Learn More';
      targetServiceId = 'braces';
      imagePath = 'assets/smile2.png';
      tag = 'FEATURED';
    } else {
      title = 'Time for your\nCheckup?';
      sub = 'Prevent cavities before they start. Schedule a cleaning today.';
      btnTxt = 'Schedule Now';
      targetServiceId = 'cleaning';
      imagePath = 'assets/smile3.png';
      tag = 'CHECK-UP';
    }

    final double w = MediaQuery.of(context).size.width;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        gradient: goldGradient,
        borderRadius: BorderRadius.circular(30),
        boxShadow: profileShadow,
      ),
      clipBehavior: Clip.hardEdge,
      child: Stack(
        children: [
          // soft decorative circles
          Positioned(
            right: -50,
            top: -50,
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.10),
              ),
            ),
          ),
          Positioned(
            left: -40,
            bottom: -60,
            child: Container(
              width: 170,
              height: 170,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.08),
              ),
            ),
          ),
          // framed picture on the right
          Positioned(
            right: 16,
            top: 16,
            bottom: 16,
            width: w * 0.36,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: Colors.white.withOpacity(0.85),
                  width: 3,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.15),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(21),
                child: Image.asset(
                  imagePath,
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                  errorBuilder: (context, error, stackTrace) => Container(
                    color: Colors.white24,
                    child: const Center(
                      child: Icon(Icons.broken_image, color: Colors.white54),
                    ),
                  ),
                ),
              ),
            ),
          ),
          // text + button on the left
          Positioned(
            left: 22,
            top: 0,
            bottom: 0,
            width: w * 0.48,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.22),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    tag,
                    style: GoogleFonts.dmSans(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  title,
                  style: GoogleFonts.dmSans(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  sub,
                  style: GoogleFonts.dmSans(
                    color: Colors.white.withOpacity(0.88),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    height: 1.3,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 14),
                GestureDetector(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    if (index == 0) {
                      // Banner 1: Opens Booking Wizard
                      setState(() => _idx = 1);
                    } else {
                      // Banners 2 & 3: Navigate directly to the detailed Service Page
                      final serviceData = MockData.services.firstWhere(
                        (s) => s['id'] == targetServiceId,
                        orElse: () => MockData.services.first,
                      );
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ServiceDetailsScreen(
                            service: serviceData,
                            isDarkMode: isDark,
                          ),
                        ),
                      ).then((result) {
                        if (result != null && result is String) {
                          _servicesKey.currentState?.setInitialService(result);
                          setState(() => _idx = 1);
                        }
                      });
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.goldDeep.withOpacity(0.25),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            btnTxt,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.dmSans(
                              color: AppTheme.textDark,
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          size: 14,
                          color: AppTheme.goldPrimary,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── STATS ROW SHOWING PENDING, UPCOMING, AND COMPLETED APPOINTMENTS ──
  Widget _statsRow() {
    final pending = appointments.where((a) => a['status'] == 'pending').length;
    final upcoming = appointments
        .where((a) => a['status'] == 'upcoming')
        .length;
    final completed = appointments
        .where((a) => a['status'] == 'completed')
        .length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          _statCard(
            '$pending',
            'Pending',
            Icons.schedule_rounded,
            isDark ? const Color(0xFFF59E0B) : const Color(0xFFD97706),
          ),
          const SizedBox(width: 8),
          _statCard(
            '$upcoming',
            'Upcoming',
            Icons.hourglass_top_rounded,
            AppTheme.goldPrimary,
          ),
          const SizedBox(width: 8),
          _statCard(
            '$completed',
            'Completed',
            Icons.check_circle_rounded,
            isDark ? const Color(0xFF10B981) : const Color(0xFF059669),
          ),
        ],
      ),
    );
  }

  // ── STATUS CARD USED IN STATS ROW FOR PENDING, UPCOMING, AND COMPLETED APPOINTMENTS ──
  Widget _statCard(String val, String label, IconData icon, Color color) =>
      Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: bdr),
            boxShadow: profileShadow,
          ),
          child: Column(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 12),
              ),
              const SizedBox(height: 6),
              Text(
                val,
                style: GoogleFonts.dmSans(
                  color: txt,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                label,
                style: GoogleFonts.dmSans(
                  color: txtMuted,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      );

  // ── NEXT VISIT SECTION (PENDING AND UPCOMING APPOINTMENTS) ──
  Widget _upcomingSection() {
    final upcomingAndPending = appointments
        .where((a) => a['status'] == 'upcoming' || a['status'] == 'pending')
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _secTitle('Next Visit'),
              if (upcomingAndPending.isNotEmpty)
                GestureDetector(
                  onTap: () => setState(() => _idx = 2),
                  child: Text(
                    'See All',
                    style: GoogleFonts.dmSans(
                      color: AppTheme.goldPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (upcomingAndPending.isEmpty)
          _emptyAppt()
        else
          SizedBox(
            height: 230,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(left: 20, right: 4),
              itemCount: upcomingAndPending.length,
              itemBuilder: (context, index) {
                return Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: SizedBox(
                    width: MediaQuery.of(context).size.width * 0.85,
                    child: _apptCard(
                      upcomingAndPending[index],
                      isCardInList: true,
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  // ── PENDING AND UPCOMING APPOINTMENT CARD ──
  Widget _apptCard(Map<String, dynamic> a, {bool isCardInList = false}) {
    final DateTime? date = a['date'] as DateTime?;
    final String dateStr = date != null
        ? DateFormat('EEEE, MMMM d, yyyy').format(date)
        : 'TBD';
    String timeStr = a['time'] ?? 'TBD';
    String status = a['status'] ?? 'pending';
    bool isPending = status == 'pending';
    String duration = a['duration'] ?? '—';

    return Container(
      margin: isCardInList
          ? EdgeInsets.zero
          : const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: bdr),
        boxShadow: profileShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: isPending
                      ? Colors.orange.shade100.withOpacity(isDark ? 0.1 : 0.4)
                      : Colors.green.shade100.withOpacity(isDark ? 0.1 : 0.4),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isPending
                        ? Colors.orange.shade300
                        : Colors.green.shade300,
                  ),
                ),
                child: Text(
                  isPending ? 'Pending Approval' : 'Confirmed',
                  style: GoogleFonts.dmSans(
                    color: isPending
                        ? (isDark
                              ? Colors.orange.shade300
                              : Colors.orange.shade800)
                        : (isDark
                              ? Colors.green.shade300
                              : Colors.green.shade800),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: innerSurface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppTheme.goldPrimary.withOpacity(0.3),
                  ),
                ),
                child: Text(
                  a['price'] ?? '—',
                  style: GoogleFonts.dmSans(
                    color: AppTheme.goldPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: innerSurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppTheme.goldPrimary.withOpacity(0.2),
                  ),
                ),
                child: const Icon(
                  Icons.medical_services_rounded,
                  color: AppTheme.goldPrimary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      a['service'] ?? 'Appointment',
                      style: GoogleFonts.dmSans(
                        color: txt,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      a['doctor'] ?? 'Dentist',
                      style: GoogleFonts.dmSans(
                        color: txtMuted,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(height: 1, color: bdr),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.goldPrimary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.calendar_today_rounded,
                  size: 16,
                  color: AppTheme.goldPrimary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Date & Time",
                      style: GoogleFonts.dmSans(
                        color: txtMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "$dateStr • $timeStr",
                      style: GoogleFonts.dmSans(
                        color: txt,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: innerSurface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: bdr),
                ),
                child: Row(
                  children: [
                    Icon(Icons.timer_outlined, size: 14, color: txtMuted),
                    const SizedBox(width: 4),
                    Text(
                      duration,
                      style: GoogleFonts.dmSans(
                        color: txtMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── NEXT VISIT CARD FOR WHEN THERE ARE NO UPCOMING APPOINTMENTS ──
  Widget _emptyAppt() => Center(
    child: Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: bdr),
        boxShadow: profileShadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.event_busy_rounded,
            size: 48,
            color: txtMuted.withOpacity(0.4),
          ),
          const SizedBox(height: 14),
          Text(
            'No upcoming visits',
            style: GoogleFonts.dmSans(
              color: txtMuted,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Schedule your next appointment today',
            style: GoogleFonts.dmSans(
              color: txtMuted,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    ),
  );

  // ── SERVICES SECTION ──
  Widget _servicesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _secTitle('Our Services'),
              GestureDetector(
                onTap: () => setState(() => _idx = 1),
                child: Text(
                  'See All',
                  style: GoogleFonts.dmSans(
                    color: AppTheme.goldPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            'Swipe and tap a service to learn more',
            style: GoogleFonts.dmSans(
              color: txtMuted,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 380,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.only(left: 20, right: 4),
            itemCount: MockData.services.length,
            itemBuilder: (context, index) =>
                _serviceFullCard(MockData.services[index]),
          ),
        ),
      ],
    );
  }

  // ── Colors sampled from the featured banner (cyan → mint) ──
  static const Color _svcCyan = Color(0xFF1AB5CB);
  static const Color _svcMint = Color(0xFF6FDDBF);
  static const Color _svcTeal = Color(0xFF12A9BE); // text / icons / borders
  static const LinearGradient _svcGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [_svcCyan, _svcMint],
  );

  // ── SERVICES SECTION ──

  // ── SERVICES SECTION ──

  // ── SERVICE CARD: Square card, bordered image with floating chips. ──
  Widget _serviceFullCard(Map<String, dynamic> s) {
    return GestureDetector(
      onTap: () async {
        HapticFeedback.lightImpact();
        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                ServiceDetailsScreen(service: s, isDarkMode: isDark),
          ),
        );
        if (result != null && result is String) {
          _servicesKey.currentState?.setInitialService(result);
          setState(() => _idx = 1);
        }
      },
      child: Container(
        width: 280,
        height: 280, // square
        margin: const EdgeInsets.only(right: 16),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: bdr),
          boxShadow: profileShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Image with gradient border (same ring as the specialists) ──
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  gradient: _svcGradient,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: _svcTeal.withOpacity(0.3),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(19),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          s['img'] as String,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                                color: innerSurface,
                                child: Icon(
                                  Icons.image_not_supported_rounded,
                                  color: txtMuted.withOpacity(0.5),
                                  size: 36,
                                ),
                              ),
                        ),
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.black.withOpacity(0.12),
                                  Colors.transparent,
                                  Colors.black.withOpacity(0.40),
                                ],
                                stops: const [0, 0.5, 1],
                              ),
                            ),
                          ),
                        ),
                        // price chip
                        Positioned(
                          top: 8,
                          left: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              gradient: _svcGradient,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: _svcTeal.withOpacity(0.4),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Text(
                              s['p'] as String,
                              style: GoogleFonts.dmSans(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                        // duration chip
                        Positioned(
                          bottom: 8,
                          left: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.45),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.2),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.access_time_rounded,
                                  size: 12,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  s['dur'] as String,
                                  style: GoogleFonts.dmSans(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // ── Details ──
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 10, 4, 2),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s['n'] as String,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.dmSans(
                      color: txt,
                      fontWeight: FontWeight.w900,
                      fontSize: 17,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    s['desc'] as String,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.dmSans(
                      color: txtMuted,
                      fontSize: 12,
                      height: 1.45,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Learn More',
                        style: GoogleFonts.dmSans(
                          color: _svcTeal,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          gradient: _svcGradient,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: _svcTeal.withOpacity(0.35),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.arrow_forward_rounded,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── MEET OUR SPECIALISTS SECTION ──
  Widget _specialistsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _secTitle('Meet Our Specialists'),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 270,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.only(left: 20, right: 4),
            // The length automatically checks mock_data.dart, including Dr. Ericka!
            itemCount: MockData.dentists.length,
            itemBuilder: (context, index) =>
                _specialistCard(MockData.dentists[index]),
          ),
        ),
      ],
    );
  }

  // NOTE: uses _svcCyan, _svcMint, _svcTeal and _svcGradient, which are
  // already defined in services_section.dart (same State class).

  // ── MEET OUR SPECIALISTS SECTION ──

  // ── SPECIALIST CARD: Round portrait with gradient ring. ──
  Widget _specialistCard(Map<String, String> d) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                DentistProfileScreen(dentist: d, isDarkMode: isDark),
          ),
        );
      },
      child: Container(
        width: 156,
        margin: const EdgeInsets.only(right: 16),
        padding: const EdgeInsets.fromLTRB(14, 18, 14, 14),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(80),
          border: Border.all(color: bdr),
          boxShadow: profileShadow,
        ),
        child: Column(
          children: [
            // ── Round portrait with gradient ring ──
            Container(
              width: 112,
              height: 112,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: _svcGradient,
                boxShadow: [
                  BoxShadow(
                    color: _svcTeal.withOpacity(0.35),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: cardBg,
                ),
                child: ClipOval(
                  child: DecoratedBox(
                    decoration: const BoxDecoration(gradient: _svcGradient),
                    child: Image.asset(
                      d['img']!,
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.person_rounded,
                        color: Colors.white70,
                        size: 44,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              d['name']!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: GoogleFonts.dmSans(
                color: txt,
                fontWeight: FontWeight.w900,
                fontSize: 15,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: _svcTeal.withOpacity(0.12),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _svcTeal.withOpacity(0.25)),
              ),
              child: Text(
                d['spec']!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.dmSans(
                  color: _svcTeal,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const Spacer(),
            // round arrow button
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: _svcGradient,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: _svcTeal.withOpacity(0.35),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(
                Icons.arrow_forward_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── STAFF SECTION: Horizontal list of clinic support team. ──
  Widget _staffSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _secTitle('Meet Our Care Team'),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 270,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.only(left: 20, right: 4),
            itemCount: MockData.staff.length,
            itemBuilder: (context, index) => _staffCard(MockData.staff[index]),
          ),
        ),
      ],
    );
  }

  // NOTE: uses _svcCyan, _svcMint, _svcTeal and _svcGradient from
  // services_section.dart (same State class).

  // ── STAFF CARD: Round portrait with gradient ring (matches specialists). ──
  // Use a list height of about 270 for the row that holds these cards.
  Widget _staffCard(Map<String, String> s) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => StaffProfileScreen(staff: s, isDarkMode: isDark),
          ),
        );
      },
      child: Container(
        width: 156,
        margin: const EdgeInsets.only(right: 16),
        padding: const EdgeInsets.fromLTRB(14, 18, 14, 14),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(80),
          border: Border.all(color: bdr),
          boxShadow: profileShadow,
        ),
        child: Column(
          children: [
            // Round portrait with gradient ring
            Container(
              width: 112,
              height: 112,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: _svcGradient,
                boxShadow: [
                  BoxShadow(
                    color: _svcTeal.withOpacity(0.35),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: cardBg,
                ),
                child: ClipOval(
                  child: DecoratedBox(
                    decoration: const BoxDecoration(gradient: _svcGradient),
                    child: Image.asset(
                      s['img']!,
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.person_rounded,
                        color: Colors.white70,
                        size: 44,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              s['name']!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: GoogleFonts.dmSans(
                color: txt,
                fontWeight: FontWeight.w900,
                fontSize: 14,
                height: 1.2,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: _svcTeal.withOpacity(0.12),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _svcTeal.withOpacity(0.25)),
              ),
              child: Text(
                s['role']!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.dmSans(
                  color: _svcTeal,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const Spacer(),
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: _svcGradient,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: _svcTeal.withOpacity(0.35),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(
                Icons.arrow_forward_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── DENTAL TIPS SECTION: Illustrated header on every card. ──
  Widget _tipsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 4,
                height: 38,
                decoration: BoxDecoration(
                  gradient: _svcGradient,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _secTitle('Dental Tips'),
                    const SizedBox(height: 2),
                    Text(
                      'Small habits for a healthier smile',
                      style: GoogleFonts.dmSans(
                        color: txtMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        SizedBox(
          height: 310,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.only(left: 20, right: 4, bottom: 12),
            itemCount: MockData.tips.length,
            itemBuilder: (context, index) =>
                _tipCard(MockData.tips[index], index),
          ),
        ),
      ],
    );
  }

  // ── TIP CARD: Gradient banner (optional photo), icon badge, full text. ──
  Widget _tipCard(Map<String, dynamic> tip, int index) {
    // Optional: add an 'img' asset path to a tip in mock_data.dart and it
    // shows as the banner picture. Without one, a decorative banner is used.
    final String? imgPath = tip['img'] as String?;

    return Container(
      width: 290,
      margin: const EdgeInsets.only(right: 16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: bdr),
        boxShadow: profileShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(27),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Banner ──
            SizedBox(
              height: 110,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const DecoratedBox(
                    decoration: BoxDecoration(gradient: _svcGradient),
                  ),
                  if (imgPath != null)
                    Image.asset(
                      imgPath,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          const SizedBox.shrink(),
                    ),
                  if (imgPath != null)
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withOpacity(0.05),
                            Colors.black.withOpacity(0.35),
                          ],
                        ),
                      ),
                    ),
                  // decorative circles
                  Positioned(
                    top: -34,
                    right: -22,
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.16),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: -40,
                    left: -20,
                    child: Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.10),
                      ),
                    ),
                  ),
                  // big faded icon watermark
                  if (imgPath == null)
                    Positioned(
                      right: 18,
                      bottom: -10,
                      child: Icon(
                        tip['i'] as IconData,
                        size: 92,
                        color: Colors.white.withOpacity(0.28),
                      ),
                    ),
                  // glass icon badge
                  Positioned(
                    left: 20,
                    top: 20,
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.28),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withOpacity(0.5),
                          width: 1.5,
                        ),
                      ),
                      child: Icon(
                        tip['i'] as IconData,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                  ),
                  // tip number chip
                  Positioned(
                    right: 16,
                    top: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.28),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.2),
                        ),
                      ),
                      child: Text(
                        'TIP ${(index + 1).toString().padLeft(2, '0')}',
                        style: GoogleFonts.dmSans(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Text ──
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tip['t'] as String,
                      style: GoogleFonts.dmSans(
                        color: txt,
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                        height: 1.2,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: 36,
                      height: 3,
                      decoration: BoxDecoration(
                        gradient: _svcGradient,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(height: 10),
                    // full description, scrolls if it is long
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: Text(
                          tip['d'] as String,
                          style: GoogleFonts.dmSans(
                            color: txt.withOpacity(0.85),
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            height: 1.6,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── NOTIFICATIONS PANEL ──
  void _showNotifs() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: bdr,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Notifications',
                  style: GoogleFonts.dmSans(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: txt,
                  ),
                ),
                if (_notifCount > 0)
                  TextButton(
                    onPressed: () {
                      setState(() => _notifCount = 0);
                      Navigator.pop(context);
                    },
                    child: Text(
                      'Clear All',
                      style: GoogleFonts.dmSans(
                        color: AppTheme.goldPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            _notifCount == 0
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.notifications_off_rounded,
                            size: 48,
                            color: txtMuted.withOpacity(0.3),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No notifications yet',
                            style: GoogleFonts.dmSans(
                              color: txtMuted,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : Column(
                    children: [
                      _notifItem(
                        '🎉',
                        'Welcome to Smile Art!',
                        'Start your journey to a perfect smile.',
                        '2m ago',
                      ),
                      _notifItem(
                        '📅',
                        'Appointment Reminder',
                        'Your next checkup is in 3 days.',
                        '1h ago',
                      ),
                      _notifItem(
                        '💡',
                        'Dental Tip',
                        'Brush twice daily for 2 minutes.',
                        '5h ago',
                      ),
                    ],
                  ),
          ],
        ),
      ),
    );
  }

  // ── NOTIFICATION ITEM: Individual notification row. ──
  Widget _notifItem(String emoji, String title, String desc, String time) =>
      Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: bdr),
        ),
        child: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.dmSans(
                      color: txt,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    desc,
                    style: GoogleFonts.dmSans(
                      color: txtMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              time,
              style: GoogleFonts.dmSans(color: txtMuted, fontSize: 11),
            ),
          ],
        ),
      );

  // ── BOTTOM NAVIGATION BAR ──
  Widget _bottomNav() {
    final items = [
      [Icons.home_rounded, Icons.home_outlined, 'Home'],
      [Icons.medical_services_rounded, Icons.medical_services_outlined, 'Book'],
      [Icons.calendar_month_rounded, Icons.calendar_month_outlined, 'Calendar'],
      [Icons.person_rounded, Icons.person_outline_rounded, 'Profile'],
    ];
    return SafeArea(
      child: Container(
        height: 70,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: bdr),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 20,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: List.generate(items.length, (i) {
            final sel = _idx == i;
            return GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  _idx = i;
                  _isSearchActive = false; // Hide search if tab is changed
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: sel
                      ? AppTheme.goldPrimary.withOpacity(0.12)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      sel ? items[i][0] as IconData : items[i][1] as IconData,
                      color: sel ? AppTheme.goldPrimary : txtMuted,
                      size: 22,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      items[i][2] as String,
                      style: GoogleFonts.dmSans(
                        color: sel ? AppTheme.goldPrimary : txtMuted,
                        fontSize: 11,
                        fontWeight: sel ? FontWeight.w800 : FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  // ── LOGOUT CONFIRMATION DIALOG ──
  void _showLogoutConfirmation() {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: bdr),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: Colors.redAccent.shade100.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.logout_rounded,
                  color: Colors.redAccent.shade200,
                  size: 28,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                "Logout?",
                style: GoogleFonts.dmSans(
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                  color: txt,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "Are you sure you want to Log out?",
                textAlign: TextAlign.center,
                style: GoogleFonts.dmSans(
                  fontSize: 13,
                  color: txtMuted,
                  fontWeight: FontWeight.w500,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        height: 46,
                        decoration: BoxDecoration(
                          color: innerSurface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: bdr),
                        ),
                        child: Center(
                          child: Text(
                            "Cancel",
                            style: GoogleFonts.dmSans(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: txt,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        HapticFeedback.mediumImpact();

                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const LoginScreen(),
                          ),
                          (Route<dynamic> route) => false,
                        );
                      },
                      child: Container(
                        height: 46,
                        decoration: BoxDecoration(
                          color: Colors.redAccent.shade200,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Text(
                            "Log out",
                            style: GoogleFonts.dmSans(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: Colors.white,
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
        ),
      ),
    );
  }

  // ── DRAWER ──
  Widget _drawer() => Drawer(
    backgroundColor: cardBg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.horizontal(left: Radius.circular(28)),
    ),
    child: Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(24, 60, 24, 28),
          decoration: BoxDecoration(gradient: goldGradient),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _avatar(
                '${widget.firstName.isNotEmpty ? widget.firstName[0] : ''}${widget.lastName.isNotEmpty ? widget.lastName[0] : ''}',
                28,
              ),
              const SizedBox(height: 14),
              Text(
                '${widget.firstName} ${widget.lastName}',
                style: GoogleFonts.dmSans(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                widget.contactNo,
                style: GoogleFonts.dmSans(
                  color: Colors.white.withOpacity(0.85),
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _drawerItem(
          Icons.info_outline_rounded,
          'About Clinic',
          () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AboutClinicScreen(isDarkMode: isDark),
            ),
          ),
        ),
        _drawerItem(
          Icons.history_rounded,
          'Visit History',
          () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => HistoryScreen(
                appointments: appointments,
                patientName: widget.patientName,
                firstName: widget.firstName,
                isDarkMode: isDark,
                lastName: widget.lastName,
              ),
            ),
          ),
        ),
        const Spacer(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          child: GestureDetector(
            onTap: _showLogoutConfirmation,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: Colors.redAccent.shade100.withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.redAccent.withOpacity(0.2)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.logout_rounded,
                    color: Colors.redAccent.shade200,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Logout',
                    style: GoogleFonts.dmSans(
                      color: Colors.redAccent.shade200,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );

  // ── DRAWER ITEM ──
  Widget _drawerItem(IconData icon, String title, VoidCallback onTap) =>
      ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: innerSurface,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: AppTheme.goldPrimary, size: 18),
        ),
        title: Text(
          title,
          style: GoogleFonts.dmSans(
            color: txt,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
        trailing: Icon(Icons.chevron_right_rounded, color: txtMuted, size: 18),
        onTap: () {
          Navigator.pop(context);
          onTap();
        },
      );

  // ── SECTION TITLE ──
  Widget _secTitle(String t) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 4,
        height: 18,
        decoration: BoxDecoration(
          gradient: goldGradient,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      const SizedBox(width: 8),
      Text(
        t,
        style: GoogleFonts.dmSans(
          color: txt,
          fontSize: 18,
          fontWeight: FontWeight.w900,
        ),
      ),
    ],
  );
}
