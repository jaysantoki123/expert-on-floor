import { DataTypes } from 'sequelize';
import sequelize from '../config/database.js';

const Withdrawal = sequelize.define('Withdrawal', {
  id: {
    type: DataTypes.INTEGER,
    primaryKey: true,
    autoIncrement: true
  },
  userId: {
    type: DataTypes.INTEGER,
    allowNull: false
  },
  payoutMethodId: {
    type: DataTypes.INTEGER,
    allowNull: true
  },
  amount: {
    type: DataTypes.DECIMAL(10, 2),
    allowNull: false
  },
  fee: {
    type: DataTypes.DECIMAL(10, 2),
    defaultValue: 0.0
  },
  netAmount: {
    type: DataTypes.DECIMAL(10, 2),
    allowNull: false
  },
  status: {
    type: DataTypes.ENUM('pending', 'processing', 'processed', 'failed'),
    defaultValue: 'processed'
  },
  destination: {
    type: DataTypes.STRING(160),
    allowNull: false
  },
  razorpayPayoutId: {
    type: DataTypes.STRING(100),
    allowNull: true
  },
  utr: {
    type: DataTypes.STRING(100),
    allowNull: true
  },
  gatewayMode: {
    type: DataTypes.ENUM('razorpayx_live', 'razorpay_test_sandbox'),
    defaultValue: 'razorpay_test_sandbox'
  },
  receiptNumber: {
    type: DataTypes.STRING(64),
    allowNull: true
  },
  failureReason: {
    type: DataTypes.STRING(255),
    allowNull: true
  }
}, {
  tableName: 'withdrawals',
  timestamps: true,
  underscored: true
});

export default Withdrawal;
