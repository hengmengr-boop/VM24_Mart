const router = require('express').Router();
const ctrl = require('../controllers/admin.controller');
const { protect, restrictTo } = require('../middleware/auth');

router.use(protect, restrictTo('admin'));
router.get('/stock-movements', ctrl.getStockMovements);
router.get('/stats', ctrl.getStats);
router.get('/reports', ctrl.getReports);
router.post('/clear-cache', ctrl.clearCache);
router.post('/2fa/setup', ctrl.setup2FA);
router.post('/2fa/verify', ctrl.verify2FA);

module.exports = router;
