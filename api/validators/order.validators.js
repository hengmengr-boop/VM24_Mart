const { body, param, query } = require('express-validator');
const Order = require('../models/Order');

const noSavedAddress = (_v, { req }) => !req.body.addressId;

exports.idParam = [param('id').isMongoId().withMessage('Invalid order id')];

exports.createOrderRules = [
  body('paymentMethod').isIn(['stripe', 'razorpay', 'cod', 'khqr', 'card', 'bank']).withMessage('Invalid paymentMethod'),
  body('addressId').optional(),
  // Full address is required only when no saved addressId is sent
  body('shippingAddress.fullName').if(noSavedAddress).optional().trim().notEmpty(),
  body('shippingAddress.phone').if(noSavedAddress).optional().trim().notEmpty(),
  body('shippingAddress.line1').if(noSavedAddress).optional().trim().notEmpty(),
  body('shippingAddress.city').if(noSavedAddress).optional().trim().notEmpty(),
  body('shippingAddress.postalCode').if(noSavedAddress).optional().trim().notEmpty(),
  body('shippingAddress.country').if(noSavedAddress).optional().trim().notEmpty(),
];

exports.updateStatusRules = [
  body('status').isIn(Order.STATUSES).withMessage(`status must be one of: ${Order.STATUSES.join(', ')}`),
  body('note').optional().trim().isLength({ max: 300 }),
  body('trackingNumber').optional().trim().isLength({ max: 100 }),
];

exports.cancelRules = [body('reason').optional().trim().isLength({ max: 300 })];

exports.listRules = [
  query('status').optional().isIn(Order.STATUSES),
  query('paymentMethod').optional().isIn(['stripe', 'razorpay', 'cod', 'khqr', 'card', 'bank']),
  query('isPaid').optional().isBoolean(),
  query('from').optional().isISO8601(),
  query('to').optional().isISO8601(),
];
