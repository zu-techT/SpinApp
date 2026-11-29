const express = require('express');
const fs = require('fs');
const path = require('path');
const { Pool } = require('pg');

const app = express();
app.use(express.json({ limit: '2mb' }));

app.use((req, res, next) => {
  res.header('Access-Control-Allow-Origin', '*');
  res.header('Access-Control-Allow-Headers', 'Origin, X-Requested-With, Content-Type, Accept, x-admin-password');
  res.header('Access-Control-Allow-Methods', 'GET, POST, PUT, DELETE, OPTIONS');
  if (req.method === 'OPTIONS') return res.sendStatus(200);
  next();
});

const DATA_FILE = path.join(__dirname, 'db_state.json');
const pool = process.env.DATABASE_URL
  ? new Pool({ connectionString: process.env.DATABASE_URL, ssl: { rejectUnauthorized: false } })
  : null;

const defaultState = {
  settings: {
    adminPassword: process.env.ADMIN_PASSWORD || 'admin123',
    dailyFreeSpins: 1,
    spinPrice: 10,
    spinPacks: [1, 5, 10],
    minDeposit: 50,
    minWithdrawal: 100,
    upiId: 'merchant@upi',
    qrImageUrl: '',
    mysteryBoxAmount: 50,
    mysteryBoxPlanId: 'plan_weekly',
    couponCode: 'STAR50',
    couponTitle: '50% Special Bonus Coupon',
    couponDescription: 'Admin ke dwara diya gaya special offer coupon!',
    wheelSegments: [
      { id: 1, label: '₹500', type: 'cash', value: 500, icon: 'coin_500', weight: 1.5, color: '#F4B844' },
      { id: 2, label: 'Mobile', type: 'item', value: 0, icon: 'mobile', weight: 1.5, color: '#A0257B' },
      { id: 3, label: '₹10', type: 'cash', value: 10, icon: 'coin_10', weight: 12, color: '#368A3E' },
      { id: 4, label: 'Coupon', type: 'coupon', value: 0, icon: 'coupon', weight: 7, color: '#66349E' },
      { id: 5, label: 'Bike', type: 'item', value: 0, icon: 'bike', weight: 0.5, color: '#1D2C7C' },
      { id: 6, label: '₹50', type: 'cash', value: 50, icon: 'coin_50', weight: 6, color: '#E4641A' },
      { id: 7, label: 'Headphone', type: 'item', value: 0, icon: 'headphone', weight: 2, color: '#117A7C' },
      { id: 8, label: 'Mystery Box', type: 'mystery_box', value: 0, icon: 'mystery_box', weight: 5, color: '#63258A' },
      { id: 9, label: '₹5', type: 'cash', value: 5, icon: 'coin_5', weight: 16, color: '#DF751A' },
      { id: 10, label: 'Free Spin', type: 'free_spin', value: 1, icon: 'free_spin', weight: 8, color: '#6D2F9E' },
      { id: 11, label: 'Laptop', type: 'item', value: 0, icon: 'laptop', weight: 0.5, color: '#1C65D1' },
      { id: 12, label: '₹100', type: 'cash', value: 100, icon: 'coin_100', weight: 3, color: '#32883F' },
      { id: 13, label: 'Earbuds', type: 'item', value: 0, icon: 'earbuds', weight: 2, color: '#642B91' },
      { id: 14, label: 'Car', type: 'item', value: 0, icon: 'car', weight: 0.2, color: '#DE5268' },
      { id: 15, label: 'Better Luck Next Time', type: 'none', value: 0, icon: 'better_luck', weight: 14.8, color: '#1A7AC9' },
      { id: 16, label: 'Smart TV', type: 'item', value: 0, icon: 'smart_tv', weight: 1, color: '#702D9C' },
      { id: 17, label: '₹1', type: 'cash', value: 1, icon: 'coin_1', weight: 19, color: '#DC4A58' }
    ]
  },
  fdPlans: [
    { id: 'plan_weekly', name: 'Weekly Fixed Plan', days: 7, interestPercent: 10, minAmount: 50, maxAmount: 50000, active: true },
    { id: 'plan_monthly', name: 'Monthly Booster Plan', days: 30, interestPercent: 50, minAmount: 100, maxAmount: 100000, active: true }
  ],
  users: {},
  transactions: [],
  fds: [],
  prizeClaims: []
};

let db = JSON.parse(JSON.stringify(defaultState));

const FREE_SPIN_COOLDOWN_MS = 24 * 3600 * 1000;

function mergeLoadedState(loaded) {
  const merged = { ...defaultState, ...loaded };
  const loadedSettings = (loaded && loaded.settings) || {};
  merged.settings = { ...defaultState.settings, ...loadedSettings };
  // Upgrade untouched legacy 8-slice default to the 17-slice STAR SPIN wheel
  if (
    Array.isArray(loadedSettings.wheelSegments) &&
    loadedSettings.wheelSegments.length === 8 &&
    !loadedSettings.wheelSegments.some(s => s.type === 'mystery_box' || s.type === 'coupon')
  ) {
    merged.settings.wheelSegments = defaultState.settings.wheelSegments;
  }
  return merged;
}

async function initDB() {
  if (pool) {
    await pool.query(`CREATE TABLE IF NOT EXISTS app_state (id INT PRIMARY KEY, data JSONB NOT NULL)`);
    const res = await pool.query(`SELECT data FROM app_state WHERE id = 1`);
    if (res.rows.length > 0) {
      db = mergeLoadedState(res.rows[0].data);
    } else {
      await pool.query(`INSERT INTO app_state (id, data) VALUES (1, $1)`, [db]);
    }
    console.log('Connected to PostgreSQL');
  } else if (fs.existsSync(DATA_FILE)) {
    try {
      db = mergeLoadedState(JSON.parse(fs.readFileSync(DATA_FILE, 'utf8')));
    } catch (e) {
      console.error('JSON read error');
    }
  }
}

