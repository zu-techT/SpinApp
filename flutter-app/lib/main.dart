import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: AppColors.navyDark,
    statusBarIconBrightness: Brightness.light,
  ));
  runApp(const SpinWinApp());
}

class AppColors {
  static const Color navyDark = Color(0xFF0A1833);
  static const Color navy = Color(0xFF0F2246);
  static const Color navyLight = Color(0xFF173160);
  static const Color goldBright = Color(0xFFFFE594);
  static const Color gold = Color(0xFFF3C043);
  static const Color goldDark = Color(0xFFC5891E);
  static const Color creamTop = Color(0xFFFCF7EC);
  static const Color creamMid = Color(0xFFF6EEDF);
  static const Color creamBottom = Color(0xFFEDE0C8);
  static const Color cardSurface = Color(0xFFFFFDF8);
  static const Color cardBorder = Color(0xFFE7DAC2);
  static const Color textDark = Color(0xFF12203A);
  static const Color textMuted = Color(0xFF5D677B);
  static const Color emerald = Color(0xFF149E71);
  static const Color bonusPlumTop = Color(0xFF472C36);
  static const Color bonusPlumBottom = Color(0xFF2D1A22);
}

class SpinWinApp extends StatelessWidget {
  const SpinWinApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'STAR SPIN',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.light().copyWith(
        scaffoldBackgroundColor: AppColors.creamMid,
        primaryColor: AppColors.navy,
        cardColor: AppColors.cardSurface,
        colorScheme: const ColorScheme.light(
          primary: AppColors.navy,
          secondary: AppColors.gold,
          surface: AppColors.cardSurface,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          labelStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13),
          hintStyle: const TextStyle(color: Color(0xFF9AA3B2), fontSize: 13),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.cardBorder, width: 1.2),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.goldDark, width: 1.8),
          ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: AppColors.navy,
          contentTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      home: const BootScreen(),
    );
  }
}

class BootScreen extends StatefulWidget {
  const BootScreen({super.key});

  @override
  State<BootScreen> createState() => _BootScreenState();
}

class _BootScreenState extends State<BootScreen> {
  @override
  void initState() {
    super.initState();
    _checkLogin();
  }

  Future<void> _checkLogin() async {
    final prefs = await SharedPreferences.getInstance();
    final isDemo = prefs.getBool('is_demo') ?? false;
    final serverUrl = prefs.getString('server_url') ?? '';
    final userId = prefs.getString('user_id') ?? '';
    if (!mounted) return;
    if (isDemo) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const HomeShell(serverUrl: 'demo', userId: '9876543210', isDemo: true),
        ),
      );
    } else if (serverUrl.isNotEmpty && userId.isNotEmpty) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => HomeShell(serverUrl: serverUrl, userId: userId, isDemo: false),
        ),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.navyDark, AppColors.navy],
          ),
        ),
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              StarSpinBrandLogo(scale: 1.35),
              SizedBox(height: 22),
              SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(color: AppColors.gold, strokeWidth: 2.8),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with SingleTickerProviderStateMixin {
  final _urlCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _loading = false;
  late AnimationController _entryCtrl;

  @override
  void initState() {
    super.initState();
    _entryCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 650))..forward();
    _loadSavedUrl();
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    _urlCtrl.dispose();
    _phoneCtrl.dispose();
    _nameCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSavedUrl() async {
    final prefs = await SharedPreferences.getInstance();
    _urlCtrl.text = prefs.getString('server_url') ?? 'https://your-app.up.railway.app';
  }

  Future<void> _enterDemoMode() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_demo', true);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => const HomeShell(serverUrl: 'demo', userId: '9876543210', isDemo: true),
      ),
    );
  }

  Future<void> _submit() async {
    String url = _urlCtrl.text.trim();
    if (url.toLowerCase() == 'demo') {
      await _enterDemoMode();
      return;
    }
    if (url.endsWith('/')) url = url.substring(0, url.length - 1);
    final phone = _phoneCtrl.text.trim();
    final pass = _passCtrl.text.trim();

    if (!url.startsWith('http') || phone.isEmpty || pass.isEmpty) {
      _snack('Live login ke liye URL, Phone aur Password bharein — ya Demo Mode dabayein');
      return;
    }

    setState(() => _loading = true);
    try {
      final res = await http.post(
        Uri.parse('$url/api/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'phone': phone,
          'name': _nameCtrl.text.trim(),
          'password': pass,
        }),
      );
      final data = jsonDecode(res.body);
      if (data['ok'] == true) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('is_demo', false);
        await prefs.setString('server_url', url);
        await prefs.setString('user_id', phone);
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => HomeShell(serverUrl: url, userId: phone, isDemo: false),
          ),
        );
      } else {
        _snack(data['message'] ?? 'Login failed');
      }
    } catch (e) {
      _snack('Server connect nahi hua. Pehle Demo Mode mein app test kar lein!');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.creamTop, AppColors.creamMid, AppColors.creamBottom],
          ),
        ),
        child: SafeArea(
          child: FadeTransition(
            opacity: CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOut),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(22, 26, 22, 26),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [AppColors.navyDark, AppColors.navy, AppColors.navyLight],
                      ),
                      borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
                      boxShadow: [
                        BoxShadow(color: Color(0x330A1833), blurRadius: 16, offset: Offset(0, 6)),
                      ],
                    ),
                    child: const Column(
                      children: [
                        StarSpinBrandLogo(scale: 1.3),
                        SizedBox(height: 10),
                        Text(
                          'Daily Spin • Instant Wallet • Fixed Interest',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.goldBright, fontSize: 13, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        BouncyTap(
                          onTap: _enterDemoMode,
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 16),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF19B582), Color(0xFF0E8E63)],
                              ),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.goldBright, width: 1.4),
                              boxShadow: const [
                                BoxShadow(color: Color(0x300E8E63), blurRadius: 12, offset: Offset(0, 5)),
                              ],
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.play_circle_fill, color: Colors.white, size: 24),
                                SizedBox(width: 10),
                                Flexible(
                                  child: Text(
                                    'OFFLINE DEMO MODE (Bina Backend Test Karein)',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Row(
                          children: [
                            Expanded(child: Divider(color: AppColors.cardBorder)),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 10),
                              child: Text(
                                'YA LIVE SERVER CONNECT KAREIN',
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textMuted),
                              ),
                            ),
                            Expanded(child: Divider(color: AppColors.cardBorder)),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.cardSurface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.cardBorder),
                            boxShadow: const [
                              BoxShadow(color: Color(0x14000000), blurRadius: 14, offset: Offset(0, 6)),
                            ],
                          ),
                          child: Column(
                            children: [
                              TextField(
                                controller: _urlCtrl,
                                style: const TextStyle(color: AppColors.textDark),
                                decoration: const InputDecoration(
                                  labelText: 'Railway Backend URL',
                                  prefixIcon: Icon(Icons.cloud, color: AppColors.navy),
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _nameCtrl,
                                style: const TextStyle(color: AppColors.textDark),
                                decoration: const InputDecoration(
                                  labelText: 'Aapka Naam (New user ke liye)',
                                  prefixIcon: Icon(Icons.person, color: AppColors.navy),
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _phoneCtrl,
                                keyboardType: TextInputType.phone,
                                style: const TextStyle(color: AppColors.textDark),
                                decoration: const InputDecoration(
                                  labelText: 'Mobile Number',
                                  prefixIcon: Icon(Icons.phone_android, color: AppColors.navy),
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _passCtrl,
                                obscureText: true,
                                style: const TextStyle(color: AppColors.textDark),
                                decoration: const InputDecoration(
                                  labelText: 'Password',
                                  prefixIcon: Icon(Icons.lock, color: AppColors.navy),
                                ),
                              ),
                              const SizedBox(height: 18),
                              BouncyTap(
                                onTap: _loading ? null : _submit,
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(vertical: 15),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [AppColors.navyLight, AppColors.navyDark],
                                    ),
                                    borderRadius: BorderRadius.circular(30),
                                    border: Border.all(color: AppColors.gold, width: 2),
                                    boxShadow: const [
                                      BoxShadow(color: Color(0x330A1833), blurRadius: 10, offset: Offset(0, 4)),
                                    ],
                                  ),
                                  alignment: Alignment.center,
                                  child: _loading
                                      ? const SizedBox(
                                          height: 20,
                                          width: 20,
                                          child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.gold),
                                        )
                                      : const Text(
                                          'LOGIN / REGISTER',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 15,
                                            letterSpacing: 0.8,
                                          ),
                                        ),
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
            ),
          ),
        ),
      ),
    );
  }
}

