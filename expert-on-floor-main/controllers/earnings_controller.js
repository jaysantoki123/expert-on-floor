import {
  Booking,
  Expert,
  Payment,
  PayoutMethod,
  User,
  Withdrawal,
  sequelize
} from '../models/index.js';
import { Op } from 'sequelize';
import { dispatchRazorpayPayout } from '../services/razorpay_payout.js';
import { createNotification } from './notification_controller.js';

function roundTwo(val) {
  return Math.round(Number(val || 0) * 100) / 100;
}

function serializePayoutMethod(m) {
  return {
    id: String(m.id),
    type: m.type,
    accountHolder: m.accountHolder,
    bankName: m.bankName,
    accountNumberMasked: m.accountNumberMasked,
    ifscCode: m.ifscCode,
    upiId: m.upiId,
    isPrimary: Boolean(m.isPrimary),
    isVerified: Boolean(m.isVerified)
  };
}

function formatDisplayDate(dateVal) {
  if (!dateVal) return '';
  const d = new Date(dateVal);
  if (Number.isNaN(d.getTime())) return String(dateVal);
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return `${String(d.getDate()).padStart(2, '0')} ${months[d.getMonth()]}, ${d.getFullYear()}`;
}

function buildReceiptNumber(withdrawalId, dateVal = new Date()) {
  const d = new Date(dateVal);
  const y = d.getUTCFullYear();
  const m = String(d.getUTCMonth() + 1).padStart(2, '0');
  const day = String(d.getUTCDate()).padStart(2, '0');
  return `EOF-WD-${y}${m}${day}-${String(withdrawalId).padStart(4, '0')}`;
}

function escapeHtml(str) {
  return String(str ?? '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}

export async function computeExpertLedger(expertUserId, transaction = null) {
  const queryOpts = transaction ? { transaction } : {};

  // 1. Successful Razorpay session payments credited to this expert
  const payments = await Payment.findAll({
    where: { status: 'success' },
    include: [
      {
        model: Booking,
        as: 'booking',
        where: {
          expertId: expertUserId,
          paymentStatus: { [Op.ne]: 'REFUNDED' }
        },
        include: [
          { model: User, as: 'learner', attributes: ['id', 'name', 'profileImage'] }
        ]
      }
    ],
    order: [['createdAt', 'DESC']],
    ...queryOpts
  });

  // 2. Withdrawals (pending, processing, or processed)
  const withdrawals = await Withdrawal.findAll({
    where: {
      userId: expertUserId,
      status: { [Op.in]: ['pending', 'processing', 'processed'] }
    },
    order: [['createdAt', 'DESC']],
    ...queryOpts
  });

  const totalEarned = roundTwo(
    payments.reduce((sum, p) => sum + parseFloat(p.amount || 0), 0)
  );

  const pendingPayout = roundTwo(
    withdrawals
      .filter((w) => w.status === 'pending' || w.status === 'processing')
      .reduce((sum, w) => sum + parseFloat(w.amount || 0), 0)
  );

  const completedWithdrawals = roundTwo(
    withdrawals
      .filter((w) => w.status === 'processed')
      .reduce((sum, w) => sum + parseFloat(w.amount || 0), 0)
  );

  const withdrawnTotal = roundTwo(pendingPayout + completedWithdrawals);
  const availableBalance = Math.max(0, roundTwo(totalEarned - withdrawnTotal));
  const avgSessionValue = payments.length > 0 ? roundTwo(totalEarned / payments.length) : 0;

  return {
    availableBalance,
    totalEarned,
    withdrawnTotal,
    completedWithdrawals,
    pendingPayout,
    avgSessionValue,
    payments,
    withdrawals
  };
}

export const getExpertEarnings = async (req, res) => {
  try {
    const userId = req.user.id;
    const ledger = await computeExpertLedger(userId);

    // Build 6-month earnings histogram (current month and 5 prior months)
    const now = new Date();
    const monthNames = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    const monthBuckets = [];
    for (let offset = 5; offset >= 0; offset--) {
      const d = new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth() - offset, 1));
      const key = `${d.getUTCFullYear()}-${String(d.getUTCMonth() + 1).padStart(2, '0')}`;
      monthBuckets.push({
        key,
        month: monthNames[d.getUTCMonth()],
        amount: 0
      });
    }

    for (const p of ledger.payments) {
      const created = p.createdAt ? new Date(p.createdAt) : null;
      if (!created || Number.isNaN(created.getTime())) continue;
      const ym = `${created.getUTCFullYear()}-${String(created.getUTCMonth() + 1).padStart(2, '0')}`;
      const bucket = monthBuckets.find((m) => m.key === ym);
      if (bucket) {
        bucket.amount = roundTwo(bucket.amount + parseFloat(p.amount || 0));
      }
    }

    const monthlyEarnings = monthBuckets.map(({ month, amount }) => ({ month, amount }));

    // Merge credit transactions (payments) and debit transactions (withdrawals)
    const creditItems = ledger.payments.map((p) => {
      const learnerName = p.booking?.learner?.name || 'Learner';
      const sessionType = p.booking?.sessionType
        ? String(p.booking.sessionType).toUpperCase()
        : 'Session';
      return {
        id: `pay_${p.id}`,
        title: `${sessionType} Session - ${learnerName}`,
        type: 'credit',
        amount: roundTwo(p.amount),
        date: formatDisplayDate(p.createdAt),
        status: 'completed',
        _sortTs: new Date(p.createdAt).getTime()
      };
    });

    const debitItems = ledger.withdrawals.map((w) => ({
      id: `wd_${w.id}`,
      title: `Withdrawal to ${w.destination}`,
      type: 'debit',
      amount: roundTwo(w.amount),
      date: formatDisplayDate(w.createdAt),
      status: w.status,
      razorpayPayoutId: w.razorpayPayoutId,
      utr: w.utr,
      _sortTs: new Date(w.createdAt).getTime()
    }));

    const recentTransactions = [...creditItems, ...debitItems]
      .sort((a, b) => b._sortTs - a._sortTs)
      .slice(0, 25)
      .map(({ _sortTs, ...rest }) => rest);

    res.json({
      success: true,
      data: {
        availableBalance: ledger.availableBalance,
        totalEarned: ledger.totalEarned,
        withdrawnAmount: ledger.withdrawnTotal,
        pendingPayout: ledger.pendingPayout,
        avgSessionValue: ledger.avgSessionValue,
        currency: 'INR',
        monthlyEarnings,
        recentTransactions
      }
    });
  } catch (error) {
    console.error('getExpertEarnings error:', error);
    res.status(500).json({ success: false, message: 'Failed to load earnings data' });
  }
};

