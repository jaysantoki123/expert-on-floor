import fs from 'fs';
import path from 'path';
import { Op } from 'sequelize';
import xss from 'xss';
import { Booking, LearningResource } from '../models/index.js';
import { deleteCloudinaryAsset, uploadAssetToCloudinary } from '../services/cloudinary.js';

const VALID_CATEGORIES = [
  'Cheat Sheets',
  'Code Templates',
  'Architecture',
  'Interview Prep',
  'Other',
];
const VALID_FILE_TYPES = ['pdf', 'code', 'doc', 'link', 'video'];
const ACCESSIBLE_BOOKING_STATUSES = ['CONFIRMED', 'COMPLETED', 'PENDING', 'PAYMENT_PENDING'];

const sanitizeText = (value) => xss(String(value ?? '').trim());

const isValidHttpUrl = (raw) => {
  try {
    const parsed = new URL(String(raw || '').trim());
    return parsed.protocol === 'http:' || parsed.protocol === 'https:';
  } catch {
    return false;
  }
};

const formatFileSize = (bytes) => {
  const num = Number(bytes || 0);
  if (!num || Number.isNaN(num)) return null;
  if (num < 1024) return `${num} B`;
  if (num < 1024 * 1024) return `${(num / 1024).toFixed(0)} KB`;
  return `${(num / (1024 * 1024)).toFixed(1)} MB`;
};

const inferFileTypeFromExt = (filenameOrUrl) => {
  const lower = String(filenameOrUrl || '').toLowerCase();
  if (lower.endsWith('.pdf')) return 'pdf';
  if (lower.endsWith('.doc') || lower.endsWith('.docx') || lower.endsWith('.txt') || lower.endsWith('.md')) return 'doc';
  if (lower.endsWith('.zip') || lower.includes('github.com') || lower.includes('gist.github.com')) return 'code';
  if (lower.endsWith('.mp4') || lower.endsWith('.mov')) return 'video';
  return 'link';
};

const serializeResource = (r) => ({
  id: r.id,
  expertId: r.expertId,
  bookingId: r.bookingId ?? null,
  title: r.title,
  description: r.description || '',
  category: r.category,
  fileType: r.fileType,
  url: r.url,
  publicId: r.publicId || null,
  fileSizeLabel: r.fileSizeLabel || null,
  isMenteeOnly: Boolean(r.isMenteeOnly),
  downloads: Number(r.downloads || 0),
  createdAt: r.createdAt,
  updatedAt: r.updatedAt,
});

export const uploadResourceFile = async (req, res) => {
  const tempPath = req.file?.path;
  try {
    if (!req.file) {
      return res.status(400).json({ success: false, message: 'No resource file uploaded' });
    }

    const ext = path.extname(req.file.originalname || req.file.filename || '').toLowerCase();
    const isImage = ['.png', '.jpg', '.jpeg', '.webp'].includes(ext);
    const resourceType = isImage ? 'image' : 'raw';

    const cloudResult = await uploadAssetToCloudinary(req.file.path, {
      folder: 'expert_on_floor/resources',
      publicId: `res_${req.user.id}_${Date.now()}${ext && !isImage ? ext : ''}`,
      mimeType: req.file.mimetype || 'application/octet-stream',
      resourceType,
    });

    const inferredType = inferFileTypeFromExt(req.file.originalname || req.file.filename);
    const fileSizeLabel = formatFileSize(cloudResult.bytes ?? req.file.size);

    return res.json({
      success: true,
      data: {
        fileUrl: cloudResult.secureUrl,
        publicId: cloudResult.publicId,
        fileType: inferredType === 'link' ? 'doc' : inferredType,
        fileSizeLabel,
      },
    });
  } catch (error) {
    console.error('uploadResourceFile error:', error);
    return res.status(500).json({
      success: false,
      message: error.message || 'Failed to upload resource file',
    });
  } finally {
    if (tempPath) {
      await fs.promises.unlink(tempPath).catch(() => {});
    }
  }
};

export const getMyResources = async (req, res) => {
  try {
    const expertId = req.user.id;
    const category = String(req.query.category || '').trim();

    const allResources = await LearningResource.findAll({
      where: { expertId },
      order: [['createdAt', 'DESC']],
    });

    const filtered =
      category && category.toLowerCase() !== 'all'
        ? allResources.filter((r) => r.category === category)
        : allResources;

    const totalDownloads = allResources.reduce(
      (sum, r) => sum + Number(r.downloads || 0),
      0
    );
    const menteeOnlyCount = allResources.filter((r) => r.isMenteeOnly).length;

    return res.json({
      success: true,
      data: filtered.map(serializeResource),
      stats: {
        totalItems: allResources.length,
        totalDownloads,
        menteeOnlyCount,
      },
    });
  } catch (error) {
    console.error('getMyResources error:', error);
    return res.status(500).json({
      success: false,
      message: 'Failed to load learning resources',
    });
  }
};

