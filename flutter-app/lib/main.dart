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

  late AnimationController _wheelCtrl;
  late AnimationController _ambientCtrl;
  late AnimationController _pointerCtrl;
  double _currentAngle = pi;
  bool _initialAngleAligned = false;
  int _lastPegIndex = -1;
  bool _isSpinning = false;

  @override
  void initState() {
    super.initState();
    _wheelCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 4400));
    _ambientCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 3600))..repeat();
    _pointerCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 160));

    if (widget.isDemo) {
      _initDemoState();
    } else {
      _fetchState();
    }
  }

  void _alignInitialAngle(List segments) {
    if (_initialAngleAligned || segments.isEmpty) return;
    _initialAngleAligned = true;
    final idx100 = segments.indexWhere((s) => s['label'].toString().contains('100'));
    final int startIdx = idx100 >= 0 ? idx100 : 0;
    final double sweep = (2 * pi) / segments.length;
    _currentAngle = (2 * pi - (startIdx * sweep)) % (2 * pi);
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
        'wheelSegments': [
          {'id': 1, 'label': '₹1', 'type': 'cash', 'value': 1, 'icon': 'coin_1', 'weight': 25, 'color': '#EE6E63'},
          {'id': 2, 'label': '₹5', 'type': 'cash', 'value': 5, 'icon': 'coin_5', 'weight': 20, 'color': '#189488'},
          {'id': 3, 'label': '₹10', 'type': 'cash', 'value': 10, 'icon': 'coin_10', 'weight': 18, 'color': '#1682D4'},
          {'id': 4, 'label': '₹50', 'type': 'cash', 'value': 50, 'icon': 'coin_50', 'weight': 14, 'color': '#369348'},
          {'id': 5, 'label': '₹100', 'type': 'cash', 'value': 100, 'icon': 'coin_100', 'weight': 10, 'color': '#F9CE63'},
          {'id': 6, 'label': 'Mobile', 'type': 'item', 'value': 0, 'icon': 'mobile', 'weight': 6, 'color': '#B59FDF'},
          {'id': 7, 'label': 'Bike', 'type': 'item', 'value': 0, 'icon': 'bike', 'weight': 4, 'color': '#8349BE'},
          {'id': 8, 'label': 'Car', 'type': 'item', 'value': 0, 'icon': 'car', 'weight': 3, 'color': '#E25B88'},
        ],
        'fdPlans': [
          {'id': 'plan_weekly', 'name': 'Weekly Fixed Plan', 'days': 7, 'interestPercent': 10, 'minAmount': 50, 'maxAmount': 50000, 'active': true},
          {'id': 'plan_monthly', 'name': 'Monthly Booster Plan', 'days': 30, 'interestPercent': 50, 'minAmount': 100, 'maxAmount': 100000, 'active': true},
        ],
      };
      _alignInitialAngle(_config!['wheelSegments']);
      _spinRateCtrl.text = '10';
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
          setState(() => _isSpinning = false);
          _snack('Spin khatam ho gaye! Neeche se extra spins buy karein.');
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
        _user!['pendingReward'] = wonSeg;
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
      _showClaimDialog(wonSeg);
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

  void _showClaimDialog(Map<String, dynamic> reward) {
    final addressCtrl = TextEditingController();
    final bool isCash = reward['type'] == 'cash';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _RewardCelebrationDialog(
        reward: reward,
        isCash: isCash,
        addressCtrl: addressCtrl,
        onClaim: () async {
          Navigator.pop(ctx);
          if (widget.isDemo) {
            setState(() {
              _user!['pendingReward'] = null;
              if (isCash) {
                final double amt = (reward['value'] as num).toDouble();
                _user!['wallet'] = (_user!['wallet'] as num).toDouble() + amt;
                _transactions.insert(0, {
                  'id': 'TX${DateTime.now().millisecondsSinceEpoch}',
                  'type': 'spin_win',
                  'amount': amt,
                  'status': 'approved',
                  'note': 'Spin Win Claim: ${reward['label']}',
                });
              } else {
                _prizeClaims.insert(0, {
                  'id': 'PRZ${DateTime.now().millisecondsSinceEpoch}',
                  'prizeLabel': reward['label'],
                  'address': addressCtrl.text.trim().isEmpty ? 'Demo Address' : addressCtrl.text.trim(),
                  'status': 'pending',
                });
              }
            });
            _snack('Reward Claim Ho Gaya!');
          } else {
            final res = await http.post(
              Uri.parse('${widget.serverUrl}/api/spin/claim'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'userId': widget.userId,
                'address': addressCtrl.text.trim(),
              }),
            );
            final d = jsonDecode(res.body);
            _snack(d['ok'] == true ? 'Reward Claim Ho Gaya!' : (d['message'] ?? 'Error'));
            _fetchState();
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

  Widget _buildSpinTab() {
    final List segments = _config!['wheelSegments'];
    final List packs = _config!['spinPacks'] ?? [1, 5, 10];
    final num spinPrice = _config!['spinPrice'] ?? 10;
    final int freeSpins = (_user!['freeSpins'] as num).toInt();
    final int paidSpins = (_user!['paidSpins'] as num).toInt();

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
        SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
          child: Column(
            children: [
              // User Profile Strip + Daily Bonus Button
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0x99FFFFFF),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          const CrownAvatarBadge(size: 46),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        _user!['name'].toString(),
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textDark,
                                        ),
                                      ),
                                    ),
                                    if (widget.isDemo)
                                      Container(
                                        margin: const EdgeInsets.only(left: 6),
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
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
                                            fontSize: 10,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Row(
                                  children: [
                                    SizedBox(
                                      width: 18,
                                      height: 15,
                                      child: CustomPaint(painter: _MiniCoinStackPainter()),
                                    ),
                                    const SizedBox(width: 5),
                                    Flexible(
                                      child: Text(
                                        'Spins: ${freeSpins + paidSpins} (Free: $freeSpins)',
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textDark,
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
                  const SizedBox(width: 8),
                  BouncyTap(
                    onTap: _showDailyBonusSheet,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [AppColors.bonusPlumTop, AppColors.bonusPlumBottom],
                            ),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0x66F3C043), width: 1),
                            boxShadow: const [
                              BoxShadow(color: Color(0x2E2D1A22), blurRadius: 10, offset: Offset(0, 4)),
                            ],
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.card_giftcard_rounded, color: AppColors.goldBright, size: 19),
                              SizedBox(width: 6),
                              Text(
                                'Daily Bonus',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                ),
                              ),
                              SizedBox(width: 2),
                              Icon(Icons.chevron_right_rounded, color: Colors.white70, size: 18),
                            ],
                          ),
                        ),
                        if (!_dailyBonusClaimed && (widget.isDemo || freeSpins > 0))
                          Positioned(
                            top: -3,
                            right: -3,
                            child: Container(
                              width: 11,
                              height: 11,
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
              const SizedBox(height: 10),

              // Luxury 3D Spin Wheel + Pedestal + Top Shield Pointer
              FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(
                  width: 340,
                  height: 368,
                  child: Stack(
                    alignment: Alignment.topCenter,
                    children: [
                      // Pedestal Stand behind wheel bottom
                      Positioned(
                        bottom: 2,
                        child: CustomPaint(
                          size: const Size(240, 62),
                          painter: _PedestalStandPainter(),
                        ),
                      ),
                      // Outer shadow & Main Wheel
                      Positioned(
                        top: 14,
                        child: Container(
                          width: 320,
                          height: 320,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(color: Color(0x3D1A1208), blurRadius: 22, offset: Offset(0, 12)),
                            ],
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              AnimatedBuilder(
                                animation: _ambientCtrl,
                                builder: (_, __) => CustomPaint(
                                  size: const Size(320, 320),
                                  painter: LuxuryWheelPainter(
                                    segments: segments,
                                    angle: _currentAngle,
                                    bulbPhase: _ambientCtrl.value,
                                    isSpinning: _isSpinning,
                                  ),
                                ),
                              ),
                              // Center SPIN Medallion
                              AnimatedBuilder(
                                animation: _ambientCtrl,
                                builder: (_, child) {
                                  final double pulse = _isSpinning ? 0.0 : (0.5 + 0.5 * sin(_ambientCtrl.value * 2 * pi));
                                  return Container(
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Color.fromARGB((55 + 45 * pulse).round(), 243, 192, 67),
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
                                  child: const CenterSpinMedallion(size: 92),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Top Shield / Star Pointer with mechanical tick kick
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
              const SizedBox(height: 12),

              // Primary SPIN NOW Pill Button
              BouncyTap(
                onTap: _isSpinning ? null : _spinWheel,
                child: Container(
                  width: double.infinity,
                  height: 58,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: _isSpinning
                          ? [const Color(0xFF1D355E), const Color(0xFF10213F)]
                          : [AppColors.navyLight, AppColors.navyDark],
                    ),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: AppColors.gold, width: 2.4),
                    boxShadow: const [
                      BoxShadow(color: Color(0x3D0A1833), blurRadius: 14, offset: Offset(0, 6)),
                      BoxShadow(color: Color(0x28F3C043), blurRadius: 10, spreadRadius: 1),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(28),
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
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.goldBright),
                              )
                            else
                              const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 32),
                            const SizedBox(width: 8),
                            Text(
                              _isSpinning ? 'GHOOM RAHA HAI...' : 'SPIN NOW',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Extra Spins Buy Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
                decoration: BoxDecoration(
                  color: AppColors.cardSurface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.cardBorder, width: 1.2),
                  boxShadow: const [
                    BoxShadow(color: Color(0x16000000), blurRadius: 16, offset: Offset(0, 6)),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Transform.rotate(
                          angle: -0.22,
                          child: const Icon(Icons.confirmation_number, color: AppColors.navy, size: 25),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Extra Spins Buy Karein (₹$spinPrice / Spin)',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (packs.length <= 3)
                      Row(
                        children: List.generate(packs.length, (idx) {
                          final int qty = (packs[idx] as num).toInt();
                          return Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                left: idx == 0 ? 0 : 5,
                                right: idx == packs.length - 1 ? 0 : 5,
                              ),
                              child: _buildSpinPackTile(qty, qty * spinPrice),
                            ),
                          );
                        }),
                      )
                    else
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        alignment: WrapAlignment.center,
                        children: packs.map((p) {
                          final int qty = (p as num).toInt();
                          return SizedBox(
                            width: 98,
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
      ],
    );
  }

  Widget _buildSpinPackTile(int qty, num totalCost) {
    return BouncyTap(
      onTap: () => _buySpins(qty),
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.navyLight, AppColors.navyDark],
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.gold, width: 1.8),
          boxShadow: const [
            BoxShadow(color: Color(0x280A1833), blurRadius: 8, offset: Offset(0, 4)),
          ],
        ),
        child: Column(
          children: [
            Text(
              '$qty Spin',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
              ),
            ),
            const SizedBox(height: 7),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 5),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColors.goldBright, AppColors.gold],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              alignment: Alignment.center,
              child: Text(
                '₹$totalCost',
                style: const TextStyle(
                  color: AppColors.navyDark,
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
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
          ..._prizeClaims.map((p) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: AppColors.cardSurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: ListTile(
                  leading: const Icon(Icons.card_giftcard, color: AppColors.goldDark),
                  title: Text('Prize Claim: ${p['prizeLabel']}', style: const TextStyle(color: AppColors.textDark, fontWeight: FontWeight.w700)),
                  subtitle: Text('Status: ${p['status'].toString().toUpperCase()}', style: const TextStyle(color: AppColors.textMuted)),
                ),
              )),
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
                        });
                        _snack('+5 Free Spins Add Ho Gaye');
                      },
                      child: const Text('+5 Free Spins'),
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

    // Laurel wreath arcs left & right
    final leafPaint = Paint()
      ..color = AppColors.gold
      ..style = PaintingStyle.fill;
    for (final side in [-1.0, 1.0]) {
      for (int i = 0; i < 6; i++) {
        final double t = i / 5.0;
        final double a = (pi * 0.62 - t * pi * 0.66) * side;
        final double arcAngle = pi / 2 + a;
        final double leafR = innerR * 0.72;
        final pos = Offset(
          center.dx + leafR * cos(arcAngle),
          center.dy + leafR * sin(arcAngle),
        );
        canvas.save();
        canvas.translate(pos.dx, pos.dy);
        canvas.rotate(arcAngle + (side > 0 ? 0.5 : -0.5));
        canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 4.5, height: 8.5), leafPaint);
        canvas.restore();
      }
    }

    // Center "SPIN" text
    final tp = TextPainter(
      text: const TextSpan(
        text: 'SPIN',
        style: TextStyle(
          color: Colors.white,
          fontSize: 19,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.8,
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
      Rect.fromCenter(center: Offset(w / 2, h * 0.80), width: w * 0.92, height: h * 0.34),
      Paint()
        ..color = const Color(0x3D231509)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );

    // Lower bronze base tier
    final baseRect = Rect.fromCenter(center: Offset(w / 2, h * 0.68), width: w * 0.86, height: h * 0.42);
    canvas.drawOval(
      baseRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF5D4632), Color(0xFF332316)],
        ).createShader(baseRect),
    );
    canvas.drawOval(
      baseRect,
      Paint()
        ..color = AppColors.gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Upper bronze neck tier
    final topRect = Rect.fromCenter(center: Offset(w / 2, h * 0.42), width: w * 0.66, height: h * 0.44);
    canvas.drawOval(
      topRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF72573E), Color(0xFF3D2A1C)],
        ).createShader(topRect),
    );
    canvas.drawOval(
      topRect,
      Paint()
        ..color = AppColors.goldBright
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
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

    // 2. 16 Animated Golden Bulbs on Bezel
    const int bulbCount = 16;
    final double bulbRingR = outerRadius - bezelWidth * 0.5;
    for (int b = 0; b < bulbCount; b++) {
      final double bAngle = -pi / 2 + (b * 2 * pi / bulbCount) + (isSpinning ? angle * 0.25 : 0);
      final pos = Offset(center.dx + bulbRingR * cos(bAngle), center.dy + bulbRingR * sin(bAngle));

      final double wave = isSpinning
          ? (0.5 + 0.5 * sin(bulbPhase * 12 * pi + b * 1.4))
          : (0.5 + 0.5 * sin(bulbPhase * 2 * pi + b * 0.8));

      canvas.drawCircle(
        pos,
        5.5,
        Paint()
          ..color = Color.fromARGB((50 + 80 * wave).round(), 255, 229, 148)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.drawCircle(
        pos,
        3.2,
        Paint()
          ..color = Color.lerp(AppColors.goldDark, AppColors.goldBright, 0.45 + 0.55 * wave)!,
      );
    }

    // 3. Draw Rotating Pie Slices
    final wheelRect = Rect.fromCircle(center: center, radius: wheelRadius);
    for (int i = 0; i < segments.length; i++) {
      final seg = segments[i];
      final Color base = _resolveSegmentColor(seg['color'] ?? '#1682D4');
      final Color lighter = Color.lerp(base, Colors.white, 0.18)!;
      final Color deeper = Color.lerp(base, Colors.black, 0.14)!;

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
      ..strokeWidth = 1.8;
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
        ..strokeWidth = 3.2,
    );

    // 6. Upright Prize Icons & Labels inside each rotating wedge
    for (int i = 0; i < segments.length; i++) {
      final seg = segments[i];
      final Color base = _resolveSegmentColor(seg['color'] ?? '#1682D4');
      final bool darkInk = base.computeLuminance() > 0.44;
      final double midAngle = -pi / 2 + i * sweep + angle;

      final Offset prizeAnchor = Offset(
        center.dx + (wheelRadius * 0.65) * cos(midAngle),
        center.dy + (wheelRadius * 0.65) * sin(midAngle),
      );

      final String iconType = (seg['icon'] ?? '').toString();
      final String label = (seg['label'] ?? '').toString();

      _drawSliceIcon(canvas, iconType, Offset(prizeAnchor.dx, prizeAnchor.dy - 9));

      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: darkInk ? AppColors.navyDark : Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: label.length > 4 ? 13 : 15,
            shadows: darkInk
                ? null
                : const [Shadow(color: Color(0x88000000), blurRadius: 3, offset: Offset(0, 1))],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      tp.paint(canvas, Offset(prizeAnchor.dx - tp.width / 2, prizeAnchor.dy + 10));
    }
  }

  void _drawSliceIcon(Canvas canvas, String iconType, Offset pos) {
    if (iconType == 'mobile') {
      _drawPhoneIcon(canvas, pos);
    } else if (iconType == 'bike') {
      _drawBikeIcon(canvas, pos);
    } else if (iconType == 'car') {
      _drawCarIcon(canvas, pos);
    } else {
      final int stackCount = (iconType == 'coin_100' || iconType == 'coin_50') ? 3 : 2;
      _drawGoldCoinStack(canvas, pos, stackCount);
    }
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
  final bool isCash;
  final TextEditingController addressCtrl;
  final VoidCallback onClaim;

  const _RewardCelebrationDialog({
    required this.reward,
    required this.isCash,
    required this.addressCtrl,
    required this.onClaim,
  });

  @override
  State<_RewardCelebrationDialog> createState() => _RewardCelebrationDialogState();
}

class _RewardCelebrationDialogState extends State<_RewardCelebrationDialog> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.creamTop, AppColors.creamMid],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.gold, width: 2.5),
          boxShadow: const [
            BoxShadow(color: Color(0x660A1833), blurRadius: 24, offset: Offset(0, 10)),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'BADHAI HO! AAP JEETE HAIN',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: AppColors.navyDark,
                letterSpacing: 0.4,
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: 112,
              height: 112,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  AnimatedBuilder(
                    animation: _ctrl,
                    builder: (_, __) => Transform.rotate(
                      angle: _ctrl.value * 2 * pi,
                      child: CustomPaint(
                        size: const Size(112, 112),
                        painter: _SunburstPainter(),
                      ),
                    ),
                  ),
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(colors: [AppColors.navyLight, AppColors.navyDark]),
                      border: Border.all(color: AppColors.gold, width: 2.5),
                    ),
                    child: const Icon(Icons.emoji_events_rounded, size: 42, color: AppColors.goldBright),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.reward['label'].toString(),
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w900,
                color: AppColors.emerald,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.isCash
                  ? 'Claim karte hi ₹${widget.reward['value']} aapke wallet mein add ho jayega.'
                  : 'Apna delivery address dalein taaki admin prize bhej sake.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 13.5),
            ),
            if (!widget.isCash) ...[
              const SizedBox(height: 14),
              TextField(
                controller: widget.addressCtrl,
                style: const TextStyle(color: AppColors.textDark),
                decoration: const InputDecoration(labelText: 'Full Address & Pincode'),
              ),
            ],
            const SizedBox(height: 18),
            BouncyTap(
              onTap: widget.onClaim,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [AppColors.navyLight, AppColors.navyDark]),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: AppColors.gold, width: 2),
                ),
                alignment: Alignment.center,
                child: const Text(
                  'CLAIM NOW',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: 0.8),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SunburstPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    final paint = Paint()..color = const Color(0x55F3C043);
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