async function saveDB() {
  if (pool) {
    await pool.query(
      `INSERT INTO app_state (id, data) VALUES (1, $1) ON CONFLICT (id) DO UPDATE SET data = EXCLUDED.data`,
      [db]
    );
  } else {
    fs.writeFileSync(DATA_FILE, JSON.stringify(db, null, 2));
  }
}

function syncUserSpinTimer(user) {
  const totalSpins = (Number(user.freeSpins) || 0) + (Number(user.paidSpins) || 0);
  if (totalSpins > 0) {
    user.nextFreeSpinAt = null;
  } else if (!user.nextFreeSpinAt && !user.pendingReward) {
    user.nextFreeSpinAt = Date.now() + FREE_SPIN_COOLDOWN_MS;
  }
}

function adminAuth(req, res, next) {
  const pass = req.headers['x-admin-password'];
  if (pass !== db.settings.adminPassword) {
    return res.status(401).json({ ok: false, message: 'Galat Admin Password' });
  }
  next();
}

// --- USER APIs ---
app.post('/api/auth/login', async (req, res) => {
  const { phone, name, password } = req.body;
  if (!phone || !password) return res.status(400).json({ ok: false, message: 'Phone aur password zaroori hai' });

  const cleanPhone = String(phone).trim();
  let user = db.users[cleanPhone];

  if (!user) {
    user = {
      id: cleanPhone,
      phone: cleanPhone,
      name: (name && String(name).trim()) || 'Player ' + cleanPhone.slice(-4),
      password: String(password),
      wallet: 0,
      freeSpins: Number(db.settings.dailyFreeSpins) || 1,
      paidSpins: 0,
      nextFreeSpinAt: null,
      pendingReward: null,
      blocked: false,
      createdAt: Date.now()
    };
    db.users[cleanPhone] = user;
  } else {
    if (user.password !== String(password)) {
      return res.status(401).json({ ok: false, message: 'Password galat hai' });
    }
    if (user.blocked) {
      return res.status(403).json({ ok: false, message: 'Aapka account blocked hai' });
    }
  }

  syncUserSpinTimer(user);
  await saveDB();
  res.json({ ok: true, user });
});

app.get('/api/user/state', async (req, res) => {
  const userId = String(req.query.userId || '').trim();
  const user = db.users[userId];
  if (!user) return res.status(404).json({ ok: false, message: 'User nahi mila' });
  if (user.blocked) return res.status(403).json({ ok: false, message: 'Account blocked hai' });

  syncUserSpinTimer(user);
  await saveDB();

  res.json({
    ok: true,
    user,
    config: {
      dailyFreeSpins: db.settings.dailyFreeSpins,
      spinPrice: db.settings.spinPrice,
      spinPacks: db.settings.spinPacks,
      minDeposit: db.settings.minDeposit,
      minWithdrawal: db.settings.minWithdrawal,
      upiId: db.settings.upiId,
      qrImageUrl: db.settings.qrImageUrl,
      mysteryBoxAmount: Number(db.settings.mysteryBoxAmount) || 50,
      mysteryBoxPlanId: db.settings.mysteryBoxPlanId || 'plan_weekly',
      couponCode: db.settings.couponCode || 'STAR50',
      couponTitle: db.settings.couponTitle || 'Special Bonus Coupon',
      couponDescription: db.settings.couponDescription || '',
      wheelSegments: db.settings.wheelSegments,
      fdPlans: db.fdPlans.filter(p => p.active)
    },
    transactions: db.transactions.filter(t => t.userId === userId).slice(0, 30),
    fds: db.fds.filter(f => f.userId === userId),
    prizeClaims: db.prizeClaims.filter(c => c.userId === userId)
  });
});

app.post('/api/spin/play', async (req, res) => {
  const { userId } = req.body;
  const user = db.users[userId];
  if (!user || user.blocked) return res.status(403).json({ ok: false, message: 'Invalid user' });

  if (user.pendingReward) {
    return res.status(400).json({ ok: false, message: 'Pehle apna pichla reward claim karein!' });
  }

  if (user.freeSpins > 0) {
    user.freeSpins -= 1;
  } else if (user.paidSpins > 0) {
    user.paidSpins -= 1;
  } else {
    syncUserSpinTimer(user);
    await saveDB();
    return res.status(400).json({ ok: false, message: 'Spin khatam ho gaye hain. 24h timer check karein ya spin buy karein!' });
  }

  const segments = db.settings.wheelSegments;
  const totalWeight = segments.reduce((sum, s) => sum + (Number(s.weight) || 0), 0);
  let rand = Math.random() * (totalWeight || segments.length);
  let selectedIndex = 0;

  for (let i = 0; i < segments.length; i++) {
    const w = totalWeight > 0 ? (Number(segments[i].weight) || 0) : 1;
    if (rand < w) {
      selectedIndex = i;
      break;
    }
    rand -= w;
  }

  const wonSegment = segments[selectedIndex];
  const mysteryAmt = Number(db.settings.mysteryBoxAmount) || 50;
  const mysteryPlan = db.fdPlans.find(p => p.id === db.settings.mysteryBoxPlanId && p.active) || db.fdPlans.find(p => p.active);

  user.pendingReward = {
    ...wonSegment,
    wonAt: Date.now(),
    ...(wonSegment.type === 'mystery_box'
      ? {
          mysteryAmount: mysteryAmt,
          mysteryPlanName: mysteryPlan ? mysteryPlan.name : 'Fixed Interest Plan',
          mysteryPlanDays: mysteryPlan ? Number(mysteryPlan.days) : 7,
          mysteryPlanInterest: mysteryPlan ? Number(mysteryPlan.interestPercent) : 10
        }
      : {}),
    ...(wonSegment.type === 'coupon'
      ? {
          couponCode: db.settings.couponCode || 'STAR50',
          couponTitle: db.settings.couponTitle || 'Special Bonus Coupon',
          couponDescription: db.settings.couponDescription || ''
        }
      : {})
  };

  if ((Number(user.freeSpins) || 0) + (Number(user.paidSpins) || 0) <= 0 && wonSegment.type !== 'free_spin') {
    user.nextFreeSpinAt = Date.now() + FREE_SPIN_COOLDOWN_MS;
  }

  await saveDB();
  res.json({ ok: true, segmentIndex: selectedIndex, segment: user.pendingReward, user });
});

