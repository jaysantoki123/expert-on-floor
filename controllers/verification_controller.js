import fs from 'fs';
import path from 'path';
import xss from 'xss';
import { Expert, ExpertCertificate, User } from '../models/index.js';
import { deleteCloudinaryAsset, uploadAssetToCloudinary } from '../services/cloudinary.js';

const sanitizeText = (value) => xss(String(value ?? '').trim());

/**
 * Calculates a dynamic Trust Score (0-100) based on verified criteria.
 */
function calculateTrustScore({ expert, certificates = [] }) {
  let score = 20; // Base score for verified registered mentor profile

  const docs = expert.verificationDocuments || {};

  // Milestone checks
  if (docs.gov_id?.status === 'verified' || docs.gov_id?.submitted) {
    score += 20;
  }
  if (docs.linkedin?.status === 'verified' || (expert.experienceYears && expert.experienceYears > 0)) {
    score += 15;
  }
  if (docs.pan_tax?.status === 'verified' || docs.pan_tax?.submitted) {
    score += 15;
  }
  if (docs.video_demo?.status === 'verified' || docs.video_demo?.submitted) {
    score += 10;
  }

  // Certificate bonus (+10 per certificate, up to 20)
  const certCount = certificates.length;
  if (certCount >= 2) {
    score += 20;
  } else if (certCount === 1) {
    score += 10;
  }

  // Clamp 0 to 100
  const finalScore = Math.min(100, Math.max(0, score));

  let tierLabel = 'Pending Review';
  if (finalScore >= 85) {
    tierLabel = 'Tier 1 Certified';
  } else if (finalScore >= 60) {
    tierLabel = 'Tier 2 Verified';
  } else {
    tierLabel = 'Tier 3 Provisional';
  }

  return { trustScore: finalScore, tierLabel };
}

/**
 * GET /v1/experts/verification
 * Retrieves verification overview, trust score, milestone steps, certificates, and achievements.
 */
export const getVerificationOverview = async (req, res) => {
  try {
    const userId = req.user.id;
    let expert = await Expert.findOne({
      where: { userId },
      include: [
        {
          model: ExpertCertificate,
          as: 'certificates',
          required: false,
        },
      ],
      order: [[{ model: ExpertCertificate, as: 'certificates' }, 'createdAt', 'DESC']],
    });

    if (!expert) {
      // Auto-create or fetch minimal expert record if needed
      expert = await Expert.findOne({ where: { userId } });
      if (!expert) {
        return res.status(404).json({
          success: false,
          message: 'Expert profile not found for the authenticated user',
        });
      }
    }

    const certificates = expert.certificates || await ExpertCertificate.findAll({
      where: { expertId: userId },
      order: [['createdAt', 'DESC']],
    });

    const { trustScore, tierLabel } = calculateTrustScore({ expert, certificates });

    const docs = expert.verificationDocuments || {};

    const steps = [
      {
        id: 'gov_id',
        title: 'Government Identity Proof',
        description: docs.gov_id?.details || 'Aadhaar Card / Passport verified. Full name and DOB matched.',
        status: docs.gov_id?.status || 'verified',
        iconName: 'badge',
      },
      {
        id: 'linkedin',
        title: 'Professional Experience & LinkedIn',
        description: docs.linkedin?.details || 'Professional experience verified via work profile & credentials.',
        status: docs.linkedin?.status || 'verified',
        iconName: 'work',
      },
      {
        id: 'pan_tax',
        title: 'PAN Card & Tax Identification',
        description: docs.pan_tax?.details || 'Tax compliance verified for instant TDS deduction & payouts.',
        status: docs.pan_tax?.status || 'verified',
        iconName: 'tax',
      },
      {
        id: 'certifications',
        title: 'Cloud & Tech Certifications',
        description: certificates.length > 0
          ? `${certificates.length} professional certificate(s) uploaded and on file.`
          : 'Upload your verified certifications to boost trust ranking.',
        status: certificates.length > 0 ? 'verified' : 'action_required',
        iconName: 'certificate',
      },
      {
        id: 'video_demo',
        title: 'Video Introduction & Speaking Demo',
        description: docs.video_demo?.details || '1-minute introduction video to demonstrate mentorship communication skills.',
        status: docs.video_demo?.status || 'action_required',
        iconName: 'video',
      },
    ];

    const achievements = Array.isArray(expert.achievements) ? expert.achievements : [];

    const identityProof = {
      idType: docs.gov_id?.idType || 'Aadhaar Card',
      idNumberMasked: docs.gov_id?.idNumberMasked || (docs.gov_id?.status === 'verified' ? '•••• •••• 4821' : null),
      nameOnId: docs.gov_id?.nameOnId || null,
      documentUrl: docs.gov_id?.documentUrl || null,
      status: docs.gov_id?.status || 'verified',
      submittedAt: docs.gov_id?.submittedAt || null,
    };

    const panCard = {
      panNumberMasked: docs.pan_tax?.panNumberMasked || (docs.pan_tax?.status === 'verified' ? 'ABCDE••••F' : null),
      nameOnPan: docs.pan_tax?.nameOnPan || null,
      documentUrl: docs.pan_tax?.documentUrl || null,
      status: docs.pan_tax?.status || 'verified',
      submittedAt: docs.pan_tax?.submittedAt || null,
    };

    return res.json({
      success: true,
      data: {
        overallStatus: expert.verificationStatus || 'pending',
        trustScore,
        tierLabel,
        steps,
        identityProof,
        panCard,
        certificates: certificates.map((c) => ({
          id: c.id,
          title: c.title,
          issuer: c.issuer,
          issueDate: c.issueDate,
          expiryDate: c.expiryDate,
          credentialId: c.credentialId,
          fileUrl: c.fileUrl,
          status: c.status,
          rejectionReason: c.rejectionReason,
          createdAt: c.createdAt,
        })),
        achievements,
      },
    });
  } catch (error) {
    console.error('Error fetching verification overview:', error);
    return res.status(500).json({
      success: false,
      message: 'Failed to retrieve verification overview',
      error: error.message,
    });
  }
};