class HomeShell extends StatefulWidget {
  final String serverUrl;
  final String userId;
  final bool isDemo;
  const HomeShell({
    super.key,
    required this.serverUrl,
    required this.userId,
    this.isDemo = false,
  });

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with TickerProviderStateMixin {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  int _tabIndex = 0;
  Map<String, dynamic>? _user;
  Map<String, dynamic>? _config;
  List<dynamic> _transactions = [];
  List<dynamic> _fds = [];
  List<dynamic> _prizeClaims = [];
  bool _loading = true;
  bool _dailyBonusClaimed = false;

  final _depAmtCtrl = TextEditingController();
  final _utrCtrl = TextEditingController();
  final _wdrAmtCtrl = TextEditingController();
  final _upiCtrl = TextEditingController();

  // Demo Admin Controllers
  final _planNameCtrl = TextEditingController();
  final _planDaysCtrl = TextEditingController();
  final _planRateCtrl = TextEditingController();
  final _spinRateCtrl = TextEditingController();
  final _mysteryAmtCtrl = TextEditingController();
  final _couponCodeCtrl = TextEditingController();
  final _couponTitleCtrl = TextEditingController();
  final _couponDescCtrl = TextEditingController();
  String _selectedMysteryPlanId = 'plan_weekly';

  late AnimationController _wheelCtrl;
  late AnimationController _ambientCtrl;
  late AnimationController _pointerCtrl;
  Timer? _countdownTimer;
  double _currentAngle = 0;
  bool _initialAngleAligned = false;
  int _lastPegIndex = -1;
  bool _isSpinning = false;

  @override
  void initState() {
    super.initState();
    _wheelCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 4400));
    _ambientCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 3600))..repeat();
    _pointerCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 160));
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _user != null && _user!['nextFreeSpinAt'] != null) {
        setState(() {});
      }
    });

    if (widget.isDemo) {
      _initDemoState();
    } else {
      _fetchState();
    }
  }

  void _alignInitialAngle(List segments) {
    if (_initialAngleAligned || segments.isEmpty) return;
    _initialAngleAligned = true;
    int startIdx = segments.indexWhere((s) => s['label'].toString().contains('500'));
    if (startIdx < 0) {
      startIdx = segments.indexWhere((s) => s['label'].toString().contains('100'));
    }
    if (startIdx < 0) startIdx = 0;
    final double sweep = (2 * pi) / segments.length;
    _currentAngle = (2 * pi - (startIdx * sweep)) % (2 * pi);
  }

  void _syncDemoSpinTimer() {
    if (_user == null) return;
    final int total = (_user!['freeSpins'] as num).toInt() + (_user!['paidSpins'] as num).toInt();
    if (total > 0) {
      _user!['nextFreeSpinAt'] = null;
    } else if (_user!['nextFreeSpinAt'] == null && _user!['pendingReward'] == null) {
      _user!['nextFreeSpinAt'] = DateTime.now().millisecondsSinceEpoch + 86400000;
    }
  }

  void _initDemoState() {
    setState(() {
      _user = {
        'id': '9876543210',
        'name': 'Demo Tester',
        'phone': '9876543210',
        'wallet': 500.0,
        'freeSpins': 2,
        'paidSpins': 3,
        'nextFreeSpinAt': null,
        'pendingReward': null,
        'blocked': false,
      };
      _config = {
        'dailyFreeSpins': 1,
        'spinPrice': 10,
        'spinPacks': [1, 5, 10],
        'minDeposit': 50,
        'minWithdrawal': 100,
        'upiId': 'demo-merchant@upi',
        'qrImageUrl': '',
        'mysteryBoxAmount': 50.0,
        'mysteryBoxPlanId': 'plan_weekly',
        'couponCode': 'STAR50',
        'couponTitle': '50% Special Bonus Coupon',
        'couponDescription': 'Admin ke dwara diya gaya special offer coupon!',
        'wheelSegments': [
          {'id': 1, 'label': '₹500', 'type': 'cash', 'value': 500, 'icon': 'coin_500', 'weight': 1.5, 'color': '#F4B844'},
          {'id': 2, 'label': 'Mobile', 'type': 'item', 'value': 0, 'icon': 'mobile', 'weight': 1.5, 'color': '#A0257B'},
          {'id': 3, 'label': '₹10', 'type': 'cash', 'value': 10, 'icon': 'coin_10', 'weight': 12, 'color': '#368A3E'},
          {'id': 4, 'label': 'Coupon', 'type': 'coupon', 'value': 0, 'icon': 'coupon', 'weight': 7, 'color': '#66349E'},
          {'id': 5, 'label': 'Bike', 'type': 'item', 'value': 0, 'icon': 'bike', 'weight': 0.5, 'color': '#1D2C7C'},
          {'id': 6, 'label': '₹50', 'type': 'cash', 'value': 50, 'icon': 'coin_50', 'weight': 6, 'color': '#E4641A'},
          {'id': 7, 'label': 'Headphone', 'type': 'item', 'value': 0, 'icon': 'headphone', 'weight': 2, 'color': '#117A7C'},
          {'id': 8, 'label': 'Mystery Box', 'type': 'mystery_box', 'value': 0, 'icon': 'mystery_box', 'weight': 5, 'color': '#63258A'},
          {'id': 9, 'label': '₹5', 'type': 'cash', 'value': 5, 'icon': 'coin_5', 'weight': 16, 'color': '#DF751A'},
          {'id': 10, 'label': 'Free Spin', 'type': 'free_spin', 'value': 1, 'icon': 'free_spin', 'weight': 8, 'color': '#6D2F9E'},
          {'id': 11, 'label': 'Laptop', 'type': 'item', 'value': 0, 'icon': 'laptop', 'weight': 0.5, 'color': '#1C65D1'},
          {'id': 12, 'label': '₹100', 'type': 'cash', 'value': 100, 'icon': 'coin_100', 'weight': 3, 'color': '#32883F'},
          {'id': 13, 'label': 'Earbuds', 'type': 'item', 'value': 0, 'icon': 'earbuds', 'weight': 2, 'color': '#642B91'},
          {'id': 14, 'label': 'Car', 'type': 'item', 'value': 0, 'icon': 'car', 'weight': 0.2, 'color': '#DE5268'},
          {'id': 15, 'label': 'Better Luck Next Time', 'type': 'none', 'value': 0, 'icon': 'better_luck', 'weight': 14.8, 'color': '#1A7AC9'},
          {'id': 16, 'label': 'Smart TV', 'type': 'item', 'value': 0, 'icon': 'smart_tv', 'weight': 1, 'color': '#702D9C'},
          {'id': 17, 'label': '₹1', 'type': 'cash', 'value': 1, 'icon': 'coin_1', 'weight': 19, 'color': '#DC4A58'},
        ],
        'fdPlans': [
          {'id': 'plan_weekly', 'name': 'Weekly Fixed Plan', 'days': 7, 'interestPercent': 10, 'minAmount': 50, 'maxAmount': 50000, 'active': true},
          {'id': 'plan_monthly', 'name': 'Monthly Booster Plan', 'days': 30, 'interestPercent': 50, 'minAmount': 100, 'maxAmount': 100000, 'active': true},
        ],
      };
      _alignInitialAngle(_config!['wheelSegments']);
      _spinRateCtrl.text = '10';
      _mysteryAmtCtrl.text = '50';
      _selectedMysteryPlanId = 'plan_weekly';
      _couponCodeCtrl.text = 'STAR50';
      _couponTitleCtrl.text = '50% Special Bonus Coupon';
      _couponDescCtrl.text = 'Admin ke dwara diya gaya special offer coupon!';
      _transactions = [
        {'id': 'DEMO1', 'type': 'bonus', 'amount': 500, 'status': 'approved', 'note': 'Demo Testing Bonus'},
      ];
      _fds = [];
      _prizeClaims = [];
      _loading = false;
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _wheelCtrl.dispose();
    _ambientCtrl.dispose();
    _pointerCtrl.dispose();
    _depAmtCtrl.dispose();
    _utrCtrl.dispose();
    _wdrAmtCtrl.dispose();
    _upiCtrl.dispose();
    _planNameCtrl.dispose();
    _planDaysCtrl.dispose();
    _planRateCtrl.dispose();
    _spinRateCtrl.dispose();
    _mysteryAmtCtrl.dispose();
    _couponCodeCtrl.dispose();
    _couponTitleCtrl.dispose();
    _couponDescCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchState() async {
    if (widget.isDemo) {
      setState(() {});
      return;
    }
    try {
      final res = await http.get(
        Uri.parse('${widget.serverUrl}/api/user/state?userId=${widget.userId}'),
      );
      final data = jsonDecode(res.body);
      if (data['ok'] == true && mounted) {
        setState(() {
          _user = data['user'];
          _config = data['config'];
          _transactions = data['transactions'] ?? [];
          _fds = data['fds'] ?? [];
          _prizeClaims = data['prizeClaims'] ?? [];
          _loading = false;
          _alignInitialAngle(_config?['wheelSegments'] ?? []);
        });
        if (_user?['pendingReward'] != null && !_isSpinning) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _showClaimDialog(_user!['pendingReward']);
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        _snack('Refresh error: $e');
      }
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _spinWheel() async {
    if (_isSpinning || _config == null || _user == null) return;
    HapticFeedback.lightImpact();
    setState(() => _isSpinning = true);

    try {
      int targetIdx = 0;
      Map<String, dynamic> wonSeg;

      if (widget.isDemo) {
        if (_user!['pendingReward'] != null) {
          setState(() => _isSpinning = false);
          _showClaimDialog(_user!['pendingReward']);
          return;
        }
        int free = (_user!['freeSpins'] as num).toInt();
        int paid = (_user!['paidSpins'] as num).toInt();
        if (free > 0) {
          _user!['freeSpins'] = free - 1;
        } else if (paid > 0) {
          _user!['paidSpins'] = paid - 1;
        } else {
          _syncDemoSpinTimer();
          setState(() => _isSpinning = false);
          _snack('Spin khatam ho gaye! 24h timer check karein ya neeche se extra spins buy karein.');
          return;
        }

        final List segments = _config!['wheelSegments'];
        double totalW = 0;
        for (var s in segments) {
          totalW += (s['weight'] as num).toDouble();
        }
        double r = Random().nextDouble() * (totalW > 0 ? totalW : segments.length);
        for (int i = 0; i < segments.length; i++) {
          double w = totalW > 0 ? (segments[i]['weight'] as num).toDouble() : 1;
          if (r < w) {
            targetIdx = i;
            break;
          }
          r -= w;
        }
        wonSeg = Map<String, dynamic>.from(segments[targetIdx]);
        if (wonSeg['type'] == 'mystery_box') {
          final List fdPlans = _config!['fdPlans'] ?? [];
          Map<String, dynamic>? targetPlan;
          for (final p in fdPlans) {
            if (p['id'] == _config!['mysteryBoxPlanId']) {
              targetPlan = Map<String, dynamic>.from(p);
              break;
            }
          }
          if (targetPlan == null && fdPlans.isNotEmpty) {
            targetPlan = Map<String, dynamic>.from(fdPlans.first);
          }
          wonSeg['mysteryAmount'] = (_config!['mysteryBoxAmount'] as num?)?.toDouble() ?? 50.0;
          wonSeg['mysteryPlanId'] = targetPlan?['id'] ?? 'plan_weekly';
          wonSeg['mysteryPlanName'] = targetPlan?['name'] ?? 'Weekly Fixed Plan';
          wonSeg['mysteryPlanDays'] = targetPlan?['days'] ?? 7;
          wonSeg['mysteryPlanInterest'] = targetPlan?['interestPercent'] ?? 10;
        } else if (wonSeg['type'] == 'coupon') {
          wonSeg['couponCode'] = _config!['couponCode'] ?? 'STAR50';
          wonSeg['couponTitle'] = _config!['couponTitle'] ?? 'Special Bonus Coupon';
          wonSeg['couponDescription'] = _config!['couponDescription'] ?? '';
        }
        _user!['pendingReward'] = wonSeg;
        if (((_user!['freeSpins'] as num).toInt() + (_user!['paidSpins'] as num).toInt()) <= 0 &&
            wonSeg['type'] != 'free_spin') {
          _user!['nextFreeSpinAt'] = DateTime.now().millisecondsSinceEpoch + 86400000;
        }
      } else {
        final res = await http.post(
          Uri.parse('${widget.serverUrl}/api/spin/play'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'userId': widget.userId}),
        );
        final data = jsonDecode(res.body);
        if (data['ok'] != true) {
          setState(() => _isSpinning = false);
          _snack(data['message'] ?? 'Cannot spin');
          return;
        }
        targetIdx = data['segmentIndex'];
        wonSeg = data['segment'];
        _user = data['user'];
      }

      final List segments = _config!['wheelSegments'];
      final double sweep = (2 * pi) / segments.length;

      final double targetRemainder = (2 * pi - (targetIdx * sweep)) % (2 * pi);
      final double currentMod = _currentAngle % (2 * pi);
      double delta = targetRemainder - currentMod;
      if (delta < 0) delta += 2 * pi;

      final double jitter = (Random().nextDouble() - 0.5) * (sweep * 0.42);
      final double endAngle = _currentAngle + (7 * 2 * pi) + delta + jitter;

      _lastPegIndex = ((_currentAngle + sweep / 2) / sweep).floor();

      final animation = Tween<double>(begin: _currentAngle, end: endAngle).animate(
        CurvedAnimation(parent: _wheelCtrl, curve: const Cubic(0.10, 0.88, 0.18, 1.0)),
      );

      void listener() {
        final int pegIdx = ((animation.value + sweep / 2) / sweep).floor();
        if (pegIdx != _lastPegIndex) {
          _lastPegIndex = pegIdx;
          _pointerCtrl.forward(from: 0);
          HapticFeedback.selectionClick();
        }
        setState(() => _currentAngle = animation.value);
      }

      animation.addListener(listener);
      _wheelCtrl.reset();
      await _wheelCtrl.forward();
      animation.removeListener(listener);

      HapticFeedback.mediumImpact();
      setState(() => _isSpinning = false);
      final String wonType = (wonSeg['type'] ?? 'cash').toString();
      if (wonType != 'item' && wonType != 'mystery_box') {
        await _commitClaim(wonSeg, '', showToast: false);
      }
      if (mounted) {
        _showClaimDialog(wonSeg);
      }
    } catch (e) {
      setState(() => _isSpinning = false);
      _snack('Spin error: $e');
    }
  }

  void _showDailyBonusSheet() {
    final int dailyFree = (_config?['dailyFreeSpins'] as num?)?.toInt() ?? 1;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: AppColors.gold, width: 1.6),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.bonusPlumTop,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.card_giftcard, color: AppColors.goldBright, size: 22),
            ),
            const SizedBox(width: 10),
            const Text(
              'Daily Bonus',
              style: TextStyle(color: AppColors.textDark, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.isDemo
                  ? (_dailyBonusClaimed
                      ? 'Aaj ka Demo Daily Bonus (+1 Free Spin & ₹25) claim ho chuka hai!'
                      : 'Rozana login bonus claim karein: +1 Free Spin aur +₹25 Wallet Cash!')
                  : 'Har roz aapko $dailyFree Free Spin milta hai. Free spins automatically daily midnight IST par refresh hote hain.',
              style: const TextStyle(color: AppColors.textMuted, fontSize: 13.5, height: 1.4),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.creamMid,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Row(
                children: [
                  const Icon(Icons.stars_rounded, color: AppColors.goldDark, size: 28),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.isDemo
                          ? (_dailyBonusClaimed ? 'Bonus Claimed ✓' : 'Reward: 1 Free Spin + ₹25')
                          : 'Current Free Spins: ${_user!['freeSpins']}',
                      style: const TextStyle(color: AppColors.textDark, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close', style: TextStyle(color: AppColors.textMuted)),
          ),
          if (widget.isDemo && !_dailyBonusClaimed)
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.navy,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                setState(() {
                  _dailyBonusClaimed = true;
                  _user!['freeSpins'] = (_user!['freeSpins'] as num).toInt() + 1;
                  _user!['nextFreeSpinAt'] = null;
                  _user!['wallet'] = (_user!['wallet'] as num).toDouble() + 25;
                  _transactions.insert(0, {
                    'id': 'BON${DateTime.now().millisecondsSinceEpoch}',
                    'type': 'bonus',
                    'amount': 25,
                    'status': 'approved',
                    'note': 'Daily Bonus Claimed (+1 Free Spin & ₹25)',
                  });
                });
                _snack('Daily Bonus Claimed: +1 Free Spin aur ₹25 add ho gaya!');
              },
              child: const Text('CLAIM BONUS'),
            )
          else if (!widget.isDemo)
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.navy,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                _fetchState();
                _snack('Account state refreshed!');
              },
              child: const Text('REFRESH'),
            ),
        ],
      ),
    );
  }

  Future<void> _claimFreeSpin() async {
    HapticFeedback.mediumImpact();
    if (widget.isDemo) {
      final int? nextAt = (_user?['nextFreeSpinAt'] as num?)?.toInt();
      if (nextAt == null || DateTime.now().millisecondsSinceEpoch < nextAt) {
        _snack('Abhi 24h timer poora nahi hua hai!');
        return;
      }
      final int grant = (_config?['dailyFreeSpins'] as num?)?.toInt() ?? 1;
      setState(() {
        _user!['freeSpins'] = (_user!['freeSpins'] as num).toInt() + grant;
        _user!['nextFreeSpinAt'] = null;
        _transactions.insert(0, {
          'id': 'TX${DateTime.now().millisecondsSinceEpoch}',
          'type': 'daily_free_claim',
          'amount': 0,
          'status': 'approved',
          'note': '24h Free Spin Claimed (+$grant Free Spin)',
        });
      });
      _snack('+$grant Free Spin claim ho gaya!');
      return;
    }

    try {
      final res = await http.post(
        Uri.parse('${widget.serverUrl}/api/spin/claim-free'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'userId': widget.userId}),
      );
      final d = jsonDecode(res.body);
      _snack(d['ok'] == true ? 'Free Spin claim ho gaya!' : (d['message'] ?? 'Error'));
      _fetchState();
    } catch (e) {
      _snack('Claim error: $e');
    }
  }

  Future<void> _commitClaim(Map<String, dynamic> reward, String address, {bool showToast = true}) async {
    final String type = (reward['type'] ?? 'cash').toString();
    if (widget.isDemo) {
      setState(() {
        _user!['pendingReward'] = null;
        final int now = DateTime.now().millisecondsSinceEpoch;
        if (type == 'cash') {
          final double amt = (reward['value'] as num).toDouble();
          _user!['wallet'] = (_user!['wallet'] as num).toDouble() + amt;
          _transactions.insert(0, {
            'id': 'TX$now',
            'type': 'spin_win',
            'amount': amt,
            'status': 'approved',
            'note': 'Spin Win Claim: ${reward['label']}',
          });
        } else if (type == 'free_spin') {
          final int spinsWon = (reward['value'] as num?)?.toInt() ?? 1;
          _user!['freeSpins'] = (_user!['freeSpins'] as num).toInt() + spinsWon;
          _user!['nextFreeSpinAt'] = null;
          _transactions.insert(0, {
            'id': 'TX$now',
            'type': 'spin_bonus',
            'amount': 0,
            'status': 'approved',
            'note': 'Spin Win: +$spinsWon Free Spin',
          });
        } else if (type == 'mystery_box') {
          final double principal =
              (reward['mysteryAmount'] as num?)?.toDouble() ?? (_config!['mysteryBoxAmount'] as num?)?.toDouble() ?? 50.0;
          final List fdPlans = _config!['fdPlans'] ?? [];
          Map<String, dynamic>? plan;
          for (final p in fdPlans) {
            if (p['id'] == (_config!['mysteryBoxPlanId'] ?? reward['mysteryPlanId'])) {
              plan = Map<String, dynamic>.from(p);
              break;
            }
          }
          if (plan == null && fdPlans.isNotEmpty) {
            plan = Map<String, dynamic>.from(fdPlans.first);
          }
          final String planName = (plan?['name'] ?? reward['mysteryPlanName'] ?? 'Weekly Fixed Plan').toString();
          final int days = (plan?['days'] as num?)?.toInt() ?? (reward['mysteryPlanDays'] as num?)?.toInt() ?? 7;
          final double rate = (plan?['interestPercent'] as num?)?.toDouble() ??
              (reward['mysteryPlanInterest'] as num?)?.toDouble() ??
              10.0;
          final double maturity = double.parse((principal + (principal * rate / 100)).toStringAsFixed(2));
          _fds.insert(0, {
            'id': 'FD$now',
            'planName': '$planName (Mystery Box)',
            'days': days,
            'interestPercent': rate,
            'principal': principal,
            'maturityAmount': maturity,
            'maturesAt': now + days * 86400000,
            'status': 'active',
            'source': 'mystery_box',
          });
          _transactions.insert(0, {
            'id': 'TX$now',
            'type': 'mystery_box_fd',
            'amount': principal,
            'status': 'approved',
            'note': 'Mystery Box ₹$principal auto-invested in $planName',
          });
        } else if (type == 'coupon') {
          final String code = (reward['couponCode'] ?? _config!['couponCode'] ?? 'STAR50').toString();
          final String title = (reward['couponTitle'] ?? _config!['couponTitle'] ?? 'Special Bonus Coupon').toString();
          _prizeClaims.insert(0, {
            'id': 'CPN$now',
            'kind': 'coupon',
            'prizeLabel': 'Coupon: $code',
            'couponCode': code,
            'couponTitle': title,
            'status': 'approved',
          });
        } else if (type == 'none') {
          // Better Luck Next Time - no payout
        } else {
          _prizeClaims.insert(0, {
            'id': 'PRZ$now',
            'prizeLabel': reward['label'],
            'address': address.trim().isEmpty ? 'Phone par sampark karein' : address.trim(),
            'status': 'pending',
          });
        }
        _syncDemoSpinTimer();
      });
      if (showToast) {
        if (type == 'mystery_box') {
          final double principal =
              (reward['mysteryAmount'] as num?)?.toDouble() ?? (_config!['mysteryBoxAmount'] as num?)?.toDouble() ?? 50.0;
          _snack('Surprise! Mystery Box me ₹$principal nikla — Fixed Interest me invest ho gaya!');
        } else if (type == 'none') {
          _snack('Agli spin mein zaroor jeetenge!');
        } else {
          _snack('Reward Claim Ho Gaya!');
        }
      }
    } else {
      try {
        final res = await http.post(
          Uri.parse('${widget.serverUrl}/api/spin/claim'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'userId': widget.userId,
            'address': address.trim(),
          }),
        );
        final d = jsonDecode(res.body);
        if (showToast) {
          if (d['ok'] == true && type == 'mystery_box') {
            final num principal = reward['mysteryAmount'] ?? (_config?['mysteryBoxAmount'] ?? 50);
            _snack('Surprise! Mystery Box me ₹$principal nikla — Fixed Interest me invest ho gaya!');
          } else {
            _snack(d['ok'] == true
                ? (type == 'none' ? 'Agli baar zaroor jeetenge!' : 'Reward Claim Ho Gaya!')
                : (d['message'] ?? 'Error'));
          }
        }
        await _fetchState();
      } catch (e) {
        if (showToast) _snack('Claim error: $e');
      }
    }
  }

  void _showClaimDialog(Map<String, dynamic> reward) {
    final addressCtrl = TextEditingController();
    final String type = (reward['type'] ?? 'cash').toString();
    final bool needsManualClaim = type == 'item' || type == 'mystery_box';

    showDialog(
      context: context,
      barrierDismissible: !needsManualClaim,
      builder: (ctx) => _RewardCelebrationDialog(
        reward: reward,
        config: _config ?? const {},
        addressCtrl: addressCtrl,
        onCopyCoupon: (code) {
          Clipboard.setData(ClipboardData(text: code));
          _snack('Coupon "$code" copy ho gaya!');
        },
        onClose: () async {
          Navigator.pop(ctx);
          if (needsManualClaim && _user?['pendingReward'] != null) {
            await _commitClaim(reward, addressCtrl.text, showToast: type == 'mystery_box');
          }
        },
        onSpinAgain: () async {
          Navigator.pop(ctx);
          if (needsManualClaim && _user?['pendingReward'] != null) {
            await _commitClaim(reward, addressCtrl.text, showToast: true);
          }
          if (!mounted) return;
          final int total = ((_user?['freeSpins'] as num?)?.toInt() ?? 0) + ((_user?['paidSpins'] as num?)?.toInt() ?? 0);
          if (total > 0) {
            _spinWheel();
          } else {
            _snack('Spins khatam! 24h timer check karein ya neeche se extra spins buy karein.');
          }
        },
        onSecondaryAction: () async {
          Navigator.pop(ctx);
          if (needsManualClaim) {
            await _commitClaim(reward, addressCtrl.text, showToast: true);
            if (type == 'mystery_box' && mounted) {
              setState(() => _tabIndex = 1);
            }
            return;
          }
          if (type == 'free_spin') {
            final int total = ((_user?['freeSpins'] as num?)?.toInt() ?? 0) + ((_user?['paidSpins'] as num?)?.toInt() ?? 0);
            if (total > 0) _spinWheel();
          } else if (type == 'cash') {
            setState(() => _tabIndex = 2);
          } else if (type == 'coupon') {
            final String code = (reward['couponCode'] ?? _config?['couponCode'] ?? 'STAR50').toString();
            Clipboard.setData(ClipboardData(text: code));
            _snack('Coupon "$code" copy ho gaya!');
            setState(() => _tabIndex = 2);
          }
        },
      ),
    );
  }

  Future<void> _buySpins(int count) async {
    HapticFeedback.lightImpact();
    if (widget.isDemo) {
      final double price = (_config!['spinPrice'] as num).toDouble();
      final double cost = count * price;
      final double wallet = (_user!['wallet'] as num).toDouble();
      if (wallet < cost) {
        _snack('Wallet mein ₹$cost chahiye! Demo Admin tab se balance add karein.');
        return;
      }
      setState(() {
        _user!['wallet'] = wallet - cost;
        _user!['paidSpins'] = (_user!['paidSpins'] as num).toInt() + count;
        _user!['nextFreeSpinAt'] = null;
        _transactions.insert(0, {
          'id': 'TX${DateTime.now().millisecondsSinceEpoch}',
          'type': 'buy_spin',
          'amount': -cost,
          'status': 'approved',
          'note': '$count Spins kharide (₹$price/spin)',
        });
      });
      _snack('$count Spins kharid liye gaye!');
      return;
    }

    final res = await http.post(
      Uri.parse('${widget.serverUrl}/api/spin/buy'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'userId': widget.userId, 'count': count}),
    );
    final d = jsonDecode(res.body);
    _snack(d['ok'] == true ? '$count Spins kharid liye gaye!' : (d['message'] ?? 'Error'));
    _fetchState();
  }

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_id');
    await prefs.setBool('is_demo', false);
    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || _user == null || _config == null) {
      return Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.creamTop, AppColors.creamBottom],
            ),
          ),
          child: const Center(child: CircularProgressIndicator(color: AppColors.navy)),
        ),
      );
    }

    final double wallet = (_user!['wallet'] as num).toDouble();

    final List<Widget> tabs = [
      _buildSpinTab(),
      _buildFdTab(),
      _buildWalletTab(),
      if (widget.isDemo) _buildDemoAdminTab(),
    ];

    return Scaffold(
      key: _scaffoldKey,
      drawer: _buildDrawer(wallet),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.creamTop, AppColors.creamMid, AppColors.creamBottom],
          ),
        ),
        child: Column(
          children: [
            _buildTopHeader(wallet),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeIn,
                child: KeyedSubtree(
                  key: ValueKey<int>(_tabIndex),
                  child: tabs[_tabIndex],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNavBar(),
    );
  }

  Widget _buildTopHeader(double wallet) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.navyDark, AppColors.navy, AppColors.navyLight],
        ),
        boxShadow: [
          BoxShadow(color: Color(0x3608142C), blurRadius: 10, offset: Offset(0, 3)),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                icon: const Icon(Icons.menu_rounded, color: Colors.white, size: 28),
                onPressed: () => _scaffoldKey.currentState?.openDrawer(),
              ),
              const SizedBox(width: 4),
              const Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: StarSpinBrandLogo(scale: 1.0),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              BouncyTap(
                onTap: () => setState(() => _tabIndex = 2),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(10, 4, 4, 4),
                  decoration: BoxDecoration(
                    color: AppColors.navyDark,
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: AppColors.gold, width: 1.4),
                    boxShadow: const [
                      BoxShadow(color: Color(0x28F3C043), blurRadius: 8, spreadRadius: 0.5),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.account_balance_wallet, color: AppColors.gold, size: 19),
                      const SizedBox(width: 7),
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(end: wallet),
                        duration: const Duration(milliseconds: 500),
                        curve: Curves.easeOutCubic,
                        builder: (_, val, __) => Text(
                          '₹${val.toStringAsFixed(2)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        width: 26,
                        height: 26,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [AppColors.goldBright, AppColors.gold, AppColors.goldDark],
                          ),
                        ),
                        child: const Icon(Icons.add, color: AppColors.navyDark, size: 18),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDrawer(double wallet) {
    return Drawer(
      backgroundColor: AppColors.creamTop,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 48, 20, 22),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.navyDark, AppColors.navy],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const StarSpinBrandLogo(scale: 1.05),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const CrownAvatarBadge(size: 46),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _user!['name'].toString(),
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          Text(
                            'Wallet: ₹${wallet.toStringAsFixed(2)}',
                            style: const TextStyle(color: AppColors.goldBright, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.casino_outlined, color: AppColors.navy),
            title: const Text('Spin Wheel', style: TextStyle(color: AppColors.textDark, fontWeight: FontWeight.w600)),
            onTap: () {
              Navigator.pop(context);
              setState(() => _tabIndex = 0);
            },
          ),
          ListTile(
            leading: const Icon(Icons.trending_up_rounded, color: AppColors.navy),
            title: const Text('Fixed Interest', style: TextStyle(color: AppColors.textDark, fontWeight: FontWeight.w600)),
            onTap: () {
              Navigator.pop(context);
              setState(() => _tabIndex = 1);
            },
          ),
          ListTile(
            leading: const Icon(Icons.account_balance_wallet_outlined, color: AppColors.navy),
            title: const Text('Wallet & History', style: TextStyle(color: AppColors.textDark, fontWeight: FontWeight.w600)),
            onTap: () {
              Navigator.pop(context);
              setState(() => _tabIndex = 2);
            },
          ),
          if (widget.isDemo)
            ListTile(
              leading: const Icon(Icons.manage_accounts_outlined, color: AppColors.navy),
              title: const Text('Demo Admin', style: TextStyle(color: AppColors.textDark, fontWeight: FontWeight.w600)),
              onTap: () {
                Navigator.pop(context);
                setState(() => _tabIndex = 3);
              },
            ),
          if (!widget.isDemo)
            ListTile(
              leading: const Icon(Icons.refresh, color: AppColors.navy),
              title: const Text('Refresh Server Data', style: TextStyle(color: AppColors.textDark, fontWeight: FontWeight.w600)),
              onTap: () {
                Navigator.pop(context);
                _fetchState();
              },
            ),
          const Spacer(),
          const Divider(color: AppColors.cardBorder),
          ListTile(
            leading: const Icon(Icons.logout_rounded, color: Color(0xFFDC2626)),
            title: const Text('Logout', style: TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.bold)),
            onTap: () {
              Navigator.pop(context);
              _logout();
            },
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildBottomNavBar() {
    final items = <_NavTabItem>[
      const _NavTabItem(label: 'Spin Wheel', isWheel: true),
      const _NavTabItem(label: 'Fixed Interest', icon: Icons.trending_up_rounded),
      const _NavTabItem(label: 'Wallet', icon: Icons.account_balance_wallet),
      if (widget.isDemo) const _NavTabItem(label: 'Demo Admin', icon: Icons.manage_accounts),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.navyDark,
        border: Border(top: BorderSide(color: Color(0x33F3C043), width: 1)),
        boxShadow: [
          BoxShadow(color: Color(0x3608142C), blurRadius: 12, offset: Offset(0, -3)),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
          child: Row(
            children: List.generate(items.length, (i) {
              final bool active = _tabIndex == i;
              final item = items[i];
              return Expanded(
                child: Row(
                  children: [
                    if (i > 0)
                      Container(
                        width: 1,
                        height: 30,
                        color: (active || _tabIndex == i - 1) ? Colors.transparent : Colors.white12,
                      ),
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _tabIndex = i);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
                          decoration: BoxDecoration(
                            gradient: active
                                ? const LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [AppColors.goldBright, AppColors.gold],
                                  )
                                : null,
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: active
                                ? const [BoxShadow(color: Color(0x40F3C043), blurRadius: 8, offset: Offset(0, 2))]
                                : null,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (item.isWheel)
                                CustomPaint(
                                  size: const Size(24, 24),
                                  painter: _NavWheelIconPainter(
                                    color: active ? AppColors.navyDark : Colors.white,
                                  ),
                                )
                              else
                                Icon(
                                  item.icon,
                                  size: 24,
                                  color: active ? AppColors.navyDark : Colors.white,
                                ),
                              const SizedBox(height: 3),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  item.label,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                                    color: active ? AppColors.navyDark : Colors.white,
                                  ),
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
            }),
          ),
        ),
      ),
    );
  }

  String _formatDurationHMS(int ms) {
    final int totalSecs = max(0, (ms / 1000).ceil());
    final int h = totalSecs ~/ 3600;
    final int m = (totalSecs % 3600) ~/ 60;
    final int s = totalSecs % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  Widget _buildSpinTab() {
    final List segments = _config!['wheelSegments'];
    final List packs = _config!['spinPacks'] ?? [1, 5, 10];
    final num spinPrice = _config!['spinPrice'] ?? 10;
    final int freeSpins = (_user!['freeSpins'] as num).toInt();
    final int paidSpins = (_user!['paidSpins'] as num).toInt();
    final int totalSpins = freeSpins + paidSpins;
    final int? nextFreeAt = (_user!['nextFreeSpinAt'] as num?)?.toInt();
    final int nowMs = DateTime.now().millisecondsSinceEpoch;
    final int remMs = nextFreeAt != null ? max(0, nextFreeAt - nowMs) : 0;
    final bool showTimerBox = totalSpins <= 0;

    return Stack(
      children: [
        // Ambient botanical leaves background
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _ambientCtrl,
              builder: (_, __) => CustomPaint(
                painter: _BotanicalBgPainter(phase: _ambientCtrl.value * 2 * pi),
              ),
            ),
          ),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final double availH = constraints.maxHeight;
            final double nonWheelH = showTimerBox ? 274.0 : 216.0;
            final double wheelAreaH = (availH - nonWheelH).clamp(235.0, 354.0);

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: max(0.0, availH - 12)),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // User Profile Strip + Daily Bonus Button (compact, zero truncation)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                            decoration: BoxDecoration(
                              color: const Color(0xB3FFFFFF),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: const Color(0x55E7DAC2)),
                            ),
                            child: Row(
                              children: [
                                const CrownAvatarBadge(size: 36),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              alignment: Alignment.centerLeft,
                                              child: Text(
                                                _user!['name'].toString(),
                                                style: const TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w800,
                                                  color: AppColors.textDark,
                                                ),
                                              ),
                                            ),
                                          ),
                                          if (widget.isDemo)
                                            Container(
                                              margin: const EdgeInsets.only(left: 5),
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                              decoration: BoxDecoration(
                                                gradient: const LinearGradient(
                                                  colors: [AppColors.goldBright, AppColors.gold],
                                                ),
                                                borderRadius: BorderRadius.circular(10),
                                              ),
                                              child: const Text(
                                                'DEMO',
                                                style: TextStyle(
                                                  color: AppColors.navyDark,
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 1),
                                      Row(
                                        children: [
                                          SizedBox(
                                            width: 15,
                                            height: 12,
                                            child: CustomPaint(painter: _MiniCoinStackPainter()),
                                          ),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              alignment: Alignment.centerLeft,
                                              child: Text(
                                                'Spins: $totalSpins (Free: $freeSpins)',
                                                style: const TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.textDark,
                                                ),
                                              ),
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
                        ),
                        const SizedBox(width: 7),
                        BouncyTap(
                          onTap: _showDailyBonusSheet,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [AppColors.bonusPlumTop, AppColors.bonusPlumBottom],
                                  ),
                                  borderRadius: BorderRadius.circular(13),
                                  border: Border.all(color: const Color(0x66F3C043), width: 1),
                                  boxShadow: const [
                                    BoxShadow(color: Color(0x2E2D1A22), blurRadius: 8, offset: Offset(0, 3)),
                                  ],
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.card_giftcard_rounded, color: AppColors.goldBright, size: 16),
                                    SizedBox(width: 4),
                                    Text(
                                      'Daily Bonus',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                    Icon(Icons.chevron_right_rounded, color: Colors.white70, size: 16),
                                  ],
                                ),
                              ),
                              if (!_dailyBonusClaimed && (widget.isDemo || freeSpins > 0))
                                Positioned(
                                  top: -3,
                                  right: -3,
                                  child: Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEF4444),
                                      shape: BoxShape.circle,
                                      border: Border.all(color: AppColors.creamTop, width: 1.5),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),

                    // Responsive Luxury 3D Spin Wheel + Multi-Tier Pedestal + Top Shield Pointer
                    SizedBox(
                      height: wheelAreaH,
                      child: FittedBox(
                        fit: BoxFit.contain,
                        child: SizedBox(
                          width: 344,
                          height: 368,
                          child: Stack(
                            alignment: Alignment.topCenter,
                            children: [
                              Positioned(
                                bottom: 0,
                                child: CustomPaint(
                                  size: const Size(256, 66),
                                  painter: _PedestalStandPainter(),
                                ),
                              ),
                              Positioned(
                                top: 12,
                                child: Container(
                                  width: 324,
                                  height: 324,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(color: Color(0x451A1208), blurRadius: 22, offset: Offset(0, 10)),
                                    ],
                                  ),
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      AnimatedBuilder(
                                        animation: _ambientCtrl,
                                        builder: (_, __) => CustomPaint(
                                          size: const Size(324, 324),
                                          painter: LuxuryWheelPainter(
                                            segments: segments,
                                            angle: _currentAngle,
                                            bulbPhase: _ambientCtrl.value,
                                            isSpinning: _isSpinning,
                                          ),
                                        ),
                                      ),
                                      AnimatedBuilder(
                                        animation: _ambientCtrl,
                                        builder: (_, child) {
                                          final double pulse =
                                              _isSpinning ? 0.0 : (0.5 + 0.5 * sin(_ambientCtrl.value * 2 * pi));
                                          return Container(
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Color.fromARGB((60 + 50 * pulse).round(), 243, 192, 67),
                                                  blurRadius: 16 + 8 * pulse,
                                                  spreadRadius: 1 + 2 * pulse,
                                                ),
                                              ],
                                            ),
                                            child: child,
                                          );
                                        },
                                        child: BouncyTap(
                                          onTap: _spinWheel,
                                          child: const CenterSpinMedallion(size: 84),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 0,
                                child: AnimatedBuilder(
                                  animation: _pointerCtrl,
                                  builder: (_, child) {
                                    final double t = _pointerCtrl.value;
                                    final double kick = sin(t * pi) * (_isSpinning ? -0.26 : 0.0);
                                    return Transform.rotate(
                                      angle: kick,
                                      alignment: Alignment.topCenter,
                                      child: child,
                                    );
                                  },
                                  child: CustomPaint(
                                    size: const Size(44, 50),
                                    painter: _WheelPointerPainter(),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),

                    // Primary SPIN NOW Pill Button
                    BouncyTap(
                      onTap: _isSpinning ? null : _spinWheel,
                      child: Container(
                        width: double.infinity,
                        height: 46,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: _isSpinning
                                ? [const Color(0xFF1D355E), const Color(0xFF10213F)]
                                : [AppColors.navyLight, AppColors.navyDark],
                          ),
                          borderRadius: BorderRadius.circular(26),
                          border: Border.all(color: AppColors.gold, width: 2.2),
                          boxShadow: const [
                            BoxShadow(color: Color(0x3D0A1833), blurRadius: 12, offset: Offset(0, 4)),
                            BoxShadow(color: Color(0x28F3C043), blurRadius: 8, spreadRadius: 0.5),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Positioned.fill(
                                child: CustomPaint(painter: _DiamondPatternPainter()),
                              ),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (_isSpinning)
                                    const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.goldBright),
                                    )
                                  else
                                    const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 26),
                                  const SizedBox(width: 6),
                                  Text(
                                    _isSpinning ? 'GHOOM RAHA HAI...' : 'SPIN NOW',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.9,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Compact 24h Free Spin Cooldown Timer & Claim Strip
                    if (showTimerBox) ...[
                      const SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.navyLight, AppColors.navyDark],
                          ),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.gold, width: 1.5),
                          boxShadow: const [
                            BoxShadow(color: Color(0x280A1833), blurRadius: 8, offset: Offset(0, 3)),
                          ],
                        ),
                        child: remMs > 0
                            ? Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Row(
                                        children: [
                                          Icon(Icons.hourglass_bottom_rounded, color: AppColors.goldBright, size: 17),
                                          SizedBox(width: 5),
                                          Text(
                                            'Next Free Spin (24h)',
                                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12.5),
                                          ),
                                        ],
                                      ),
                                      Text(
                                        _formatDurationHMS(remMs),
                                        style: const TextStyle(
                                          color: AppColors.goldBright,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 15,
                                          letterSpacing: 0.8,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: LinearProgressIndicator(
                                      value: 1.0 - (remMs / 86400000).clamp(0.0, 1.0),
                                      minHeight: 4.5,
                                      backgroundColor: Colors.white12,
                                      valueColor: const AlwaysStoppedAnimation<Color>(AppColors.gold),
                                    ),
                                  ),
                                ],
                              )
                            : Row(
                                children: [
                                  const Icon(Icons.auto_awesome, color: AppColors.goldBright, size: 22),
                                  const SizedBox(width: 8),
                                  const Expanded(
                                    child: Text(
                                      '24h Complete! Free Spin Ready',
                                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13),
                                    ),
                                  ),
                                  BouncyTap(
                                    onTap: _claimFreeSpin,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [AppColors.goldBright, AppColors.gold],
                                        ),
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      child: const Text(
                                        'CLAIM SPIN',
                                        style: TextStyle(
                                          color: AppColors.navyDark,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 11.5,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ],

                    const SizedBox(height: 6),

                    // Compact Extra Spins Buy Card (always visible on same screen)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
                      decoration: BoxDecoration(
                        color: AppColors.cardSurface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.cardBorder, width: 1.2),
                        boxShadow: const [
                          BoxShadow(color: Color(0x16000000), blurRadius: 12, offset: Offset(0, 4)),
                        ],
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Transform.rotate(
                                angle: -0.22,
                                child: const Icon(Icons.confirmation_number, color: AppColors.navy, size: 19),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'Extra Spins Buy Karein (₹$spinPrice / Spin)',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
                                    color: AppColors.textDark,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (packs.length <= 3)
                            Row(
                              children: List.generate(packs.length, (idx) {
                                final int qty = (packs[idx] as num).toInt();
                                return Expanded(
                                  child: Padding(
                                    padding: EdgeInsets.only(
                                      left: idx == 0 ? 0 : 4,
                                      right: idx == packs.length - 1 ? 0 : 4,
                                    ),
                                    child: _buildSpinPackTile(qty, qty * spinPrice),
                                  ),
                                );
                              }),
                            )
                          else
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              alignment: WrapAlignment.center,
                              children: packs.map((p) {
                                final int qty = (p as num).toInt();
                                return SizedBox(
                                  width: 92,
                                  child: _buildSpinPackTile(qty, qty * spinPrice),
                                );
                              }).toList(),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildSpinPackTile(int qty, num totalCost) {
    return BouncyTap(
      onTap: () => _buySpins(qty),
      child: Container(
        padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.navyLight, AppColors.navyDark],
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.gold, width: 1.6),
          boxShadow: const [
            BoxShadow(color: Color(0x280A1833), blurRadius: 6, offset: Offset(0, 3)),
          ],
        ),
        child: Column(
          children: [
            Text(
              '$qty Spin',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 3),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColors.goldBright, AppColors.gold],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              alignment: Alignment.center,
              child: Text(
                '₹$totalCost',
                style: const TextStyle(
                  color: AppColors.navyDark,
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFdTab() {
    final List plans = _config!['fdPlans'] ?? [];
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Wallet Balance Fix Karein & Interest Kamayein',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textDark),
          ),
          const SizedBox(height: 4),
          const Text(
            'Apne wallet ke paise weekly ya monthly plan mein fix karein aur maturity par seedha wallet mein payout paayein.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
          const SizedBox(height: 14),
          ...plans.map((plan) => FdPlanCard(
                plan: plan,
                onInvest: (amount) async {
                  if (widget.isDemo) {
                    final double minA = (plan['minAmount'] as num).toDouble();
                    final double maxA = (plan['maxAmount'] as num).toDouble();
                    final double wallet = (_user!['wallet'] as num).toDouble();
                    if (amount < minA || amount > maxA) {
                      _snack('Amount ₹$minA se ₹$maxA ke beech dalein');
                      return;
                    }
                    if (wallet < amount) {
                      _snack('Wallet balance kam hai');
                      return;
                    }
                    final double rate = (plan['interestPercent'] as num).toDouble();
                    final int days = (plan['days'] as num).toInt();
                    final double maturity = amount + (amount * rate / 100);
                    final int now = DateTime.now().millisecondsSinceEpoch;

                    setState(() {
                      _user!['wallet'] = wallet - amount;
                      _fds.insert(0, {
                        'id': 'FD$now',
                        'planName': plan['name'],
                        'days': days,
                        'interestPercent': rate,
                        'principal': amount,
                        'maturityAmount': maturity,
                        'maturesAt': now + days * 86400000,
                        'status': 'active',
                      });
                      _transactions.insert(0, {
                        'id': 'TX$now',
                        'type': 'fd_lock',
                        'amount': -amount,
                        'status': 'approved',
                        'note': 'Fixed in ${plan['name']} ($rate% return)',
                      });
                    });
                    _snack('Balance Fixed! Demo Admin tab se aap isko Instant Mature karke claim test kar sakte hain.');
                    return;
                  }

                  final res = await http.post(
                    Uri.parse('${widget.serverUrl}/api/fd/create'),
                    headers: {'Content-Type': 'application/json'},
                    body: jsonEncode({
                      'userId': widget.userId,
                      'planId': plan['id'],
                      'amount': amount,
                    }),
                  );
                  final d = jsonDecode(res.body);
                  _snack(d['ok'] == true ? 'Balance Fixed Successfully!' : (d['message'] ?? 'Error'));
                  _fetchState();
                },
              )),
          const SizedBox(height: 18),
          const Text('Mere Active Fixed Plans', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.textDark)),
          const SizedBox(height: 8),
          if (_fds.isEmpty)
            const Text('Abhi koi fixed plan active nahi hai.', style: TextStyle(color: AppColors.textMuted)),
          ..._fds.map((fd) {
            final int maturesAt = (fd['maturesAt'] as num).toInt();
            final bool isMatured = DateTime.now().millisecondsSinceEpoch >= maturesAt;
            final bool isClaimed = fd['status'] == 'claimed';
            final Duration rem = Duration(milliseconds: max(0, maturesAt - DateTime.now().millisecondsSinceEpoch));

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardBorder),
                boxShadow: const [BoxShadow(color: Color(0x12000000), blurRadius: 8, offset: Offset(0, 3))],
              ),
              child: ListTile(
                title: Text(
                  '${fd['planName']} (${fd['interestPercent']}%)',
                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark),
                ),
                subtitle: Text(
                  'Fix: ₹${fd['principal']} → Milega: ₹${fd['maturityAmount']}\n'
                  '${isClaimed ? 'Claimed in Wallet' : (isMatured ? 'Maturity Complete!' : 'Bacha samay: ${rem.inDays}d ${rem.inHours % 24}h ${rem.inMinutes % 60}m')}',
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
                ),
                trailing: isClaimed
                    ? Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD1FAE5),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Text('Claimed', style: TextStyle(color: Color(0xFF065F46), fontWeight: FontWeight.bold, fontSize: 12)),
                      )
                    : ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isMatured ? AppColors.emerald : const Color(0xFFCBD5E1),
                          foregroundColor: isMatured ? Colors.white : AppColors.textMuted,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: isMatured
                            ? () async {
                                if (widget.isDemo) {
                                  final double matAmt = (fd['maturityAmount'] as num).toDouble();
                                  setState(() {
                                    fd['status'] = 'claimed';
                                    _user!['wallet'] = (_user!['wallet'] as num).toDouble() + matAmt;
                                    _transactions.insert(0, {
                                      'id': 'TX${DateTime.now().millisecondsSinceEpoch}',
                                      'type': 'fd_maturity',
                                      'amount': matAmt,
                                      'status': 'approved',
                                      'note': 'FD Maturity Claimed: ${fd['planName']}',
                                    });
                                  });
                                  _snack('₹$matAmt maturity amount wallet mein add ho gaya!');
                                  return;
                                }
                                final res = await http.post(
                                  Uri.parse('${widget.serverUrl}/api/fd/claim'),
                                  headers: {'Content-Type': 'application/json'},
                                  body: jsonEncode({'userId': widget.userId, 'fdId': fd['id']}),
                                );
                                final d = jsonDecode(res.body);
                                _snack(d['ok'] == true ? 'Maturity amount wallet mein add ho gaya!' : (d['message'] ?? 'Error'));
                                _fetchState();
                              }
                            : null,
                        child: Text(isMatured ? 'Claim' : 'Locked', style: const TextStyle(fontWeight: FontWeight.bold)),
                      ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildWalletTab() {
    final String adminUpi = _config!['upiId'] ?? 'merchant@upi';
    final num minDep = _config!['minDeposit'] ?? 50;
    final num minWdr = _config!['minWithdrawal'] ?? 100;
    final String customQr = _config!['qrImageUrl'] ?? '';
    final String qrUrl = customQr.isNotEmpty
        ? customQr
        : 'https://api.qrserver.com/v1/create-qr-code/?size=180x180&data=${Uri.encodeComponent('upi://pay?pa=$adminUpi&pn=SpinWin')}';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _luxuryCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Deposit Funds (Min ₹$minDep)',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.textDark),
                ),
                const SizedBox(height: 12),
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.gold, width: 1.5),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        qrUrl,
                        width: 145,
                        height: 145,
                        errorBuilder: (_, __, ___) => const Icon(Icons.qr_code_2, size: 120, color: AppColors.navy),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('UPI: $adminUpi', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.navy)),
                    IconButton(
                      icon: const Icon(Icons.copy, size: 18, color: AppColors.goldDark),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: adminUpi));
                        _snack('UPI ID Copy ho gaya');
                      },
                    ),
                  ],
                ),
                TextField(
                  controller: _depAmtCtrl,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: AppColors.textDark),
                  decoration: InputDecoration(labelText: 'Deposit Amount (Min ₹$minDep)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _utrCtrl,
                  style: const TextStyle(color: AppColors.textDark),
                  decoration: const InputDecoration(labelText: '12-Digit UTR / Ref No.'),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.emerald,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () async {
                      final double amt = double.tryParse(_depAmtCtrl.text) ?? 0;
                      final String utr = _utrCtrl.text.trim();
                      if (widget.isDemo) {
                        if (amt < minDep || utr.length < 4) {
                          _snack('Min ₹$minDep aur valid UTR dalein');
                          return;
                        }
                        setState(() {
                          _transactions.insert(0, {
                            'id': 'DEP${DateTime.now().millisecondsSinceEpoch}',
                            'type': 'deposit',
                            'amount': amt,
                            'utr': utr,
                            'status': 'pending',
                            'note': 'Deposit Request (UTR: $utr)',
                          });
                        });
                        _depAmtCtrl.clear();
                        _utrCtrl.clear();
                        _snack('Deposit request bhej di! Demo Admin tab mein jaakar Approve test karein.');
                        return;
                      }

                      final res = await http.post(
                        Uri.parse('${widget.serverUrl}/api/wallet/deposit'),
                        headers: {'Content-Type': 'application/json'},
                        body: jsonEncode({
                          'userId': widget.userId,
                          'amount': amt,
                          'utr': utr,
                        }),
                      );
                      final d = jsonDecode(res.body);
                      _snack(d['message'] ?? 'Submitted');
                      _depAmtCtrl.clear();
                      _utrCtrl.clear();
                      _fetchState();
                    },
                    child: const Text('SUBMIT DEPOSIT REQUEST', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _luxuryCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Withdraw Funds (Min ₹$minWdr)',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.textDark),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _wdrAmtCtrl,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: AppColors.textDark),
                  decoration: InputDecoration(labelText: 'Withdraw Amount (Min ₹$minWdr)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _upiCtrl,
                  style: const TextStyle(color: AppColors.textDark),
                  decoration: const InputDecoration(labelText: 'Aapka UPI ID (e.g. name@okaxis)'),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.navy,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(color: AppColors.gold, width: 1.5),
                      ),
                    ),
                    onPressed: () async {
                      final double amt = double.tryParse(_wdrAmtCtrl.text) ?? 0;
                      final String upi = _upiCtrl.text.trim();
                      if (widget.isDemo) {
                        final double wallet = (_user!['wallet'] as num).toDouble();
                        if (amt < minWdr || wallet < amt || !upi.contains('@')) {
                          _snack('Min ₹$minWdr, paryapt balance aur sahi UPI ID dalein');
                          return;
                        }
                        setState(() {
                          _user!['wallet'] = wallet - amt;
                          _transactions.insert(0, {
                            'id': 'WDR${DateTime.now().millisecondsSinceEpoch}',
                            'type': 'withdrawal',
                            'amount': amt,
                            'upiId': upi,
                            'status': 'pending',
                            'note': 'Withdrawal to $upi',
                          });
                        });
                        _wdrAmtCtrl.clear();
                        _upiCtrl.clear();
                        _snack('Withdrawal request submit! Demo Admin tab mein Approve/Reject test karein.');
                        return;
                      }

                      final res = await http.post(
                        Uri.parse('${widget.serverUrl}/api/wallet/withdraw'),
                        headers: {'Content-Type': 'application/json'},
                        body: jsonEncode({
                          'userId': widget.userId,
                          'amount': amt,
                          'upiId': upi,
                        }),
                      );
                      final d = jsonDecode(res.body);
                      _snack(d['message'] ?? 'Submitted');
                      _wdrAmtCtrl.clear();
                      _upiCtrl.clear();
                      _fetchState();
                    },
                    child: const Text('REQUEST WITHDRAWAL', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text('Recent Wallet & Prize History', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.textDark)),
          const SizedBox(height: 8),
          ..._prizeClaims.map((p) {
            final bool isCoupon = p['kind'] == 'coupon' || (p['couponCode'] ?? '').toString().isNotEmpty;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: ListTile(
                leading: Icon(
                  isCoupon ? Icons.confirmation_number_rounded : Icons.card_giftcard,
                  color: AppColors.goldDark,
                ),
                title: Text(
                  isCoupon ? '${p['prizeLabel']}' : 'Prize Claim: ${p['prizeLabel']}',
                  style: const TextStyle(color: AppColors.textDark, fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  isCoupon
                      ? '${p['couponTitle'] ?? ''} • Status: ${p['status'].toString().toUpperCase()}'
                      : 'Status: ${p['status'].toString().toUpperCase()}',
                  style: const TextStyle(color: AppColors.textMuted),
                ),
                trailing: isCoupon
                    ? IconButton(
                        icon: const Icon(Icons.copy, color: AppColors.navy, size: 20),
                        onPressed: () {
                          final code = (p['couponCode'] ?? '').toString();
                          Clipboard.setData(ClipboardData(text: code));
                          _snack('Coupon "$code" copy ho gaya!');
                        },
                      )
                    : null,
              ),
            );
          }),
          ..._transactions.map((t) {
            final num amt = t['amount'] as num;
            final bool positive = amt >= 0;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: ListTile(
                title: Text(t['note'] ?? t['type'], style: const TextStyle(color: AppColors.textDark, fontWeight: FontWeight.w600, fontSize: 13.5)),
                subtitle: Text('Status: ${t['status'].toString().toUpperCase()}', style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                trailing: Text(
                  '${positive ? '+' : ''}₹$amt',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                    color: positive ? AppColors.emerald : const Color(0xFFDC2626),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildDemoAdminTab() {
    final pendingTx = _transactions.where((t) => t['status'] == 'pending').toList();
    final activeFds = _fds.where((f) => f['status'] == 'active').toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Demo Admin Control Panel (Testing)',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.navy),
          ),
          const SizedBox(height: 4),
          const Text(
            'Yahan se aap bina backend ke Deposit/Withdraw approve, Spin rate change, aur FD ko instant mature karke test kar sakte hain.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 12.5),
          ),
          const SizedBox(height: 14),
          _luxuryCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Quick Wallet & Spin Controls', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.textDark)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.emerald, foregroundColor: Colors.white),
                      onPressed: () {
                        setState(() {
                          _user!['wallet'] = (_user!['wallet'] as num).toDouble() + 500;
                        });
                        _snack('+₹500 Demo Balance Add Ho Gaya');
                      },
                      child: const Text('+₹500 Wallet Add'),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.navy, foregroundColor: Colors.white),
                      onPressed: () {
                        setState(() {
                          _user!['freeSpins'] = (_user!['freeSpins'] as num).toInt() + 5;
                          _user!['nextFreeSpinAt'] = null;
                        });
                        _snack('+5 Free Spins Add Ho Gaye');
                      },
                      child: const Text('+5 Free Spins'),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.gold, foregroundColor: AppColors.navyDark),
                      onPressed: () {
                        setState(() {
                          _user!['freeSpins'] = 0;
                          _user!['paidSpins'] = 0;
                          _user!['nextFreeSpinAt'] = DateTime.now().millisecondsSinceEpoch - 1000;
                        });
                        _snack('Spins 0 & 24h Timer Complete! Spin Wheel tab par Claim button dekhein.');
                      },
                      child: const Text('Test 24h Claim Ready', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _spinRateCtrl,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(color: AppColors.textDark),
                        decoration: const InputDecoration(labelText: '1 Spin Rate (₹)', isDense: true),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.gold, foregroundColor: AppColors.navyDark),
                      onPressed: () {
                        final r = double.tryParse(_spinRateCtrl.text) ?? 10;
                        setState(() => _config!['spinPrice'] = r);
                        _snack('Spin rate ₹$r update ho gaya');
                      },
                      child: const Text('Update Rate', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _luxuryCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Mystery Box & Coupon Management', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.textDark)),
                const SizedBox(height: 4),
                const Text(
                  'Mystery Box jeetne par yeh amount seedha selected Fixed Interest plan mein invest hoga. Coupon jeetne par neeche wala coupon show hoga.',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _mysteryAmtCtrl,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: AppColors.textDark),
                  decoration: const InputDecoration(labelText: 'Mystery Box Investment Price (₹)', isDense: true),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: (_config!['fdPlans'] as List).any((p) => p['id'] == _selectedMysteryPlanId)
                      ? _selectedMysteryPlanId
                      : ((_config!['fdPlans'] as List).isNotEmpty ? (_config!['fdPlans'] as List).first['id'].toString() : null),
                  dropdownColor: AppColors.cardSurface,
                  style: const TextStyle(color: AppColors.textDark, fontWeight: FontWeight.w600, fontSize: 13.5),
                  decoration: const InputDecoration(labelText: 'Target Fixed Interest Plan', isDense: true),
                  items: (_config!['fdPlans'] as List).map<DropdownMenuItem<String>>((p) {
                    return DropdownMenuItem<String>(
                      value: p['id'].toString(),
                      child: Text('${p['name']} (${p['days']}d • +${p['interestPercent']}%)'),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedMysteryPlanId = val);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _couponCodeCtrl,
                  style: const TextStyle(color: AppColors.textDark, fontWeight: FontWeight.bold),
                  decoration: const InputDecoration(labelText: 'Coupon Code (e.g. STAR50)', isDense: true),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _couponTitleCtrl,
                  style: const TextStyle(color: AppColors.textDark),
                  decoration: const InputDecoration(labelText: 'Coupon Offer Title', isDense: true),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _couponDescCtrl,
                  style: const TextStyle(color: AppColors.textDark),
                  decoration: const InputDecoration(labelText: 'Coupon Description', isDense: true),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.navy, foregroundColor: Colors.white),
                    onPressed: () {
                      final mAmt = double.tryParse(_mysteryAmtCtrl.text) ?? 50;
                      setState(() {
                        _config!['mysteryBoxAmount'] = mAmt > 0 ? mAmt : 50;
                        _config!['mysteryBoxPlanId'] = _selectedMysteryPlanId;
                        _config!['couponCode'] = _couponCodeCtrl.text.trim().isEmpty ? 'STAR50' : _couponCodeCtrl.text.trim();
                        _config!['couponTitle'] = _couponTitleCtrl.text.trim();
                        _config!['couponDescription'] = _couponDescCtrl.text.trim();
                      });
                      _snack('Mystery Box (₹${_config!['mysteryBoxAmount']}) & Coupon "${_config!['couponCode']}" saved!');
                    },
                    child: const Text('Save Mystery Box & Coupon', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _luxuryCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Pending Deposit / Withdrawal Approvals', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.textDark)),
                const SizedBox(height: 8),
                if (pendingTx.isEmpty)
                  const Text('Koi pending request nahi hai.', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                ...pendingTx.map((t) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${t['type'].toString().toUpperCase()} — ₹${t['amount']}', style: const TextStyle(color: AppColors.textDark, fontWeight: FontWeight.w700)),
                      subtitle: Text(t['note'] ?? '', style: const TextStyle(color: AppColors.textMuted)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.check_circle, color: AppColors.emerald),
                            onPressed: () {
                              setState(() {
                                t['status'] = 'approved';
                                if (t['type'] == 'deposit') {
                                  _user!['wallet'] = (_user!['wallet'] as num).toDouble() + (t['amount'] as num).toDouble();
                                }
                              });
                              _snack('Approved!');
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.cancel, color: Color(0xFFDC2626)),
                            onPressed: () {
                              setState(() {
                                t['status'] = 'rejected';
                                if (t['type'] == 'withdrawal') {
                                  _user!['wallet'] = (_user!['wallet'] as num).toDouble() + (t['amount'] as num).toDouble();
                                }
                              });
                              _snack('Rejected!');
                            },
                          ),
                        ],
                      ),
                    )),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _luxuryCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Active Fixed Deposits (Instant Mature Test)', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.textDark)),
                const SizedBox(height: 8),
                if (activeFds.isEmpty)
                  const Text('Koi active FD nahi hai.', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                ...activeFds.map((f) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${f['planName']} (₹${f['principal']} → ₹${f['maturityAmount']})', style: const TextStyle(color: AppColors.textDark, fontWeight: FontWeight.w600)),
                      trailing: ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.gold, foregroundColor: AppColors.navyDark),
                        onPressed: () {
                          setState(() {
                            f['maturesAt'] = DateTime.now().millisecondsSinceEpoch - 1000;
                          });
                          _snack('FD Mature ho gayi! Ab Fixed Interest tab mein jaakar Claim dabayein.');
                        },
                        child: const Text('Instant Mature', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    )),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _luxuryCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Add New Interest Plan (Weekly / Monthly)', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.textDark)),
                const SizedBox(height: 10),
                TextField(
                  controller: _planNameCtrl,
                  style: const TextStyle(color: AppColors.textDark),
                  decoration: const InputDecoration(labelText: 'Plan Name (e.g. 15 Days Special)', isDense: true),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _planDaysCtrl,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(color: AppColors.textDark),
                        decoration: const InputDecoration(labelText: 'Days (e.g. 7)', isDense: true),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _planRateCtrl,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(color: AppColors.textDark),
                        decoration: const InputDecoration(labelText: 'Interest % (e.g. 15)', isDense: true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.navy, foregroundColor: Colors.white),
                    onPressed: () {
                      final name = _planNameCtrl.text.trim();
                      final days = int.tryParse(_planDaysCtrl.text) ?? 0;
                      final rate = double.tryParse(_planRateCtrl.text) ?? 0;
                      if (name.isEmpty || days <= 0 || rate <= 0) {
                        _snack('Plan name, days aur interest % bharein');
                        return;
                      }
                      setState(() {
                        (_config!['fdPlans'] as List).add({
                          'id': 'plan_${DateTime.now().millisecondsSinceEpoch}',
                          'name': name,
                          'days': days,
                          'interestPercent': rate,
                          'minAmount': 50,
                          'maxAmount': 50000,
                          'active': true,
                        });
                      });
                      _planNameCtrl.clear();
                      _planDaysCtrl.clear();
                      _planRateCtrl.clear();
                      _snack('Naya plan Fixed Interest tab mein add ho gaya!');
                    },
                    child: const Text('+ Add Plan', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _luxuryCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder, width: 1.2),
        boxShadow: const [
          BoxShadow(color: Color(0x14000000), blurRadius: 12, offset: Offset(0, 4)),
        ],
      ),
      child: child,
    );
  }
}

class _NavTabItem {
  final String label;
  final IconData? icon;
  final bool isWheel;
  const _NavTabItem({required this.label, this.icon, this.isWheel = false});
}

class FdPlanCard extends StatefulWidget {
  final Map<String, dynamic> plan;
  final Function(double) onInvest;
  const FdPlanCard({super.key, required this.plan, required this.onInvest});

  @override
  State<FdPlanCard> createState() => _FdPlanCardState();
}

class _FdPlanCardState extends State<FdPlanCard> {
  final _amtCtrl = TextEditingController(text: '100');

  @override
  void dispose() {
    _amtCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double amt = double.tryParse(_amtCtrl.text) ?? 0;
    final double rate = (widget.plan['interestPercent'] as num).toDouble();
    final double returnAmt = amt + (amt * rate / 100);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder, width: 1.2),
        boxShadow: const [
          BoxShadow(color: Color(0x14000000), blurRadius: 12, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  widget.plan['name'],
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.textDark),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFD1FAE5),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '+${widget.plan['interestPercent']}% in ${widget.plan['days']} Days',
                  style: const TextStyle(color: Color(0xFF047857), fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Limit: ₹${widget.plan['minAmount']} - ₹${widget.plan['maxAmount']}',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _amtCtrl,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: AppColors.textDark, fontWeight: FontWeight.w700),
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(labelText: 'Fix Amount (₹)', isDense: true),
                ),
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text('Maturity Return', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                  Text(
                    '₹${returnAmt.toStringAsFixed(2)}',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.goldDark),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          BouncyTap(
            onTap: () => widget.onInvest(amt),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 13),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [AppColors.navyLight, AppColors.navyDark]),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.gold, width: 1.5),
              ),
              alignment: Alignment.center,
              child: const Text(
                'FIX WALLET BALANCE NOW',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class BouncyTap extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  const BouncyTap({super.key, required this.child, this.onTap});

  @override
  State<BouncyTap> createState() => _BouncyTapState();
}