export const getPayoutMethods = async (req, res) => {
  try {
    const methods = await PayoutMethod.findAll({
      where: { userId: req.user.id },
      order: [['isPrimary', 'DESC'], ['createdAt', 'ASC']]
    });
    res.json({
      success: true,
      data: methods.map(serializePayoutMethod)
    });
  } catch (error) {
    console.error('getPayoutMethods error:', error);
    res.status(500).json({ success: false, message: 'Failed to fetch payout methods' });
  }
};

export const addPayoutMethod = async (req, res) => {
  try {
    const userId = req.user.id;
    const { type, accountHolder, bankName, accountNumber, ifscCode, upiId } = req.body || {};
    const normalizedType = String(type || '').toLowerCase();

    if (normalizedType !== 'bank' && normalizedType !== 'upi') {
      return res.status(400).json({ success: false, message: 'Type must be "bank" or "upi"' });
    }

    let cleanedAcctNum = null;
    let maskedAcctNum = null;
    let normalizedIfsc = null;
    let normalizedUpi = null;

    if (normalizedType === 'bank') {
      if (!bankName || !accountNumber || !ifscCode) {
        return res.status(400).json({
          success: false,
          message: 'Bank name, account number, and IFSC code are required'
        });
      }
      cleanedAcctNum = String(accountNumber).replace(/\s+/g, '');
      if (cleanedAcctNum.length < 6 || cleanedAcctNum.length > 24 || !/^\d+$/.test(cleanedAcctNum)) {
        return res.status(400).json({ success: false, message: 'Invalid bank account number' });
      }
      normalizedIfsc = String(ifscCode).trim().toUpperCase();
      if (!/^[A-Z]{4}0[A-Z0-9]{6}$/.test(normalizedIfsc)) {
        return res.status(400).json({ success: false, message: 'Invalid IFSC code format (e.g. HDFC0001234)' });
      }
      maskedAcctNum = `•••• ${cleanedAcctNum.slice(-4)}`;
    } else {
      normalizedUpi = String(upiId || '').trim().toLowerCase();
      if (!/^[\w.\-]{2,}@[a-zA-Z0-9.\-]{2,}$/.test(normalizedUpi)) {
        return res.status(400).json({ success: false, message: 'Invalid UPI ID format (e.g. name@upi)' });
      }
    }

    const existingCount = await PayoutMethod.count({ where: { userId } });

    const created = await PayoutMethod.create({
      userId,
      type: normalizedType,
      accountHolder: accountHolder ? String(accountHolder).trim() : req.user.name,
      bankName: normalizedType === 'bank' ? String(bankName).trim() : 'UPI ID',
      accountNumber: cleanedAcctNum,
      accountNumberMasked: maskedAcctNum,
      ifscCode: normalizedIfsc,
      upiId: normalizedUpi,
      isPrimary: existingCount === 0,
      isVerified: true
    });

    res.status(201).json({
      success: true,
      message: 'Payout method added successfully',
      data: serializePayoutMethod(created)
    });
  } catch (error) {
    console.error('addPayoutMethod error:', error);
    res.status(500).json({ success: false, message: 'Failed to add payout method' });
  }
};

