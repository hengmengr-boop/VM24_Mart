const { body, param } = require('express-validator');

exports.addItemRules = [
  body('productId').isMongoId().withMessage('Invalid productId'),
  body('variantId').optional({ nullable: true }).isMongoId().withMessage('Invalid variantId'),
  body('quantity').optional().isInt({ min: 1, max: 99 }).toInt(),
];

exports.updateItemRules = [
  param('itemId').isMongoId(),
  body('quantity').isInt({ min: 1, max: 99 }).withMessage('quantity must be 1-99').toInt(),
];

exports.itemIdParam = [param('itemId').isMongoId()];