app.post('/api/spin/claim', async (req, res) => {
  const { userId, address } = req.body;
  const user = db.users[userId];
  if (!user || !user.pendingReward) {
    return res.status(400).json({ ok: false, message: 'Koi pending reward nahi hai' });
  }

  const reward = user.pendingReward;
  user.pendingReward = null;

  if (reward.type === 'cash') {
    const amount = Number(reward.value) || 0;
    user.wallet = Number((user.wallet + amount).toFixed(2));
    db.transactions.unshift({
      id: 'TX' + Date.now(),
      userId: user.id,
      userName: user.name,
      type: 'spin_win',
      amount,
      status: 'approved',
      note: 'Spin Win Claim: ' + reward.label,
      createdAt: Date.now()
    });
  } else if (reward.type === 'free_spin') {
    const spinsWon = Number(reward.value) || 1;
    user.freeSpins = (Number(user.freeSpins) || 0) + spinsWon;
    user.nextFreeSpinAt = null;
    db.transactions.unshift({
      id: 'TX' + Date.now(),
      userId: user.id,
      userName: user.name,
      type: 'spin_bonus',
      amount: 0,
      status: 'approved',
      note: `Spin Win: +${spinsWon} Free Spin`,
      createdAt: Date.now()
    });
  } else if (reward.type === 'mystery_box') {
    const principal = Number(reward.mysteryAmount || db.settings.mysteryBoxAmount) || 50;
    const plan =
      db.fdPlans.find(p => p.id === db.settings.mysteryBoxPlanId && p.active) ||
      db.fdPlans.find(p => p.active) || {
        id: 'mystery_plan',
        name: reward.mysteryPlanName || 'Weekly Fixed Plan',
        days: Number(reward.mysteryPlanDays) || 7,
        interestPercent: Number(reward.mysteryPlanInterest) || 10
      };
    const rate = Number(plan.interestPercent) || 10;
    const days = Number(plan.days) || 7;
    const maturityAmount = Number((principal + (principal * rate) / 100).toFixed(2));
    const now = Date.now();
    const fd = {
      id: 'FD' + now,
      userId: user.id,
      userName: user.name,
      planId: plan.id,
      planName: `${plan.name} (Mystery Box)`,
      days,
      interestPercent: rate,
      principal,
      maturityAmount,
      startTime: now,
      maturesAt: now + days * 86400000,
      status: 'active',
      source: 'mystery_box'
    };
    db.fds.unshift(fd);
    db.transactions.unshift({
      id: 'TX' + now,
      userId: user.id,
      userName: user.name,
      type: 'mystery_box_fd',
      amount: principal,
      status: 'approved',
      note: `Mystery Box ₹${principal} auto-invested in ${plan.name}`,
      createdAt: now
    });
  } else if (reward.type === 'coupon') {
    const code = reward.couponCode || db.settings.couponCode || 'STAR50';
    const title = reward.couponTitle || db.settings.couponTitle || 'Special Bonus Coupon';
    db.prizeClaims.unshift({
      id: 'CPN' + Date.now(),
      userId: user.id,
      userName: user.name,
      phone: user.phone,
      kind: 'coupon',
      prizeLabel: `Coupon: ${code}`,
      couponCode: code,
      couponTitle: title,
      couponDescription: reward.couponDescription || db.settings.couponDescription || '',
      address: title,
      status: 'approved',
      createdAt: Date.now()
    });
  } else if (reward.type === 'none') {
    // Better Luck Next Time - no payout
  } else {
    db.prizeClaims.unshift({
      id: 'PRZ' + Date.now(),
      userId: user.id,
      userName: user.name,
      phone: user.phone,
      prizeLabel: reward.label,
      address: address || 'Phone par sampark karein',
      status: 'pending',
      createdAt: Date.now()
    });
  }

  syncUserSpinTimer(user);
  await saveDB();
  res.json({ ok: true, user, claimed: reward });
});

app.post('/api/spin/claim-free', async (req, res) => {
  const { userId } = req.body;
  const user = db.users[userId];
  if (!user || user.blocked) return res.status(403).json({ ok: false, message: 'Invalid user' });

  const totalSpins = (Number(user.freeSpins) || 0) + (Number(user.paidSpins) || 0);
  if (totalSpins > 0) {
    return res.status(400).json({ ok: false, message: 'Aapke paas abhi spins bache hue hain!' });
  }
  if (!user.nextFreeSpinAt || Date.now() < user.nextFreeSpinAt) {
    return res.status(400).json({ ok: false, message: 'Abhi 24h timer poora nahi hua hai!' });
  }

  const grant = Number(db.settings.dailyFreeSpins) || 1;
  user.freeSpins = grant;
  user.nextFreeSpinAt = null;
  db.transactions.unshift({
    id: 'TX' + Date.now(),
    userId: user.id,
    userName: user.name,
    type: 'daily_free_claim',
    amount: 0,
    status: 'approved',
    note: `24h Free Spin Claimed (+${grant} Free Spin)`,
    createdAt: Date.now()
  });

  await saveDB();
  res.json({ ok: true, user });
});