class _BouncyTapState extends State<BouncyTap> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null ? null : (_) => setState(() => _pressed = true),
      onTapUp: widget.onTap == null ? null : (_) => setState(() => _pressed = false),
      onTapCancel: widget.onTap == null ? null : () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

class StarSpinBrandLogo extends StatelessWidget {
  final double scale;
  const StarSpinBrandLogo({super.key, this.scale = 1.0});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CustomPaint(
          size: Size(30 * scale, 28 * scale),
          painter: _StarLogoEmblemPainter(),
        ),
        SizedBox(width: 4 * scale),
        RichText(
          text: TextSpan(
            style: TextStyle(
              fontSize: 19 * scale,
              fontWeight: FontWeight.w900,
              fontStyle: FontStyle.italic,
              letterSpacing: 0.4,
            ),
            children: const [
              TextSpan(text: 'STAR ', style: TextStyle(color: Colors.white)),
              TextSpan(text: 'SPIN', style: TextStyle(color: AppColors.goldBright)),
            ],
          ),
        ),
      ],
    );
  }
}

class _StarLogoEmblemPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.48, size.height * 0.52);
    final double rOuter = size.height * 0.48;
    final double rInner = rOuter * 0.43;

    final starPath = _buildStarPath(center, rOuter, rInner, -pi / 2 + 0.14);
    final goldStroke = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.goldBright, AppColors.gold, AppColors.goldDark],
      ).createShader(Offset.zero & size)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeJoin = StrokeJoin.round;

    final fillPaint = Paint()
      ..color = AppColors.navyDark
      ..style = PaintingStyle.fill;

    canvas.drawPath(starPath, fillPaint);
    canvas.drawPath(starPath, goldStroke);

    final swooshPaint = Paint()
      ..color = AppColors.goldBright
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(center: center, width: size.width * 0.96, height: size.height * 0.62),
      0.2,
      2.3,
      false,
      swooshPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class CrownAvatarBadge extends StatelessWidget {
  final double size;
  const CrownAvatarBadge({super.key, this.size = 46});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(2.5),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.goldBright, AppColors.gold, AppColors.goldDark],
        ),
        boxShadow: [
          BoxShadow(color: Color(0x280A1833), blurRadius: 6, offset: Offset(0, 3)),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const RadialGradient(
            colors: [AppColors.navyLight, AppColors.navyDark],
          ),
          border: Border.all(color: const Color(0x66FFE594), width: 1.2),
        ),
        child: CustomPaint(painter: _CrownPainter()),
      ),
    );
  }
}

