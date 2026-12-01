import { GoogleGenerativeAI } from '@google/generative-ai';
import { Roadmap } from '../models/index.js';

const GEMINI_MODELS = [
  'gemini-3.5-flash',
  'gemini-3.5-flash-lite',
  'gemini-flash-latest',
  'gemini-flash-lite-latest',
  'gemini-3.8-flash',
  'gemini-3.7-flash',
  'gemma-4-31b-it',
];

function buildFallbackRoadmapData(goal, currentLevel, weeklyHours) {
  const phaseWeeks = Math.max(2, Math.round(12 / 4));
  return {
    title: `${goal} Mastery Roadmap`,
    description: `Structured ${currentLevel} learning path for ${goal} at ${weeklyHours} hrs/week.`,
    totalWeeks: phaseWeeks * 4,
    phases: [
      {
        id: 1,
        title: `Foundations of ${goal}`,
        durationWeeks: phaseWeeks,
        difficulty: 'Beginner',
        description: `Build core fundamentals, terminology, and environment setup for ${goal}.`,
        topics: ['Core Concepts', 'Tooling & Setup', 'Best Practices'],
        skills: ['Foundational Knowledge', 'Problem Solving'],
        projects: [`Starter ${goal} Mini-Project`],
        resources: [
          { type: 'article', title: `${goal} Official Documentation`, url: 'https://developer.android.com' },
        ],
        tips: ['Practice consistently every day for 30-60 minutes.'],
      },
      {
        id: 2,
        title: `Core Architecture & Workflows`,
        durationWeeks: phaseWeeks,
        difficulty: 'Intermediate',
        description: `Apply structured design patterns, state management, and API integration.`,
        topics: ['Architecture Patterns', 'Data & State Flow', 'Error Handling'],
        skills: ['System Design', 'Debugging'],
        projects: [`Intermediate ${goal} Application`],
        resources: [
          { type: 'article', title: 'Architecture Patterns Guide', url: 'https://roadmap.sh' },
        ],
        tips: ['Review your code and write small unit tests for each module.'],
      },
      {
        id: 3,
        title: `Real-World Projects & Optimization`,
        durationWeeks: phaseWeeks,
        difficulty: 'Intermediate',
        description: `Build portfolio-ready projects with performance tuning and testing.`,
        topics: ['Performance Profiling', 'Automated Testing', 'Security Basics'],
        skills: ['Testing', 'Optimization'],
        projects: [`End-to-End ${goal} Capstone`],
        resources: [
          { type: 'article', title: 'Performance & Testing Checklist', url: 'https://roadmap.sh' },
        ],
        tips: ['Document your project decisions clearly for interviews.'],
      },
      {
        id: 4,
        title: `Deployment, Mentorship & Interview Prep`,
        durationWeeks: phaseWeeks,
        difficulty: 'Advanced',
        description: `Ship production builds, refine your portfolio, and prepare for technical interviews.`,
        topics: ['CI/CD & Deployment', 'Mock Interviews', 'Portfolio Review'],
        skills: ['Production Readiness', 'Communication'],
        projects: [`Production-Deployed ${goal} Portfolio`],
        resources: [
          { type: 'article', title: 'Interview Preparation Guide', url: 'https://roadmap.sh' },
        ],
        tips: ['Book a 1-on-1 mentor review session to validate your capstone.'],
      },
    ],
  };
}

function getGenAI() {
  const apiKey = (process.env.GEMINI_API_KEY || '').trim();
  if (!apiKey) {
    throw new Error('GEMINI_API_KEY is not configured in environment variables');
  }
  return new GoogleGenerativeAI(apiKey);
}

async function generateWithFallback(prompt) {
  const genAI = getGenAI();
  let lastError = null;

  for (const modelName of GEMINI_MODELS) {
    try {
      const model = genAI.getGenerativeModel({ model: modelName });
      const result = await model.generateContent(prompt);
      const text = result?.response?.text?.();
      if (text && text.trim().length > 0) {
        return { text, modelName };
      }
    } catch (err) {
      lastError = err;
      console.warn(`⚠️ Gemini model ${modelName} failed: ${err.message}`);
    }
  }

  throw lastError || new Error('All Gemini models failed to respond');
}

export const getMyRoadmap = async (req, res) => {
  try {
    const roadmap = await Roadmap.findOne({
      where: { userId: req.user.id },
    });

    if (!roadmap) {
      return res.status(404).json({
        success: false,
        message: 'No roadmap found',
      });
    }

    return res.json({
      success: true,
      data: roadmap,
    });
  } catch (error) {
    console.error('getMyRoadmap error:', error);
    return res.status(500).json({
      success: false,
      message: 'An internal error occurred',
    });
  }
};