app.post('/api/spin/buy', async (req, res) => {
  const { userId, count } = req.body;
  const user = db.users[userId];
  const qty = Number(count) || 0;
  if (!user || qty <= 0) return res.status(400).json({ ok: false, message: 'Invalid request' });

  const cost = Number((qty * Number(db.settings.spinPrice)).toFixed(2));
  if (user.wallet < cost) {
    return res.status(400).json({ ok: false, message: `Wallet mein ₹${cost} chahiye. Pehle deposit karein.` });
  }

  user.wallet = Number((user.wallet - cost).toFixed(2));
  user.paidSpins += qty;
  user.nextFreeSpinAt = null;

  db.transactions.unshift({
    id: 'TX' + Date.now(),
    userId: user.id,
    userName: user.name,
    type: 'buy_spin',
    amount: -cost,
    status: 'approved',
    note: `${qty} Spins kharide (₹${db.settings.spinPrice}/spin)`,
    createdAt: Date.now()
  });

  await saveDB();
  res.json({ ok: true, user });
});

app.post('/api/wallet/deposit', async (req, res) => {
  const { userId, amount, utr } = req.body;
  const user = db.users[userId];
  const amt = Number(amount) || 0;

  if (!user) return res.status(404).json({ ok: false, message: 'User nahi mila' });
  if (amt < Number(db.settings.minDeposit)) {
    return res.status(400).json({ ok: false, message: `Minimum deposit ₹${db.settings.minDeposit} hai` });
  }
  if (!utr || String(utr).trim().length < 6) {
    return res.status(400).json({ ok: false, message: 'Sahi UTR / Transaction ID dalein' });
  }

  db.transactions.unshift({
    id: 'DEP' + Date.now(),
    userId: user.id,
    userName: user.name,
    type: 'deposit',
    amount: amt,
    utr: String(utr).trim(),
    status: 'pending',
    note: `Deposit Request (UTR: ${String(utr).trim()})`,
    createdAt: Date.now()
  });

  await saveDB();
  res.json({ ok: true, message: 'Deposit request bhej di gayi hai. Admin approval ke baad wallet update hoga.' });
});

app.post('/api/wallet/withdraw', async (req, res) => {
  const { userId, amount, upiId } = req.body;
  const user = db.users[userId];
  const amt = Number(amount) || 0;

  if (!user) return res.status(404).json({ ok: false, message: 'User nahi mila' });
  if (amt < Number(db.settings.minWithdrawal)) {
    return res.status(400).json({ ok: false, message: `Minimum withdrawal ₹${db.settings.minWithdrawal} hai` });
  }
  if (user.wallet < amt) {
    return res.status(400).json({ ok: false, message: 'Wallet mein paryapt balance nahi hai' });
  }
  if (!upiId || !String(upiId).includes('@')) {
    return res.status(400).json({ ok: false, message: 'Sahi UPI ID dalein' });
  }

  user.wallet = Number((user.wallet - amt).toFixed(2));
  db.transactions.unshift({
    id: 'WDR' + Date.now(),
    userId: user.id,
    userName: user.name,
    type: 'withdrawal',
    amount: amt,
    upiId: String(upiId).trim(),
    status: 'pending',
    note: `Withdrawal to ${String(upiId).trim()}`,
    createdAt: Date.now()
  });

  await saveDB();
  res.json({ ok: true, user, message: 'Withdrawal request submit ho gayi hai!' });
});

app.post('/api/fd/create', async (req, res) => {
  const { userId, planId, amount } = req.body;
  const user = db.users[userId];
  const plan = db.fdPlans.find(p => p.id === planId && p.active);
  const amt = Number(amount) || 0;

  if (!user || !plan) return res.status(400).json({ ok: false, message: 'Invalid user ya plan' });
  if (amt < plan.minAmount || amt > plan.maxAmount) {
    return res.status(400).json({ ok: false, message: `Amount ₹${plan.minAmount} se ₹${plan.maxAmount} ke beech hona chahiye` });
  }
  if (user.wallet < amt) {
    return res.status(400).json({ ok: false, message: 'Wallet balance kam hai' });
  }

  user.wallet = Number((user.wallet - amt).toFixed(2));
  const maturityAmount = Number((amt + (amt * Number(plan.interestPercent)) / 100).toFixed(2));
  const now = Date.now();

  const fd = {
    id: 'FD' + now,
    userId: user.id,
    userName: user.name,
    planId: plan.id,
    planName: plan.name,
    days: Number(plan.days),
    interestPercent: Number(plan.interestPercent),
    principal: amt,
    maturityAmount,
    startTime: now,
    maturesAt: now + Number(plan.days) * 86400000,
    status: 'active'
  };

  db.fds.unshift(fd);
  db.transactions.unshift({
    id: 'TX' + now,
    userId: user.id,
    userName: user.name,
    type: 'fd_lock',
    amount: -amt,
    status: 'approved',
    note: `Fixed in ${plan.name} (${plan.interestPercent}% return)`,
    createdAt: now
  });

  await saveDB();
  res.json({ ok: true, user, fd });
});

app.post('/api/fd/claim', async (req, res) => {
  const { userId, fdId } = req.body;
  const user = db.users[userId];
  const fd = db.fds.find(f => f.id === fdId && f.userId === userId);

  if (!user || !fd) return res.status(404).json({ ok: false, message: 'FD record nahi mila' });
  if (fd.status !== 'active') return res.status(400).json({ ok: false, message: 'Yeh FD pehle hi claim ho chuki hai' });
  if (Date.now() < fd.maturesAt) {
    return res.status(400).json({ ok: false, message: 'Abhi maturity time poora nahi hua hai' });
  }

  fd.status = 'claimed';
  user.wallet = Number((user.wallet + fd.maturityAmount).toFixed(2));

  db.transactions.unshift({
    id: 'TX' + Date.now(),
    userId: user.id,
    userName: user.name,
    type: 'fd_maturity',
    amount: fd.maturityAmount,
    status: 'approved',
    note: `FD Maturity Claimed: ${fd.planName}`,
    createdAt: Date.now()
  });

  await saveDB();
  res.json({ ok: true, user, fd });
});

// --- ADMIN APIs ---
app.get('/api/admin/dashboard', adminAuth, (req, res) => {
  res.json({
    ok: true,
    settings: db.settings,
    fdPlans: db.fdPlans,
    users: Object.values(db.users),
    transactions: db.transactions.slice(0, 100),
    fds: db.fds.slice(0, 100),
    prizeClaims: db.prizeClaims.slice(0, 100)
  });
});

