import multer from 'multer';
import path from 'path';
import fs from 'fs';

const normalizeMimeType = (mimetype) => {
  if (!mimetype) return '';
  const lower = String(mimetype).toLowerCase().trim();
  if (lower === 'image/jpg' || lower === 'image/pjpeg') return 'image/jpeg';
  if (lower === 'image/x-png') return 'image/png';
  return lower;
};

// Set up storage
const storage = multer.diskStorage({
  destination: (req, file, cb) => {
    let folder = 'uploads/';
    if (file.fieldname === 'profileImage') {
      folder += 'profiles/';
    } else if (file.fieldname === 'resourceFile') {
      folder += 'resources/';
    } else if (file.fieldname === 'verificationDocuments' || file.fieldname === 'certificate') {
      folder += 'experts/';
    }
    
    // Ensure folder exists
    if (!fs.existsSync(folder)) {
      fs.mkdirSync(folder, { recursive: true });
    }
    
    cb(null, folder);
  },
  filename: (req, file, cb) => {
    const extMap = {
      'image/jpeg': '.jpg',
      'image/png': '.png',
      'image/webp': '.webp',
      'application/pdf': '.pdf'
    };
    const normalized = normalizeMimeType(file.mimetype);
    const origExt = path.extname(file.originalname || '').toLowerCase();
    const safeExt = extMap[normalized] || (['.jpg', '.jpeg', '.png', '.webp', '.pdf'].includes(origExt) ? origExt : '.bin');
    const uniqueSuffix = Date.now() + '-' + Math.round(Math.random() * 1E9);
    cb(null, file.fieldname + '-' + uniqueSuffix + safeExt);
  }
});

// File filter (supports standard images, PDFs, and mobile octet-stream uploads with valid extensions)
const fileFilter = (req, file, cb) => {
  const normalized = normalizeMimeType(file.mimetype);
  const allowedTypes = ['image/jpeg', 'image/png', 'image/webp', 'application/pdf'];
  const allowedExts = ['.jpg', '.jpeg', '.png', '.webp', '.pdf'];
  const ext = path.extname(file.originalname || '').toLowerCase();

  if (allowedTypes.includes(normalized)) {
    cb(null, true);
  } else if (normalized === 'application/octet-stream' && allowedExts.includes(ext)) {
    cb(null, true);
  } else {
    cb(new Error('Only JPEG, PNG, WEBP, and PDF files are allowed!'), false);
  }
};

const upload = multer({ 
  storage: storage,
  fileFilter: fileFilter,
  limits: { fileSize: 5 * 1024 * 1024 } // 5MB limit
});

const resourceStorage = multer.diskStorage({
  destination: (req, file, cb) => {
    const folder = 'uploads/resources/';
    if (!fs.existsSync(folder)) {
      fs.mkdirSync(folder, { recursive: true });
    }
    cb(null, folder);
  },
  filename: (req, file, cb) => {
    const origExt = path.extname(file.originalname || '').toLowerCase();
    const allowedExts = ['.pdf', '.doc', '.docx', '.png', '.jpg', '.jpeg', '.webp', '.txt', '.md', '.zip'];
    const safeExt = allowedExts.includes(origExt) ? origExt : '.bin';
    const uniqueSuffix = Date.now() + '-' + Math.round(Math.random() * 1E9);
    cb(null, `resource-${uniqueSuffix}${safeExt}`);
  }
});

const resourceFileFilter = (req, file, cb) => {
  const allowedExts = ['.pdf', '.doc', '.docx', '.png', '.jpg', '.jpeg', '.webp', '.txt', '.md', '.zip'];
  const ext = path.extname(file.originalname || '').toLowerCase();
  if (allowedExts.includes(ext)) {
    cb(null, true);
  } else {
    cb(new Error('Unsupported learning resource file type. Allowed: PDF, DOC/DOCX, PNG, JPG, WEBP, TXT, MD, ZIP.'), false);
  }
};

export const uploadResource = multer({
  storage: resourceStorage,
  fileFilter: resourceFileFilter,
  limits: { fileSize: 10 * 1024 * 1024 } // 10MB limit
});

const detectMimeFromMagicBytes = (buffer, bytesRead) => {
  const hex = buffer.subarray(0, bytesRead).toString('hex').toUpperCase();
  if (hex.startsWith('FFD8FF')) return 'image/jpeg';
  if (hex.startsWith('89504E470D0A1A0A')) return 'image/png';
  if (bytesRead >= 12 && hex.startsWith('52494646') && hex.slice(16, 24) === '57454250') return 'image/webp';
  if (hex.startsWith('255044462D')) return 'application/pdf';
  return null;
};

export const validateMagicBytes = (req, res, next) => {
  if (!req.file) return next();

  try {
    const buffer = Buffer.alloc(12);
    const fd = fs.openSync(req.file.path, 'r');
    const bytesRead = fs.readSync(fd, buffer, 0, 12, 0);
    fs.closeSync(fd);

    const detected = detectMimeFromMagicBytes(buffer, bytesRead);
    const declared = normalizeMimeType(req.file.mimetype);
    const isProfileAvatar = req.file.fieldname === 'profileImage';

    let valid = Boolean(detected);
    if (valid && isProfileAvatar && detected === 'application/pdf') {
      valid = false;
    }
    if (valid && declared !== 'application/octet-stream' && declared !== detected) {
      valid = false;
    }

    if (!valid) {
      fs.unlink(req.file.path, (err) => err && console.error('Failed to unlink invalid file:', err));
      return res.status(400).json({ success: false, message: 'Invalid file content (magic byte mismatch). Possible spoofed file.' });
    }

    req.file.detectedMimeType = detected;
    next();
  } catch (error) {
    if (req.file && fs.existsSync(req.file.path)) {
      fs.unlink(req.file.path, (err) => err && console.error('Failed to unlink invalid file:', err));
    }
    return res.status(500).json({ success: false, message: 'File validation failed.' });
  }
};

export default upload;