class _CrownPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * 0.25, h * 0.67)
      ..lineTo(w * 0.20, h * 0.40)
      ..lineTo(w * 0.37, h * 0.52)
      ..lineTo(w * 0.50, h * 0.30)
      ..lineTo(w * 0.63, h * 0.52)
      ..lineTo(w * 0.80, h * 0.40)
      ..lineTo(w * 0.75, h * 0.67)
      ..close();

    final goldPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [AppColors.goldBright, AppColors.gold, AppColors.goldDark],
      ).createShader(Offset.zero & size);

    canvas.drawPath(path, goldPaint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.24, h * 0.70, w * 0.52, h * 0.08), const Radius.circular(3)),
      goldPaint,
    );
    canvas.drawCircle(Offset(w * 0.50, h * 0.27), w * 0.04, goldPaint);
    canvas.drawCircle(Offset(w * 0.20, h * 0.37), w * 0.035, goldPaint);
    canvas.drawCircle(Offset(w * 0.80, h * 0.37), w * 0.035, goldPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class CenterSpinMedallion extends StatelessWidget {
  final double size;
  const CenterSpinMedallion({super.key, this.size = 92});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _CenterMedallionPainter()),
    );
  }
}

class _CenterMedallionPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Outer metallic gold ring
    final goldRing = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.goldBright, AppColors.gold, AppColors.goldDark, AppColors.goldBright],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, goldRing);

    // Inner dark navy medallion disc
    final innerR = radius * 0.87;
    final navyDisc = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.25, -0.35),
        radius: 1.0,
        colors: [AppColors.navyLight, AppColors.navy, AppColors.navyDark],
      ).createShader(Rect.fromCircle(center: center, radius: innerR));
    canvas.drawCircle(center, innerR, navyDisc);

    // Subtle inner hairline gold border
    canvas.drawCircle(
      center,
      innerR - 2.2,
      Paint()
        ..color = const Color(0x55FFE594)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // Gold 5-pointed star at top
    final starPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [AppColors.goldBright, AppColors.gold],
      ).createShader(Rect.fromCircle(center: Offset(center.dx, center.dy - innerR * 0.48), radius: 9));
    canvas.drawPath(
      _buildStarPath(Offset(center.dx, center.dy - innerR * 0.48), 8.2, 3.4, -pi / 2),
      starPaint,
    );

    // Laurel wreath arcs left & right (tucked neatly clear of "SPIN" text)
    final leafPaint = Paint()
      ..color = AppColors.gold
      ..style = PaintingStyle.fill;
    for (final side in [-1.0, 1.0]) {
      for (int i = 0; i < 6; i++) {
        final double t = i / 5.0;
        final double a = (pi * 0.56 - t * pi * 0.58) * side;
        final double arcAngle = pi / 2 + a;
        final double leafR = innerR * 0.77;
        final pos = Offset(
          center.dx + leafR * cos(arcAngle),
          center.dy + leafR * sin(arcAngle),
        );
        canvas.save();
        canvas.translate(pos.dx, pos.dy);
        canvas.rotate(arcAngle + (side > 0 ? 0.5 : -0.5));
        canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 3.4, height: 6.8), leafPaint);
        canvas.restore();
      }
    }

    // Center "SPIN" text
    final tp = TextPainter(
      text: const TextSpan(
        text: 'SPIN',
        style: TextStyle(
          color: Colors.white,
          fontSize: 17,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.7,
          shadows: [Shadow(color: Colors.black54, blurRadius: 4, offset: Offset(0, 1))],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2 + 5));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _WheelPointerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final shadowPath = Path()
      ..moveTo(w * 0.5, h * 0.96)
      ..quadraticBezierTo(w * 0.08, h * 0.48, w * 0.08, h * 0.22)
      ..quadraticBezierTo(w * 0.08, h * 0.04, w * 0.5, h * 0.04)
      ..quadraticBezierTo(w * 0.92, h * 0.04, w * 0.92, h * 0.22)
      ..quadraticBezierTo(w * 0.92, h * 0.48, w * 0.5, h * 0.96)
      ..close();

    canvas.drawShadow(shadowPath, Colors.black, 6, false);

    final rimPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [AppColors.goldBright, AppColors.gold, AppColors.goldDark],
      ).createShader(Offset.zero & size);
    canvas.drawPath(shadowPath, rimPaint);

    final innerPath = Path()
      ..moveTo(w * 0.5, h * 0.85)
      ..quadraticBezierTo(w * 0.17, h * 0.44, w * 0.17, h * 0.24)
      ..quadraticBezierTo(w * 0.17, h * 0.11, w * 0.5, h * 0.11)
      ..quadraticBezierTo(w * 0.83, h * 0.11, w * 0.83, h * 0.24)
      ..quadraticBezierTo(w * 0.83, h * 0.44, w * 0.5, h * 0.85)
      ..close();

    final innerPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF7B5636), Color(0xFF4F341D)],
      ).createShader(Offset.zero & size);
    canvas.drawPath(innerPath, innerPaint);

    final starPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [AppColors.goldBright, AppColors.gold],
      ).createShader(Offset.zero & size);
    canvas.drawPath(
      _buildStarPath(Offset(w * 0.5, h * 0.36), 8.0, 3.4, -pi / 2),
      starPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PedestalStandPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Ground soft shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w / 2, h * 0.84), width: w * 0.94, height: h * 0.30),
      Paint()
        ..color = const Color(0x45231509)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );

    final tiers = [
      (cy: h * 0.73, width: w * 0.88, height: h * 0.34, topC: const Color(0xFF6B4D2B), botC: const Color(0xFF2D1D0E)),
      (cy: h * 0.55, width: w * 0.72, height: h * 0.32, topC: const Color(0xFF7D5A31), botC: const Color(0xFF392513)),
      (cy: h * 0.38, width: w * 0.56, height: h * 0.30, topC: const Color(0xFF8F683A), botC: const Color(0xFF472F18)),
    ];

    for (final tier in tiers) {
      final rect = Rect.fromCenter(center: Offset(w / 2, tier.cy), width: tier.width, height: tier.height);
      canvas.drawOval(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [tier.topC, tier.botC],
          ).createShader(rect),
      );
      canvas.drawOval(
        rect,
        Paint()
          ..shader = const LinearGradient(
            colors: [AppColors.goldDark, AppColors.goldBright, AppColors.goldDark],
          ).createShader(rect)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.1,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class LuxuryWheelPainter extends CustomPainter {
  final List segments;
  final double angle;
  final double bulbPhase;
  final bool isSpinning;

  LuxuryWheelPainter({
    required this.segments,
    required this.angle,
    required this.bulbPhase,
    required this.isSpinning,
  });

  static const Map<String, Color> _legacyPaletteUpgrade = {
    'EF5350': Color(0xFFEE6E63),
    '26A69A': Color(0xFF189488),
    '42A5F5': Color(0xFF1682D4),
    '66BB6A': Color(0xFF369348),
    'FFA726': Color(0xFFF9CE63),
    'AB47BC': Color(0xFFB59FDF),
    '5C6BC0': Color(0xFF8349BE),
    'EC407A': Color(0xFFE25B88),
  };

  Color _resolveSegmentColor(String hex) {
    final clean = hex.replaceAll('#', '').toUpperCase();
    if (_legacyPaletteUpgrade.containsKey(clean)) {
      return _legacyPaletteUpgrade[clean]!;
    }
    return Color(int.parse('FF$clean', radix: 16));
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (segments.isEmpty) return;

    final center = Offset(size.width / 2, size.height / 2);
    final double outerRadius = size.width / 2;
    final double bezelWidth = outerRadius * 0.135;
    final double wheelRadius = outerRadius - bezelWidth;
    final double sweep = (2 * pi) / segments.length;

    // 1. Outer Navy & Gold Bezel
    canvas.drawCircle(
      center,
      outerRadius,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.goldBright, AppColors.gold, AppColors.goldDark],
        ).createShader(Rect.fromCircle(center: center, radius: outerRadius)),
    );

    canvas.drawCircle(
      center,
      outerRadius - 2.8,
      Paint()
        ..shader = const RadialGradient(
          colors: [AppColors.navyLight, AppColors.navy, AppColors.navyDark],
        ).createShader(Rect.fromCircle(center: center, radius: outerRadius - 2.8)),
    );

    // 2. 24 Animated Glowing Golden Marquee Bulbs on Bezel
    const int bulbCount = 24;
    final double bulbRingR = outerRadius - bezelWidth * 0.5;
    for (int b = 0; b < bulbCount; b++) {
      final double bAngle = -pi / 2 + (b * 2 * pi / bulbCount) + (isSpinning ? angle * 0.25 : 0);
      final pos = Offset(center.dx + bulbRingR * cos(bAngle), center.dy + bulbRingR * sin(bAngle));

      final double wave = isSpinning
          ? (0.5 + 0.5 * sin(bulbPhase * 12 * pi + b * 1.2))
          : (0.55 + 0.45 * sin(bulbPhase * 2 * pi + b * 0.65));

      canvas.drawCircle(
        pos,
        7.0,
        Paint()
          ..color = Color.fromARGB((95 + 100 * wave).round(), 255, 224, 130)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      canvas.drawCircle(
        pos,
        3.6,
        Paint()
          ..shader = RadialGradient(
            colors: [
              Colors.white,
              Color.lerp(AppColors.gold, AppColors.goldBright, wave)!,
              AppColors.goldDark,
            ],
            stops: const [0.15, 0.65, 1.0],
          ).createShader(Rect.fromCircle(center: pos, radius: 3.6)),
      );
    }

    // 3. Draw Rotating Pie Slices
    final wheelRect = Rect.fromCircle(center: center, radius: wheelRadius);
    for (int i = 0; i < segments.length; i++) {
      final seg = segments[i];
      final Color base = _resolveSegmentColor(seg['color'] ?? '#1682D4');
      final Color lighter = Color.lerp(base, Colors.white, 0.16)!;
      final Color deeper = Color.lerp(base, Colors.black, 0.16)!;

      final double startAngle = -pi / 2 - sweep / 2 + i * sweep + angle;

      final slicePaint = Paint()
        ..shader = RadialGradient(
          center: Alignment.center,
          radius: 1.0,
          colors: [deeper, base, lighter],
          stops: const [0.22, 0.65, 1.0],
        ).createShader(wheelRect);

      canvas.drawArc(wheelRect, startAngle, sweep, true, slicePaint);
    }

    // 4. Slice Divider Lines (Crisp light gold/cream lines)
    final dividerPaint = Paint()
      ..color = const Color(0xCCFFF4D2)
      ..strokeWidth = 1.4;
    for (int i = 0; i < segments.length; i++) {
      final double startAngle = -pi / 2 - sweep / 2 + i * sweep + angle;
      canvas.drawLine(
        center,
        Offset(center.dx + wheelRadius * cos(startAngle), center.dy + wheelRadius * sin(startAngle)),
        dividerPaint,
      );
    }

    // 5. Inner Gold Bezel Ring separating wheel from navy rim
    canvas.drawCircle(
      center,
      wheelRadius,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.goldBright, AppColors.gold, AppColors.goldDark],
        ).createShader(wheelRect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0,
    );

    // 6. Upright Prize Icons & Compact Labels inside each rotating wedge
    final bool denseWheel = segments.length >= 12;
    for (int i = 0; i < segments.length; i++) {
      final seg = segments[i];
      final Color base = _resolveSegmentColor(seg['color'] ?? '#1682D4');
      final bool darkInk = base.computeLuminance() > 0.48;
      final double midAngle = -pi / 2 + i * sweep + angle;

      final double iconR = wheelRadius * (denseWheel ? 0.82 : 0.72);
      final double textR = wheelRadius * (denseWheel ? 0.60 : 0.50);

      final Offset iconPos = Offset(center.dx + iconR * cos(midAngle), center.dy + iconR * sin(midAngle));
      final Offset textPos = Offset(center.dx + textR * cos(midAngle), center.dy + textR * sin(midAngle));

      final String iconType = (seg['icon'] ?? '').toString();
      final String rawLabel = (seg['label'] ?? '').toString();
      final String displayLabel = _formatWheelLabel(rawLabel, denseWheel);

      canvas.save();
      canvas.translate(iconPos.dx, iconPos.dy);
      if (denseWheel) {
        canvas.scale(0.62, 0.62);
      }
      _drawSliceIcon(canvas, iconType, Offset.zero);
      canvas.restore();

      final double fontSize = _calcLabelFontSize(displayLabel, denseWheel);
      final tp = TextPainter(
        text: TextSpan(
          text: displayLabel,
          style: TextStyle(
            color: darkInk ? AppColors.navyDark : Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: fontSize,
            height: 1.0,
            shadows: darkInk
                ? null
                : const [Shadow(color: Color(0xAA000000), blurRadius: 3, offset: Offset(0, 1))],
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout();

      tp.paint(canvas, Offset(textPos.dx - tp.width / 2, textPos.dy - tp.height / 2));
    }
  }

  String _formatWheelLabel(String raw, bool dense) {
    if (!dense) return raw;
    if (raw == 'Mystery Box') return 'Mystery\nBox';
    if (raw == 'Free Spin') return 'Free\nSpin';
    if (raw == 'Smart TV') return 'Smart\nTV';
    if (raw == 'Better Luck Next Time') return 'Better\nLuck\nNext Time';
    if (raw == 'Headphone') return 'Head-\nphone';
    return raw;
  }

  double _calcLabelFontSize(String label, bool dense) {
    if (!dense) return label.length > 4 ? 13.0 : 15.0;
    if (label.contains('Next Time')) return 6.2;
    if (label.contains('\n')) return 7.4;
    if (label.length >= 7) return 7.6;
    if (label.length >= 5) return 8.2;
    return 9.8;
  }

  void _drawSliceIcon(Canvas canvas, String iconType, Offset pos) {
    switch (iconType) {
      case 'mobile':
        _drawPhoneIcon(canvas, pos);
        break;
      case 'bike':
        _drawBikeIcon(canvas, pos);
        break;
      case 'car':
        _drawCarIcon(canvas, pos);
        break;
      case 'coupon':
        _drawCouponIcon(canvas, pos);
        break;
      case 'headphone':
        _drawHeadphoneIcon(canvas, pos);
        break;
      case 'mystery_box':
        _drawMysteryBoxIcon(canvas, pos);
        break;
      case 'free_spin':
        _drawFreeSpinIcon(canvas, pos);
        break;
      case 'laptop':
        _drawLaptopIcon(canvas, pos);
        break;
      case 'earbuds':
        _drawEarbudsIcon(canvas, pos);
        break;
      case 'smart_tv':
        _drawSmartTvIcon(canvas, pos);
        break;
      case 'better_luck':
        _drawBetterLuckIcon(canvas, pos);
        break;
      default:
        final int stackCount = (iconType == 'coin_500' || iconType == 'coin_100' || iconType == 'coin_50') ? 3 : 2;
        _drawGoldCoinStack(canvas, pos, stackCount);
    }
  }

  void _drawCouponIcon(Canvas canvas, Offset pos) {
    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    canvas.rotate(-0.22);
    final ticketRect = Rect.fromCenter(center: Offset.zero, width: 32, height: 20);
    canvas.drawRRect(
      RRect.fromRectAndRadius(ticketRect.shift(const Offset(1.5, 2.5)), const Radius.circular(4)),
      Paint()..color = const Color(0x45000000),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(ticketRect, const Radius.circular(4)),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFFFEE99), Color(0xFFF3C043)],
        ).createShader(ticketRect),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(ticketRect, const Radius.circular(4)),
      Paint()
        ..color = const Color(0xFFB47812)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    // Ticket notches
    canvas.drawCircle(const Offset(-16, 0), 3.2, Paint()..color = const Color(0xFF66349E));
    canvas.drawCircle(const Offset(16, 0), 3.2, Paint()..color = const Color(0xFF66349E));

    final tp = TextPainter(
      text: const TextSpan(
        text: '%',
        style: TextStyle(color: AppColors.navyDark, fontSize: 13, fontWeight: FontWeight.w900),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
  }

  void _drawHeadphoneIcon(Canvas canvas, Offset pos) {
    // Shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset(pos.dx, pos.dy + 13), width: 28, height: 6),
      Paint()..color = const Color(0x40000000),
    );
    // Headband arc
    canvas.drawArc(
      Rect.fromCenter(center: Offset(pos.dx, pos.dy + 2), width: 26, height: 26),
      pi,
      pi,
      false,
      Paint()
        ..color = const Color(0xFFF1F5F9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.8
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawArc(
      Rect.fromCenter(center: Offset(pos.dx, pos.dy + 2), width: 26, height: 26),
      pi + 0.5,
      pi - 1.0,
      false,
      Paint()
        ..color = AppColors.navyDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.0
        ..strokeCap = StrokeCap.round,
    );
    // Left & right earcups
    for (final side in [-1.0, 1.0]) {
      final cup = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(pos.dx + side * 12.5, pos.dy + 5), width: 7.5, height: 14),
        const Radius.circular(3.5),
      );
      canvas.drawRRect(cup, Paint()..color = AppColors.navyDark);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(pos.dx + side * 11.2, pos.dy + 5), width: 3.5, height: 11),
          const Radius.circular(2),
        ),
        Paint()..color = const Color(0xFF38BDF8),
      );
    }
  }

  void _drawMysteryBoxIcon(Canvas canvas, Offset pos) {
    // Shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset(pos.dx, pos.dy + 13), width: 30, height: 7),
      Paint()..color = const Color(0x45000000),
    );
    // Box body
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(pos.dx, pos.dy + 3), width: 24, height: 18),
      const Radius.circular(3),
    );
    canvas.drawRRect(
      bodyRect,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFEF4444), Color(0xFFB91C1C)],
        ).createShader(bodyRect.outerRect),
    );
    // Box lid
    final lidRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(pos.dx, pos.dy - 6), width: 27, height: 7),
      const Radius.circular(2.5),
    );
    canvas.drawRRect(lidRect, Paint()..color = const Color(0xFFDC2626));
    // Gold ribbons
    final goldPaint = Paint()..color = AppColors.goldBright;
    canvas.drawRect(Rect.fromCenter(center: Offset(pos.dx, pos.dy + 0.5), width: 5, height: 22), goldPaint);
    canvas.drawRect(Rect.fromCenter(center: Offset(pos.dx, pos.dy + 3), width: 24, height: 4), goldPaint);
    // Top bow loops
    canvas.drawOval(
      Rect.fromCenter(center: Offset(pos.dx - 4.5, pos.dy - 11.5), width: 7, height: 5),
      Paint()
        ..color = AppColors.goldBright
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(pos.dx + 4.5, pos.dy - 11.5), width: 7, height: 5),
      Paint()
        ..color = AppColors.goldBright
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
  }

  void _drawFreeSpinIcon(Canvas canvas, Offset pos) {
    final p = Paint()
      ..color = AppColors.goldBright
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    final rect = Rect.fromCircle(center: pos, radius: 11);
    canvas.drawArc(rect, -pi * 0.85, pi * 0.72, false, p);
    canvas.drawArc(rect, pi * 0.15, pi * 0.72, false, p);
    final fill = Paint()..color = AppColors.goldBright;
    // Arrow heads
    final topArrow = Path()
      ..moveTo(pos.dx + 10, pos.dy - 11)
      ..lineTo(pos.dx + 14, pos.dy - 3)
      ..lineTo(pos.dx + 5, pos.dy - 4)
      ..close();
    final botArrow = Path()
      ..moveTo(pos.dx - 10, pos.dy + 11)
      ..lineTo(pos.dx - 14, pos.dy + 3)
      ..lineTo(pos.dx - 5, pos.dy + 4)
      ..close();
    canvas.drawPath(topArrow, fill);
    canvas.drawPath(botArrow, fill);
  }

  void _drawLaptopIcon(Canvas canvas, Offset pos) {
    // Shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset(pos.dx, pos.dy + 11), width: 34, height: 6),
      Paint()..color = const Color(0x40000000),
    );
    // Screen bezel
    final bezel = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(pos.dx, pos.dy - 2), width: 26, height: 17),
      const Radius.circular(2.5),
    );
    canvas.drawRRect(bezel, Paint()..color = const Color(0xFF0F172A));
    // Display
    final screen = Rect.fromCenter(center: Offset(pos.dx, pos.dy - 2), width: 22, height: 13);
    canvas.drawRect(
      screen,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF7DD3FC), Color(0xFF2563EB)],
        ).createShader(screen),
    );
    // Keyboard base
    final basePath = Path()
      ..moveTo(pos.dx - 14, pos.dy + 7)
      ..lineTo(pos.dx + 14, pos.dy + 7)
      ..lineTo(pos.dx + 17, pos.dy + 11)
      ..lineTo(pos.dx - 17, pos.dy + 11)
      ..close();
    canvas.drawPath(basePath, Paint()..color = const Color(0xFFCBD5E1));
  }

  void _drawEarbudsIcon(Canvas canvas, Offset pos) {
    for (final side in [-1.0, 1.0]) {
      final cx = pos.dx + side * 7.5;
      // Stem
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, pos.dy + 5), width: 4.5, height: 14),
          const Radius.circular(2),
        ),
        Paint()..color = const Color(0xFFE2E8F0),
      );
      // Bud head
      canvas.drawCircle(Offset(cx - side * 1.5, pos.dy - 3), 5.5, Paint()..color = Colors.white);
      canvas.drawCircle(Offset(cx - side * 3.8, pos.dy - 3), 2.5, Paint()..color = const Color(0xFF334155));
    }
  }

  void _drawSmartTvIcon(Canvas canvas, Offset pos) {
    // TV Frame
    final frame = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(pos.dx, pos.dy - 2), width: 32, height: 20),
      const Radius.circular(2.5),
    );
    canvas.drawRRect(frame, Paint()..color = const Color(0xFF0F172A));
    // Display
    final screen = Rect.fromCenter(center: Offset(pos.dx, pos.dy - 2), width: 28, height: 16);
    canvas.drawRect(
      screen,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF38BDF8), Color(0xFF1D4ED8), Color(0xFF6D28D9)],
        ).createShader(screen),
    );
    // Stand legs
    final standP = Paint()
      ..color = const Color(0xFFCBD5E1)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(pos.dx - 7, pos.dy + 8), Offset(pos.dx - 11, pos.dy + 12), standP);
    canvas.drawLine(Offset(pos.dx + 7, pos.dy + 8), Offset(pos.dx + 11, pos.dy + 12), standP);
  }

  void _drawBetterLuckIcon(Canvas canvas, Offset pos) {
    // Crisp white/gold 4-leaf clover luck charm
    final cloverPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFFFFF), Color(0xFFBAE6FD)],
      ).createShader(Rect.fromCircle(center: pos, radius: 13));
    for (int k = 0; k < 4; k++) {
      final double a = pi / 4 + k * pi / 2;
      canvas.drawCircle(
        Offset(pos.dx + 5.5 * cos(a), pos.dy + 5.5 * sin(a)),
        5.5,
        cloverPaint,
      );
    }
    canvas.drawCircle(pos, 3.2, Paint()..color = AppColors.goldBright);
  }

  void _drawGoldCoinStack(Canvas canvas, Offset pos, int count) {
    // Shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset(pos.dx + 2, pos.dy + 9), width: 28, height: 11),
      Paint()..color = const Color(0x40000000),
    );
    for (int i = 0; i < count; i++) {
      final double dy = pos.dy + 5 - i * 4.5;
      final double dx = pos.dx + (i.isOdd ? -1.5 : 1.0);
      final edgeRect = Rect.fromCenter(center: Offset(dx, dy + 2.5), width: 22, height: 10);
      canvas.drawOval(edgeRect, Paint()..color = const Color(0xFFA86B0A));

      final faceRect = Rect.fromCenter(center: Offset(dx, dy), width: 22, height: 10);
      canvas.drawOval(
        faceRect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFF4AD), Color(0xFFF5C443), Color(0xFFD6941C)],
          ).createShader(faceRect),
      );
      canvas.drawOval(
        faceRect,
        Paint()
          ..color = const Color(0xFF9F6508)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8,
      );
      if (i == count - 1) {
        canvas.drawLine(
          Offset(dx - 3, dy),
          Offset(dx + 3, dy),
          Paint()
            ..color = const Color(0xFFB3740D)
            ..strokeWidth = 1.2,
        );
      }
    }
  }

  void _drawPhoneIcon(Canvas canvas, Offset pos) {
    canvas.save();
    canvas.translate(pos.dx, pos.dy - 1);
    canvas.rotate(0.45);

    // Drop shadow
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: const Offset(2, 3), width: 17, height: 30), const Radius.circular(3.5)),
      Paint()..color = const Color(0x45000000),
    );
    // Metallic frame
    final frame = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: 17, height: 30), const Radius.circular(3.5));
    canvas.drawRRect(frame, Paint()..color = const Color(0xFF1A253D));
    canvas.drawRRect(
      frame,
      Paint()
        ..color = const Color(0xFF94A3B8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    // Screen gradient
    final screenRect = Rect.fromCenter(center: Offset.zero, width: 14, height: 26);
    canvas.drawRRect(
      RRect.fromRectAndRadius(screenRect, const Radius.circular(2.2)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF60A5FA), Color(0xFF1D4ED8), Color(0xFF312E81)],
        ).createShader(screenRect),
    );
    // Specular diagonal highlight
    final shinePath = Path()
      ..moveTo(-7, -9)
      ..lineTo(3, -13)
      ..lineTo(-1, 5)
      ..lineTo(-7, 8)
      ..close();
    canvas.drawPath(shinePath, Paint()..color = const Color(0x44FFFFFF));
    canvas.restore();
  }

  void _drawBikeIcon(Canvas canvas, Offset pos) {
    final p = pos + const Offset(0, 1);
    // Ground shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset(p.dx, p.dy + 10), width: 42, height: 7),
      Paint()..color = const Color(0x44000000),
    );
    // Wheels
    final tirePaint = Paint()
      ..color = const Color(0xFF111827)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5;
    final rimPaint = Paint()
      ..color = const Color(0xFFD1D5DB)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final leftWheel = Offset(p.dx - 13, p.dy + 5);
    final rightWheel = Offset(p.dx + 13, p.dy + 5);
    canvas.drawCircle(leftWheel, 6.8, tirePaint);
    canvas.drawCircle(rightWheel, 6.8, tirePaint);
    canvas.drawCircle(leftWheel, 4.3, rimPaint);
    canvas.drawCircle(rightWheel, 4.3, rimPaint);

    // Exhaust
    canvas.drawLine(
      Offset(p.dx - 13, p.dy + 5),
      Offset(p.dx - 2, p.dy + 3),
      Paint()
        ..color = const Color(0xFF9CA3AF)
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );

    // Frame + fairing + seat
    final bodyPath = Path()
      ..moveTo(p.dx - 13, p.dy - 3)
      ..lineTo(p.dx - 4, p.dy - 2)
      ..lineTo(p.dx + 3, p.dy - 9)
      ..lineTo(p.dx + 12, p.dy - 7)
      ..lineTo(p.dx + 8, p.dy + 1)
      ..lineTo(p.dx - 4, p.dy + 3)
      ..close();
    canvas.drawPath(
      bodyPath,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF374151), Color(0xFF111827)],
        ).createShader(Rect.fromCenter(center: p, width: 32, height: 20)),
    );

    // Front fork + headlight
    canvas.drawLine(
      Offset(p.dx + 8, p.dy - 10),
      rightWheel,
      Paint()
        ..color = const Color(0xFFE5E7EB)
        ..strokeWidth = 2.2,
    );
    canvas.drawCircle(Offset(p.dx + 12.5, p.dy - 7), 2.3, Paint()..color = const Color(0xFFFEF08A));
    // Handlebar
    canvas.drawLine(
      Offset(p.dx + 5, p.dy - 12),
      Offset(p.dx + 10, p.dy - 11),
      Paint()
        ..color = const Color(0xFFE5E7EB)
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawCarIcon(Canvas canvas, Offset pos) {
    final p = pos + const Offset(0, 1);
    // Shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset(p.dx, p.dy + 9), width: 46, height: 9),
      Paint()..color = const Color(0x45000000),
    );
    // Cabin roof
    final cabinPath = Path()
      ..moveTo(p.dx - 12, p.dy - 2)
      ..lineTo(p.dx - 6, p.dy - 10)
      ..lineTo(p.dx + 9, p.dy - 10)
      ..lineTo(p.dx + 16, p.dy - 2)
      ..close();
    canvas.drawPath(cabinPath, Paint()..color = Colors.white);

    // Tinted windshield
    final glassPath = Path()
      ..moveTo(p.dx - 9, p.dy - 2.5)
      ..lineTo(p.dx - 5, p.dy - 8.2)
      ..lineTo(p.dx + 7, p.dy - 8.2)
      ..lineTo(p.dx + 12, p.dy - 2.5)
      ..close();
    canvas.drawPath(glassPath, Paint()..color = const Color(0xFF1F2937));

    // Car lower body
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(p.dx, p.dy + 1.5), width: 42, height: 10.5),
      const Radius.circular(4),
    );
    canvas.drawRRect(
      bodyRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, Color(0xFFE2E8F0)],
        ).createShader(bodyRect.outerRect),
    );
    // Grille & headlights
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(p.dx - 16, p.dy + 2), width: 6, height: 3.5), const Radius.circular(1)),
      Paint()..color = const Color(0xFF1E293B),
    );
    canvas.drawCircle(Offset(p.dx - 19, p.dy - 0.5), 1.8, Paint()..color = const Color(0xFFFEF08A));

    // Wheels
    for (final wx in [p.dx - 11.5, p.dx + 11.5]) {
      final wPos = Offset(wx, p.dy + 6.2);
      canvas.drawCircle(wPos, 4.6, Paint()..color = const Color(0xFF111827));
      canvas.drawCircle(wPos, 2.2, Paint()..color = const Color(0xFFD1D5DB));
    }
  }

  @override
  bool shouldRepaint(covariant LuxuryWheelPainter oldDelegate) =>
      oldDelegate.angle != angle ||
      oldDelegate.bulbPhase != bulbPhase ||
      oldDelegate.isSpinning != isSpinning ||
      oldDelegate.segments != segments;
}

