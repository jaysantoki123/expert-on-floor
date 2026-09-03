import axios from 'axios';
import crypto from 'crypto';
import fs from 'fs';
import path from 'path';

/**
 * Generates a Cloudinary SHA-1 upload signature over sorted non-empty parameters.
 */
export function buildCloudinarySignature(params, apiSecret) {
  const toSign = Object.keys(params)
    .filter((key) => params[key] !== undefined && params[key] !== null && params[key] !== '')
    .sort()
    .map((key) => `${key}=${params[key]}`)
    .join('&');

  return crypto
    .createHash('sha1')
    .update(`${toSign}${apiSecret}`)
    .digest('hex');
}

/**
 * Reads Cloudinary configuration from environment variables.
 * Supports CLOUDINARY_NAME / CLOUDINARY_CLOUD_NAME + API key/secret, or CLOUDINARY_URL.
 */
export function getCloudinaryConfig() {
  let cloudName = (process.env.CLOUDINARY_NAME || process.env.CLOUDINARY_CLOUD_NAME || '').trim();
  let apiKey = (process.env.CLOUDINARY_API_KEY || '').trim();
  let apiSecret = (process.env.CLOUDINARY_API_SECRET || '').trim();

  const cloudinaryUrl = (process.env.CLOUDINARY_URL || '').trim();
  if ((!cloudName || !apiKey || !apiSecret) && cloudinaryUrl.startsWith('cloudinary://')) {
    const parsed = new URL(cloudinaryUrl);
    cloudName = cloudName || parsed.hostname;
    apiKey = apiKey || decodeURIComponent(parsed.username);
    apiSecret = apiSecret || decodeURIComponent(parsed.password);
  }

  if (!cloudName || !apiKey || !apiSecret) {
    throw new Error(
      'Cloudinary credentials missing. Ensure CLOUDINARY_NAME (or CLOUDINARY_CLOUD_NAME), CLOUDINARY_API_KEY, and CLOUDINARY_API_SECRET (or CLOUDINARY_URL) are set in .env.'
    );
  }

  return { cloudName, apiKey, apiSecret };
}

/**
 * Uploads a local file (image, PDF, document, or auto-detected asset) to Cloudinary via signed HTTPS upload API.
 */
export async function uploadAssetToCloudinary(
  filePath,
  {
    folder = 'expert_on_floor/resources',
    publicId,
    mimeType = 'application/octet-stream',
    resourceType = 'auto',
  } = {}
) {
  const { cloudName, apiKey, apiSecret } = getCloudinaryConfig();
  const timestamp = Math.floor(Date.now() / 1000);

  const signedParams = {
    folder,
    timestamp,
  };
  if (publicId) {
    signedParams.public_id = publicId;
  }

  const signature = buildCloudinarySignature(signedParams, apiSecret);
  const fileBuffer = await fs.promises.readFile(filePath);
  const filename = path.basename(filePath);

  const formData = new FormData();
  formData.append('file', new Blob([fileBuffer], { type: mimeType }), filename);
  formData.append('api_key', apiKey);
  formData.append('timestamp', String(timestamp));
  formData.append('folder', folder);
  if (publicId) {
    formData.append('public_id', publicId);
  }
  formData.append('signature', signature);

  const endpoint = `https://api.cloudinary.com/v1_1/${encodeURIComponent(cloudName)}/${encodeURIComponent(resourceType)}/upload`;

  try {
    const response = await axios.post(endpoint, formData, {
      timeout: 45000,
      maxBodyLength: Infinity,
      maxContentLength: Infinity,
    });

    const data = response.data || {};
    if (!data.secure_url) {
      throw new Error('Cloudinary upload did not return a secure_url.');
    }

    return {
      secureUrl: data.secure_url,
      publicId: data.public_id,
      width: data.width,
      height: data.height,
      format: data.format,
      bytes: data.bytes ?? fileBuffer.length,
      resourceType: data.resource_type || resourceType,
    };
  } catch (error) {
    const cloudMsg = error?.response?.data?.error?.message;
    throw new Error(cloudMsg ? `Cloudinary upload failed: ${cloudMsg}` : `Cloudinary upload failed: ${error.message}`);
  }
}

/**
 * Uploads a local image file to Cloudinary via signed HTTPS upload API.
 */
export async function uploadImageToCloudinary(
  filePath,
  {
    folder = 'expert_on_floor/avatars',
    publicId,
    mimeType = 'image/jpeg',
  } = {}
) {
  return uploadAssetToCloudinary(filePath, {
    folder,
    publicId,
    mimeType,
    resourceType: 'image',
  });
}

/**
 * Deletes an uploaded asset from Cloudinary by publicId (best-effort helper).
 */
export async function deleteCloudinaryAsset(publicId, resourceType = 'image') {
  if (!publicId) return null;
  const { cloudName, apiKey, apiSecret } = getCloudinaryConfig();
  const timestamp = Math.floor(Date.now() / 1000);
  const signature = buildCloudinarySignature({ public_id: publicId, timestamp }, apiSecret);

  const formData = new FormData();
  formData.append('public_id', publicId);
  formData.append('api_key', apiKey);
  formData.append('timestamp', String(timestamp));
  formData.append('signature', signature);

  const endpoint = `https://api.cloudinary.com/v1_1/${encodeURIComponent(cloudName)}/${encodeURIComponent(resourceType)}/destroy`;
  const response = await axios.post(endpoint, formData, { timeout: 15000 });
  return response.data;
}

/**
 * Deletes an uploaded image from Cloudinary by publicId (best-effort helper).
 */
export async function deleteCloudinaryImage(publicId) {
  return deleteCloudinaryAsset(publicId, 'image');
}
