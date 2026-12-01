import dotenv from 'dotenv';
dotenv.config();

import crypto from 'crypto';
import sequelize from '../config/database.js';
import {
  User,
  Expert,
  Booking,
  Payment,
  PayoutMethod,
  Withdrawal
} from '../models/index.js';
import expertRoutes from '../routes/expert_routes.js';
import paymentRoutes from '../routes/payment_routes.js';
import jwt from 'jsonwebtoken';
import http from 'http';
import express from 'express';

async function runEarningsWithdrawTests() {
  console.log('🧪 Starting Expert Earnings, Razorpay Payment & Withdraw E2E Tests...');
  let server;
  try {
    await sequelize.authenticate();
    await PayoutMethod.sync({ alter: true });
    await Withdrawal.sync({ alter: true });
    console.log('✅ Database connected and tables synced');

    let expertUser = await User.findOne({ where: { email: 'test_withdraw_expert@example.com' } });
    if (!expertUser) {
      expertUser = await User.create({
        name: 'Test Withdraw Expert',
        email: 'test_withdraw_expert@example.com',
        phone: '9876543299',
        password: 'hashedpassword123',
        role: 'expert'
      });
    }

    let learnerUser = await User.findOne({ where: { email: 'test_withdraw_learner@example.com' } });
    if (!learnerUser) {
      learnerUser = await User.create({
        name: 'Test Withdraw Learner',
        email: 'test_withdraw_learner@example.com',
        phone: '9876543288',
        password: 'hashedpassword123',
        role: 'learner'
      });
    }

    let expertProfile = await Expert.findOne({ where: { userId: expertUser.id } });
    if (!expertProfile) {
      expertProfile = await Expert.create({
        userId: expertUser.id,
        title: 'FinTech Architect',
        category: 'Technology',
        experienceYears: 7,
        pricePerHour: 1500,
        skills: ['Node.js', 'Razorpay']
      });
    }

    // Clean isolated test data before running
    await Withdrawal.destroy({ where: { userId: expertUser.id }, force: true });
    await PayoutMethod.destroy({ where: { userId: expertUser.id }, force: true });
    const oldBookings = await Booking.findAll({ where: { expertId: expertUser.id } });
    for (const ob of oldBookings) {
      await Payment.destroy({ where: { bookingId: ob.id }, force: true });
    }
    await Booking.destroy({ where: { expertId: expertUser.id }, force: true });

    const secret = process.env.JWT_SECRET || 'test_jwt_secret';
    const rzpSecret = process.env.RAZORPAY_SECRET || 'test_secret';
    const expertToken = jwt.sign({ id: expertUser.id, email: expertUser.email, role: 'expert' }, secret, { expiresIn: '1h' });
    const learnerToken = jwt.sign({ id: learnerUser.id, email: learnerUser.email, role: 'learner' }, secret, { expiresIn: '1h' });

    const app = express();
    app.use(express.json());
    app.use('/v1/experts', expertRoutes);
    app.use('/v1/payments', paymentRoutes);

    server = http.createServer(app);
    await new Promise((resolve) => server.listen(0, resolve));
    const port = server.address().port;
    const baseUrl = `http://localhost:${port}/v1`;
    console.log(`📡 Test server listening on port ${port}`);

    // 1. Learner booking + Razorpay payment verification credits expert revenue
    console.log('\n--- 1. Verify Razorpay session payment credits expert revenue ---');
    const rzpOrderId = `order_test_${Date.now()}`;
    const rzpPaymentId = `pay_test_${Date.now()}`;
    const booking = await Booking.create({
      learnerId: learnerUser.id,
      expertId: expertUser.id,
      sessionType: 'video',
      date: new Date().toISOString().split('T')[0],
      timeSlot: '15:00:00',
      durationMinutes: 60,
      topic: 'Razorpay Checkout Flow',
      amount: 1500,
      bookingStatus: 'PAYMENT_PENDING',
      paymentStatus: 'PENDING',
      razorpayOrderId: rzpOrderId
    });

    const validSignature = crypto
      .createHmac('sha256', rzpSecret)
      .update(`${rzpOrderId}|${rzpPaymentId}`)
      .digest('hex');

    let res = await fetch(`${baseUrl}/payments/verify`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${learnerToken}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({
        razorpayOrderId: rzpOrderId,
        razorpayPaymentId: rzpPaymentId,
        razorpaySignature: validSignature
      })
    });
    let body = await res.json();
    if (res.status !== 200 || !body.success) throw new Error(`verifyPayment failed: ${JSON.stringify(body)}`);

    // Check Earnings + Dashboard after payment credit
    res = await fetch(`${baseUrl}/experts/earnings`, {
      headers: { Authorization: `Bearer ${expertToken}` }
    });
    body = await res.json();
    if (res.status !== 200 || body.data.availableBalance !== 1500 || body.data.totalEarned !== 1500) {
      throw new Error(`Expected balance 1500 after payment, got: ${JSON.stringify(body.data)}`);
    }
    console.log('  ✅ Paid session ₹1500 credited to Expert availableBalance & totalEarned.');

    // 2. Add Bank Account & UPI Payout Methods
    console.log('\n--- 2. Add Bank & UPI payout methods ---');
    res = await fetch(`${baseUrl}/experts/payout-methods`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${expertToken}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({
        type: 'bank',
        accountHolder: 'Test Withdraw Expert',
        bankName: 'HDFC Bank',
        accountNumber: '123456789012',
        ifscCode: 'HDFC0001234'
      })
    });
    body = await res.json();
    if (res.status !== 201 || body.data.accountNumberMasked !== '•••• 9012' || body.data.isPrimary !== true) {
      throw new Error(`Bank payout method creation failed: ${JSON.stringify(body)}`);
    }
    const bankId = body.data.id;

    res = await fetch(`${baseUrl}/experts/payout-methods`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${expertToken}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({
        type: 'upi',
        upiId: 'expert@okhdfcbank'
      })
    });
    body = await res.json();
    if (res.status !== 201 || body.data.upiId !== 'expert@okhdfcbank') {
      throw new Error(`UPI payout method creation failed: ${JSON.stringify(body)}`);
    }
    const upiId = body.data.id;

    // Set UPI as primary
    res = await fetch(`${baseUrl}/experts/payout-methods/${upiId}/default`, {
      method: 'PATCH',
      headers: { Authorization: `Bearer ${expertToken}` }
    });
    body = await res.json();
    if (res.status !== 200 || body.data.isPrimary !== true) {
      throw new Error(`Set primary payout method failed: ${JSON.stringify(body)}`);
    }
    console.log('  ✅ Bank (masked) & UPI payout methods created and primary updated.');

    // 3. Over-withdrawal rejection
    console.log('\n--- 3. Reject over-withdrawal above availableBalance ---');
    res = await fetch(`${baseUrl}/experts/withdraw`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${expertToken}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({ amount: 2500, payoutMethodId: bankId })
    });
    if (res.status !== 400) throw new Error(`Expected 400 for over-withdrawal, got ${res.status}`);
    console.log('  ✅ Over-withdrawal rejected with 400.');

    // 4. Valid Razorpay withdrawal deducts from availableBalance & dashboard revenue
    console.log('\n--- 4. Execute ₹600 Razorpay withdrawal & verify deduction ---');
    res = await fetch(`${baseUrl}/experts/withdraw`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${expertToken}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({ amount: 600, payoutMethodId: upiId })
    });
    body = await res.json();
    if (
      res.status !== 201 ||
      !body.success ||
      body.data.amount !== 600 ||
      body.data.remainingBalance !== 900 ||
      !body.data.razorpayPayoutId ||
      !body.data.utr
    ) {
      throw new Error(`Withdrawal failed: ${JSON.stringify(body)}`);
    }

    // Verify GET /experts/earnings reflects remaining balance = 900, withdrawnAmount = 600, totalEarned = 1500
    res = await fetch(`${baseUrl}/experts/earnings`, {
      headers: { Authorization: `Bearer ${expertToken}` }
    });
    body = await res.json();
    if (
      body.data.availableBalance !== 900 ||
      body.data.withdrawnAmount !== 600 ||
      body.data.totalEarned !== 1500 ||
      body.data.recentTransactions.length !== 2
    ) {
      throw new Error(`Earnings ledger mismatch after withdrawal: ${JSON.stringify(body.data)}`);
    }

    // Verify GET /experts/dashboard reflects remaining revenue = 900
    res = await fetch(`${baseUrl}/experts/dashboard`, {
      headers: { Authorization: `Bearer ${expertToken}` }
    });
    body = await res.json();
    if (body.data.totalEarnings !== 900 || body.data.grossEarnings !== 1500 || body.data.withdrawnAmount !== 600) {
      throw new Error(`Dashboard earnings mismatch after withdrawal: ${JSON.stringify(body.data)}`);
    }

    // Verify GET /experts/withdrawals lists history with receiptNumber
    res = await fetch(`${baseUrl}/experts/withdrawals`, {
      headers: { Authorization: `Bearer ${expertToken}` }
    });
    body = await res.json();
    if (
      res.status !== 200 ||
      body.data.length !== 1 ||
      body.data[0].amount !== 600 ||
      !body.data[0].receiptNumber
    ) {
      throw new Error(`Withdrawals history mismatch: ${JSON.stringify(body.data)}`);
    }
    const withdrawalId = body.data[0].withdrawalId;
    const expectedReceiptNumber = body.data[0].receiptNumber;

    // 5. Fetch JSON & HTML Receipt Proof (+ verify IDOR guard)
    console.log('\n--- 5. Verify GET /v1/experts/withdrawals/:id/receipt (JSON, HTML, IDOR) ---');
    res = await fetch(`${baseUrl}/experts/withdrawals/${withdrawalId}/receipt`, {
      headers: { Authorization: `Bearer ${expertToken}` }
    });
    body = await res.json();
    if (
      res.status !== 200 ||
      !body.success ||
      body.data.receiptNumber !== expectedReceiptNumber ||
      body.data.netAmount !== 600 ||
      !body.data.razorpayPayoutId ||
      !body.data.utr ||
      body.data.expert?.email !== 'test_withdraw_expert@example.com'
    ) {
      throw new Error(`JSON receipt mismatch: ${JSON.stringify(body)}`);
    }

    res = await fetch(`${baseUrl}/experts/withdrawals/${withdrawalId}/receipt?format=html`, {
      headers: { Authorization: `Bearer ${expertToken}` }
    });
    const html = await res.text();
    if (res.status !== 200 || !html.includes(expectedReceiptNumber) || !html.includes('Official Payout Settlement Receipt')) {
      throw new Error('HTML receipt validation failed');
    }

    // IDOR check: learner/other user cannot access receipt
    res = await fetch(`${baseUrl}/experts/withdrawals/${withdrawalId}/receipt`, {
      headers: { Authorization: `Bearer ${learnerToken}` }
    });
    if (res.status !== 403 && res.status !== 404) {
      throw new Error(`Expected 403/404 for unauthorized receipt access, got ${res.status}`);
    }
    console.log('  ✅ Razorpay withdrawal deducted ₹600 & payout history + receipt proof verified.');

    // Clean up isolated test data
    await Withdrawal.destroy({ where: { userId: expertUser.id }, force: true });
    await PayoutMethod.destroy({ where: { userId: expertUser.id }, force: true });
    await Payment.destroy({ where: { bookingId: booking.id }, force: true });
    await Booking.destroy({ where: { id: booking.id }, force: true });

    server.close();
    console.log('\n=================================================');
    console.log('🎉 ALL EARNINGS & RAZORPAY WITHDRAW TESTS PASSED!');
    console.log('=================================================');
    process.exit(0);
  } catch (err) {
    console.error('❌ Test failed:', err);
    if (server) server.close();
    process.exit(1);
  }
}

runEarningsWithdrawTests();
