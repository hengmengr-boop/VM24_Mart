const router = require('express').Router();
const ctrl = require('../controllers/cart.controller');
const { protect, restrictTo } = require('../middleware/auth');
const validate = require('../middleware/validate');
const v = require('../validators/cart.validators');

router.use(protect, restrictTo('customer')); // carts are for shoppers

router.route('/').get(ctrl.getCart).delete(ctrl.clearCart);
router.post('/items', v.addItemRules, validate, ctrl.addItem);
router.patch('/items/:itemId', v.updateItemRules, validate, ctrl.updateItem);
router.delete('/items/:itemId', v.itemIdParam, validate, ctrl.removeItem);

module.exports = router;