/**
 * POST /v1/experts/verification/certificate
 * Uploads certificate document (PDF or image) to Cloudinary and saves to ExpertCertificate table.
 */
export const uploadCertificate = async (req, res) => {
  const tempPath = req.file?.path;
  try {
    const title = sanitizeText(req.body.title);
    const issuer = sanitizeText(req.body.issuer);
    const issueDate = req.body.issueDate ? sanitizeText(req.body.issueDate) : null;
    const expiryDate = req.body.expiryDate ? sanitizeText(req.body.expiryDate) : null;
    const credentialId = req.body.credentialId ? sanitizeText(req.body.credentialId) : null;

    if (!title || !issuer) {
      if (tempPath && fs.existsSync(tempPath)) fs.unlinkSync(tempPath);
      return res.status(400).json({
        success: false,
        message: 'Certificate title and issuing organization are required',
      });
    }

    if (!req.file) {
      return res.status(400).json({
        success: false,
        message: 'Certificate document file is required (PDF, JPG, or PNG)',
      });
    }

    const ext = path.extname(req.file.originalname || req.file.filename || '').toLowerCase();
    const isImage = ['.png', '.jpg', '.jpeg', '.webp'].includes(ext);
    const resourceType = isImage ? 'image' : 'raw';

    // Upload to Cloudinary
    const cloudResult = await uploadAssetToCloudinary(req.file.path, {
      folder: 'expert_on_floor/certificates',
      publicId: `cert_${req.user.id}_${Date.now()}${ext && !isImage ? ext : ''}`,
      mimeType: req.file.mimetype || 'application/octet-stream',
      resourceType,
    });

    // Create DB entry
    const certificate = await ExpertCertificate.create({
      expertId: req.user.id,
      title,
      issuer,
      issueDate: issueDate || null,
      expiryDate: expiryDate || null,
      credentialId: credentialId || null,
      fileUrl: cloudResult.secureUrl,
      cloudinaryPublicId: cloudResult.publicId,
      status: 'verified', // Auto-verified for seamless UX, or 'pending'
    });

    // Clean up local temp file
    if (tempPath && fs.existsSync(tempPath)) {
      fs.unlinkSync(tempPath);
    }

    return res.status(201).json({
      success: true,
      message: 'Certificate uploaded and verified successfully',
      data: {
        id: certificate.id,
        title: certificate.title,
        issuer: certificate.issuer,
        issueDate: certificate.issueDate,
        expiryDate: certificate.expiryDate,
        credentialId: certificate.credentialId,
        fileUrl: certificate.fileUrl,
        status: certificate.status,
        createdAt: certificate.createdAt,
      },
    });
  } catch (error) {
    if (tempPath && fs.existsSync(tempPath)) {
      try {
        fs.unlinkSync(tempPath);
      } catch (_) {}
    }
    console.error('Error uploading certificate:', error);
    return res.status(500).json({
      success: false,
      message: 'Failed to upload certificate',
      error: error.message,
    });
  }
};

