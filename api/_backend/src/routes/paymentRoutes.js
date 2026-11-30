const express = require('express');
const router = express.Router();
const paymentController = require('../controllers/paymentController');
const { protect } = require('../middleware/auth');

router.post('/aba/callback', paymentController.handleAbaCallback);
router.post('/aba/create-qr', protect, paymentController.createAbaQrPayment);
router.get('/:transactionId/status', protect, paymentController.getPaymentStatus);
router.post('/:transactionId/cancel', protect, paymentController.cancelPayment);

module.exports = router;