export const deletePayoutMethod = async (req, res) => {
  try {
    const userId = req.user.id;
    const method = await PayoutMethod.findOne({
      where: { id: req.params.id, userId }
    });
    if (!method) {
      return res.status(404).json({ success: false, message: 'Payout method not found' });
    }

    const wasPrimary = method.isPrimary;
    await method.destroy();

    if (wasPrimary) {
      const nextMethod = await PayoutMethod.findOne({
        where: { userId },
        order: [['createdAt', 'ASC']]
      });
      if (nextMethod) {
        nextMethod.isPrimary = true;
        await nextMethod.save();
      }
    }

    res.json({ success: true, message: 'Payout method removed' });
  } catch (error) {
    console.error('deletePayoutMethod error:', error);
    res.status(500).json({ success: false, message: 'Failed to remove payout method' });
  }
};

export const setDefaultPayoutMethod = async (req, res) => {
  try {
    const userId = req.user.id;
    const method = await PayoutMethod.findOne({
      where: { id: req.params.id, userId }
    });
    if (!method) {
      return res.status(404).json({ success: false, message: 'Payout method not found' });
    }

    await sequelize.transaction(async (t) => {
      await PayoutMethod.update(
        { isPrimary: false },
        { where: { userId }, transaction: t }
      );
      method.isPrimary = true;
      await method.save({ transaction: t });
    });

    res.json({
      success: true,
      message: 'Primary payout method updated',
      data: serializePayoutMethod(method)
    });
  } catch (error) {
    console.error('setDefaultPayoutMethod error:', error);
    res.status(500).json({ success: false, message: 'Failed to update default payout method' });
  }
};

