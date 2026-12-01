import { ExpertService, Expert, User } from '../models/index.js';
import xss from 'xss';

/**
 * GET /v1/experts/services
 * Get all services for the authenticated expert.
 */
export const getMyServices = async (req, res) => {
  try {
    const expertId = req.user.id;
    const services = await ExpertService.findAll({
      where: { expertId },
      order: [['createdAt', 'DESC']]
    });

    res.json({
      success: true,
      data: services
    });
  } catch (error) {
    console.error('getMyServices error:', error);
    res.status(500).json({ success: false, message: 'An internal error occurred' });
  }
};

/**
 * POST /v1/experts/services
 * Create a new service package for the authenticated expert.
 */
export const createService = async (req, res) => {
  try {
    const expertId = req.user.id;
    const {
      title,
      description,
      durationMinutes,
      price,
      category,
      isActive,
      deliverables
    } = req.body;

    if (!title || typeof title !== 'string' || title.trim().length === 0) {
      return res.status(400).json({
        success: false,
        message: 'Service title is required'
      });
    }

    if (title.trim().length > 150) {
      return res.status(400).json({
        success: false,
        message: 'Service title cannot exceed 150 characters'
      });
    }

    let parsedPrice = 0.00;
    if (price !== undefined && price !== null) {
      parsedPrice = parseFloat(price);
      if (isNaN(parsedPrice) || parsedPrice < 0) {
        return res.status(400).json({
          success: false,
          message: 'Price must be a valid non-negative number'
        });
      }
    }

    let parsedDuration = 45;
    if (durationMinutes !== undefined && durationMinutes !== null) {
      parsedDuration = parseInt(durationMinutes, 10);
      if (isNaN(parsedDuration) || parsedDuration <= 0) {
        return res.status(400).json({
          success: false,
          message: 'Duration minutes must be a positive integer'
        });
      }
    }

    let parsedDeliverables = [];
    if (Array.isArray(deliverables)) {
      parsedDeliverables = deliverables.map(d => xss(String(d).trim())).filter(d => d.length > 0);
    }

    const service = await ExpertService.create({
      expertId,
      title: xss(title.trim()),
      description: description ? xss(String(description).trim()) : null,
      durationMinutes: parsedDuration,
      price: parsedPrice,
      category: category ? xss(String(category).trim()) : 'General',
      isActive: isActive !== undefined ? Boolean(isActive) : true,
      deliverables: parsedDeliverables
    });

    res.status(201).json({
      success: true,
      message: 'Service created successfully',
      data: service
    });
  } catch (error) {
    console.error('createService error:', error);
    res.status(500).json({ success: false, message: 'An internal error occurred' });
  }
};

/**
 * PUT /v1/experts/services/:id
 * Update an existing service package owned by the authenticated expert.
 */
export const updateService = async (req, res) => {
  try {
    const serviceId = req.params.id;
    const expertId = req.user.id;

    const service = await ExpertService.findByPk(serviceId);
    if (!service) {
      return res.status(404).json({
        success: false,
        message: 'Service not found'
      });
    }

    if (parseInt(service.expertId, 10) !== parseInt(expertId, 10)) {
      return res.status(403).json({
        success: false,
        message: 'Forbidden: You do not have permission to modify this service'
      });
    }

    const {
      title,
      description,
      durationMinutes,
      price,
      category,
      isActive,
      deliverables
    } = req.body;

    if (title !== undefined) {
      if (typeof title !== 'string' || title.trim().length === 0) {
        return res.status(400).json({
          success: false,
          message: 'Service title cannot be empty'
        });
      }
      if (title.trim().length > 150) {
        return res.status(400).json({
          success: false,
          message: 'Service title cannot exceed 150 characters'
        });
      }
      service.title = xss(title.trim());
    }

    if (description !== undefined) {
      service.description = description ? xss(String(description).trim()) : null;
    }

    if (price !== undefined) {
      const parsedPrice = parseFloat(price);
      if (isNaN(parsedPrice) || parsedPrice < 0) {
        return res.status(400).json({
          success: false,
          message: 'Price must be a valid non-negative number'
        });
      }
      service.price = parsedPrice;
    }

    if (durationMinutes !== undefined) {
      const parsedDuration = parseInt(durationMinutes, 10);
      if (isNaN(parsedDuration) || parsedDuration <= 0) {
        return res.status(400).json({
          success: false,
          message: 'Duration minutes must be a positive integer'
        });
      }
      service.durationMinutes = parsedDuration;
    }

    if (category !== undefined) {
      service.category = xss(String(category).trim());
    }

    if (isActive !== undefined) {
      service.isActive = Boolean(isActive);
    }

    if (deliverables !== undefined) {
      if (Array.isArray(deliverables)) {
        service.deliverables = deliverables.map(d => xss(String(d).trim())).filter(d => d.length > 0);
      } else {
        return res.status(400).json({
          success: false,
          message: 'Deliverables must be an array of strings'
        });
      }
    }

    await service.save();

    res.json({
      success: true,
      message: 'Service updated successfully',
      data: service
    });
  } catch (error) {
    console.error('updateService error:', error);
    res.status(500).json({ success: false, message: 'An internal error occurred' });
  }
};