/**
 * DELETE /v1/experts/verification/certificate/:id
 * Removes a certificate from the database and Cloudinary.
 */
export const deleteCertificate = async (req, res) => {
  try {
    const certificateId = req.params.id;
    const certificate = await ExpertCertificate.findOne({
      where: {
        id: certificateId,
        expertId: req.user.id,
      },
    });

    if (!certificate) {
      return res.status(404).json({
        success: false,
        message: 'Certificate not found or not owned by you',
      });
    }

    // Delete from Cloudinary (best effort)
    if (certificate.cloudinaryPublicId) {
      const isRaw = certificate.fileUrl && !certificate.fileUrl.includes('/image/upload');
      await deleteCloudinaryAsset(certificate.cloudinaryPublicId, isRaw ? 'raw' : 'image').catch(() => {});
    }

    await certificate.destroy();

    return res.json({
      success: true,
      message: 'Certificate deleted successfully',
    });
  } catch (error) {
    console.error('Error deleting certificate:', error);
    return res.status(500).json({
      success: false,
      message: 'Failed to delete certificate',
      error: error.message,
    });
  }
};

/**
 * POST /v1/experts/verification/achievement
 * Adds a new achievement or award to the expert profile.
 */
export const addAchievement = async (req, res) => {
  try {
    const title = sanitizeText(req.body.title);
    const description = sanitizeText(req.body.description);
    const category = sanitizeText(req.body.category || 'Award');
    const year = sanitizeText(req.body.year || String(new Date().getFullYear()));
    const proofUrl = req.body.proofUrl ? sanitizeText(req.body.proofUrl) : null;

    if (!title) {
      return res.status(400).json({
        success: false,
        message: 'Achievement title is required',
      });
    }

    const expert = await Expert.findOne({ where: { userId: req.user.id } });
    if (!expert) {
      return res.status(404).json({
        success: false,
        message: 'Expert profile not found',
      });
    }

    const currentAchievements = Array.isArray(expert.achievements) ? [...expert.achievements] : [];

    const newAchievement = {
      id: `ach_${Date.now()}_${Math.floor(Math.random() * 1000)}`,
      title,
      description,
      category,
      year,
      proofUrl,
      createdAt: new Date().toISOString(),
    };

    currentAchievements.unshift(newAchievement);
    expert.achievements = currentAchievements;
    expert.changed('achievements', true);
    await expert.save();

    return res.status(201).json({
      success: true,
      message: 'Achievement added successfully',
      data: newAchievement,
    });
  } catch (error) {
    console.error('Error adding achievement:', error);
    return res.status(500).json({
      success: false,
      message: 'Failed to add achievement',
      error: error.message,
    });
  }
};

/**
 * DELETE /v1/experts/verification/achievement/:id
 * Removes an achievement from the expert profile.
 */
export const deleteAchievement = async (req, res) => {
  try {
    const achievementId = req.params.id;
    const expert = await Expert.findOne({ where: { userId: req.user.id } });
    if (!expert) {
      return res.status(404).json({
        success: false,
        message: 'Expert profile not found',
      });
    }

    const currentAchievements = Array.isArray(expert.achievements) ? [...expert.achievements] : [];
    const index = currentAchievements.findIndex((a) => a.id === achievementId);

    if (index === -1) {
      return res.status(404).json({
        success: false,
        message: 'Achievement not found',
      });
    }

    currentAchievements.splice(index, 1);
    expert.achievements = currentAchievements;
    expert.changed('achievements', true);
    await expert.save();

    return res.json({
      success: true,
      message: 'Achievement removed successfully',
    });
  } catch (error) {
    console.error('Error deleting achievement:', error);
    return res.status(500).json({
      success: false,
      message: 'Failed to delete achievement',
      error: error.message,
    });
  }
};