export const createResource = async (req, res) => {
  try {
    const expertId = req.user.id;
    const title = sanitizeText(req.body?.title);
    const description = sanitizeText(req.body?.description);
    const rawCategory = String(req.body?.category || 'Other').trim();
    const rawType = String(req.body?.fileType || '').trim().toLowerCase();
    const url = String(req.body?.url || '').trim();
    const publicId = req.body?.publicId ? String(req.body.publicId).trim() : null;
    const fileSizeLabel = req.body?.fileSizeLabel
      ? sanitizeText(req.body.fileSizeLabel)
      : null;
    const isMenteeOnly = Boolean(req.body?.isMenteeOnly);
    const bookingIdRaw = req.body?.bookingId;

    if (!title) {
      return res.status(400).json({ success: false, message: 'Resource title is required' });
    }
    if (!url || !isValidHttpUrl(url)) {
      return res.status(400).json({
        success: false,
        message: 'A valid http:// or https:// resource URL is required',
      });
    }

    let resolvedBookingId = null;
    if (bookingIdRaw !== undefined && bookingIdRaw !== null && bookingIdRaw !== '') {
      const parsedBookingId = Number.parseInt(bookingIdRaw, 10);
      if (Number.isNaN(parsedBookingId) || parsedBookingId <= 0) {
        return res.status(400).json({ success: false, message: 'Invalid bookingId' });
      }
      const booking = await Booking.findOne({
        where: { id: parsedBookingId, expertId },
      });
      if (!booking) {
        return res.status(404).json({
          success: false,
          message: 'Referenced session booking not found for this expert',
        });
      }
      resolvedBookingId = booking.id;
      if (req.body?.sessionSummary !== undefined) {
        booking.sessionSummary = sanitizeText(req.body.sessionSummary);
        await booking.save();
      }
    }

    const category = VALID_CATEGORIES.includes(rawCategory) ? rawCategory : 'Other';
    const fileType = VALID_FILE_TYPES.includes(rawType)
      ? rawType
      : inferFileTypeFromExt(url);

    const created = await LearningResource.create({
      expertId,
      bookingId: resolvedBookingId,
      title,
      description: description || 'Shared learning material by mentor.',
      category,
      fileType,
      url,
      publicId,
      fileSizeLabel: fileSizeLabel || 'External Link',
      isMenteeOnly,
    });

    return res.status(201).json({
      success: true,
      message: 'Resource published successfully',
      data: serializeResource(created),
    });
  } catch (error) {
    console.error('createResource error:', error);
    return res.status(500).json({
      success: false,
      message: 'Failed to create learning resource',
    });
  }
};

export const updateResource = async (req, res) => {
  try {
    const expertId = req.user.id;
    const resourceId = Number.parseInt(req.params.id, 10);
    if (Number.isNaN(resourceId) || resourceId <= 0) {
      return res.status(400).json({ success: false, message: 'Invalid resource id' });
    }

    const resource = await LearningResource.findOne({
      where: { id: resourceId, expertId },
    });
    if (!resource) {
      return res.status(404).json({ success: false, message: 'Resource not found' });
    }

    if (req.body?.title !== undefined) {
      const title = sanitizeText(req.body.title);
      if (!title) {
        return res.status(400).json({ success: false, message: 'Title cannot be empty' });
      }
      resource.title = title;
    }
    if (req.body?.description !== undefined) {
      resource.description = sanitizeText(req.body.description);
    }
    if (req.body?.category !== undefined) {
      const rawCat = String(req.body.category).trim();
      if (VALID_CATEGORIES.includes(rawCat)) resource.category = rawCat;
    }
    if (req.body?.fileType !== undefined) {
      const rawType = String(req.body.fileType).trim().toLowerCase();
      if (VALID_FILE_TYPES.includes(rawType)) resource.fileType = rawType;
    }
    if (req.body?.url !== undefined) {
      const nextUrl = String(req.body.url).trim();
      if (!isValidHttpUrl(nextUrl)) {
        return res.status(400).json({ success: false, message: 'Invalid URL' });
      }
      resource.url = nextUrl;
    }
    if (req.body?.isMenteeOnly !== undefined) {
      resource.isMenteeOnly = Boolean(req.body.isMenteeOnly);
    }

    await resource.save();

    return res.json({
      success: true,
      message: 'Resource updated',
      data: serializeResource(resource),
    });
  } catch (error) {
    console.error('updateResource error:', error);
    return res.status(500).json({
      success: false,
      message: 'Failed to update learning resource',
    });
  }
};