class _BotanicalBgPainter extends CustomPainter {
  final double phase;
  _BotanicalBgPainter({required this.phase});

  @override
  void paint(Canvas canvas, Size size) {
    final leafPaint = Paint()
      ..color = const Color(0xFFDFCEB0)
      ..style = PaintingStyle.fill;

    // Left foliage
    _drawBranch(canvas, Offset(-8, size.height * 0.44), 0.25 + sin(phase) * 0.025, 1.0, leafPaint);
    _drawBranch(canvas, Offset(6, size.height * 0.62), 0.15 + cos(phase) * 0.02, 0.72, leafPaint);

    // Right foliage
    _drawBranch(canvas, Offset(size.width + 8, size.height * 0.44), -0.25 - sin(phase) * 0.025, -1.0, leafPaint);
    _drawBranch(canvas, Offset(size.width - 6, size.height * 0.62), -0.15 - cos(phase) * 0.02, -0.72, leafPaint);
  }

  void _drawBranch(Canvas canvas, Offset origin, double tilt, double dirX, Paint paint) {
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.rotate(tilt);

    final stemPaint = Paint()
      ..color = const Color(0xFFD9C6A5)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    final stem = Path()
      ..moveTo(0, 40)
      ..quadraticBezierTo(30 * dirX, -35, 58 * dirX, -110);
    canvas.drawPath(stem, stemPaint);

    for (int i = 0; i < 6; i++) {
      final double t = (i + 1) / 6.5;
      final Offset node = Offset(55 * dirX * t, 30 - 135 * t);
      for (final side in [-1.0, 1.0]) {
        canvas.save();
        canvas.translate(node.dx, node.dy);
        canvas.rotate((0.65 * side) * dirX);
        canvas.drawOval(Rect.fromCenter(center: Offset(14 * dirX, 0), width: 28, height: 10), paint);
        canvas.restore();
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BotanicalBgPainter oldDelegate) => oldDelegate.phase != phase;
}

class _DiamondPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0x16FFE594)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    const double step = 22;
    for (double x = -size.height; x < size.width + size.height; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x + size.height, size.height), p);
      canvas.drawLine(Offset(x + size.height, 0), Offset(x, size.height), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MiniCoinStackPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    for (int i = 0; i < 2; i++) {
      final rect = Rect.fromCenter(center: Offset(size.width / 2, size.height * (0.72 - i * 0.34)), width: size.width * 0.85, height: size.height * 0.42);
      canvas.drawOval(rect, Paint()..color = i == 0 ? AppColors.goldDark : AppColors.goldBright);
      canvas.drawOval(
        rect,
        Paint()
          ..color = const Color(0xFF9F6508)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _NavWheelIconPainter extends CustomPainter {
  final Color color;
  _NavWheelIconPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.42;
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;

    canvas.drawCircle(center, radius, p);
    canvas.drawCircle(center, radius * 0.25, Paint()..color = color);
    for (int i = 0; i < 6; i++) {
      final double a = i * pi / 3;
      canvas.drawLine(
        center,
        Offset(center.dx + radius * cos(a), center.dy + radius * sin(a)),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _NavWheelIconPainter oldDelegate) => oldDelegate.color != color;
}

class _RewardCelebrationDialog extends StatefulWidget {
  final Map<String, dynamic> reward;
  final Map<String, dynamic> config;
  final TextEditingController addressCtrl;
  final void Function(String code) onCopyCoupon;
  final VoidCallback onClose;
  final VoidCallback onSpinAgain;
  final VoidCallback onSecondaryAction;

  const _RewardCelebrationDialog({
    required this.reward,
    required this.config,
    required this.addressCtrl,
    required this.onCopyCoupon,
    required this.onClose,
    required this.onSpinAgain,
    required this.onSecondaryAction,
  });

  @override
  State<_RewardCelebrationDialog> createState() => _RewardCelebrationDialogState();
}

class _RewardCelebrationDialogState extends State<_RewardCelebrationDialog> with TickerProviderStateMixin {
  late AnimationController _loopCtrl;
  late AnimationController _entryCtrl;

  @override
  void initState() {
    super.initState();
    _loopCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 3000))..repeat();
    _entryCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 420))..forward();
  }

  @override
  void dispose() {
    _loopCtrl.dispose();
    _entryCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String type = (widget.reward['type'] ?? 'cash').toString();
    final String iconType = (widget.reward['icon'] ?? '').toString();
    final String label = (widget.reward['label'] ?? '').toString();
    final bool isNone = type == 'none';
    final bool isCash = type == 'cash';
    final bool isFreeSpin = type == 'free_spin';
    final bool isMysteryBox = type == 'mystery_box';
    final bool isCoupon = type == 'coupon';
    final bool isPhysical = !isNone && !isCash && !isFreeSpin && !isMysteryBox && !isCoupon;

    final int freeSpinVal = (widget.reward['value'] as num?)?.toInt() ?? 1;
    final String couponCode = (widget.reward['couponCode'] ?? widget.config['couponCode'] ?? 'STAR50').toString();
    final String couponTitle = (widget.reward['couponTitle'] ?? widget.config['couponTitle'] ?? 'Special Bonus Coupon').toString();
    final String couponDesc = (widget.reward['couponDescription'] ?? widget.config['couponDescription'] ?? '').toString();

    String displayName = label;
    if (iconType == 'mobile' && label.toLowerCase() == 'mobile') {
      displayName = 'Mobile Phone';
    }

    String statusTitle;
    String subtitleText;
    if (isCash) {
      statusTitle = 'Shandaar!';
      subtitleText = 'Aapne $label jeeta hai,\nreward aapke wallet me add kar diya gaya hai.';
    } else if (isFreeSpin) {
      statusTitle = 'Badhai Ho!';
      subtitleText =
          'Aapko $freeSpinVal Free Spin${freeSpinVal > 1 ? 's' : ''} mile hain,\njo aap turant use kar sakte hain.';
    } else if (isMysteryBox) {
      statusTitle = 'Surprise!';
      subtitleText = 'Aapne ek Special Prize jeeta hai,\nprize details claim karne ke baad pata chalegi.';
    } else if (isCoupon) {
      statusTitle = 'Coupon Jeeta!';
      subtitleText = couponDesc.isNotEmpty ? '$couponTitle • $couponDesc' : couponTitle;
    } else if (isNone) {
      statusTitle = 'Better Luck Next Time!';
      subtitleText = 'Is baar prize nahi mila,\nphir se try karein,\nagli spin me zarur jeet sakte hain!';
    } else if (iconType == 'car' || iconType == 'bike') {
      statusTitle = 'Kamal!';
      subtitleText = 'Aapne $displayName jeeti hai,\nhamari team aapse jald hi contact karegi.';
    } else {
      statusTitle = 'Badhai Ho!';
      subtitleText = 'Aapne $displayName jeeta hai,\nkripya apna delivery detail submit karein.';
    }

    String rightBtnLabel = 'Check Wallet';
    IconData rightBtnIcon = Icons.account_balance_wallet_rounded;
    bool rightBtnGold = false;
    if (isFreeSpin) {
      rightBtnLabel = 'Use Spins';
      rightBtnIcon = Icons.play_arrow_rounded;
    } else if (isMysteryBox) {
      rightBtnLabel = 'Claim Prize';
      rightBtnIcon = Icons.card_giftcard_rounded;
      rightBtnGold = true;
    } else if (isCoupon) {
      rightBtnLabel = 'Copy Coupon';
      rightBtnIcon = Icons.copy_rounded;
    } else if (isPhysical) {
      rightBtnLabel = 'Claim Prize';
      rightBtnIcon = Icons.card_giftcard_rounded;
      rightBtnGold = true;
    }

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ScaleTransition(
        scale: CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOutBack),
        child: FadeTransition(
          opacity: CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOut),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              // Main Luxury Cream & Gold Card
              Container(
                margin: const EdgeInsets.only(top: 19),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFFFFDF7), Color(0xFFFAF0DA)],
                  ),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.gold, width: 2.5),
                  boxShadow: const [
                    BoxShadow(color: Color(0x73061229), blurRadius: 28, offset: Offset(0, 12)),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Stack(
                    children: [
                      // Corner mandala filigree or soft clouds on Better Luck
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: isNone ? const _BetterLuckCloudBgPainter() : const _PopupCornerMandalaPainter(),
                          ),
                        ),
                      ),
                      // Close button top-right
                      Positioned(
                        top: 10,
                        right: 10,
                        child: GestureDetector(
                          onTap: widget.onClose,
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.navyDark, width: 1.5),
                              boxShadow: const [
                                BoxShadow(color: Color(0x18000000), blurRadius: 4, offset: Offset(0, 2)),
                              ],
                            ),
                            child: const Icon(Icons.close_rounded, color: AppColors.navyDark, size: 17),
                          ),
                        ),
                      ),
                      // Card Content
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 22, 16, 16),
                        child: SingleChildScrollView(
                          child: isNone
                              ? Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const SizedBox(height: 6),
                                    AnimatedBuilder(
                                      animation: _loopCtrl,
                                      builder: (_, __) => Transform.translate(
                                        offset: Offset(0, sin(_loopCtrl.value * 2 * pi) * 2.5),
                                        child: const CustomPaint(
                                          size: Size(140, 76),
                                          painter: _SadStarHeroPainter(),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    const Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        CustomPaint(
                                          size: Size(26, 40),
                                          painter: _PopupLaurelPainter(flipRight: false),
                                        ),
                                        SizedBox(width: 6),
                                        Flexible(
                                          child: Text(
                                            'Better Luck\nNext Time!',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontFamily: 'serif',
                                              fontSize: 25,
                                              fontWeight: FontWeight.w900,
                                              fontStyle: FontStyle.italic,
                                              height: 1.12,
                                              color: AppColors.navyDark,
                                            ),
                                          ),
                                        ),
                                        SizedBox(width: 6),
                                        CustomPaint(
                                          size: Size(26, 40),
                                          painter: _PopupLaurelPainter(flipRight: true),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 14),
                                    Text(
                                      subtitleText,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: AppColors.textDark,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13.5,
                                        height: 1.4,
                                      ),
                                    ),
                                    const SizedBox(height: 18),
                                    BouncyTap(
                                      onTap: widget.onSpinAgain,
                                      child: Container(
                                        width: double.infinity,
                                        height: 46,
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [AppColors.navyLight, AppColors.navyDark],
                                          ),
                                          borderRadius: BorderRadius.circular(24),
                                          border: Border.all(color: AppColors.gold, width: 1.8),
                                          boxShadow: const [
                                            BoxShadow(color: Color(0x280A1833), blurRadius: 8, offset: Offset(0, 3)),
                                          ],
                                        ),
                                        child: const Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Icon(Icons.refresh_rounded, color: Colors.white, size: 22),
                                            SizedBox(width: 8),
                                            Text(
                                              'Spin Again',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w800,
                                                fontSize: 16,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                )
                              : Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    // Laurel Wreaths + Congratulations!
                                    const Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        CustomPaint(
                                          size: Size(24, 34),
                                          painter: _PopupLaurelPainter(flipRight: false),
                                        ),
                                        SizedBox(width: 4),
                                        Flexible(
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Text(
                                              'Congratulations!',
                                              style: TextStyle(
                                                fontFamily: 'serif',
                                                fontSize: 25,
                                                fontWeight: FontWeight.w900,
                                                fontStyle: FontStyle.italic,
                                                color: AppColors.navyDark,
                                                letterSpacing: 0.2,
                                              ),
                                            ),
                                          ),
                                        ),
                                        SizedBox(width: 4),
                                        CustomPaint(
                                          size: Size(24, 34),
                                          painter: _PopupLaurelPainter(flipRight: true),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),

                                    // Swallowtail Navy Ribbon ("You Won")
                                    const CustomPaint(
                                      size: Size(156, 30),
                                      painter: _RibbonBannerPainter(text: 'You Won'),
                                    ),
                                    const SizedBox(height: 4),

                                    // Centerpiece Animated Sunburst + Floating Confetti + Hero Prize Art
                                    SizedBox(
                                      width: 250,
                                      height: 146,
                                      child: AnimatedBuilder(
                                        animation: _loopCtrl,
                                        builder: (_, __) {
                                          final double t = _loopCtrl.value;
                                          final double bob = sin(t * 2 * pi) * 3.0;
                                          return Stack(
                                            alignment: Alignment.center,
                                            children: [
                                              Transform.rotate(
                                                angle: t * 2 * pi,
                                                child: CustomPaint(
                                                  size: const Size(138, 138),
                                                  painter: _SunburstPainter(),
                                                ),
                                              ),
                                              Positioned.fill(
                                                child: CustomPaint(
                                                  painter: _FloatingConfettiPainter(phase: t),
                                                ),
                                              ),
                                              Transform.translate(
                                                offset: Offset(0, bob),
                                                child: CustomPaint(
                                                  size: const Size(220, 136),
                                                  painter: _PopupHeroArtPainter(
                                                    type: type,
                                                    iconType: iconType,
                                                    plaqueText: isMysteryBox
                                                        ? 'Mystery Box'
                                                        : (isCoupon ? couponCode : (isFreeSpin ? '+$freeSpinVal' : displayName)),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          );
                                        },
                                      ),
                                    ),
                                    const SizedBox(height: 6),

                                    // Status Check + Title
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const Icon(Icons.check_circle_rounded, color: Color(0xFF16A34A), size: 19),
                                        const SizedBox(width: 5),
                                        Text(
                                          statusTitle,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w900,
                                            color: AppColors.textDark,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      subtitleText,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: AppColors.textDark,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 12,
                                        height: 1.35,
                                      ),
                                    ),

                                    if (isCoupon) ...[
                                      const SizedBox(height: 8),
                                      GestureDetector(
                                        onTap: () => widget.onCopyCoupon(couponCode),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: AppColors.navyDark,
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border.all(color: AppColors.gold, width: 1.4),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                couponCode,
                                                style: const TextStyle(
                                                  color: AppColors.goldBright,
                                                  fontWeight: FontWeight.w900,
                                                  fontSize: 15,
                                                  letterSpacing: 1.1,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              const Icon(Icons.copy_rounded, color: Colors.white, size: 16),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],

                                    if (isPhysical) ...[
                                      const SizedBox(height: 10),
                                      TextField(
                                        controller: widget.addressCtrl,
                                        style: const TextStyle(color: AppColors.textDark, fontSize: 13),
                                        decoration: const InputDecoration(
                                          labelText: 'Delivery Address & Pincode',
                                          isDense: true,
                                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                        ),
                                      ),
                                    ],

                                    const SizedBox(height: 14),

                                    // Dual Action Pill Buttons: [Spin Again] [Right Action]
                                    Row(
                                      children: [
                                        Expanded(
                                          child: BouncyTap(
                                            onTap: widget.onSpinAgain,
                                            child: Container(
                                              height: 44,
                                              decoration: BoxDecoration(
                                                color: Colors.white,
                                                borderRadius: BorderRadius.circular(24),
                                                border: Border.all(color: AppColors.navyDark, width: 1.6),
                                                boxShadow: const [
                                                  BoxShadow(color: Color(0x16000000), blurRadius: 6, offset: Offset(0, 3)),
                                                ],
                                              ),
                                              child: const Row(
                                                mainAxisAlignment: MainAxisAlignment.center,
                                                children: [
                                                  Icon(Icons.refresh_rounded, color: AppColors.navyDark, size: 19),
                                                  SizedBox(width: 5),
                                                  Flexible(
                                                    child: FittedBox(
                                                      fit: BoxFit.scaleDown,
                                                      child: Text(
                                                        'Spin Again',
                                                        style: TextStyle(
                                                          color: AppColors.navyDark,
                                                          fontWeight: FontWeight.w800,
                                                          fontSize: 13.5,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: BouncyTap(
                                            onTap: widget.onSecondaryAction,
                                            child: Container(
                                              height: 44,
                                              decoration: BoxDecoration(
                                                gradient: rightBtnGold
                                                    ? const LinearGradient(
                                                        begin: Alignment.topCenter,
                                                        end: Alignment.bottomCenter,
                                                        colors: [AppColors.goldBright, AppColors.gold],
                                                      )
                                                    : const LinearGradient(
                                                        begin: Alignment.topCenter,
                                                        end: Alignment.bottomCenter,
                                                        colors: [AppColors.navyLight, AppColors.navyDark],
                                                      ),
                                                borderRadius: BorderRadius.circular(24),
                                                border: Border.all(
                                                  color: rightBtnGold ? AppColors.goldDark : AppColors.gold,
                                                  width: 1.8,
                                                ),
                                                boxShadow: const [
                                                  BoxShadow(color: Color(0x280A1833), blurRadius: 8, offset: Offset(0, 3)),
                                                ],
                                              ),
                                              child: Row(
                                                mainAxisAlignment: MainAxisAlignment.center,
                                                children: [
                                                  Icon(
                                                    rightBtnIcon,
                                                    color: rightBtnGold ? AppColors.navyDark : AppColors.goldBright,
                                                    size: 18,
                                                  ),
                                                  const SizedBox(width: 5),
                                                  Flexible(
                                                    child: FittedBox(
                                                      fit: BoxFit.scaleDown,
                                                      child: Text(
                                                        rightBtnLabel,
                                                        style: TextStyle(
                                                          color: rightBtnGold ? AppColors.navyDark : Colors.white,
                                                          fontWeight: FontWeight.w800,
                                                          fontSize: 13.5,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ],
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
                    ],
                  ),
                ),
              ),

              // Top Shield / Pentagon Star Emblem overlapping border
              const Positioned(
                top: 0,
                child: CustomPaint(
                  size: Size(42, 44),
                  painter: _PopupShieldStarPainter(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PopupShieldStarPainter extends CustomPainter {
  const _PopupShieldStarPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * 0.50, h * 0.04)
      ..lineTo(w * 0.94, h * 0.25)
      ..lineTo(w * 0.84, h * 0.72)
      ..lineTo(w * 0.50, h * 0.96)
      ..lineTo(w * 0.16, h * 0.72)
      ..lineTo(w * 0.06, h * 0.25)
      ..close();

    canvas.drawShadow(path, Colors.black, 5, false);
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.navyLight, AppColors.navyDark],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          colors: [AppColors.goldBright, AppColors.gold, AppColors.goldDark],
        ).createShader(Offset.zero & size)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeJoin = StrokeJoin.round,
    );

    canvas.drawPath(
      _buildStarPath(Offset(w * 0.50, h * 0.50), w * 0.23, w * 0.10, -pi / 2),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.goldBright, AppColors.gold],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PopupCornerMandalaPainter extends CustomPainter {
  const _PopupCornerMandalaPainter();

  @override
  void paint(Canvas canvas, Size size) {
    _drawCorner(canvas, Offset.zero);
    canvas.save();
    canvas.translate(size.width, size.height);
    canvas.rotate(pi);
    _drawCorner(canvas, Offset.zero);
    canvas.restore();
  }

  void _drawCorner(Canvas canvas, Offset origin) {
    final fill = Paint()..color = const Color(0xFF102347);
    final cornerPath = Path()
      ..moveTo(origin.dx, origin.dy)
      ..lineTo(origin.dx + 42, origin.dy)
      ..quadraticBezierTo(origin.dx + 22, origin.dy + 22, origin.dx, origin.dy + 42)
      ..close();
    canvas.drawPath(cornerPath, fill);

    final ringPaint = Paint()
      ..color = const Color(0x88F3C043)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    for (final r in [16.0, 26.0, 36.0, 46.0]) {
      canvas.drawArc(Rect.fromCircle(center: origin, radius: r), 0, pi / 2, false, ringPaint);
    }
    for (int i = 1; i <= 5; i++) {
      final double a = i * (pi / 2) / 6;
      canvas.drawLine(origin, Offset(origin.dx + 46 * cos(a), origin.dy + 46 * sin(a)), ringPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PopupLaurelPainter extends CustomPainter {
  final bool flipRight;
  const _PopupLaurelPainter({required this.flipRight});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.save();
    if (flipRight) {
      canvas.translate(w, 0);
      canvas.scale(-1, 1);
    }
    final stemPaint = Paint()
      ..color = AppColors.goldDark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final stem = Path()
      ..moveTo(w * 0.85, h * 0.92)
      ..quadraticBezierTo(w * 0.25, h * 0.58, w * 0.42, h * 0.08);
    canvas.drawPath(stem, stemPaint);

    final leafPaint = Paint()
      ..shader = const LinearGradient(
        colors: [AppColors.goldBright, AppColors.goldDark],
      ).createShader(Offset.zero & size);

    for (int i = 0; i < 6; i++) {
      final double t = i / 5.0;
      final double px = w * (0.78 - t * 0.36);
      final double py = h * (0.88 - t * 0.72);
      for (final side in [-1.0, 1.0]) {
        canvas.save();
        canvas.translate(px + side * 3.5, py);
        canvas.rotate(-0.4 + side * 0.65);
        canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 4.5, height: 8.0), leafPaint);
        canvas.restore();
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PopupLaurelPainter oldDelegate) => oldDelegate.flipRight != flipRight;
}

class _RibbonBannerPainter extends CustomPainter {
  final String text;
  const _RibbonBannerPainter({required this.text});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final ribbon = Path()
      ..moveTo(4, h * 0.18)
      ..quadraticBezierTo(w * 0.5, 0, w - 4, h * 0.18)
      ..lineTo(w - 14, h * 0.52)
      ..lineTo(w - 2, h * 0.88)
      ..quadraticBezierTo(w * 0.5, h * 0.72, 2, h * 0.88)
      ..lineTo(14, h * 0.52)
      ..close();

    canvas.drawShadow(ribbon, Colors.black, 4, false);
    canvas.drawPath(
      ribbon,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.navyLight, AppColors.navyDark],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      ribbon,
      Paint()
        ..color = AppColors.gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 13.5,
          letterSpacing: 0.4,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset((w - tp.width) / 2, (h - tp.height) / 2 - 1));
  }

  @override
  bool shouldRepaint(covariant _RibbonBannerPainter oldDelegate) => oldDelegate.text != text;
}

class _FloatingConfettiPainter extends CustomPainter {
  final double phase;
  const _FloatingConfettiPainter({required this.phase});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final items = [
      (x: 0.12, y: 0.25, c: const Color(0xFFEF4444), rot: 0.4, w: 9.0, h: 4.0),
      (x: 0.18, y: 0.58, c: AppColors.navy, rot: -0.5, w: 8.0, h: 4.0),
      (x: 0.10, y: 0.76, c: AppColors.gold, rot: 0.8, w: 7.0, h: 3.5),
      (x: 0.86, y: 0.22, c: AppColors.gold, rot: -0.6, w: 9.0, h: 4.0),
      (x: 0.82, y: 0.52, c: const Color(0xFF2563EB), rot: 0.5, w: 8.0, h: 4.0),
      (x: 0.89, y: 0.78, c: const Color(0xFFEF4444), rot: -0.3, w: 7.5, h: 3.5),
      (x: 0.24, y: 0.14, c: AppColors.goldBright, rot: 0.0, w: 5.0, h: 5.0),
      (x: 0.76, y: 0.12, c: AppColors.goldBright, rot: 0.0, w: 5.0, h: 5.0),
    ];

    for (int i = 0; i < items.length; i++) {
      final it = items[i];
      final double dy = sin(phase * 2 * pi + i * 1.1) * 4.5;
      canvas.save();
      canvas.translate(w * it.x, h * it.y + dy);
      canvas.rotate(it.rot + sin(phase * 2 * pi + i) * 0.2);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: it.w, height: it.h), const Radius.circular(1.5)),
        Paint()..color = it.c,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _FloatingConfettiPainter oldDelegate) => oldDelegate.phase != phase;
}

class _PopupHeroArtPainter extends CustomPainter {
  final String type;
  final String iconType;
  final String plaqueText;

  const _PopupHeroArtPainter({
    required this.type,
    required this.iconType,
    required this.plaqueText,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    if (type == 'free_spin' || type == 'coupon') {
      _drawTicketHero(canvas, Offset(cx, cy), type == 'free_spin');
      return;
    }

    if (type == 'mystery_box') {
      _drawClosedMysteryBoxHero(canvas, Offset(cx, cy - 12));
      _drawHexPlaque(canvas, Offset(cx, cy + 38), plaqueText);
      return;
    }

    if (type == 'cash') {
      _drawBigCoinStackHero(canvas, Offset(cx, cy - 12));
      _drawHexPlaque(canvas, Offset(cx, cy + 36), plaqueText);
      return;
    }

    // Physical item on golden podium with side mini gifts / VIP posts
    _drawGoldPodium(canvas, Offset(cx, cy + 16), iconType == 'car' || iconType == 'bike');
    canvas.save();
    canvas.translate(cx, cy - 12);
    canvas.scale(1.38, 1.38);
    _drawPhysicalArt(canvas, iconType);
    canvas.restore();
    _drawHexPlaque(canvas, Offset(cx, cy + 38), plaqueText);
  }

  void _drawClosedMysteryBoxHero(Canvas canvas, Offset center) {
    // Golden aura glow under box
    canvas.drawOval(
      Rect.fromCenter(center: Offset(center.dx, center.dy + 34), width: 110, height: 22),
      Paint()
        ..color = const Color(0x66F3C043)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    // Box body
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(center.dx, center.dy + 10), width: 68, height: 50),
      const Radius.circular(6),
    );
    canvas.drawRRect(
      bodyRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.navyLight, AppColors.navyDark],
        ).createShader(bodyRect.outerRect),
    );
    canvas.drawRRect(
      bodyRect,
      Paint()
        ..color = AppColors.gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    // Lid
    final lidRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(center.dx, center.dy - 14), width: 76, height: 14),
      const Radius.circular(4),
    );
    canvas.drawRRect(
      lidRect,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF1D3B72), AppColors.navyDark],
        ).createShader(lidRect.outerRect),
    );
    canvas.drawRRect(
      lidRect,
      Paint()
        ..color = AppColors.goldBright
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    // Vertical gold ribbon on lid & top bow
    canvas.drawRect(Rect.fromCenter(center: Offset(center.dx, center.dy - 14), width: 12, height: 14), Paint()..color = AppColors.gold);
    for (final s in [-1.0, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(center.dx + s * 11, center.dy - 26), width: 20, height: 12),
        Paint()
          ..color = AppColors.goldBright
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2,
      );
    }
    // Big Golden '?' on box front
    final tp = TextPainter(
      text: const TextSpan(
        text: '?',
        style: TextStyle(
          color: AppColors.goldBright,
          fontSize: 34,
          fontWeight: FontWeight.w900,
          shadows: [Shadow(color: Color(0x88F3C043), blurRadius: 8)],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy + 10 - tp.height / 2));
  }

  void _drawBigCoinStackHero(Canvas canvas, Offset center) {
    final offsets = [
      (dx: -24.0, baseY: 16.0, count: 3),
      (dx: 24.0, baseY: 16.0, count: 4),
      (dx: 0.0, baseY: 12.0, count: 6),
    ];
    for (final col in offsets) {
      for (int i = 0; i < col.count; i++) {
        final double y = center.dy + col.baseY - i * 6.0;
        final double x = center.dx + col.dx;
        final edge = Rect.fromCenter(center: Offset(x, y + 3), width: 32, height: 12);
        canvas.drawOval(edge, Paint()..color = const Color(0xFFB4730A));
        final top = Rect.fromCenter(center: Offset(x, y), width: 32, height: 12);
        canvas.drawOval(
          top,
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0xFFFFF5B5), Color(0xFFF5C443), Color(0xFFD9951C)],
            ).createShader(top),
        );
        canvas.drawOval(
          top,
          Paint()
            ..color = const Color(0xFF9E6207)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.9,
        );
      }
    }
    // Front upright ₹ coin medallion
    final frontCenter = Offset(center.dx, center.dy + 12);
    canvas.drawCircle(frontCenter, 15.5, Paint()..color = const Color(0xFFB4730A));
    canvas.drawCircle(
      frontCenter,
      14,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF7BF), Color(0xFFF3C043), Color(0xFFD59017)],
        ).createShader(Rect.fromCircle(center: frontCenter, radius: 14)),
    );
    final tp = TextPainter(
      text: const TextSpan(
        text: '₹',
        style: TextStyle(color: Color(0xFF8C5305), fontSize: 16, fontWeight: FontWeight.w900),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(frontCenter.dx - tp.width / 2, frontCenter.dy - tp.height / 2));
  }

  void _drawTicketHero(Canvas canvas, Offset center, bool isFreeSpin) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-0.08);

    final rect = Rect.fromCenter(center: Offset.zero, width: 152, height: 76);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.shift(const Offset(0, 6)), const Radius.circular(12)),
      Paint()..color = const Color(0x36000000),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(12)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isFreeSpin
              ? const [Color(0xFF6D28D9), Color(0xFF3B0764)]
              : const [AppColors.navyLight, AppColors.navyDark],
        ).createShader(rect),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(12)),
      Paint()
        ..color = AppColors.goldBright
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );

    // Side notches
    for (final sx in [-76.0, 76.0]) {
      canvas.drawCircle(Offset(sx, 0), 7, Paint()..color = const Color(0xFFFCF4E2));
    }

    // Left gold wheel/star emblem
    final wheelPos = const Offset(-42, 0);
    canvas.drawCircle(
      wheelPos,
      20,
      Paint()
        ..color = AppColors.goldBright
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    for (int i = 0; i < 6; i++) {
      final a = i * pi / 3;
      canvas.drawLine(wheelPos, Offset(wheelPos.dx + 20 * cos(a), wheelPos.dy + 20 * sin(a)),
          Paint()..color = AppColors.gold..strokeWidth = 1.8);
    }
    canvas.drawCircle(wheelPos, 6, Paint()..color = AppColors.goldBright);

    // Right text
    final tp = TextPainter(
      text: TextSpan(
        text: isFreeSpin ? '$plaqueText\nFREE SPIN' : 'COUPON\n$plaqueText',
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16.5, height: 1.1),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: 86);
    tp.paint(canvas, Offset(24 - tp.width / 2, -tp.height / 2));

    canvas.restore();
  }

  void _drawGoldPodium(Canvas canvas, Offset center, bool vipPosts) {
    final podiumRect = Rect.fromCenter(center: center, width: 130, height: 26);
    canvas.drawOval(podiumRect.shift(const Offset(0, 4)), Paint()..color = const Color(0xFFD99A26));
    canvas.drawOval(
      podiumRect,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFFFF3B0), Color(0xFFF3C043), Color(0xFFE0A422)],
        ).createShader(podiumRect),
    );
    if (vipPosts) {
      final postP = Paint()..color = AppColors.goldDark..strokeWidth = 2.5;
      final ropeP = Paint()..color = const Color(0xFFDC2626)..style = PaintingStyle.stroke..strokeWidth = 2.0;
      for (final sx in [-1.0, 1.0]) {
        final x1 = center.dx + sx * 68;
        final x2 = center.dx + sx * 52;
        canvas.drawLine(Offset(x1, center.dy - 22), Offset(x1, center.dy + 4), postP);
        canvas.drawCircle(Offset(x1, center.dy - 24), 3, Paint()..color = AppColors.goldBright);
        canvas.drawLine(Offset(x2, center.dy - 16), Offset(x2, center.dy + 6), postP);
        canvas.drawCircle(Offset(x2, center.dy - 18), 3, Paint()..color = AppColors.goldBright);
        canvas.drawPath(
          Path()
            ..moveTo(x1, center.dy - 18)
            ..quadraticBezierTo((x1 + x2) / 2, center.dy - 8, x2, center.dy - 12),
          ropeP,
        );
      }
    } else {
      // Two mini navy-gold gift boxes on either side
      for (final sx in [-1.0, 1.0]) {
        final gx = center.dx + sx * 64;
        final gy = center.dy - 4;
        final bRect = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(gx, gy), width: 22, height: 18), const Radius.circular(3));
        canvas.drawRRect(bRect, Paint()..color = AppColors.navy);
        canvas.drawRect(Rect.fromCenter(center: Offset(gx, gy), width: 4, height: 18), Paint()..color = AppColors.gold);
        canvas.drawRect(Rect.fromCenter(center: Offset(gx, gy), width: 22, height: 4), Paint()..color = AppColors.gold);
      }
    }
  }

  void _drawPhysicalArt(Canvas canvas, String iconType) {
    final wheelHelper = LuxuryWheelPainter(segments: const [], angle: 0, bulbPhase: 0, isSpinning: false);
    if (iconType == 'mobile') {
      wheelHelper._drawPhoneIcon(canvas, Offset.zero);
    } else if (iconType == 'bike') {
      wheelHelper._drawBikeIcon(canvas, Offset.zero);
    } else if (iconType == 'car') {
      wheelHelper._drawCarIcon(canvas, Offset.zero);
    } else if (iconType == 'headphone') {
      wheelHelper._drawHeadphoneIcon(canvas, Offset.zero);
    } else if (iconType == 'laptop') {
      wheelHelper._drawLaptopIcon(canvas, Offset.zero);
    } else if (iconType == 'earbuds') {
      wheelHelper._drawEarbudsIcon(canvas, Offset.zero);
    } else if (iconType == 'smart_tv') {
      wheelHelper._drawSmartTvIcon(canvas, Offset.zero);
    } else {
      wheelHelper._drawMysteryBoxIcon(canvas, Offset.zero);
    }
  }

  void _drawHexPlaque(Canvas canvas, Offset center, String text) {
    const double pw = 136;
    const double ph = 30;
    final path = Path()
      ..moveTo(center.dx - pw / 2, center.dy)
      ..lineTo(center.dx - pw / 2 + 12, center.dy - ph / 2)
      ..lineTo(center.dx + pw / 2 - 12, center.dy - ph / 2)
      ..lineTo(center.dx + pw / 2, center.dy)
      ..lineTo(center.dx + pw / 2 - 12, center.dy + ph / 2)
      ..lineTo(center.dx - pw / 2 + 12, center.dy + ph / 2)
      ..close();

    canvas.drawShadow(path, Colors.black, 4, false);
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.navyLight, AppColors.navyDark],
        ).createShader(Rect.fromCenter(center: center, width: pw, height: ph)),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: AppColors.goldBright,
          fontWeight: FontWeight.w900,
          fontSize: text.length > 10 ? 14 : 18,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: pw - 22);
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _PopupHeroArtPainter oldDelegate) =>
      oldDelegate.type != type || oldDelegate.iconType != iconType || oldDelegate.plaqueText != plaqueText;
}

