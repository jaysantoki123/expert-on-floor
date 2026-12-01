import sequelize from '../config/database.js';
import User from '../models/User.js';
import jwt from 'jsonwebtoken';
import bcrypt from 'bcryptjs';
import http from 'http';
import express from 'express';
import authRoutes from '../routes/auth_routes.js';
import assert from 'assert';

async function runTests() {
  console.log('🧪 Starting Change Password API Security & Functionality Tests...\n');
  let server;

  try {
    await sequelize.authenticate();

    const app = express();
    app.use(express.json());
    app.use('/v1/auth', authRoutes);

    server = http.createServer(app);
    await new Promise((resolve) => server.listen(5006, resolve));
    const baseUrl = 'http://localhost:5006/v1/auth';

    // 1. Fetch test user
    const user = await User.findOne({ where: { email: 'jaysantoki786@gmail.com' } });
    assert(user, 'Test user jaysantoki786@gmail.com must exist');

    // Reset baseline password
    const initialPassword = 'Password@123';
    user.password = await bcrypt.hash(initialPassword, 10);
    await user.save();

    const token = jwt.sign(
      { id: user.id, email: user.email, role: user.role },
      process.env.JWT_SECRET || 'test_secret',
      { expiresIn: '15m', algorithm: 'HS256' }
    );

    // Test 1: 401 Unauthorized without token
    console.log('Test 1: Reject request without Authorization token');
    let res = await fetch(`${baseUrl}/change-password`, {
      method: 'PUT',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        currentPassword: initialPassword,
        newPassword: 'NewSecurePass@123',
        confirmPassword: 'NewSecurePass@123'
      })
    });
    assert.strictEqual(res.status, 401);
    const body1 = await res.json();
    assert.strictEqual(body1.success, false);
    console.log('  ✅ Passed (401 Unauthorized)\n');

    // Test 2: 400 Missing currentPassword
    console.log('Test 2: Reject when currentPassword is missing');
    res = await fetch(`${baseUrl}/change-password`, {
      method: 'PUT',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${token}`
      },
      body: JSON.stringify({
        newPassword: 'NewSecurePass@123',
        confirmPassword: 'NewSecurePass@123'
      })
    });
    assert.strictEqual(res.status, 400);
    const body2 = await res.json();
    assert.strictEqual(body2.message, 'Current password is required');
    console.log('  ✅ Passed (400 Current password is required)\n');

    // Test 3: 400 Missing newPassword
    console.log('Test 3: Reject when newPassword is missing');
    res = await fetch(`${baseUrl}/change-password`, {
      method: 'PUT',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${token}`
      },
      body: JSON.stringify({
        currentPassword: initialPassword,
        confirmPassword: 'NewSecurePass@123'
      })
    });
    assert.strictEqual(res.status, 400);
    const body3 = await res.json();
    assert.strictEqual(body3.message, 'New password is required');
    console.log('  ✅ Passed (400 New password is required)\n');

    // Test 4: 400 Passwords do not match
    console.log('Test 4: Reject when newPassword and confirmPassword do not match');
    res = await fetch(`${baseUrl}/change-password`, {
      method: 'PUT',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${token}`
      },
      body: JSON.stringify({
        currentPassword: initialPassword,
        newPassword: 'NewSecurePass@123',
        confirmPassword: 'DifferentPass@123'
      })
    });
    assert.strictEqual(res.status, 400);
    const body4 = await res.json();
    assert.strictEqual(body4.message, 'Passwords do not match');
    console.log('  ✅ Passed (400 Passwords do not match)\n');

    // Test 5: 400 New password same as current password
    console.log('Test 5: Reject when newPassword is same as currentPassword');
    res = await fetch(`${baseUrl}/change-password`, {
      method: 'PUT',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${token}`
      },
      body: JSON.stringify({
        currentPassword: initialPassword,
        newPassword: initialPassword,
        confirmPassword: initialPassword
      })
    });
    assert.strictEqual(res.status, 400);
    const body5 = await res.json();
    assert.strictEqual(body5.message, 'New password cannot be the same as current password');
    console.log('  ✅ Passed (400 New password cannot be the same as current password)\n');

    // Test 6: 400 Weak new password
    console.log('Test 6: Reject weak new password (no uppercase or special char)');
    res = await fetch(`${baseUrl}/change-password`, {
      method: 'PUT',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${token}`
      },
      body: JSON.stringify({
        currentPassword: initialPassword,
        newPassword: 'weakpassword123',
        confirmPassword: 'weakpassword123'
      })
    });
    assert.strictEqual(res.status, 400);
    const body6 = await res.json();
    assert.strictEqual(body6.message, 'Password must include at least one uppercase letter');
    console.log('  ✅ Passed (400 Weak password rejected)\n');

    // Test 7: 400 Incorrect current password
    console.log('Test 7: Reject when current password is wrong');
    res = await fetch(`${baseUrl}/change-password`, {
      method: 'PUT',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${token}`
      },
      body: JSON.stringify({
        currentPassword: 'WrongPassword@999',
        newPassword: 'BrandNewPass@2026',
        confirmPassword: 'BrandNewPass@2026'
      })
    });
    assert.strictEqual(res.status, 400);
    const body7 = await res.json();
    assert.strictEqual(body7.message, 'Incorrect current password');
    console.log('  ✅ Passed (400 Incorrect current password)\n');

    // Test 8: 200 OK Successful change password
    console.log('Test 8: Successfully change password with valid current credentials');
    const updatedPassword = 'BrandNewPass@2026';
    res = await fetch(`${baseUrl}/change-password`, {
      method: 'PUT',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${token}`
      },
      body: JSON.stringify({
        currentPassword: initialPassword,
        newPassword: updatedPassword,
        confirmPassword: updatedPassword
      })
    });
    assert.strictEqual(res.status, 200);
    const body8 = await res.json();
    assert.strictEqual(body8.success, true);
    assert.strictEqual(body8.message, 'Password changed successfully');
    console.log('  ✅ Passed (200 Password changed successfully)\n');

    // Test 9: Verify database has updated hash and old password fails
    console.log('Test 9: Verify bcrypt verification of updated password in database');
    const reloadedUser = await User.findByPk(user.id);
    const isOldMatch = await bcrypt.compare(initialPassword, reloadedUser.password);
    assert.strictEqual(isOldMatch, false, 'Old password must no longer match');
    const isNewMatch = await bcrypt.compare(updatedPassword, reloadedUser.password);
    assert.strictEqual(isNewMatch, true, 'New password must match the stored bcrypt hash');
    console.log('  ✅ Passed (Database hash correctly updated and verified)\n');

    // Clean up: reset password back to initial test value
    reloadedUser.password = await bcrypt.hash('jay@1234', 10);
    await reloadedUser.save();
    console.log('Cleaned up: User password reset back to jay@1234\n');

    console.log('====================================================');
    console.log('🎉 ALL 9 CHANGE PASSWORD TESTS PASSED SUCCESSFULLY!');
    console.log('====================================================\n');

    server.close();
    process.exit(0);
  } catch (error) {
    console.error('❌ Test failed with error:', error);
    if (server) server.close();
    process.exit(1);
  }
}

runTests();
