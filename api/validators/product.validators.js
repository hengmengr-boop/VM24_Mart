const { body, param, query } = require('express-validator');

exports.idParam = [param('id').isMongoId().withMessage('Invalid product id')];
exports.imageParams = [
  param('id').isMongoId().withMessage('Invalid product id'),
  param('imageId').isMongoId().withMessage('Invalid image id'),
];

exports.listRules = [
  query('category').optional().isMongoId().withMessage('Invalid category id'),
  query('minPrice').optional().isFloat({ min: 0 }),
  query('maxPrice').optional().isFloat({ min: 0 }),
  query('rating').optional().isFloat({ min: 0, max: 5 }),
  query('featured').optional().isBoolean(),
  query('inStock').optional().isBoolean(),
  query('sort').optional().isIn(['newest', 'price_asc', 'price_desc', 'rating', 'name']),
];

const productRules = (create) => {
  const required = (chain) => (create ? chain : chain.optional());
  return [
    required(body('name').trim().notEmpty().withMessage('Name is required')).isLength({ max: 160 }),
    required(body('description').trim().notEmpty().withMessage('Description is required')),
    required(body('price').isFloat({ min: 0 }).withMessage('Price must be a number >= 0')).toFloat(),
    required(body('category').isMongoId().withMessage('Valid category is required')),
    body('discountPrice').optional({ nullable: true }).isFloat({ min: 0 }).toFloat(),
    body('subCategory').optional({ values: 'falsy' }).isMongoId().withMessage('Invalid subCategory'),
    body('brand').optional().trim().isLength({ max: 80 }),
    body('stock').optional().isInt({ min: 0 }).toInt(),
    body('lowStockThreshold').optional().isInt({ min: 0 }).toInt(),
    body('isFeatured').optional().isBoolean().toBoolean(),
    body('isActive').optional().isBoolean().toBoolean(),
    body('variants').optional().isArray({ max: 50 }),
    body('variants.*.stock').optional().isInt({ min: 0 }).toInt(),
    body('variants.*.price').optional({ nullable: true, values: 'falsy' }).isFloat({ min: 0 }).toFloat(),
  ];
};

exports.createProductRules = productRules(true);
exports.updateProductRules = productRules(false);
