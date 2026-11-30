const router = require('express').Router();
const ctrl = require('../controllers/category.controller');
const { protect, restrictTo } = require('../middleware/auth');
const validate = require('../middleware/validate');
const v = require('../validators/category.validators');
const { uploadProductImages } = require('../middleware/upload');

// ---- Admin (declared first so /admin/all is not captured by /:idOrSlug) ----
router.get('/admin/all', protect, restrictTo('admin'), ctrl.getAllCategoriesAdmin);
router.post('/upload', protect, restrictTo('admin'), uploadProductImages, ctrl.uploadCategoryImage);

router.post('/', protect, restrictTo('admin'), v.createCategoryRules, validate, ctrl.createCategory);
router.patch('/:id', protect, restrictTo('admin'), v.idParam, v.updateCategoryRules, validate, ctrl.updateCategory);
router.delete('/:id', protect, restrictTo('admin'), v.idParam, validate, ctrl.deleteCategory);

// ---- Public ----
router.get('/', ctrl.getCategories);
router.get('/:idOrSlug', v.idOrSlugParam, validate, ctrl.getCategory);

module.exports = router;