class _BetterLuckCloudBgPainter extends CustomPainter {
  const _BetterLuckCloudBgPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final cloudPaint = Paint()..color = const Color(0x66EDD2A4);
    for (final c in [
      (x: 0.14, y: 0.25, r: 28.0),
      (x: 0.26, y: 0.22, r: 22.0),
      (x: 0.04, y: 0.27, r: 20.0),
      (x: 0.84, y: 0.24, r: 28.0),
      (x: 0.72, y: 0.22, r: 20.0),
      (x: 0.96, y: 0.26, r: 22.0),
    ]) {
      canvas.drawCircle(Offset(size.width * c.x, size.height * c.y), c.r, cloudPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SadStarHeroPainter extends CustomPainter {
  const _SadStarHeroPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 + 2);
    final starPath = _buildStarPath(center, 30, 14, -pi / 2);

    canvas.drawShadow(starPath, const Color(0x55B4730A), 6, false);
    canvas.drawPath(
      starPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFEA8A), AppColors.gold, Color(0xFFD9951C)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      starPath,
      Paint()
        ..color = const Color(0xFF9E6207)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeJoin = StrokeJoin.round,
    );

    // Cute sad eyes & frown
    final facePaint = Paint()..color = AppColors.navyDark;
    canvas.drawCircle(Offset(center.dx - 6.5, center.dy - 2), 2.5, facePaint);
    canvas.drawCircle(Offset(center.dx + 6.5, center.dy - 2), 2.5, facePaint);
    canvas.drawArc(
      Rect.fromCenter(center: Offset(center.dx, center.dy + 9), width: 13, height: 9),
      pi + 0.35,
      pi - 0.7,
      false,
      Paint()
        ..color = AppColors.navyDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );

    // Spark rays left & right
    final rayP = Paint()
      ..color = AppColors.goldDark
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    for (final s in [-1.0, 1.0]) {
      canvas.drawLine(Offset(center.dx + s * 36, center.dy - 14), Offset(center.dx + s * 46, center.dy - 18), rayP);
      canvas.drawLine(Offset(center.dx + s * 39, center.dy), Offset(center.dx + s * 50, center.dy), rayP);
      canvas.drawLine(Offset(center.dx + s * 36, center.dy + 13), Offset(center.dx + s * 45, center.dy + 17), rayP);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SunburstPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    final paint = Paint()..color = const Color(0x45F3C043);
    const int rays = 12;
    const double raySweep = pi / rays;
    for (int i = 0; i < rays; i++) {
      final a = i * 2 * pi / rays;
      canvas.drawArc(Rect.fromCircle(center: center, radius: r), a, raySweep, true, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

Path _buildStarPath(Offset center, double rOuter, double rInner, double startAngle) {
  final path = Path();
  for (int i = 0; i < 10; i++) {
    final double r = i.isEven ? rOuter : rInner;
    final double a = startAngle + i * pi / 5;
    final pt = Offset(center.dx + r * cos(a), center.dy + r * sin(a));
    if (i == 0) {
      path.moveTo(pt.dx, pt.dy);
    } else {
      path.lineTo(pt.dx, pt.dy);
    }
  }
  path.close();
  return path;
}