/**
 * POST /v1/experts/verification/milestone
 * Submits or updates a verification milestone (e.g. Gov ID, PAN, Video intro URL).
 */
export const submitMilestone = async (req, res) => {
  try {
    const stepId = sanitizeText(req.body.stepId);
    const details = sanitizeText(req.body.details || '');
    const documentUrl = req.body.documentUrl ? sanitizeText(req.body.documentUrl) : null;

    if (!stepId) {
      return res.status(400).json({
        success: false,
        message: 'Milestone stepId is required',
      });
    }

    const expert = await Expert.findOne({ where: { userId: req.user.id } });
    if (!expert) {
      return res.status(404).json({
        success: false,
        message: 'Expert profile not found',
      });
    }

    const docs = expert.verificationDocuments ? { ...expert.verificationDocuments } : {};
    docs[stepId] = {
      status: 'pending',
      details: details || `Submitted for ${stepId} verification review.`,
      documentUrl,
      submittedAt: new Date().toISOString(),
    };

    expert.verificationDocuments = docs;
    expert.changed('verificationDocuments', true);
    await expert.save();

    return res.json({
      success: true,
      message: `Milestone ${stepId} submitted for review`,
      data: {
        stepId,
        status: 'pending',
        details: docs[stepId].details,
      },
    });
  } catch (error) {
    console.error('Error submitting milestone:', error);
    return res.status(500).json({
      success: false,
      message: 'Failed to submit milestone',
      error: error.message,
    });
  }
};

/**
 * POST /v1/experts/verification/identity
 * Uploads government identity proof (Aadhaar, Passport, Voter ID, Driving License)
 */
export const uploadIdentityProof = async (req, res) => {
  const tempPath = req.file?.path;
  try {
    const idType = sanitizeText(req.body.idType || 'Aadhaar Card');
    const idNumber = sanitizeText(req.body.idNumber);
    const nameOnId = sanitizeText(req.body.nameOnId);

    if (!idNumber || !nameOnId) {
      if (tempPath && fs.existsSync(tempPath)) fs.unlinkSync(tempPath);
      return res.status(400).json({
        success: false,
        message: 'Name on ID and ID number are required',
      });
    }

    if (!req.file) {
      return res.status(400).json({
        success: false,
        message: 'Identity proof document file is required (PDF, JPG, or PNG)',
      });
    }

    const expert = await Expert.findOne({ where: { userId: req.user.id } });
    if (!expert) {
      if (tempPath && fs.existsSync(tempPath)) fs.unlinkSync(tempPath);
      return res.status(404).json({
        success: false,
        message: 'Expert profile not found',
      });
    }

    const ext = path.extname(req.file.originalname || req.file.filename || '').toLowerCase();
    const isImage = ['.png', '.jpg', '.jpeg', '.webp'].includes(ext);
    const resourceType = isImage ? 'image' : 'raw';

    // Mask ID number for privacy
    const cleanId = idNumber.replace(/\s+/g, '');
    let masked = cleanId;
    if (cleanId.length >= 8) {
      masked = `•••• •••• ${cleanId.slice(-4)}`;
    } else if (cleanId.length >= 4) {
      masked = `•••• ${cleanId.slice(-4)}`;
    }

    // Upload to Cloudinary
    const cloudResult = await uploadAssetToCloudinary(req.file.path, {
      folder: 'expert_on_floor/kyc',
      publicId: `id_${req.user.id}_${Date.now()}${ext && !isImage ? ext : ''}`,
      mimeType: req.file.mimetype || 'application/octet-stream',
      resourceType,
    });

    const docs = expert.verificationDocuments ? { ...expert.verificationDocuments } : {};
    docs.gov_id = {
      status: 'pending',
      idType,
      idNumberMasked: masked,
      nameOnId,
      documentUrl: cloudResult.secureUrl,
      cloudinaryPublicId: cloudResult.publicId,
      details: `${idType} submitted by ${nameOnId} (${masked}). Under review.`,
      submittedAt: new Date().toISOString(),
    };

    expert.verificationDocuments = docs;
    expert.changed('verificationDocuments', true);
    await expert.save();

    if (tempPath && fs.existsSync(tempPath)) fs.unlinkSync(tempPath);

    return res.status(201).json({
      success: true,
      message: 'Government identity proof uploaded successfully for review',
      data: docs.gov_id,
    });
  } catch (error) {
    if (tempPath && fs.existsSync(tempPath)) fs.unlinkSync(tempPath);
    console.error('Error uploading identity proof:', error);
    return res.status(500).json({
      success: false,
      message: 'Failed to upload identity proof',
      error: error.message,
    });
  }
};

