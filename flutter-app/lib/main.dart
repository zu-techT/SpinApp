import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const SpinWinApp());
}

class SpinWinApp extends StatelessWidget {
  const SpinWinApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Spin & Win Pro',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0B1120),
        primaryColor: const Color(0xFFF59E0B),
        cardColor: const Color(0xFF1E293B),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFF59E0B),
          secondary: Color(0xFF10B981),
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
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _urlCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadSavedUrl();
  }

  @override
  void dispose() {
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
      _snack('Live login ke liye URL, Phone aur Password bharein — ya neeche Demo Mode dabayein');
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
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 18),
              const Icon(Icons.casino, size: 68, color: Color(0xFFF59E0B)),
              const SizedBox(height: 10),
              const Text(
                'SPIN & WIN PRO',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold, letterSpacing: 1.2),
              ),
              const SizedBox(height: 4),
              const Text(
                'Daily Spin • Instant Wallet • Fixed Interest',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 20),
              // Instant Demo Mode Button
              ElevatedButton.icon(
                onPressed: _enterDemoMode,
                icon: const Icon(Icons.play_circle_fill, size: 24),
                label: const Text(
                  'OFFLINE DEMO MODE (Bina Backend Test Karein)',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF10B981),
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 20),
              const Row(
                children: [
                  Expanded(child: Divider(color: Colors.white24)),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10),
                    child: Text('YA LIVE SERVER CONNECT KAREIN', style: TextStyle(fontSize: 11, color: Colors.white54)),
                  ),
                  Expanded(child: Divider(color: Colors.white24)),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _urlCtrl,
                decoration: const InputDecoration(
                  labelText: 'Railway Backend URL',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.cloud),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Aapka Naam (New user ke liye)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Mobile Number',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.phone_android),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _passCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.lock),
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: _loading ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF59E0B),
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
                child: _loading
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('LOGIN / REGISTER', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ],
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

class _HomeShellState extends State<HomeShell> with SingleTickerProviderStateMixin {
  int _tabIndex = 0;
  Map<String, dynamic>? _user;
  Map<String, dynamic>? _config;
  List<dynamic> _transactions = [];
  List<dynamic> _fds = [];
  List<dynamic> _prizeClaims = [];
  bool _loading = true;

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
  double _currentAngle = 0;
  bool _isSpinning = false;