/**
 * PATCH /v1/experts/services/:id/toggle
 * Toggle the active status of a service package.
 */
export const toggleServiceActive = async (req, res) => {
  try {
    const serviceId = req.params.id;
    const expertId = req.user.id;

    const service = await ExpertService.findByPk(serviceId);
    if (!service) {
      return res.status(404).json({
        success: false,
        message: 'Service not found'
      });
    }

    if (parseInt(service.expertId, 10) !== parseInt(expertId, 10)) {
      return res.status(403).json({
        success: false,
        message: 'Forbidden: You do not have permission to modify this service'
      });
    }

    service.isActive = !service.isActive;
    await service.save();

    res.json({
      success: true,
      message: 'Service status updated',
      data: service
    });
  } catch (error) {
    console.error('toggleServiceActive error:', error);
    res.status(500).json({ success: false, message: 'An internal error occurred' });
  }
};

/**
 * DELETE /v1/experts/services/:id
 * Delete a service package owned by the authenticated expert.
 */
export const deleteService = async (req, res) => {
  try {
    const serviceId = req.params.id;
    const expertId = req.user.id;

    const service = await ExpertService.findByPk(serviceId);
    if (!service) {
      return res.status(404).json({
        success: false,
        message: 'Service not found'
      });
    }

    if (parseInt(service.expertId, 10) !== parseInt(expertId, 10)) {
      return res.status(403).json({
        success: false,
        message: 'Forbidden: You do not have permission to delete this service'
      });
    }

    await service.destroy();

    res.json({
      success: true,
      message: 'Service deleted successfully'
    });
  } catch (error) {
    console.error('deleteService error:', error);
    res.status(500).json({ success: false, message: 'An internal error occurred' });
  }
};

/**
 * GET /v1/experts/:id/services
 * Public route: Fetch all active services for a given expert.
 * Resolves :id either as Expert.id (profile ID) or User.id (user ID).
 */
export const getExpertPublicServices = async (req, res) => {
  try {
    const rawId = req.params.id;
    let targetUserId = null;

    // 1. Try matching as Expert profile primary key
    const expertProfile = await Expert.findByPk(rawId);
    if (expertProfile) {
      targetUserId = expertProfile.userId;
    } else {
      // 2. Try matching as User primary key with expert role
      const user = await User.findByPk(rawId);
      if (user && user.role === 'expert') {
        targetUserId = user.id;
      }
    }

    if (!targetUserId) {
      return res.status(404).json({
        success: false,
        message: 'Expert not found'
      });
    }

    const services = await ExpertService.findAll({
      where: {
        expertId: targetUserId,
        isActive: true
      },
      order: [['price', 'ASC']]
    });

    res.json({
      success: true,
      data: services
    });
  } catch (error) {
    console.error('getExpertPublicServices error:', error);
    res.status(500).json({ success: false, message: 'An internal error occurred' });
  }
};