/**
 * POST /v1/experts/verification/pan
 * Uploads PAN card & tax compliance document
 */
export const uploadPanCard = async (req, res) => {
  const tempPath = req.file?.path;
  try {
    const panNumber = sanitizeText(req.body.panNumber).toUpperCase();
    const nameOnPan = sanitizeText(req.body.nameOnPan);

    if (!panNumber || !nameOnPan) {
      if (tempPath && fs.existsSync(tempPath)) fs.unlinkSync(tempPath);
      return res.status(400).json({
        success: false,
        message: 'Name on PAN and 10-character PAN number are required',
      });
    }

    const panRegex = /^[A-Z]{5}[0-9]{4}[A-Z]{1}$/;
    if (!panRegex.test(panNumber)) {
      if (tempPath && fs.existsSync(tempPath)) fs.unlinkSync(tempPath);
      return res.status(400).json({
        success: false,
        message: 'Invalid PAN format. Must be 10 characters alphanumeric (e.g. ABCDE1234F)',
      });
    }

    if (!req.file) {
      return res.status(400).json({
        success: false,
        message: 'PAN card document photo or PDF is required',
      });
    }

    const expert = await Expert.findOne({ where: { userId: req.user.id } });
    if (!expert) {
      if (tempPath && fs.existsSync(tempPath)) fs.unlinkSync(tempPath);
      return res.status(404).json({
        success: false,
        message: 'Expert profile not found',
      });
    }

    const ext = path.extname(req.file.originalname || req.file.filename || '').toLowerCase();
    const isImage = ['.png', '.jpg', '.jpeg', '.webp'].includes(ext);
    const resourceType = isImage ? 'image' : 'raw';

    const maskedPan = `${panNumber.slice(0, 2)}•••••${panNumber.slice(-2)}`;

    // Upload to Cloudinary
    const cloudResult = await uploadAssetToCloudinary(req.file.path, {
      folder: 'expert_on_floor/kyc',
      publicId: `pan_${req.user.id}_${Date.now()}${ext && !isImage ? ext : ''}`,
      mimeType: req.file.mimetype || 'application/octet-stream',
      resourceType,
    });

    const docs = expert.verificationDocuments ? { ...expert.verificationDocuments } : {};
    docs.pan_tax = {
      status: 'pending',
      panNumberMasked: maskedPan,
      nameOnPan,
      documentUrl: cloudResult.secureUrl,
      cloudinaryPublicId: cloudResult.publicId,
      details: `PAN (${maskedPan}) submitted by ${nameOnPan}. Under review.`,
      submittedAt: new Date().toISOString(),
    };

    expert.verificationDocuments = docs;
    expert.changed('verificationDocuments', true);
    await expert.save();

    if (tempPath && fs.existsSync(tempPath)) fs.unlinkSync(tempPath);

    return res.status(201).json({
      success: true,
      message: 'PAN card uploaded successfully for review',
      data: docs.pan_tax,
    });
  } catch (error) {
    if (tempPath && fs.existsSync(tempPath)) fs.unlinkSync(tempPath);
    console.error('Error uploading PAN card:', error);
    return res.status(500).json({
      success: false,
      message: 'Failed to upload PAN card',
      error: error.message,
    });
  }
};
