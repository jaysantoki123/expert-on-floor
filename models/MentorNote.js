import { DataTypes } from 'sequelize';
import sequelize from '../config/database.js';

const MentorNote = sequelize.define('MentorNote', {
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
  learnerId: {
    type: DataTypes.INTEGER,
    allowNull: false,
    field: 'learner_id'
  },
  note: {
    type: DataTypes.TEXT,
    allowNull: true
  },
  assignedTasks: {
    type: DataTypes.JSON,
    allowNull: false,
    defaultValue: [],
    field: 'assigned_tasks'
  }
}, {
  tableName: 'mentor_notes',
  timestamps: true,
  underscored: true,
  indexes: [
    {
      name: 'mentor_notes_expert_learner_unique',
      unique: true,
      fields: ['expert_id', 'learner_id']
    }
  ]
});

export default MentorNote;
