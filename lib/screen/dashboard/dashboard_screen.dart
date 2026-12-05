// ignore_for_file: unnecessary_underscores, deprecated_member_use
import 'dart:async';
//import 'dart:typed_data'; // ── ADDED FOR MEMORY IMAGE SUPPORT ──
import 'package:dentalclinicsystem/screen/dashboard/appointment_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../profile/profile_screen.dart';
import 'services_screen.dart';
import 'calendar_screen.dart';
import 'history_screen.dart';
import 'about_clinic_screen.dart';
import 'dentist_profile_screen.dart';
import 'service_details_screen.dart';
import 'staff_profile_screen.dart';
import '../auth/login_screen.dart';

// ── MAIN DASHBOARD SCREEN: Hosts the home feed, services, calendar, and profile sections. ──
import 'app_theme.dart';
import 'notification_service.dart';
import 'mock_data.dart';
import 'package:dentalclinicsystem/responsive.dart';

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
  int get _notifCount =>
      AppointmentService.instance.unreadCount(widget.patientName);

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
        appointments[index]['paymentStatus'] = sa['paymentStatus'];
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
        drawer: _drawer(),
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
    child: ColoredBox(
      color: bg,
      child: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: Container(
            key: ValueKey<bool>(_isSearchActive),
            height: 70,
            color: bg,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // burger button (left) opens the side menu
                _iconBtn(
                  Icons.menu_rounded,
                  () => _scaffoldKey.currentState?.openDrawer(),
                ),
                const SizedBox(width: 12),
                Expanded(child: Center(child: _brandTitle())),
                // notifications (right)
                _notifButton(),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  // ── BRAND TITLE: "Smile" + gradient-cyan "Art" (Cinzel, like the About page) ──
  Widget _brandTitle() => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        'Smile',
        style: GoogleFonts.cinzel(
          color: txt,
          fontSize: 20,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.5,
        ),
      ),
      ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (Rect r) => const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0E8F9A), Color(0xFF26C6DA), Color(0xFF6FDDBF)],
        ).createShader(r),
        child: Text(
          'Art',
          style: GoogleFonts.cinzel(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
          ),
        ),
      ),
    ],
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
      width: Rsp.of(context).s(42).clamp(38.0, 44.0),
      height: Rsp.of(context).s(42).clamp(38.0, 44.0),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: bdr),
      ),
      child: Icon(icon, color: AppTheme.goldPrimary, size: 20),
    ),
  );

  // ── NOTIFICATION BUTTON: Bell icon with dynamic unread count badge. ──
  Widget _notifButton() => AnimatedBuilder(
    animation: AppointmentService.instance,
    builder: (_, __) => Stack(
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
    ),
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
      padding: EdgeInsets.only(
        // status bar + the 70px app bar + a small gap (this context sits above
        // the Scaffold, so padding.top is only the status bar)
        top: MediaQuery.of(context).padding.top + 70 + 10,
        bottom: 28,
      ),
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      child: FadeTransition(
        opacity: CurvedAnimation(parent: _heroAnim, curve: Curves.easeOut),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _searchBar(),
            if (_searchQuery.isNotEmpty)
              _searchResults()
            else ...[
              const SizedBox(height: 14),
              _heroCarousel(),
              const SizedBox(height: 20),
              _quickActions(),
              const SizedBox(height: 22),
              _upcomingSection(),
              const SizedBox(height: 22),
              _servicesSection(),
              const SizedBox(height: 24),
              _specialistsSection(),
              const SizedBox(height: 24),
              _staffSection(),
              const SizedBox(height: 24),
              _tipsSection(),
            ],
          ],
        ),
      ),
    ),
  );

  // ── SEARCH BAR (sits above the hero banner on the home feed) ──
  Widget _searchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        height: 44,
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
          onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
          style: GoogleFonts.dmSans(
            color: txt,
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
          decoration: InputDecoration(
            hintText: 'Search services, dentists, staff...',
            hintStyle: GoogleFonts.dmSans(
              color: txtMuted.withOpacity(0.75),
              fontSize: 13,
            ),
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: AppTheme.goldPrimary,
              size: 20,
            ),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: Icon(Icons.close_rounded, color: txtMuted, size: 18),
                    onPressed: () {
                      setState(() {
                        _searchQuery = "";
                        _searchCtrl.clear();
                        _searchFocus.unfocus();
                      });
                    },
                  )
                : null,
            border: InputBorder.none,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 13),
          ),
        ),
      ),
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
          height: Rsp.of(context).h(150),
          child: PageView.builder(
            controller: _bannerPageCtrl,
            physics: const BouncingScrollPhysics(),
            onPageChanged: (idx) => setState(() => _currentBanner = idx),
            itemCount: 3, // Enforced ONLY 3 banners
            itemBuilder: (context, index) => _buildBannerCard(index),
          ),
        ),
        const SizedBox(height: 10),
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
    final double bw = w - 40; // banner width (20px margin each side)
    final double photoW = bw * 0.34; // photo frame
    final double textW =
        bw - 18 - 12 - photoW - 10; // text never reaches the photo

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        gradient: goldGradient,
        borderRadius: BorderRadius.circular(24),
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
            right: 12,
            top: 12,
            bottom: 12,
            width: photoW,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: Colors.white.withOpacity(0.85),
                  width: 2.5,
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
                borderRadius: BorderRadius.circular(15.5),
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
            left: 18,
            top: 0,
            bottom: 0,
            width: textW,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.22),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    tag,
                    style: GoogleFonts.dmSans(
                      color: Colors.white,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  title,
                  style: GoogleFonts.dmSans(
                    color: Colors.white,
                    fontSize: Rsp.of(context).s(15).clamp(13.5, 16.5),
                    fontWeight: FontWeight.w900,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  sub,
                  style: GoogleFonts.dmSans(
                    color: Colors.white.withOpacity(0.88),
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    height: 1.3,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 10),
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
                      horizontal: 12,
                      vertical: 7,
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
                              fontSize: 11,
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
        ],
      ),
    );
  }

  // ── QUICK ACTIONS (History, Call, Email, Location) ──
  static const String _clinicPhone = '09604349004';
  static const String _clinicMapUrl =
      'https://www.google.com/maps/search/?api=1&query=Gaisano+Grand+Mall+Liloan+Cebu';

  Future<void> _launchExternal(Uri uri, String failMsg) async {
    bool ok = false;
    try {
      ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            failMsg,
            style: GoogleFonts.dmSans(fontWeight: FontWeight.w600),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _openHistory() {
    Navigator.push(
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
    );
  }

  Widget _quickActions() {
    const Color cyan = Color(0xFF1AB5CB);
    final List<List<dynamic>> items = [
      [
        Icons.event_available_rounded,
        'My Visits',
        cyan,
        () => setState(() => _idx = 2), // Calendar tab
      ],
      [Icons.history_rounded, 'History', cyan, _openHistory],
      [
        Icons.phone_in_talk_rounded,
        'Call',
        cyan,
        () => _launchExternal(
          Uri.parse('tel:$_clinicPhone'),
          'Could not open the phone dialer',
        ),
      ],
      [
        Icons.location_on_rounded,
        'Location',
        cyan,
        () => _launchExternal(
          Uri.parse(_clinicMapUrl),
          'Could not open Google Maps',
        ),
      ],
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          for (int i = 0; i < items.length; i++) ...[
            Expanded(
              child: _quickTile(
                items[i][0] as IconData,
                items[i][1] as String,
                items[i][2] as Color,
                items[i][3] as VoidCallback,
              ),
            ),
            if (i < items.length - 1) const SizedBox(width: 10),
          ],
        ],
      ),
    );
  }

  Widget _quickTile(
    IconData icon,
    String label,
    Color color,
    VoidCallback onTap,
  ) => GestureDetector(
    onTap: () {
      HapticFeedback.lightImpact();
      onTap();
    },
    child: Container(
      height: 74,
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: bdr),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withOpacity(0.22)
                : color.withOpacity(0.09),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 26),
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.dmSans(
              color: txt,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
            ),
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
                      fontSize: 12,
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
            height: 124,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(left: 20, right: 8),
              itemCount: upcomingAndPending.length,
              itemBuilder: (context, index) {
                return Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: SizedBox(
                    width: upcomingAndPending.length == 1
                        ? MediaQuery.of(context).size.width - 40
                        : MediaQuery.of(context).size.width * 0.85,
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

  // ── DENTIST PHOTO LOOKUP (by id first, then by name) ──
  String? _dentistImg(Map<String, dynamic> a) {
    final String id = (a['dentistId'] ?? '').toString();
    final String name = (a['doctor'] ?? '').toString().trim().toLowerCase();
    for (final Map<String, String> d in MockData.dentists) {
      if ((id.isNotEmpty && d['id'] == id) ||
          (d['name'] ?? '').trim().toLowerCase() == name) {
        final String? img = d['img'];
        if (img != null && img.isNotEmpty) return img;
      }
    }
    return null;
  }

  // ── NEXT VISIT CARD: dentist photo, name, date/time, status. Tap → Calendar ──
  Widget _apptCard(Map<String, dynamic> a, {bool isCardInList = false}) {
    final DateTime? date = a['date'] as DateTime?;
    final String dateStr = date != null
        ? DateFormat('EEE, MMM d').format(date)
        : 'TBD';
    final String timeStr = (a['time'] ?? 'TBD').toString();
    final bool isPending =
        (a['status'] ?? 'pending').toString().toLowerCase() == 'pending';
    final String? img = _dentistImg(a);
    final Color stColor = isPending
        ? (isDark ? Colors.orange.shade300 : Colors.orange.shade800)
        : (isDark ? Colors.green.shade300 : Colors.green.shade700);
    final Color stBg = isPending
        ? Colors.orange.withOpacity(isDark ? 0.14 : 0.12)
        : Colors.green.withOpacity(isDark ? 0.14 : 0.12);

    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        setState(() => _idx = 2); // open the Calendar for full details
      },
      child: Container(
        margin: isCardInList
            ? EdgeInsets.zero
            : const EdgeInsets.symmetric(horizontal: 20),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: bdr),
          boxShadow: profileShadow,
        ),
        child: Row(
          children: [
            // ── Dentist photo with the same gradient ring as the specialists ──
            Container(
              width: 74,
              height: double.infinity,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                gradient: _svcGradient,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Container(
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  child: img == null
                      ? Container(
                          color: innerSurface,
                          child: Icon(
                            Icons.person_rounded,
                            color: txtMuted,
                            size: 32,
                          ),
                        )
                      : Image.asset(
                          img,
                          width: double.infinity,
                          height: double.infinity,
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                          errorBuilder: (c, e, s) => Container(
                            color: innerSurface,
                            child: Icon(
                              Icons.person_rounded,
                              color: txtMuted,
                              size: 32,
                            ),
                          ),
                        ),
                ),
              ),
            ),
            const SizedBox(width: 12),

            // ── Details ──
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: stBg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: stColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          isPending ? 'Pending' : 'Confirmed',
                          style: GoogleFonts.dmSans(
                            color: stColor,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    (a['doctor'] ?? 'Dentist').toString(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.dmSans(
                      color: txt,
                      fontWeight: FontWeight.w900,
                      fontSize: 13.5,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    (a['service'] ?? 'Appointment').toString(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.dmSans(
                      color: txtMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_rounded,
                        size: 12,
                        color: _svcTeal,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          '$dateStr  •  $timeStr',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.dmSans(
                            color: txt,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: _svcTeal.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.arrow_forward_rounded,
                size: 16,
                color: _svcTeal,
              ),
            ),
            const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }

  // ── NEXT VISIT CARD FOR WHEN THERE ARE NO UPCOMING APPOINTMENTS ──
  Widget _emptyAppt() => Center(
    child: Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: bdr),
        boxShadow: profileShadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.event_busy_rounded,
            size: 30,
            color: txtMuted.withOpacity(0.4),
          ),
          const SizedBox(height: 8),
          Text(
            'No upcoming visits',
            style: GoogleFonts.dmSans(
              color: txtMuted,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'Schedule your next appointment today',
            style: GoogleFonts.dmSans(
              color: txtMuted,
              fontSize: 11,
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
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 5),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            'Swipe and tap a service to learn more',
            style: GoogleFonts.dmSans(
              color: txtMuted,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: Rsp.of(context).h(190),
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
        width: Rsp.of(context).s(150).clamp(150.0, 190.0),
        height: Rsp.of(context).h(180),
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(22),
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
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // ── Details: treatment name + price only ──
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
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
                      fontSize: 13,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    s['p'] as String,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.dmSans(
                      color: _svcTeal,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── MEET OUR SPECIALISTS ──
  Widget _specialistsSection() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: _secTitle('Meet Our Specialists'),
      ),
      const SizedBox(height: 16),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          children: MockData.dentists.map((d) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _specialistCard(d),
            );
          }).toList(),
        ),
      ),
    ],
  );

  // ── MEET OUR CARE TEAM ──
  // ── MEET OUR CARE TEAM ──

  // ── STAFF SECTION ──
  // Uses the same horizontal layout as the dentists.
  Widget _staffSection() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = constraints.maxWidth - 40;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 20, bottom: 12),
              child: Row(
                children: [
                  Container(
                    width: 4,
                    height: 22,
                    decoration: BoxDecoration(
                      gradient: _svcGradient,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Meet Our Care Team',
                    style: TextStyle(
                      fontSize: Rsp.of(context).s(18),
                      fontWeight: FontWeight.w700,
                      color: txt,
                    ),
                  ),
                ],
              ),
            ),
            ...MockData.staff.map((s) {
              return Padding(
                padding: const EdgeInsets.only(left: 20, right: 20, bottom: 12),
                child: SizedBox(width: cardWidth, child: _staffCard(s)),
              );
            }),
          ],
        );
      },
    );
  }

  // ── SHARED HORIZONTAL ROW FOR DENTISTS AND STAFF ──
  double get _teamCardH => Rsp.of(context).h(224);

  Widget _teamRow(String title, int count, Widget Function(int) card) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _secTitle(title),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: _teamCardH + 16,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.only(left: 20, right: 4),
            itemCount: count,
            itemBuilder: (context, i) =>
                Align(alignment: Alignment.topCenter, child: card(i)),
          ),
        ),
      ],
    );
  }

  // ── DENTIST CARD ──
  Widget _specialistCard(Map<String, String> d) {
    return _dentistCard(
      img: d['img'] ?? '',
      name: d['name'] ?? 'Dentist',
      label: d['spec'] ?? 'Specialist',
      experience: d['experience'] ?? 'Not specified',
      rating: d['rating'] ?? '',
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => DentistProfileScreen(dentist: d, isDarkMode: isDark),
        ),
      ),
    );
  }

  // ── STAFF CARD ──
  Widget _staffCard(Map<String, String> s) {
    return _staffHorizontalCard(
      img: s['img'] ?? '',
      name: s['name'] ?? 'Staff Member',
      experience: '2 Years',
      role: s['role'] ?? 'Care Team',
      onTap: () {
        HapticFeedback.lightImpact();

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => StaffProfileScreen(staff: s, isDarkMode: isDark),
          ),
        );
      },
    );
  }

  // ── DENTIST CARD DESIGN ──
  Widget _dentistCard({
    required String img,
    required String name,
    required String label,
    required String experience,
    required String rating,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      child: Container(
        width: double.infinity,
        height: 112,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: bdr),
          boxShadow: profileShadow,
        ),
        child: Row(
          children: [
            // DENTIST IMAGE WITH BLUE GRADIENT BORDER
            Container(
              width: 88,
              height: double.infinity,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                gradient: _svcGradient,
                borderRadius: BorderRadius.circular(15),
                boxShadow: [
                  BoxShadow(
                    color: _svcTeal.withOpacity(0.30),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child: DecoratedBox(
                    decoration: const BoxDecoration(gradient: _svcGradient),
                    child: Image.asset(
                      img,
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: innerSurface,
                        child: Icon(
                          Icons.person_rounded,
                          color: txtMuted,
                          size: 36,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(width: 11),

            // DENTIST INFORMATION
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.dmSans(
                            color: txt,
                            fontWeight: FontWeight.w900,
                            fontSize: 13,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      if (rating.isNotEmpty) ...[
                        const SizedBox(width: 4),
                        Text(
                          rating,
                          style: GoogleFonts.dmSans(
                            color: txtMuted,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 3),
                        const Icon(
                          Icons.star_rounded,
                          color: Color(0xFFFFC83D),
                          size: 15,
                        ),
                      ],
                    ],
                  ),

                  const SizedBox(height: 8),

                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _dentistInfo('Experience', experience)),
                      const SizedBox(width: 5),
                      Expanded(child: _dentistInfo('Specialist', label)),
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

  // ── SHARED INFORMATION STYLE ──
  Widget _dentistInfo(String title, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: 1,
          style: GoogleFonts.dmSans(
            color: _svcTeal,
            fontSize: 9,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.dmSans(
            color: txt,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  // ── STAFF CARD DESIGN ──
  // Matches the dentist card dimensions and styling.
  Widget _staffHorizontalCard({
    required String img,
    required String name,
    required String experience,
    required String role,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 112,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: bdr),
          boxShadow: profileShadow,
        ),
        child: Row(
          children: [
            // STAFF IMAGE WITH BLUE GRADIENT BORDER
            Container(
              width: 88,
              height: double.infinity,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                gradient: _svcGradient,
                borderRadius: BorderRadius.circular(15),
                boxShadow: [
                  BoxShadow(
                    color: _svcTeal.withOpacity(0.30),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child: DecoratedBox(
                    decoration: const BoxDecoration(gradient: _svcGradient),
                    child: Image.asset(
                      img,
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: innerSurface,
                        child: Icon(
                          Icons.person_rounded,
                          color: txtMuted,
                          size: 40,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(width: 12),

            // STAFF INFORMATION
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.dmSans(
                      color: txt,
                      fontWeight: FontWeight.w900,
                      fontSize: 13,
                      letterSpacing: -0.2,
                    ),
                  ),

                  const SizedBox(height: 8),

                  // EXPERIENCE FIRST, POSITION SECOND
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _dentistInfo('Experience', experience)),
                      const SizedBox(width: 5),
                      Expanded(child: _dentistInfo('Position', role)),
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

  // ── DENTAL TIPS SECTION ──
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
                height: 34,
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
                    Text(
                      'Dental Tips',
                      style: GoogleFonts.dmSans(
                        color: txt,
                        fontSize: Rsp.of(context).s(18),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Small habits for a healthier smile',
                      style: GoogleFonts.dmSans(
                        color: txtMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: Rsp.of(context).h(225),
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.only(left: 20, right: 4, bottom: 8),
            itemCount: MockData.tips.length,
            itemBuilder: (context, index) =>
                _tipCard(MockData.tips[index], index),
          ),
        ),
      ],
    );
  }

  // ── TIP CARD ──
  Widget _tipCard(Map<String, dynamic> tip, int index) {
    final String? imgPath = tip['img'] as String?;

    return Container(
      width: Rsp.of(context).s(225).clamp(205.0, 250.0),
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: bdr),
        boxShadow: profileShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(19),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Banner ──
            SizedBox(
              height: 72,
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

                  // Decorative circles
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

                  // Watermark icon
                  if (imgPath == null)
                    Positioned(
                      right: 14,
                      bottom: -8,
                      child: Icon(
                        tip['i'] as IconData,
                        size: 62,
                        color: Colors.white.withOpacity(0.28),
                      ),
                    ),

                  // Icon badge
                  Positioned(
                    left: 12,
                    top: 12,
                    child: Container(
                      width: 36,
                      height: 36,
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
                        size: 18,
                      ),
                    ),
                  ),

                  // Tip number
                  Positioned(
                    right: 10,
                    top: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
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
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Text Content ──
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tip['t'] as String,
                    style: GoogleFonts.dmSans(
                      color: txt,
                      fontWeight: FontWeight.w900,
                      fontSize: 13.5,
                      height: 1.2,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: 30,
                    height: 3,
                    decoration: BoxDecoration(
                      gradient: _svcGradient,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    tip['d'] as String,
                    style: GoogleFonts.dmSans(
                      color: txt.withOpacity(0.85),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── NOTIFICATIONS PANEL (slides in from the right) ──
  void _showNotifs() {
    final String me = widget.patientName;
    NotificationService.requestPermissions(); // ask for phone notifications
    AppointmentService.instance.markAllRead(me);
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Notifications',
      barrierColor: Colors.black.withOpacity(0.35),
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (ctx, _, __) {
        final w = MediaQuery.of(ctx).size.width;
        return Align(
          alignment: Alignment.centerRight,
          child: Material(
            color: cardBg,
            borderRadius: const BorderRadius.horizontal(
              left: Radius.circular(28),
            ),
            child: SizedBox(
              width: (w * 0.86).clamp(280.0, 380.0),
              height: double.infinity,
              child: MediaQuery(
                // keep the panel readable even with a large system font size
                data: MediaQuery.of(ctx).copyWith(
                  textScaler: MediaQuery.of(
                    ctx,
                  ).textScaler.clamp(minScaleFactor: 0.85, maxScaleFactor: 1.0),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── Header: title, Clear All, X close button ──
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Notifications',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.dmSans(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: txt,
                                ),
                              ),
                            ),
                            AnimatedBuilder(
                              animation: AppointmentService.instance,
                              builder: (_, __) =>
                                  AppointmentService.instance
                                      .notificationsFor(me)
                                      .isEmpty
                                  ? const SizedBox.shrink()
                                  : TextButton(
                                      style: TextButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                        ),
                                        minimumSize: const Size(0, 32),
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      onPressed: () => AppointmentService
                                          .instance
                                          .clearNotifications(me),
                                      child: Text(
                                        'Clear All',
                                        style: GoogleFonts.dmSans(
                                          color: AppTheme.goldPrimary,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                            ),
                            const SizedBox(width: 4),
                            GestureDetector(
                              onTap: () {
                                HapticFeedback.lightImpact();
                                Navigator.pop(ctx);
                              },
                              child: Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: surface,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: bdr),
                                ),
                                child: const Icon(
                                  Icons.close_rounded,
                                  color: AppTheme.goldPrimary,
                                  size: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // ── Body: empty state or notification list ──
                        Expanded(
                          child: AnimatedBuilder(
                            animation: AppointmentService.instance,
                            builder: (_, __) {
                              AppointmentService.instance.markAllRead(me);
                              final list = AppointmentService.instance
                                  .notificationsFor(me);
                              if (list.isEmpty) {
                                return Center(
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
                                );
                              }
                              return ListView(
                                physics: const BouncingScrollPhysics(),
                                children: [
                                  for (final n in list)
                                    GestureDetector(
                                      onTap: () {
                                        Navigator.pop(ctx);
                                        setState(() => _idx = 2); // Calendar
                                      },
                                      child: _notifItem(
                                        _notifEmoji(n.type),
                                        n.title,
                                        n.body,
                                        _timeAgo(n.time),
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (ctx, anim, _, child) => SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(1, 0),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
        child: child,
      ),
    );
  }

  String _notifEmoji(String type) {
    switch (type) {
      case 'confirmed':
        return '✅';
      case 'declined':
        return '❌';
      case 'refunded':
        return '💸';
      case 'refund_failed':
        return '⚠️';
      case 'completed':
        return '🦷';
      default:
        return '📨';
    }
  }

  String _timeAgo(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return 'Just now';
    if (d.inMinutes < 60) return '${d.inMinutes}m ago';
    if (d.inHours < 24) return '${d.inHours}h ago';
    return '${d.inDays}d ago';
  }

  // ── NOTIFICATION ITEM: Individual notification row. ──
  Widget _notifItem(String emoji, String title, String desc, String time) =>
      Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: bdr),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Text(emoji, style: const TextStyle(fontSize: 16)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: GoogleFonts.dmSans(
                            color: txt,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                            height: 1.25,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        time,
                        style: GoogleFonts.dmSans(
                          color: txtMuted,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    desc,
                    style: GoogleFonts.dmSans(
                      color: txtMuted,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  // ── BOTTOM NAVIGATION BAR: floating pill with a sliding gradient indicator ──
  Widget _bottomNav() {
    const items = <List<dynamic>>[
      [Icons.home_rounded, Icons.home_outlined, 'Home'],
      [Icons.medical_services_rounded, Icons.medical_services_outlined, 'Book'],
      [Icons.calendar_month_rounded, Icons.calendar_month_outlined, 'Calendar'],
      [Icons.person_rounded, Icons.person_outline_rounded, 'Profile'],
    ];

    return SafeArea(
      top: false,
      child: Container(
        height: 72,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(36),
          border: Border.all(color: _svcTeal.withOpacity(isDark ? 0.22 : 0.16)),
          boxShadow: [
            BoxShadow(
              color: _svcTeal.withOpacity(isDark ? 0.18 : 0.16),
              blurRadius: 28,
              spreadRadius: -4,
              offset: const Offset(0, 10),
            ),
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.35 : 0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: LayoutBuilder(
          builder: (context, c) {
            final double tabW = c.maxWidth / items.length;
            return Stack(
              children: [
                // ── Sliding gradient indicator (glides to the selected tab) ──
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 800),
                  curve: Curves.easeOutCubic,
                  left: _idx * tabW,
                  top: 0,
                  bottom: 0,
                  width: tabW,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: _svcGradient,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: _svcTeal.withOpacity(0.45),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                  ),
                ),

                // ── Tabs ──
                Row(
                  children: List.generate(items.length, (i) {
                    final bool sel = _idx == i;
                    return Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (_idx == i) return;
                          HapticFeedback.selectionClick();
                          setState(() {
                            _idx = i;
                            _isSearchActive = false;
                          });
                        },
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // icon pops up with a little bounce when selected
                            AnimatedScale(
                              scale: sel ? 1.18 : 1.0,
                              duration: const Duration(milliseconds: 600),
                              curve: Curves.easeOutBack,
                              child: AnimatedSlide(
                                offset: sel
                                    ? const Offset(0, -0.04)
                                    : Offset.zero,
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeOut,
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 400),
                                  transitionBuilder: (child, anim) =>
                                      ScaleTransition(
                                        scale: anim,
                                        child: FadeTransition(
                                          opacity: anim,
                                          child: child,
                                        ),
                                      ),
                                  child: Icon(
                                    sel
                                        ? items[i][0] as IconData
                                        : items[i][1] as IconData,
                                    key: ValueKey<bool>(sel),
                                    size: 23,
                                    color: sel ? Colors.white : txtMuted,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 500),
                              curve: Curves.easeOut,
                              style: GoogleFonts.dmSans(
                                color: sel ? Colors.white : txtMuted,
                                fontSize: 11,
                                fontWeight: sel
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                letterSpacing: sel ? 0.3 : 0,
                              ),
                              child: Text(
                                items[i][2] as String,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ],
            );
          },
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
      borderRadius: BorderRadius.horizontal(right: Radius.circular(28)),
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
        height: 16,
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
          fontSize: 15,
          fontWeight: FontWeight.w900,
        ),
      ),
    ],
  );
}
