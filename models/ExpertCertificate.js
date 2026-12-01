import { DataTypes } from 'sequelize';
import sequelize from '../config/database.js';

const ExpertCertificate = sequelize.define('ExpertCertificate', {
  id: {
    type: DataTypes.INTEGER,
    primaryKey: true,
    autoIncrement: true,
  },
  expertId: {
    type: DataTypes.INTEGER,
    allowNull: false,
    field: 'expert_id',
  },
  title: {
    type: DataTypes.STRING(200),
    allowNull: false,
  },
  issuer: {
    type: DataTypes.STRING(150),
    allowNull: false,
  },
  issueDate: {
    type: DataTypes.DATEONLY,
    allowNull: true,
    field: 'issue_date',
  },
  expiryDate: {
    type: DataTypes.DATEONLY,
    allowNull: true,
    field: 'expiry_date',
  },
  credentialId: {
    type: DataTypes.STRING(100),
    allowNull: true,
    field: 'credential_id',
  },
  fileUrl: {
    type: DataTypes.STRING(500),
    allowNull: false,
    field: 'file_url',
  },
  cloudinaryPublicId: {
    type: DataTypes.STRING(250),
    allowNull: true,
    field: 'cloudinary_public_id',
  },
  status: {
    type: DataTypes.ENUM('pending', 'verified', 'rejected'),
    defaultValue: 'pending',
  },
  rejectionReason: {
    type: DataTypes.STRING(255),
    allowNull: true,
    field: 'rejection_reason',
  },
}, {
  tableName: 'expert_certificates',
  timestamps: true,
  underscored: true,
  indexes: [
    {
      name: 'idx_expert_certificates_expert_id',
      fields: ['expert_id'],
    },
  ],
});

export default ExpertCertificate;
