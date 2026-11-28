const { body, param } = require('express-validator');

exports.idOrSlugParam = [param('idOrSlug').trim().notEmpty()];
exports.idParam = [param('id').isMongoId().withMessage('Invalid category id')];

const shared = [
  body('description').optional().trim().isLength({ max: 500 }),
  body('parent').optional({ nullable: true }).isMongoId().withMessage('Invalid parent id'),
  body('sortOrder').optional().isInt({ min: 0 }).toInt(),
  body('isActive').optional().isBoolean().toBoolean(),
  body('image.url').optional().trim(),
];

exports.createCategoryRules = [
  body('name').trim().notEmpty().withMessage('Name is required').isLength({ max: 80 }),
  ...shared,
];

exports.updateCategoryRules = [
  body('name').optional().trim().notEmpty().isLength({ max: 80 }),
  ...shared,
];