app.post('/api/admin/settings', adminAuth, async (req, res) => {
  const updates = req.body;
  db.settings = {
    ...db.settings,
    ...updates,
    dailyFreeSpins: Number(updates.dailyFreeSpins ?? db.settings.dailyFreeSpins),
    spinPrice: Number(updates.spinPrice ?? db.settings.spinPrice),
    minDeposit: Number(updates.minDeposit ?? db.settings.minDeposit),
    minWithdrawal: Number(updates.minWithdrawal ?? db.settings.minWithdrawal),
    mysteryBoxAmount: Number(updates.mysteryBoxAmount ?? db.settings.mysteryBoxAmount ?? 50),
    mysteryBoxPlanId: updates.mysteryBoxPlanId ?? db.settings.mysteryBoxPlanId ?? 'plan_weekly',
    couponCode: updates.couponCode ?? db.settings.couponCode ?? 'STAR50',
    couponTitle: updates.couponTitle ?? db.settings.couponTitle ?? 'Special Bonus Coupon',
    couponDescription: updates.couponDescription ?? db.settings.couponDescription ?? ''
  };
  await saveDB();
  res.json({ ok: true, settings: db.settings });
});

app.post('/api/admin/plans', adminAuth, async (req, res) => {
  const { action, plan, planId } = req.body;
  if (action === 'delete') {
    db.fdPlans = db.fdPlans.filter(p => p.id !== planId);
  } else if (action === 'save' && plan) {
    db.fdPlans.push({
      id: 'plan_' + Date.now(),
      name: plan.name,
      days: Number(plan.days),
      interestPercent: Number(plan.interestPercent),
      minAmount: Number(plan.minAmount),
      maxAmount: Number(plan.maxAmount),
      active: true
    });
  }
  await saveDB();
  res.json({ ok: true, fdPlans: db.fdPlans });
});

app.post('/api/admin/user/update', adminAuth, async (req, res) => {
  const { userId, walletDelta, blocked } = req.body;
  const user = db.users[userId];
  if (!user) return res.status(404).json({ ok: false, message: 'User not found' });

  if (walletDelta !== undefined && Number(walletDelta) !== 0) {
    const delta = Number(walletDelta);
    user.wallet = Math.max(0, Number((user.wallet + delta).toFixed(2)));
    db.transactions.unshift({
      id: 'ADM' + Date.now(),
      userId: user.id,
      userName: user.name,
      type: 'admin_adjust',
      amount: delta,
      status: 'approved',
      note: `Admin Balance Adjustment (${delta >= 0 ? '+' : ''}₹${delta})`,
      createdAt: Date.now()
    });
  }
  if (blocked !== undefined) user.blocked = Boolean(blocked);

  await saveDB();
  res.json({ ok: true, user });
});

app.post('/api/admin/transaction/action', adminAuth, async (req, res) => {
  const { txId, status, kind } = req.body;
  if (kind === 'prize') {
    const claim = db.prizeClaims.find(c => c.id === txId);
    if (!claim) return res.status(404).json({ ok: false, message: 'Claim not found' });
    claim.status = status;
    await saveDB();
    return res.json({ ok: true });
  }

  const tx = db.transactions.find(t => t.id === txId);
  if (!tx) return res.status(404).json({ ok: false, message: 'Transaction not found' });
  if (tx.status !== 'pending') return res.status(400).json({ ok: false, message: 'Already processed' });

  tx.status = status;
  const user = db.users[tx.userId];
  if (user) {
    if (tx.type === 'deposit' && status === 'approved') {
      user.wallet = Number((user.wallet + Number(tx.amount)).toFixed(2));
    } else if (tx.type === 'withdrawal' && status === 'rejected') {
      user.wallet = Number((user.wallet + Number(tx.amount)).toFixed(2));
    }
  }

  await saveDB();
  res.json({ ok: true });
});

app.post('/api/admin/fd/mature', adminAuth, async (req, res) => {
  const { fdId } = req.body;
  const fd = db.fds.find(f => f.id === fdId);
  if (!fd) return res.status(404).json({ ok: false, message: 'FD not found' });
  fd.maturesAt = Date.now() - 1000;
  await saveDB();
  res.json({ ok: true });
});

app.get('/', (req, res) => res.redirect('/admin'));