export const deleteResource = async (req, res) => {
  try {
    const expertId = req.user.id;
    const resourceId = Number.parseInt(req.params.id, 10);
    if (Number.isNaN(resourceId) || resourceId <= 0) {
      return res.status(400).json({ success: false, message: 'Invalid resource id' });
    }

    const resource = await LearningResource.findOne({
      where: { id: resourceId, expertId },
    });
    if (!resource) {
      return res.status(404).json({ success: false, message: 'Resource not found' });
    }

    const publicId = resource.publicId;
    const isRawAsset = resource.fileType === 'pdf' || resource.fileType === 'doc' || resource.fileType === 'code';
    await resource.destroy();

    if (publicId) {
      await deleteCloudinaryAsset(publicId, isRawAsset ? 'raw' : 'image').catch(() => {});
    }

    return res.json({ success: true, message: 'Resource deleted' });
  } catch (error) {
    console.error('deleteResource error:', error);
    return res.status(500).json({
      success: false,
      message: 'Failed to delete learning resource',
    });
  }
};

export const getBookingResources = async (req, res) => {
  try {
    const bookingId = Number.parseInt(req.params.id, 10);
    if (Number.isNaN(bookingId) || bookingId <= 0) {
      return res.status(400).json({ success: false, message: 'Invalid booking id' });
    }

    const booking = await Booking.findByPk(bookingId);
    if (!booking) {
      return res.status(404).json({ success: false, message: 'Booking not found' });
    }

    const isOwnerOrLearner =
      booking.learnerId === req.user.id ||
      booking.expertId === req.user.id ||
      req.user.role === 'admin';

    if (!isOwnerOrLearner) {
      return res.status(403).json({
        success: false,
        message: 'You are not authorized to access resources for this session',
      });
    }

    const resources = await LearningResource.findAll({
      where: {
        expertId: booking.expertId,
        [Op.or]: [{ bookingId: booking.id }, { bookingId: null }],
      },
      order: [
        ['bookingId', 'DESC'],
        ['createdAt', 'DESC'],
      ],
    });

    const summaryText =
      (booking.sessionSummary && booking.sessionSummary.trim()) ||
      (booking.topic
        ? `Session focused on ${booking.topic} (${booking.durationMinutes} min ${booking.sessionType} mentorship).`
        : '1:1 Mentorship session completed.');

    return res.json({
      success: true,
      data: {
        bookingId: booking.id,
        expertId: booking.expertId,
        topic: booking.topic || 'Mentorship Session',
        sessionSummary: summaryText,
        resources: resources.map(serializeResource),
      },
    });
  } catch (error) {
    console.error('getBookingResources error:', error);
    return res.status(500).json({
      success: false,
      message: 'Failed to load session resources',
    });
  }
};

export const recordResourceDownload = async (req, res) => {
  try {
    const resourceId = Number.parseInt(req.params.id, 10);
    if (Number.isNaN(resourceId) || resourceId <= 0) {
      return res.status(400).json({ success: false, message: 'Invalid resource id' });
    }

    const resource = await LearningResource.findByPk(resourceId);
    if (!resource) {
      return res.status(404).json({ success: false, message: 'Resource not found' });
    }

    if (resource.isMenteeOnly && resource.expertId !== req.user.id && req.user.role !== 'admin') {
      const bookingMatch = await Booking.findOne({
        where: {
          expertId: resource.expertId,
          learnerId: req.user.id,
          bookingStatus: { [Op.in]: ACCESSIBLE_BOOKING_STATUSES },
        },
      });
      if (!bookingMatch) {
        return res.status(403).json({
          success: false,
          message: 'This resource is restricted to booked mentees of the expert',
        });
      }
    }

    await resource.increment('downloads', { by: 1 });
    await resource.reload();

    return res.json({
      success: true,
      data: serializeResource(resource),
    });
  } catch (error) {
    console.error('recordResourceDownload error:', error);
    return res.status(500).json({
      success: false,
      message: 'Failed to record resource download',
    });
  }
};