export const generateRoadmap = async (req, res) => {
  try {
    const { goal, currentLevel, timeAvailableWeekly } = req.body;
    const cleanGoal = String(goal || '').trim();
    const cleanLevel = String(currentLevel || 'Beginner').trim();
    const weeklyHours = parseInt(timeAvailableWeekly, 10) || 10;

    if (!cleanGoal) {
      return res.status(400).json({
        success: false,
        message: 'Learning goal is required',
      });
    }

    const prompt = `
Generate a structured, actionable learning roadmap for becoming a ${cleanGoal}.

Current Level: ${cleanLevel}
Study Time Per Week: ${weeklyHours} hours

Return ONLY valid JSON matching this exact schema (4 to 6 sequential phases):

{
  "title": "string",
  "description": "string",
  "totalWeeks": 12,
  "phases": [
    {
      "id": 1,
      "title": "string",
      "durationWeeks": 2,
      "difficulty": "Beginner",
      "description": "string",
      "topics": ["topic 1", "topic 2"],
      "skills": ["skill 1", "skill 2"],
      "projects": ["project 1"],
      "resources": [
        {
          "type": "article",
          "title": "Resource Title",
          "url": "https://example.com"
        }
      ],
      "tips": ["tip 1"]
    }
  ]
}

No markdown fences. No extra explanation.
`;

    let aiData;
    try {
      const { text, modelName } = await generateWithFallback(prompt);
      console.log(`🤖 Roadmap generated using ${modelName} for goal "${cleanGoal}"`);
      const cleaned = text.replace(/```json\s*/gi, '').replace(/```/g, '').trim();
      const jsonMatch = cleaned.match(/\{[\s\S]*\}/);
      if (!jsonMatch) {
        throw new Error('Could not extract JSON from AI response');
      }
      aiData = JSON.parse(jsonMatch[0]);
    } catch (aiErr) {
      console.warn(`⚠️ All Gemini models unavailable (${aiErr.message}); using structured fallback roadmap.`);
      aiData = buildFallbackRoadmapData(cleanGoal, cleanLevel, weeklyHours);
    }
    const rawPhases = Array.isArray(aiData.phases) ? aiData.phases : [];
    if (rawPhases.length === 0) {
      throw new Error('AI returned empty phases array');
    }

    const phases = rawPhases.map((phase, idx) => ({
      id: idx + 1,
      title: String(phase.title || `Phase ${idx + 1}`),
      durationWeeks: parseInt(phase.durationWeeks, 10) || 2,
      difficulty: String(phase.difficulty || cleanLevel),
      description: String(phase.description || ''),
      topics: Array.isArray(phase.topics) ? phase.topics.map(String) : [],
      skills: Array.isArray(phase.skills) ? phase.skills.map(String) : [],
      projects: Array.isArray(phase.projects) ? phase.projects : [],
      resources: Array.isArray(phase.resources)
        ? phase.resources.map((r) => ({
            type: String(r?.type || 'article'),
            title: String(r?.title || 'Learning Resource'),
            url: String(r?.url || ''),
          }))
        : [],
      tips: Array.isArray(phase.tips) ? phase.tips.map(String) : [],
      isCompleted: false,
      completedAt: null,
    }));

    const computedWeeks = phases.reduce((sum, p) => sum + (p.durationWeeks || 0), 0);
    const totalWeeks = parseInt(aiData.totalWeeks, 10) || computedWeeks || 8;
    const title = String(aiData.title || `${cleanGoal} Roadmap`);
    const description = String(aiData.description || `Personalized roadmap for ${cleanGoal}`);

    let roadmap = await Roadmap.findOne({
      where: { userId: req.user.id },
    });

    if (roadmap) {
      roadmap.goal = cleanGoal;
      roadmap.title = title;
      roadmap.description = description;
      roadmap.currentLevel = cleanLevel;
      roadmap.timeAvailableWeekly = weeklyHours;
      roadmap.totalWeeks = totalWeeks;
      roadmap.phases = phases;
      roadmap.progressPercent = 0;
      roadmap.changed('phases', true);
      await roadmap.save();
    } else {
      roadmap = await Roadmap.create({
        userId: req.user.id,
        goal: cleanGoal,
        title,
        description,
        currentLevel: cleanLevel,
        timeAvailableWeekly: weeklyHours,
        totalWeeks,
        phases,
        progressPercent: 0,
      });
    }

    return res.json({
      success: true,
      data: roadmap,
    });
  } catch (error) {
    console.error('generateRoadmap error:', error);
    return res.status(500).json({
      success: false,
      message: error.message || 'Failed to generate roadmap',
    });
  }
};

