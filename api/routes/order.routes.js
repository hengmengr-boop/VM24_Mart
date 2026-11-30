const router = require('express').Router();
const ctrl = require('../controllers/order.controller');
const { protect, restrictTo } = require('../middleware/auth');
const validate = require('../middleware/validate');
const v = require('../validators/order.validators');

router.use(protect);

// ---- Customer ----
router.post('/', restrictTo('customer'), v.createOrderRules, validate, ctrl.createOrder);
router.get('/my', ctrl.getMyOrders); // must be declared before /:id
router.patch('/:id/cancel', restrictTo('customer'), v.idParam, v.cancelRules, validate, ctrl.cancelMyOrder);

// ---- Admin ----
router.get('/', restrictTo('admin'), v.listRules, validate, ctrl.getAllOrders);
router.patch('/:id/status', restrictTo('admin'), v.idParam, v.updateStatusRules, validate, ctrl.updateOrderStatus);

// ---- Owner or admin (checked inside the controller) ----
router.get('/:id', v.idParam, validate, ctrl.getOrder);

module.exports = router;