export const requestWithdrawal = async (req, res) => {
  try {
    const userId = req.user.id;
    const rawAmount = parseFloat(req.body?.amount);
    const payoutMethodId = req.body?.payoutMethodId;

    if (!Number.isFinite(rawAmount) || rawAmount <= 0) {
      return res.status(400).json({
        success: false,
        message: 'Withdrawal amount must be greater than zero'
      });
    }

    const amount = roundTwo(rawAmount);

    const result = await sequelize.transaction(async (t) => {
      // Lock the expert row to prevent concurrent double withdrawals
      let expert = await Expert.findOne({
        where: { userId },
        lock: t.LOCK.UPDATE,
        transaction: t
      });
      if (!expert) {
        expert = await Expert.create({
          userId,
          title: 'Technical Expert',
          category: 'Technology',
          experienceYears: 1,
          pricePerHour: 500,
          skills: []
        }, { transaction: t });
      }

      const ledger = await computeExpertLedger(userId, t);

      if (amount > ledger.availableBalance) {
        const err = new Error(
          `Insufficient available balance. Maximum withdrawable amount is ₹${ledger.availableBalance.toFixed(2)}`
        );
        err.statusCode = 400;
        throw err;
      }

      let method = null;
      if (payoutMethodId) {
        method = await PayoutMethod.findOne({
          where: { id: payoutMethodId, userId },
          transaction: t
        });
      }
      if (!method) {
        method = await PayoutMethod.findOne({
          where: { userId, isPrimary: true },
          transaction: t
        });
      }
      if (!method) {
        method = await PayoutMethod.findOne({
          where: { userId },
          transaction: t
        });
      }
      if (!method) {
        const err = new Error('Please add a Bank Account or UPI ID before requesting a withdrawal.');
        err.statusCode = 400;
        throw err;
      }

      const user = await User.findByPk(userId, { transaction: t });

      // Dispatch payout via Razorpay (RazorpayX Live or Razorpay Test Sandbox)
      const payoutResult = await dispatchRazorpayPayout({
        user: user || req.user,
        payoutMethod: method,
        amount
      });

      // Cache Razorpay contact / fund account IDs for future payouts
      if (!method.razorpayContactId || !method.razorpayFundAccountId) {
        method.razorpayContactId = payoutResult.razorpayContactId;
        method.razorpayFundAccountId = payoutResult.razorpayFundAccountId;
        await method.save({ transaction: t });
      }

      const destination =
        method.type === 'upi'
          ? `UPI (${method.upiId})`
          : `${method.bankName || 'Bank'} (${method.accountNumberMasked || ''})`;

      const withdrawal = await Withdrawal.create({
        userId,
        payoutMethodId: method.id,
        amount,
        fee: 0.0,
        netAmount: amount,
        status: payoutResult.status,
        destination,
        razorpayPayoutId: payoutResult.razorpayPayoutId,
        utr: payoutResult.utr,
        gatewayMode: payoutResult.gatewayMode
      }, { transaction: t });

      withdrawal.receiptNumber = buildReceiptNumber(withdrawal.id, withdrawal.createdAt);
      await withdrawal.save({ transaction: t });

      const remainingBalance = Math.max(0, roundTwo(ledger.availableBalance - amount));

      return {
        withdrawal,
        remainingBalance,
        grossEarned: ledger.totalEarned
      };
    });

    // Trigger notification to expert
    try {
      await createNotification(
        userId,
        'Withdrawal Processed',
        `₹${amount.toFixed(2)} withdrawn to ${result.withdrawal.destination} (Ref: ${result.withdrawal.razorpayPayoutId}). Remaining balance: ₹${result.remainingBalance.toFixed(2)}.`,
        'payment_success'
      );
    } catch (notifErr) {
      console.error('Error creating withdrawal notification:', notifErr);
    }

    res.status(201).json({
      success: true,
      message: 'Withdrawal processed via Razorpay',
      data: {
        withdrawalId: String(result.withdrawal.id),
        receiptNumber: result.withdrawal.receiptNumber,
        amount: roundTwo(result.withdrawal.amount),
        fee: roundTwo(result.withdrawal.fee),
        netAmount: roundTwo(result.withdrawal.netAmount),
        status: result.withdrawal.status,
        destination: result.withdrawal.destination,
        razorpayPayoutId: result.withdrawal.razorpayPayoutId,
        utr: result.withdrawal.utr,
        gatewayMode: result.withdrawal.gatewayMode,
        remainingBalance: result.remainingBalance,
        grossEarned: result.grossEarned,
        requestedAt: result.withdrawal.createdAt
      }
    });
  } catch (error) {
    console.error('requestWithdrawal error:', error);
    res.status(error.statusCode || 500).json({
      success: false,
      message: error.statusCode ? error.message : 'Failed to process withdrawal'
    });
  }
};

export const getWithdrawalsHistory = async (req, res) => {
  try {
    const withdrawals = await Withdrawal.findAll({
      where: { userId: req.user.id },
      include: [{ model: PayoutMethod, as: 'payoutMethod' }],
      order: [['createdAt', 'DESC']]
    });

    res.json({
      success: true,
      data: withdrawals.map((w) => ({
        withdrawalId: String(w.id),
        receiptNumber: w.receiptNumber || buildReceiptNumber(w.id, w.createdAt),
        amount: roundTwo(w.amount),
        fee: roundTwo(w.fee),
        netAmount: roundTwo(w.netAmount),
        status: w.status,
        destination: w.destination,
        razorpayPayoutId: w.razorpayPayoutId,
        utr: w.utr,
        gatewayMode: w.gatewayMode,
        payoutMethod: w.payoutMethod ? serializePayoutMethod(w.payoutMethod) : null,
        requestedAt: w.createdAt
      }))
    });
  } catch (error) {
    console.error('getWithdrawalsHistory error:', error);
    res.status(500).json({ success: false, message: 'Failed to load withdrawal history' });
  }
};

