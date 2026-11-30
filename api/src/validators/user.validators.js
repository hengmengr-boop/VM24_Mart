const { body, param } = require('express-validator');

exports.productIdParam = [param('productId').isMongoId().withMessage('Invalid product id')];
exports.addressIdParam = [param('addressId').isMongoId().withMessage('Invalid address id')];
exports.userIdParam = [param('id').isMongoId().withMessage('Invalid user id')];

exports.profileRules = [
  body('name').optional().trim().notEmpty().isLength({ max: 80 }),
  body('phone').optional({ values: 'falsy' }).trim().isLength({ min: 6, max: 20 }),
];

const addressFields = (create) => {
  const req = (c) => (create ? c.trim().notEmpty() : c.optional().trim().notEmpty());
  return [
    req(body('fullName')), req(body('phone')), req(body('line1')),
    req(body('city')), req(body('postalCode')), req(body('country')),
    body('line2').optional({ values: 'falsy' }).trim(),
    body('state').optional({ values: 'falsy' }).trim(),
    body('isDefault').optional().isBoolean().toBoolean(),
  ];
};
exports.createAddressRules = addressFields(true);
exports.updateAddressRules = addressFields(false);

exports.statusRules = [body('isActive').isBoolean().withMessage('isActive must be true/false').toBoolean()];