  @override
  void initState() {
    super.initState();
    _wheelCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 4000));
    if (widget.isDemo) {
      _initDemoState();
    } else {
      _fetchState();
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
          {'id': 1, 'label': '₹1', 'type': 'cash', 'value': 1, 'icon': 'coin_1', 'weight': 25, 'color': '#EF5350'},
          {'id': 2, 'label': '₹5', 'type': 'cash', 'value': 5, 'icon': 'coin_5', 'weight': 20, 'color': '#26A69A'},
          {'id': 3, 'label': '₹10', 'type': 'cash', 'value': 10, 'icon': 'coin_10', 'weight': 18, 'color': '#42A5F5'},
          {'id': 4, 'label': '₹50', 'type': 'cash', 'value': 50, 'icon': 'coin_50', 'weight': 14, 'color': '#66BB6A'},
          {'id': 5, 'label': '₹100', 'type': 'cash', 'value': 100, 'icon': 'coin_100', 'weight': 10, 'color': '#FFA726'},
          {'id': 6, 'label': 'Mobile', 'type': 'item', 'value': 0, 'icon': 'mobile', 'weight': 6, 'color': '#AB47BC'},
          {'id': 7, 'label': 'Bike', 'type': 'item', 'value': 0, 'icon': 'bike', 'weight': 4, 'color': '#5C6BC0'},
          {'id': 8, 'label': 'Car', 'type': 'item', 'value': 0, 'icon': 'car', 'weight': 3, 'color': '#EC407A'},
        ],
        'fdPlans': [
          {'id': 'plan_weekly', 'name': 'Weekly Fixed Plan', 'days': 7, 'interestPercent': 10, 'minAmount': 50, 'maxAmount': 50000, 'active': true},
          {'id': 'plan_monthly', 'name': 'Monthly Booster Plan', 'days': 30, 'interestPercent': 50, 'minAmount': 100, 'maxAmount': 100000, 'active': true},
        ],
      };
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

      final double jitter = (Random().nextDouble() - 0.5) * (sweep * 0.45);
      final double endAngle = _currentAngle + (6 * 2 * pi) + delta + jitter;

      final animation = Tween<double>(begin: _currentAngle, end: endAngle).animate(
        CurvedAnimation(parent: _wheelCtrl, curve: Curves.easeOutCubic),
      );

      void listener() {
        setState(() => _currentAngle = animation.value);
      }

      animation.addListener(listener);
      _wheelCtrl.reset();
      await _wheelCtrl.forward();
      animation.removeListener(listener);

      setState(() => _isSpinning = false);
      _showClaimDialog(wonSeg);
    } catch (e) {
      setState(() => _isSpinning = false);
      _snack('Spin error: $e');
    }
  }

  void _showClaimDialog(Map<String, dynamic> reward) {
    final addressCtrl = TextEditingController();
    final bool isCash = reward['type'] == 'cash';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('BADHAI HO! AAP JEETE HAIN', textAlign: TextAlign.center),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.emoji_events, size: 64, color: Color(0xFFF59E0B)),
            const SizedBox(height: 10),
            Text(
              reward['label'].toString(),
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: Color(0xFF10B981)),
            ),
            const SizedBox(height: 8),
            Text(
              isCash
                  ? 'Claim karte hi ₹${reward['value']} aapke wallet mein add ho jayega.'
                  : 'Apna delivery address dalein taaki admin prize bhej sake.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70),
            ),
            if (!isCash) ...[
              const SizedBox(height: 12),
              TextField(
                controller: addressCtrl,
                decoration: const InputDecoration(
                  labelText: 'Full Address & Pincode',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: () async {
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
              child: const Text('CLAIM NOW', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _buySpins(int count) async {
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
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final double wallet = (_user!['wallet'] as num).toDouble();
    final int freeSpins = (_user!['freeSpins'] as num).toInt();
    final int paidSpins = (_user!['paidSpins'] as num).toInt();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(_user!['name'], style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                if (widget.isDemo)
                  Container(
                    margin: const EdgeInsets.only(left: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(color: Colors.amber, borderRadius: BorderRadius.circular(6)),
                    child: const Text('DEMO', style: TextStyle(color: Colors.black, fontSize: 10, fontWeight: FontWeight.bold)),
                  ),
              ],
            ),
            Text('Spins: ${freeSpins + paidSpins} (Free: $freeSpins)', style: const TextStyle(fontSize: 11, color: Colors.amber)),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF10B981).withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF10B981)),
            ),
            alignment: Alignment.center,
            child: Text(
              '₹${wallet.toStringAsFixed(2)}',
              style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF34D399)),
            ),
          ),
          IconButton(icon: const Icon(Icons.logout), onPressed: _logout),
        ],
      ),
      body: IndexedStack(
        index: _tabIndex,
        children: [
          _buildSpinTab(),
          _buildFdTab(),
          _buildWalletTab(),
          if (widget.isDemo) _buildDemoAdminTab(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _tabIndex,
        backgroundColor: const Color(0xFF1E293B),
        selectedItemColor: const Color(0xFFF59E0B),
        unselectedItemColor: Colors.white60,
        onTap: (i) => setState(() => _tabIndex = i),
        items: [
          const BottomNavigationBarItem(icon: Icon(Icons.casino), label: 'Spin Wheel'),
          const BottomNavigationBarItem(icon: Icon(Icons.trending_up), label: 'Fixed Interest'),
          const BottomNavigationBarItem(icon: Icon(Icons.account_balance_wallet), label: 'Wallet'),
          if (widget.isDemo)
            const BottomNavigationBarItem(icon: Icon(Icons.admin_panel_settings), label: 'Demo Admin'),
        ],
      ),
    );
  }

  Widget _buildSpinTab() {
    final List segments = _config!['wheelSegments'];
    final List packs = _config!['spinPacks'] ?? [1, 5, 10];
    final num spinPrice = _config!['spinPrice'] ?? 10;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          const SizedBox(height: 4),
          const Icon(Icons.arrow_drop_down, size: 48, color: Color(0xFFF59E0B)),
          SizedBox(
            width: 310,
            height: 310,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Transform.rotate(
                  angle: _currentAngle,
                  child: CustomPaint(
                    size: const Size(310, 310),
                    painter: WheelPainter(segments: segments),
                  ),
                ),
                GestureDetector(
                  onTap: _spinWheel,
                  child: Container(
                    width: 74,
                    height: 74,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF0F172A),
                      border: Border.all(color: const Color(0xFFF59E0B), width: 4),
                      boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 10)],
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      'SPIN',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFFF59E0B)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isSpinning ? null : _spinWheel,
              icon: const Icon(Icons.play_arrow),
              label: Text(
                _isSpinning ? 'GHOOM RAHA HAI...' : 'SPIN NOW',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF59E0B),
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Extra Spins Buy Karein (₹$spinPrice / Spin)',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: packs.map((p) {
                    final int qty = (p as num).toInt();
                    return ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0284C7),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => _buySpins(qty),
                      child: Text('$qty Spin (₹${qty * spinPrice})'),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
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
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          const Text(
            'Apne wallet ke paise weekly ya monthly plan mein fix karein aur maturity par seedha wallet mein payout paayein.',
            style: TextStyle(color: Colors.white70, fontSize: 13),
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
          const Text('Mere Active Fixed Plans', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (_fds.isEmpty)
            const Text('Abhi koi fixed plan active nahi hai.', style: TextStyle(color: Colors.white54)),
          ..._fds.map((fd) {
            final int maturesAt = (fd['maturesAt'] as num).toInt();
            final bool isMatured = DateTime.now().millisecondsSinceEpoch >= maturesAt;
            final bool isClaimed = fd['status'] == 'claimed';
            final Duration rem = Duration(milliseconds: max(0, maturesAt - DateTime.now().millisecondsSinceEpoch));

            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                title: Text('${fd['planName']} (${fd['interestPercent']}%)'),
                subtitle: Text(
                  'Fix: ₹${fd['principal']} → Milega: ₹${fd['maturityAmount']}\n'
                  '${isClaimed ? 'Claimed in Wallet' : (isMatured ? 'Maturity Complete!' : 'Bacha samay: ${rem.inDays}d ${rem.inHours % 24}h ${rem.inMinutes % 60}m')}',
                ),
                trailing: isClaimed
                    ? const Chip(label: Text('Claimed'))
                    : ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isMatured ? const Color(0xFF10B981) : Colors.grey,
                          foregroundColor: Colors.black,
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
                        child: Text(isMatured ? 'Claim' : 'Locked'),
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
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Deposit Funds (Min ₹$minDep)', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Center(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(
                        qrUrl,
                        width: 150,
                        height: 150,
                        errorBuilder: (_, __, ___) => const Icon(Icons.qr_code_2, size: 120),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('UPI: $adminUpi', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.amber)),
                      IconButton(
                        icon: const Icon(Icons.copy, size: 18),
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
                    decoration: InputDecoration(labelText: 'Deposit Amount (Min ₹$minDep)', border: const OutlineInputBorder()),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _utrCtrl,
                    decoration: const InputDecoration(labelText: '12-Digit UTR / Ref No.', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF10B981), foregroundColor: Colors.black),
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
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Withdraw Funds (Min ₹$minWdr)', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _wdrAmtCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: 'Withdraw Amount (Min ₹$minWdr)', border: const OutlineInputBorder()),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _upiCtrl,
                    decoration: const InputDecoration(labelText: 'Aapka UPI ID (e.g. name@okaxis)', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFF59E0B), foregroundColor: Colors.black),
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
          ),
          const SizedBox(height: 16),
          const Text('Recent Wallet & Prize History', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ..._prizeClaims.map((p) => Card(
                child: ListTile(
                  leading: const Icon(Icons.card_giftcard, color: Colors.amber),
                  title: Text('Prize Claim: ${p['prizeLabel']}'),
                  subtitle: Text('Status: ${p['status'].toString().toUpperCase()}'),
                ),
              )),
          ..._transactions.map((t) => Card(
                child: ListTile(
                  title: Text(t['note'] ?? t['type']),
                  subtitle: Text('Status: ${t['status'].toString().toUpperCase()}'),
                  trailing: Text(
                    '₹${t['amount']}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: (t['amount'] as num) >= 0 ? const Color(0xFF34D399) : Colors.redAccent,
                    ),
                  ),
                ),
              )),
        ],
      ),
    );
  }

  // Built-in Admin Simulator for Offline Testing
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
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.amber),
          ),
          const SizedBox(height: 4),
          const Text(
            'Yahan se aap bina backend ke Deposit/Withdraw approve, Spin rate change, aur FD ko instant mature karke test kar sakte hain.',
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Quick Wallet & Spin Controls', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF10B981), foregroundColor: Colors.black),
                        onPressed: () {
                          setState(() {
                            _user!['wallet'] = (_user!['wallet'] as num).toDouble() + 500;
                          });
                          _snack('+₹500 Demo Balance Add Ho Gaya');
                        },
                        child: const Text('+₹500 Wallet Add'),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0284C7), foregroundColor: Colors.white),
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
                          decoration: const InputDecoration(
                            labelText: '1 Spin Rate (₹)',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        onPressed: () {
                          final r = double.tryParse(_spinRateCtrl.text) ?? 10;
                          setState(() => _config!['spinPrice'] = r);
                          _snack('Spin rate ₹$r update ho gaya');
                        },
                        child: const Text('Update Rate'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Pending Deposit / Withdrawal Approvals', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  if (pendingTx.isEmpty)
                    const Text('Koi pending request nahi hai.', style: TextStyle(color: Colors.white54, fontSize: 12)),
                  ...pendingTx.map((t) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text('${t['type'].toString().toUpperCase()} — ₹${t['amount']}'),
                        subtitle: Text(t['note'] ?? ''),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.check_circle, color: Colors.green),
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
                              icon: const Icon(Icons.cancel, color: Colors.red),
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
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Active Fixed Deposits (Instant Mature Test)', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  if (activeFds.isEmpty)
                    const Text('Koi active FD nahi hai.', style: TextStyle(color: Colors.white54, fontSize: 12)),
                  ...activeFds.map((f) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text('${f['planName']} (₹${f['principal']} → ₹${f['maturityAmount']})'),
                        trailing: ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.amber, foregroundColor: Colors.black),
                          onPressed: () {
                            setState(() {
                              f['maturesAt'] = DateTime.now().millisecondsSinceEpoch - 1000;
                            });
                            _snack('FD Mature ho gayi! Ab Fixed Interest tab mein jaakar Claim dabayein.');
                          },
                          child: const Text('Instant Mature'),
                        ),
                      )),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Add New Interest Plan (Weekly / Monthly)', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _planNameCtrl,
                    decoration: const InputDecoration(labelText: 'Plan Name (e.g. 15 Days Special)', isDense: true, border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _planDaysCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Days (e.g. 7)', isDense: true, border: OutlineInputBorder()),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _planRateCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Interest % (e.g. 15)', isDense: true, border: OutlineInputBorder()),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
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
                      child: const Text('+ Add Plan'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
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

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(widget.plan['name'], style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                Chip(
                  backgroundColor: const Color(0xFF10B981).withOpacity(0.2),
                  label: Text('+${widget.plan['interestPercent']}% in ${widget.plan['days']} Days',
                      style: const TextStyle(color: Color(0xFF34D399), fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            Text('Limit: ₹${widget.plan['minAmount']} - ₹${widget.plan['maxAmount']}',
                style: const TextStyle(color: Colors.white60, fontSize: 12)),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _amtCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Fix Amount (₹)',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('Maturity Return', style: TextStyle(fontSize: 11, color: Colors.white60)),
                    Text('₹${returnAmt.toStringAsFixed(2)}',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFFF59E0B))),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0284C7), foregroundColor: Colors.white),
                onPressed: () => widget.onInvest(amt),
                child: const Text('FIX WALLET BALANCE NOW', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class WheelPainter extends CustomPainter {
  final List segments;
  WheelPainter({required this.segments});

  Color _parseHex(String hex) {
    final clean = hex.replaceAll('#', '');
    return Color(int.parse('FF$clean', radix: 16));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final sweep = (2 * pi) / segments.length;

    final borderPaint = Paint()
      ..color = const Color(0xFFF59E0B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7;

    for (int i = 0; i < segments.length; i++) {
      final seg = segments[i];
      final startAngle = -pi / 2 - sweep / 2 + i * sweep;
      final paint = Paint()
        ..color = _parseHex(seg['color'] ?? '#3B82F6')
        ..style = PaintingStyle.fill;

      canvas.drawArc(Rect.fromCircle(center: center, radius: radius), startAngle, sweep, true, paint);

      final linePaint = Paint()
        ..color = Colors.white30
        ..strokeWidth = 2;
      canvas.drawLine(
        center,
        Offset(center.dx + radius * cos(startAngle), center.dy + radius * sin(startAngle)),
        linePaint,
      );

      final midAngle = startAngle + sweep / 2;
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(midAngle + pi / 2);

      _drawVectorIcon(canvas, seg['icon'] ?? '', Offset(0, -radius * 0.68));

      final tp = TextPainter(
        text: TextSpan(
          text: seg['label'].toString(),
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 13,
            shadows: [Shadow(color: Colors.black87, blurRadius: 3)],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(-tp.width / 2, -radius * 0.50));

      canvas.restore();
    }

    canvas.drawCircle(center, radius, borderPaint);
  }

  void _drawVectorIcon(Canvas canvas, String iconType, Offset pos) {
    final p = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;
    final fillP = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    if (iconType == 'mobile') {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: pos, width: 14, height: 22), const Radius.circular(3)),
        p,
      );
      canvas.drawCircle(Offset(pos.dx, pos.dy + 7), 1.3, fillP);
    } else if (iconType == 'bike') {
      canvas.drawCircle(Offset(pos.dx - 8, pos.dy + 4), 4.5, p);
      canvas.drawCircle(Offset(pos.dx + 8, pos.dy + 4), 4.5, p);
      canvas.drawLine(Offset(pos.dx - 8, pos.dy + 4), Offset(pos.dx, pos.dy - 3), p);
      canvas.drawLine(Offset(pos.dx, pos.dy - 3), Offset(pos.dx + 8, pos.dy + 4), p);
      canvas.drawLine(Offset(pos.dx - 3, pos.dy - 5), Offset(pos.dx + 3, pos.dy - 5), p);
    } else if (iconType == 'car') {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(pos.dx, pos.dy + 1), width: 24, height: 9), const Radius.circular(2)),
        fillP,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(pos.dx, pos.dy - 4), width: 14, height: 7), const Radius.circular(2)),
        fillP,
      );
      final wheelP = Paint()..color = Colors.black87;
      canvas.drawCircle(Offset(pos.dx - 7, pos.dy + 6), 3, wheelP);
      canvas.drawCircle(Offset(pos.dx + 7, pos.dy + 6), 3, wheelP);
    } else {
      canvas.drawCircle(pos, 10, p);
      canvas.drawCircle(pos, 7, Paint()..color = Colors.white24);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