export const getWithdrawalReceipt = async (req, res) => {
  try {
    const withdrawal = await Withdrawal.findOne({
      where: {
        id: req.params.id,
        userId: req.user.id
      },
      include: [
        { model: PayoutMethod, as: 'payoutMethod' },
        { model: User, as: 'user', attributes: ['id', 'name', 'email', 'phone'] }
      ]
    });

    if (!withdrawal) {
      return res.status(404).json({
        success: false,
        message: 'Payout receipt not found or unauthorized'
      });
    }

    if (!withdrawal.receiptNumber) {
      withdrawal.receiptNumber = buildReceiptNumber(withdrawal.id, withdrawal.createdAt);
      await withdrawal.save();
    }

    const receiptPayload = {
      receiptNumber: withdrawal.receiptNumber,
      withdrawalId: String(withdrawal.id),
      status: withdrawal.status,
      currency: 'INR',
      amount: roundTwo(withdrawal.amount),
      fee: roundTwo(withdrawal.fee),
      netAmount: roundTwo(withdrawal.netAmount),
      destination: withdrawal.destination,
      gateway: 'Razorpay',
      gatewayMode: withdrawal.gatewayMode,
      razorpayPayoutId: withdrawal.razorpayPayoutId,
      utr: withdrawal.utr,
      requestedAt: withdrawal.createdAt,
      issuedAt: withdrawal.updatedAt || withdrawal.createdAt,
      expert: withdrawal.user
        ? {
            id: withdrawal.user.id,
            name: withdrawal.user.name,
            email: withdrawal.user.email,
            phone: withdrawal.user.phone
          }
        : null,
      payoutMethod: withdrawal.payoutMethod
        ? serializePayoutMethod(withdrawal.payoutMethod)
        : null
    };

    if (String(req.query.format || '').toLowerCase() === 'html') {
      const html = `<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8" />
<title>Payout Receipt - ${escapeHtml(receiptPayload.receiptNumber)}</title>
<style>
  body { font-family: Arial, sans-serif; background: #f8faf9; color: #111827; padding: 32px; }
  .card { max-width: 640px; margin: 0 auto; background: #fff; border: 1px solid #e5e7eb; border-radius: 16px; padding: 32px; }
  .header { display: flex; justify-content: space-between; align-items: center; border-bottom: 2px solid #0f8c43; padding-bottom: 16px; margin-bottom: 24px; }
  .brand { font-size: 20px; font-weight: 800; color: #0f8c43; }
  .badge { background: #e2f3e9; color: #0f8c43; padding: 4px 12px; border-radius: 20px; font-size: 12px; font-weight: 700; text-transform: uppercase; }
  .amount { font-size: 34px; font-weight: 800; margin: 12px 0; }
  .row { display: flex; justify-content: space-between; padding: 10px 0; border-bottom: 1px solid #f3f4f6; font-size: 14px; }
  .label { color: #6b7280; }
  .val { font-weight: 600; text-align: right; }
  .footer { margin-top: 24px; font-size: 12px; color: #6b7280; text-align: center; }
</style>
</head>
<body>
  <div class="card">
    <div class="header">
      <div>
        <div class="brand">Expert on Floor</div>
        <div style="font-size:12px;color:#6b7280;">Official Payout Settlement Receipt</div>
      </div>
      <span class="badge">${escapeHtml(receiptPayload.status)}</span>
    </div>
    <div style="font-size:12px;color:#6b7280;">NET SETTLED AMOUNT</div>
    <div class="amount">₹${receiptPayload.netAmount.toFixed(2)}</div>
    <div class="row"><span class="label">Receipt Number</span><span class="val">${escapeHtml(receiptPayload.receiptNumber)}</span></div>
    <div class="row"><span class="label">Recipient (Expert)</span><span class="val">${escapeHtml(receiptPayload.expert?.name || '')}</span></div>
    <div class="row"><span class="label">Email</span><span class="val">${escapeHtml(receiptPayload.expert?.email || '')}</span></div>
    <div class="row"><span class="label">Gross Withdrawal</span><span class="val">₹${receiptPayload.amount.toFixed(2)}</span></div>
    <div class="row"><span class="label">Transfer Fee</span><span class="val">₹${receiptPayload.fee.toFixed(2)}</span></div>
    <div class="row"><span class="label">Destination</span><span class="val">${escapeHtml(receiptPayload.destination)}</span></div>
    <div class="row"><span class="label">Gateway</span><span class="val">Razorpay (${escapeHtml(receiptPayload.gatewayMode)})</span></div>
    <div class="row"><span class="label">Razorpay Payout ID</span><span class="val">${escapeHtml(receiptPayload.razorpayPayoutId || 'N/A')}</span></div>
    <div class="row"><span class="label">UTR / Bank Ref</span><span class="val">${escapeHtml(receiptPayload.utr || 'N/A')}</span></div>
    <div class="row"><span class="label">Date & Time</span><span class="val">${escapeHtml(formatDisplayDate(receiptPayload.requestedAt))}</span></div>
    <div class="footer">System-generated settlement proof • Expert on Floor</div>
  </div>
</body>
</html>`;
      return res.type('html').send(html);
    }

    res.json({
      success: true,
      data: receiptPayload
    });
  } catch (error) {
    console.error('getWithdrawalReceipt error:', error);
    res.status(500).json({ success: false, message: 'Failed to generate payout receipt' });
  }
};