app.get('/admin', (req, res) => {
  res.send(`<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8" />
<meta name="viewport" content="width=device-width, initial-scale=1.0" />
<title>Spin & Win Admin Panel</title>
<style>
  * { box-sizing: border-box; font-family: system-ui, -apple-system, sans-serif; }
  body { margin: 0; background: #0f172a; color: #f8fafc; padding-bottom: 40px; }
  header { background: #1e293b; padding: 14px 18px; display: flex; justify-content: space-between; align-items: center; border-bottom: 1px solid #334155; position: sticky; top: 0; z-index: 10; }
  header h1 { margin: 0; font-size: 18px; color: #38bdf8; }
  .container { max-width: 960px; margin: 16px auto; padding: 0 14px; }
  .tabs { display: flex; gap: 8px; overflow-x: auto; padding-bottom: 8px; margin-bottom: 16px; }
  .tab { background: #1e293b; border: 1px solid #334155; color: #cbd5e1; padding: 9px 14px; border-radius: 8px; cursor: pointer; white-space: nowrap; font-weight: 600; }
  .tab.active { background: #0284c7; color: #fff; border-color: #38bdf8; }
  .card { background: #1e293b; border: 1px solid #334155; border-radius: 12px; padding: 16px; margin-bottom: 16px; }
  h2 { margin-top: 0; font-size: 16px; color: #e2e8f0; border-bottom: 1px solid #334155; padding-bottom: 8px; }
  .grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(200px, 1fr)); gap: 12px; }
  label { display: block; font-size: 12px; color: #94a3b8; margin-bottom: 4px; }
  input, select { width: 100%; padding: 9px 10px; border-radius: 8px; border: 1px solid #475569; background: #0f172a; color: #fff; margin-bottom: 10px; }
  button { background: #0284c7; color: #fff; border: none; padding: 9px 14px; border-radius: 8px; cursor: pointer; font-weight: 600; }
  button.green { background: #16a34a; }
  button.red { background: #dc2626; }
  button.gray { background: #475569; }
  table { width: 100%; border-collapse: collapse; font-size: 13px; }
  th, td { text-align: left; padding: 9px 8px; border-bottom: 1px solid #334155; }
  th { color: #94a3b8; }
  .badge { padding: 3px 8px; border-radius: 99px; font-size: 11px; font-weight: 700; }
  .pending { background: #f59e0b33; color: #fbbf24; }
  .approved { background: #22c55e33; color: #4ade80; }
  .rejected { background: #ef444433; color: #f87171; }
  .hidden { display: none; }
</style>
</head>
<body>
<header>
  <h1>Spin & Win Admin Panel</h1>
  <button class="gray" onclick="logout()">Logout</button>
</header>

<div id="loginBox" class="container" style="max-width:400px; margin-top:60px;">
  <div class="card">
    <h2>Admin Login</h2>
    <label>Admin Password (Default: admin123)</label>
    <input type="password" id="adminPassInput" placeholder="Enter password" />
    <button style="width:100%" onclick="login()">Open Dashboard</button>
  </div>
</div>

<div id="dashboard" class="container hidden">
  <div class="tabs">
    <button class="tab active" onclick="showTab('approvals', this)">Approvals & Claims</button>
    <button class="tab" onclick="showTab('wheel', this)">Wheel & Spin Rates</button>
    <button class="tab" onclick="showTab('fd', this)">Interest / FD Plans</button>
    <button class="tab" onclick="showTab('users', this)">Users & Wallet</button>
    <button class="tab" onclick="showTab('payments', this)">Payment & Security</button>
  </div>

  <div id="tab-approvals">
    <div class="card">
      <h2>Pending Deposits & Withdrawals</h2>
      <div style="overflow-x:auto">
        <table>
          <thead><tr><th>User</th><th>Type</th><th>Amount</th><th>Details (UTR / UPI)</th><th>Status</th><th>Action</th></tr></thead>
          <tbody id="txTable"></tbody>
        </table>
      </div>
    </div>
    <div class="card">
      <h2>Physical Prize Claims (Mobile / Bike / Car)</h2>
      <div style="overflow-x:auto">
        <table>
          <thead><tr><th>User</th><th>Phone</th><th>Prize</th><th>Address</th><th>Status</th><th>Action</th></tr></thead>
          <tbody id="prizeTable"></tbody>
        </table>
      </div>
    </div>
  </div>

  <div id="tab-wheel" class="hidden">
    <div class="card">
      <h2>Mystery Box & Coupon Management</h2>
      <div class="grid">
        <div><label>Mystery Box Investment Amount (₹)</label><input type="number" id="setMysteryAmount" placeholder="50" /></div>
        <div><label>Mystery Box Target Fixed Plan</label><select id="setMysteryPlanId"></select></div>
        <div><label>Coupon Code (Show on Win)</label><input type="text" id="setCouponCode" placeholder="STAR50" /></div>
        <div><label>Coupon Offer Title</label><input type="text" id="setCouponTitle" placeholder="50% Special Bonus Coupon" /></div>
        <div><label>Coupon Description</label><input type="text" id="setCouponDesc" placeholder="Admin offer details" /></div>
      </div>
      <button class="green" onclick="saveMysteryCouponSettings()">Save Mystery Box & Coupon</button>
    </div>
    <div class="card">
      <h2>Spin Rate & Daily Free Limit</h2>
      <div class="grid">
        <div><label>Daily Free Spins</label><input type="number" id="setFreeSpins" /></div>
        <div><label>1 Spin Price (₹)</label><input type="number" id="setSpinPrice" /></div>
        <div><label>Buy Packs (comma separated)</label><input type="text" id="setSpinPacks" placeholder="1,5,10" /></div>
      </div>
      <h2>Wheel Segments (Weight = Winning Chance)</h2>
      <div id="segmentsEditor"></div>
      <button class="green" onclick="saveWheelSettings()">Save Wheel & Spin Settings</button>
    </div>
  </div>

  <div id="tab-fd" class="hidden">
    <div class="card">
      <h2>Create New Interest Plan (Weekly / Monthly)</h2>
      <div class="grid">
        <div><label>Plan Name</label><input type="text" id="newPlanName" placeholder="Weekly 10% Plan" /></div>
        <div><label>Duration (Days)</label><input type="number" id="newPlanDays" placeholder="7" /></div>
        <div><label>Interest Return (%)</label><input type="number" id="newPlanRate" placeholder="10" /></div>
        <div><label>Min Amount (₹)</label><input type="number" id="newPlanMin" placeholder="50" /></div>
        <div><label>Max Amount (₹)</label><input type="number" id="newPlanMax" placeholder="50000" /></div>
      </div>
      <button class="green" onclick="addPlan()">+ Add Plan</button>
    </div>
    <div class="card">
      <h2>Active Interest Plans</h2>
      <table>
        <thead><tr><th>Name</th><th>Days</th><th>Return %</th><th>Min-Max</th><th>Action</th></tr></thead>
        <tbody id="plansTable"></tbody>
      </table>
    </div>
    <div class="card">
      <h2>User Active Fixed Deposits</h2>
      <table>
        <thead><tr><th>User</th><th>Plan</th><th>Principal</th><th>Maturity</th><th>Status</th><th>Action</th></tr></thead>
        <tbody id="userFdsTable"></tbody>
      </table>
    </div>
  </div>

  <div id="tab-users" class="hidden">
    <div class="card">
      <h2>All Registered Users</h2>
      <div style="overflow-x:auto">
        <table>
          <thead><tr><th>Name / Phone</th><th>Wallet (₹)</th><th>Spins (Free/Paid)</th><th>Adjust Wallet (+/-)</th><th>Block</th></tr></thead>
          <tbody id="usersTable"></tbody>
        </table>
      </div>
    </div>
  </div>

  <div id="tab-payments" class="hidden">
    <div class="card">
      <h2>Deposit, Withdrawal & Admin Password</h2>
      <div class="grid">
        <div><label>Minimum Deposit (₹)</label><input type="number" id="setMinDep" /></div>
        <div><label>Minimum Withdrawal (₹)</label><input type="number" id="setMinWdr" /></div>
        <div><label>Admin UPI ID (for Deposits)</label><input type="text" id="setUpiId" /></div>
        <div><label>Custom QR Image URL (Optional)</label><input type="text" id="setQrUrl" placeholder="https://..." /></div>
        <div><label>Admin Login Password</label><input type="text" id="setAdminPass" /></div>
      </div>
      <button class="green" onclick="savePaymentSettings()">Save Payment Settings</button>
    </div>
  </div>
</div>

<script>
let adminPass = localStorage.getItem('spin_admin_pass') || '';
let stateData = null;

if (adminPass) {
  document.getElementById('adminPassInput').value = adminPass;
  login();
}

async function api(url, method = 'GET', body = null) {
  const opts = { method, headers: { 'Content-Type': 'application/json', 'x-admin-password': adminPass } };
  if (body) opts.body = JSON.stringify(body);
  const res = await fetch(url, opts);
  return res.json();
}

async function login() {
  adminPass = document.getElementById('adminPassInput').value.trim();
  const data = await api('/api/admin/dashboard');
  if (!data.ok) return alert(data.message || 'Login failed');
  localStorage.setItem('spin_admin_pass', adminPass);
  document.getElementById('loginBox').classList.add('hidden');
  document.getElementById('dashboard').classList.remove('hidden');
  stateData = data;
  renderAll();
}

function logout() {
  localStorage.removeItem('spin_admin_pass');
  location.reload();
}

function showTab(name, btn) {
  ['approvals','wheel','fd','users','payments'].forEach(t => document.getElementById('tab-'+t).classList.add('hidden'));
  document.getElementById('tab-'+name).classList.remove('hidden');
  document.querySelectorAll('.tab').forEach(b => b.classList.remove('active'));
  btn.classList.add('active');
}

function renderAll() {
  const s = stateData.settings;
  document.getElementById('setFreeSpins').value = s.dailyFreeSpins;
  document.getElementById('setSpinPrice').value = s.spinPrice;
  document.getElementById('setSpinPacks').value = (s.spinPacks || [1,5,10]).join(',');
  document.getElementById('setMysteryAmount').value = s.mysteryBoxAmount ?? 50;
  document.getElementById('setCouponCode').value = s.couponCode || 'STAR50';
  document.getElementById('setCouponTitle').value = s.couponTitle || '';
  document.getElementById('setCouponDesc').value = s.couponDescription || '';
  document.getElementById('setMysteryPlanId').innerHTML = stateData.fdPlans.map(p =>
    \`<option value="\${p.id}" \${p.id === s.mysteryBoxPlanId ? 'selected' : ''}>\${p.name} (\${p.days}d - \${p.interestPercent}%)</option>\`
  ).join('');
  document.getElementById('setMinDep').value = s.minDeposit;
  document.getElementById('setMinWdr').value = s.minWithdrawal;
  document.getElementById('setUpiId').value = s.upiId;
  document.getElementById('setQrUrl').value = s.qrImageUrl || '';
  document.getElementById('setAdminPass').value = s.adminPassword;

  document.getElementById('segmentsEditor').innerHTML = s.wheelSegments.map((seg, i) => \`
    <div class="grid" style="border-bottom:1px solid #334155; padding-bottom:8px; margin-bottom:8px;">
      <div><label>Slice \${i+1} Label</label><input id="seg_label_\${i}" value="\${seg.label}" /></div>
      <div><label>Type</label>
        <select id="seg_type_\${i}">
          <option value="cash" \${seg.type==='cash'?'selected':''}>Cash (Wallet)</option>
          <option value="item" \${seg.type==='item'?'selected':''}>Physical Item</option>
          <option value="free_spin" \${seg.type==='free_spin'?'selected':''}>Free Spin</option>
          <option value="mystery_box" \${seg.type==='mystery_box'?'selected':''}>Mystery Box (Auto FD)</option>
          <option value="coupon" \${seg.type==='coupon'?'selected':''}>Coupon</option>
          <option value="none" \${seg.type==='none'?'selected':''}>Better Luck (No Reward)</option>
        </select>
      </div>
      <div><label>Value (₹ or Spins)</label><input type="number" id="seg_val_\${i}" value="\${seg.value}" /></div>
      <div><label>Win Weight (%)</label><input type="number" step="0.1" id="seg_w_\${i}" value="\${seg.weight}" /></div>
    </div>
  \`).join('');

  const txRows = stateData.transactions.filter(t => t.type === 'deposit' || t.type === 'withdrawal');
  document.getElementById('txTable').innerHTML = txRows.map(t => \`
    <tr>
      <td>\${t.userName}<br><small>\${t.userId}</small></td>
      <td>\${t.type.toUpperCase()}</td>
      <td><b>₹\${t.amount}</b></td>
      <td>\${t.utr ? 'UTR: '+t.utr : 'UPI: '+t.upiId}</td>
      <td><span class="badge \${t.status}">\${t.status}</span></td>
      <td>\${t.status==='pending' ? \`
        <button class="green" onclick="txAction('\${t.id}','approved','tx')">Approve</button>
        <button class="red" onclick="txAction('\${t.id}','rejected','tx')">Reject</button>
      \` : '-'}</td>
    </tr>
  \`).join('') || '<tr><td colspan="6">No requests yet</td></tr>';

  document.getElementById('prizeTable').innerHTML = stateData.prizeClaims.map(c => \`
    <tr>
      <td>\${c.userName}</td><td>\${c.phone}</td><td><b>\${c.prizeLabel}</b></td><td>\${c.address}</td>
      <td><span class="badge \${c.status}">\${c.status}</span></td>
      <td>\${c.status==='pending' ? \`
        <button class="green" onclick="txAction('\${c.id}','approved','prize')">Deliver/Approve</button>
        <button class="red" onclick="txAction('\${c.id}','rejected','prize')">Reject</button>
      \` : '-'}</td>
    </tr>
  \`).join('') || '<tr><td colspan="6">No prize claims</td></tr>';

  document.getElementById('plansTable').innerHTML = stateData.fdPlans.map(p => \`
    <tr>
      <td><b>\${p.name}</b></td><td>\${p.days} Days</td><td>\${p.interestPercent}%</td>
      <td>₹\${p.minAmount} - ₹\${p.maxAmount}</td>
      <td><button class="red" onclick="deletePlan('\${p.id}')">Delete</button></td>
    </tr>
  \`).join('');

  document.getElementById('userFdsTable').innerHTML = stateData.fds.map(f => \`
    <tr>
      <td>\${f.userName}</td><td>\${f.planName}</td><td>₹\${f.principal}</td>
      <td><b>₹\${f.maturityAmount}</b></td><td>\${f.status}</td>
      <td>\${f.status==='active' ? \`<button onclick="matureFd('\${f.id}')">Instant Mature</button>\` : 'Done'}</td>
    </tr>
  \`).join('') || '<tr><td colspan="6">No FDs yet</td></tr>';

  document.getElementById('usersTable').innerHTML = stateData.users.map(u => \`
    <tr>
      <td><b>\${u.name}</b><br><small>\${u.phone}</small></td>
      <td><b>₹\${u.wallet}</b></td>
      <td>Free: \${u.freeSpins} | Paid: \${u.paidSpins}</td>
      <td>
        <input type="number" id="adj_\${u.id}" placeholder="+100 or -50" style="width:100px;display:inline;margin:0" />
        <button onclick="updateUser('\${u.id}')">Update</button>
      </td>
      <td><button class="\${u.blocked?'green':'red'}" onclick="toggleBlock('\${u.id}', \${!u.blocked})">\${u.blocked?'Unblock':'Block'}</button></td>
    </tr>
  \`).join('');
}

async function saveMysteryCouponSettings() {
  await api('/api/admin/settings', 'POST', {
    mysteryBoxAmount: Number(document.getElementById('setMysteryAmount').value) || 50,
    mysteryBoxPlanId: document.getElementById('setMysteryPlanId').value,
    couponCode: document.getElementById('setCouponCode').value.trim() || 'STAR50',
    couponTitle: document.getElementById('setCouponTitle').value.trim(),
    couponDescription: document.getElementById('setCouponDesc').value.trim()
  });
  alert('Mystery Box & Coupon settings saved!');
  login();
}

async function saveWheelSettings() {
  const segments = stateData.settings.wheelSegments.map((seg, i) => ({
    ...seg,
    label: document.getElementById('seg_label_'+i).value,
    type: document.getElementById('seg_type_'+i).value,
    value: Number(document.getElementById('seg_val_'+i).value),
    weight: Number(document.getElementById('seg_w_'+i).value)
  }));
  const packs = document.getElementById('setSpinPacks').value.split(',').map(x => Number(x.trim())).filter(Boolean);
  await api('/api/admin/settings', 'POST', {
    dailyFreeSpins: Number(document.getElementById('setFreeSpins').value),
    spinPrice: Number(document.getElementById('setSpinPrice').value),
    spinPacks: packs.length ? packs : [1,5,10],
    wheelSegments: segments
  });
  alert('Wheel & Spin settings saved!');
  login();
}

async function savePaymentSettings() {
  const newPass = document.getElementById('setAdminPass').value.trim();
  await api('/api/admin/settings', 'POST', {
    minDeposit: Number(document.getElementById('setMinDep').value),
    minWithdrawal: Number(document.getElementById('setMinWdr').value),
    upiId: document.getElementById('setUpiId').value.trim(),
    qrImageUrl: document.getElementById('setQrUrl').value.trim(),
    adminPassword: newPass || adminPass
  });
  if (newPass) { adminPass = newPass; localStorage.setItem('spin_admin_pass', newPass); }
  alert('Payment settings saved!');
  login();
}

async function addPlan() {
  const plan = {
    name: document.getElementById('newPlanName').value.trim(),
    days: Number(document.getElementById('newPlanDays').value),
    interestPercent: Number(document.getElementById('newPlanRate').value),
    minAmount: Number(document.getElementById('newPlanMin').value) || 50,
    maxAmount: Number(document.getElementById('newPlanMax').value) || 50000
  };
  if (!plan.name || !plan.days || !plan.interestPercent) return alert('Saari details bharein');
  await api('/api/admin/plans', 'POST', { action: 'save', plan });
  login();
}

async function deletePlan(planId) {
  await api('/api/admin/plans', 'POST', { action: 'delete', planId });
  login();
}

async function txAction(txId, status, kind) {
  await api('/api/admin/transaction/action', 'POST', { txId, status, kind });
  login();
}

async function matureFd(fdId) {
  await api('/api/admin/fd/mature', 'POST', { fdId });
  alert('FD matured! Ab user apne app se claim kar sakta hai.');
  login();
}

async function updateUser(userId) {
  const delta = Number(document.getElementById('adj_'+userId).value);
  if (!delta) return;
  await api('/api/admin/user/update', 'POST', { userId, walletDelta: delta });
  login();
}

async function toggleBlock(userId, blocked) {
  await api('/api/admin/user/update', 'POST', { userId, blocked });
  login();
}
</script>
</body>
</html>`);
});

const PORT = process.env.PORT || 3000;
initDB().then(() => {
  app.listen(PORT, () => console.log('Server running on port ' + PORT));
});
