const router = require('express').Router();
const ctrl = require('../controllers/user.controller');
const { protect, restrictTo } = require('../middleware/auth');
const validate = require('../middleware/validate');
const v = require('../validators/user.validators');

router.use(protect);

// ---- Current user ----
router.patch('/me', v.profileRules, validate, ctrl.updateProfile);

router.get('/me/addresses', ctrl.getAddresses);
router.post('/me/addresses', v.createAddressRules, validate, ctrl.addAddress);
router.patch('/me/addresses/:addressId', v.addressIdParam, v.updateAddressRules, validate, ctrl.updateAddress);
router.delete('/me/addresses/:addressId', v.addressIdParam, validate, ctrl.deleteAddress);

router.get('/me/wishlist', ctrl.getWishlist);
router.put('/me/wishlist/:productId', v.productIdParam, validate, ctrl.addToWishlist);
router.delete('/me/wishlist/:productId', v.productIdParam, validate, ctrl.removeFromWishlist);

// ---- Admin ----
router.get('/', restrictTo('admin'), ctrl.getUsers);
router.patch('/:id/status', restrictTo('admin'), v.userIdParam, v.statusRules, validate, ctrl.setUserStatus);
router.patch('/:id/wallet', restrictTo('admin'), v.userIdParam, validate, ctrl.creditUserWallet);

module.exports = router;