export const getPhaseDetail = async (req, res) => {
  try {
    const phaseId = Number(req.params.id);

    const roadmap = await Roadmap.findOne({
      where: { userId: req.user.id },
    });

    if (!roadmap) {
      return res.status(404).json({
        success: false,
        message: 'Roadmap not found',
      });
    }

    const phases = Array.isArray(roadmap.phases) ? roadmap.phases : [];
    const phase = phases.find((p, idx) => Number(p.id ?? idx + 1) === phaseId);

    if (!phase) {
      return res.status(404).json({
        success: false,
        message: 'Phase not found',
      });
    }

    return res.json({
      success: true,
      data: phase,
    });
  } catch (error) {
    console.error('getPhaseDetail error:', error);
    return res.status(500).json({
      success: false,
      message: 'An internal error occurred',
    });
  }
};

export const completePhase = async (req, res) => {
  try {
    const phaseId = Number(req.params.id);

    const roadmap = await Roadmap.findOne({
      where: { userId: req.user.id },
    });

    if (!roadmap) {
      return res.status(404).json({
        success: false,
        message: 'Roadmap not found',
      });
    }

    const currentPhases = Array.isArray(roadmap.phases) ? roadmap.phases : [];
    let found = false;
    const phases = currentPhases.map((phase, idx) => {
      const pId = Number(phase.id ?? idx + 1);
      if (pId === phaseId) {
        found = true;
        return {
          ...phase,
          id: pId,
          isCompleted: true,
          completedAt: new Date().toISOString(),
        };
      }
      return { ...phase, id: pId };
    });

    if (!found) {
      return res.status(404).json({
        success: false,
        message: 'Phase not found',
      });
    }

    const completedCount = phases.filter((p) => p.isCompleted === true).length;
    const progressPercent =
      phases.length > 0 ? Math.round((completedCount / phases.length) * 100) : 0;

    roadmap.phases = phases;
    roadmap.progressPercent = progressPercent;
    roadmap.changed('phases', true);
    await roadmap.save();

    return res.json({
      success: true,
      progressPercent,
      data: {
        phaseId,
        isCompleted: true,
        completedCount,
        totalPhases: phases.length,
        progressPercent,
      },
    });
  } catch (error) {
    console.error('completePhase error:', error);
    return res.status(500).json({
      success: false,
      message: 'An internal error occurred',
    });
  }
};

export const updateRoadmapStep = async (req, res) => {
  try {
    const { isCompleted } = req.body;
    const stepId = parseInt(req.params.id, 10);
    const roadmap = await Roadmap.findOne({ where: { userId: req.user.id } });
    if (!roadmap) {
      return res.status(404).json({ success: false, message: 'No roadmap found' });
    }

    const currentPhases = Array.isArray(roadmap.phases) ? roadmap.phases : [];
    const phases = currentPhases.map((s, idx) => {
      const pId = Number(s.id ?? idx + 1);
      if (pId === stepId || idx + 1 === stepId) {
        return {
          ...s,
          id: pId,
          isCompleted: Boolean(isCompleted),
          completedAt: isCompleted ? new Date().toISOString() : null,
        };
      }
      return { ...s, id: pId };
    });

    const completedCount = phases.filter((s) => s.isCompleted === true).length;
    const progressPercent =
      phases.length > 0 ? Math.round((completedCount / phases.length) * 100) : 0;

    roadmap.phases = phases;
    roadmap.progressPercent = progressPercent;
    roadmap.changed('phases', true);
    await roadmap.save();

    return res.json({
      success: true,
      data: { stepId, isCompleted: Boolean(isCompleted), progressPercent },
    });
  } catch (error) {
    console.error('updateRoadmapStep error:', error);
    return res.status(500).json({ success: false, message: 'An internal error occurred' });
  }
};

export const smartMatch = async (req, res) => {
  return res.status(501).json({ success: false, message: 'Not implemented' });
};
export const optimizeProfile = async (req, res) => {
  return res.status(501).json({ success: false, message: 'Not implemented' });
};
export const analyzeChallenge = async (req, res) => {
  return res.status(501).json({ success: false, message: 'Not implemented' });
};
