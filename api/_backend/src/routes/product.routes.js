const router = require('express').Router();
const ctrl = require('../controllers/product.controller');
const { protect, restrictTo } = require('../middleware/auth');
const validate = require('../middleware/validate');
const { uploadProductImages } = require('../middleware/upload');
const v = require('../validators/product.validators');

const admin = [protect, restrictTo('admin')];

// Admin (declared before /:idOrSlug)
router.get('/admin/all', ...admin, v.listRules, validate, ctrl.getAllProductsAdmin);
router.post('/', ...admin, v.createProductRules, validate, ctrl.createProduct);
router.patch('/:id', ...admin, v.idParam, v.updateProductRules, validate, ctrl.updateProduct);
router.delete('/:id', ...admin, v.idParam, validate, ctrl.deleteProduct);
router.post('/:id/images', ...admin, v.idParam, validate, uploadProductImages, ctrl.uploadImages);
router.delete('/:id/images/:imageId', ...admin, v.imageParams, validate, ctrl.deleteImage);

// Public & Reviews
router.get('/:id/reviews', ctrl.getReviews);
router.post('/:id/reviews', protect, ctrl.addReview);

router.get('/', v.listRules, validate, ctrl.getProducts);
router.get('/:idOrSlug', ctrl.getProduct);

module.exports = router;
