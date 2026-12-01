import { DataTypes } from 'sequelize';
import sequelize from '../config/database.js';

const LearningResource = sequelize.define('LearningResource', {
  id: {
    type: DataTypes.INTEGER,
    primaryKey: true,
    autoIncrement: true
  },
  expertId: {
    type: DataTypes.INTEGER,
    allowNull: false,
    field: 'expert_id'
  },
  bookingId: {
    type: DataTypes.INTEGER,
    allowNull: true,
    field: 'booking_id'
  },
  title: {
    type: DataTypes.STRING(180),
    allowNull: false
  },
  description: {
    type: DataTypes.TEXT,
    allowNull: true
  },
  category: {
    type: DataTypes.ENUM('Cheat Sheets', 'Code Templates', 'Architecture', 'Interview Prep', 'Other'),
    allowNull: false,
    defaultValue: 'Other'
  },
  fileType: {
    type: DataTypes.ENUM('pdf', 'code', 'doc', 'link', 'video'),
    allowNull: false,
    defaultValue: 'link',
    field: 'file_type'
  },
  url: {
    type: DataTypes.TEXT,
    allowNull: false
  },
  publicId: {
    type: DataTypes.STRING(255),
    allowNull: true,
    field: 'public_id'
  },
  fileSizeLabel: {
    type: DataTypes.STRING(40),
    allowNull: true,
    field: 'file_size_label'
  },
  isMenteeOnly: {
    type: DataTypes.BOOLEAN,
    allowNull: false,
    defaultValue: false,
    field: 'is_mentee_only'
  },
  downloads: {
    type: DataTypes.INTEGER,
    allowNull: false,
    defaultValue: 0
  }
}, {
  tableName: 'learning_resources',
  timestamps: true,
  underscored: true,
  indexes: [
    { name: 'learning_resources_expert_idx', fields: ['expert_id'] },
    { name: 'learning_resources_booking_idx', fields: ['booking_id'] }
  ]
});

export default LearningResource;
