const router = require('express').Router();
const ctrl = require('../controllers/auth.controller');
const { protect } = require('../middleware/auth');
const validate = require('../middleware/validate');
const { signupRules, loginRules, changePasswordRules } = require('../validators/auth.validators');

router.post('/signup', signupRules, validate, ctrl.signup);
router.post('/login', loginRules, validate, ctrl.login);
router.post('/admin/login', loginRules, validate, ctrl.adminLogin);

// Real-Time OTP delivery & verification endpoints
router.post('/send-otp', ctrl.sendOtp);
router.post('/verify-otp', ctrl.verifyOtp);

router.get('/me', protect, ctrl.getMe);
router.patch('/change-password', protect, changePasswordRules, validate, ctrl.changePassword);

module.exports = router;
