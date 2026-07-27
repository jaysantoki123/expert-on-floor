import { DataTypes } from 'sequelize';
import sequelize from '../config/database.js';

const PayoutMethod = sequelize.define('PayoutMethod', {
  id: {
    type: DataTypes.INTEGER,
    primaryKey: true,
    autoIncrement: true
  },
  userId: {
    type: DataTypes.INTEGER,
    allowNull: false
  },
  type: {
    type: DataTypes.ENUM('bank', 'upi'),
    allowNull: false
  },
  accountHolder: {
    type: DataTypes.STRING(120),
    allowNull: true
  },
  bankName: {
    type: DataTypes.STRING(120),
    allowNull: true
  },
  accountNumber: {
    type: DataTypes.STRING(50),
    allowNull: true
  },
  accountNumberMasked: {
    type: DataTypes.STRING(30),
    allowNull: true
  },
  ifscCode: {
    type: DataTypes.STRING(20),
    allowNull: true
  },
  upiId: {
    type: DataTypes.STRING(120),
    allowNull: true
  },
  razorpayContactId: {
    type: DataTypes.STRING(100),
    allowNull: true
  },
  razorpayFundAccountId: {
    type: DataTypes.STRING(100),
    allowNull: true
  },
  isPrimary: {
    type: DataTypes.BOOLEAN,
    defaultValue: false
  },
  isVerified: {
    type: DataTypes.BOOLEAN,
    defaultValue: true
  }
}, {
  tableName: 'payout_methods',
  timestamps: true,
  underscored: true
});

export default PayoutMethod;
