const crypto = require('crypto');
const mongoose = require('mongoose');
const Payment = require('../models/Payment');
const abaPaywayService = require('../services/abaPaywayService');

let Order;
try {
  Order = require('../models/Order');
} catch {
  Order = mongoose.models.Order || null;
}

function generateUniqueTransactionId() {
  const randomPart = crypto.randomBytes(3).toString('hex').toUpperCase();
  const timePart = Date.now().toString().slice(-8);
  return `ABA${timePart}${randomPart}`.slice(0, 20);
}

function resolveAuthenticatedUserId(req) {
  return (
    req.user?._id?.toString() ||
    req.user?.id?.toString() ||
    req.userId?.toString() ||
    null
  );
}

async function applyPaymentAndOrderStatus(payment, nextStatus, providerMetadata = null) {
  const allowedNext = ['PENDING', 'PAID', 'FAILED', 'EXPIRED', 'CANCELLED'];
  if (!allowedNext.includes(nextStatus)) {
    return payment;
  }

  if (payment.status === 'PAID' && nextStatus !== 'PAID') {
    return payment;
  }

  payment.status = nextStatus;
  payment.lastCheckedAt = new Date();
  if (providerMetadata) {
    payment.providerMetadata = providerMetadata;
  }
  if (nextStatus === 'PAID' && !payment.paidAt) {
    payment.paidAt = new Date();
  }

  await payment.save();

  if (Order && payment.orderId) {
    const orderUpdate = {};
    if (nextStatus === 'PAID') {
      orderUpdate.paymentStatus = 'PAID';
      orderUpdate.paidAt = payment.paidAt || new Date();
    } else if (nextStatus === 'FAILED' || nextStatus === 'EXPIRED' || nextStatus === 'CANCELLED') {
      orderUpdate.paymentStatus = nextStatus;
    }

    if (Object.keys(orderUpdate).length > 0) {
      await Order.findByIdAndUpdate(payment.orderId, { $set: orderUpdate }).catch((err) => {
        console.error('Failed to update Order status:', err.message);
      });
    }
  }

  return payment;
}

exports.createAbaQrPayment = async (req, res) => {
  try {
    const userId = resolveAuthenticatedUserId(req);
    if (!userId) {
      return res.status(401).json({ success: false, message: 'Unauthorized user.' });
    }

    const { orderId, currency } = req.body || {};
    if (!orderId || !mongoose.Types.ObjectId.isValid(orderId)) {
      return res.status(400).json({ success: false, message: 'Valid orderId is required.' });
    }

    if (!Order) {
      return res.status(500).json({
        success: false,
        message: 'Order model not found. Verify ../models/Order path in paymentController.js.',
      });
    }

    const order = await Order.findById(orderId);
    if (!order) {
      return res.status(404).json({ success: false, message: 'Order not found.' });
    }

    const orderOwnerId = (
      order.userId ||
      order.user ||
      order.customerId ||
      ''
    ).toString();

    if (!orderOwnerId || orderOwnerId !== userId) {
      return res.status(403).json({
        success: false,
        message: 'You are not authorized to pay for this order.',
      });
    }

    const existingPaid = await Payment.findOne({
      orderId: order._id,
      status: 'PAID',
    });
    if (existingPaid) {
      return res.status(409).json({
        success: false,
        message: 'This order has already been paid.',
        transactionId: existingPaid.transactionId,
      });
    }

    const existingPending = await Payment.findOne({
      orderId: order._id,
      status: 'PENDING',
      expiresAt: { $gt: new Date() },
    }).sort({ createdAt: -1 });

    if (existingPending && (existingPending.qrString || existingPending.qrImage)) {
      return res.status(200).json({
        success: true,
        reused: true,
        payment: {
          transactionId: existingPending.transactionId,
          orderId: existingPending.orderId,
          orderNumber: order.orderNumber || order._id.toString(),
          amount: existingPending.amount,
          currency: existingPending.currency,
          status: existingPending.status,
          qrString: existingPending.qrString,
          qrImage: existingPending.qrImage,
          deeplink: existingPending.deeplink,
          expiresAt: existingPending.expiresAt,
        },
      });
    }

    const trustedAmount = Number(
      order.totalAmount ?? order.totalPrice ?? order.grandTotal ?? order.amount
    );
    if (!Number.isFinite(trustedAmount) || trustedAmount <= 0) {
      return res.status(400).json({
        success: false,
        message: 'Order total amount is invalid on the server.',
      });
    }

    const trustedCurrency = String(
      currency || order.currency || 'USD'
    ).toUpperCase();

    const transactionId = generateUniqueTransactionId();

    const qrResult = await abaPaywayService.generateQrPayment({
      tranId: transactionId,
      amount: trustedAmount,
      currency: trustedCurrency,
      paymentOption: 'abapay_khqr',
      items: Array.isArray(order.items) ? order.items : [],
      customer: {
        firstName: req.user?.firstName || req.user?.name || '',
        email: req.user?.email || '',
        phone: req.user?.phone || '',
      },
    });

    const payment = await Payment.create({
      userId,
      orderId: order._id,
      transactionId,
      provider: 'ABA_PAYWAY',
      paymentMethod: 'KHQR',
      amount: qrResult.amount,
      currency: qrResult.currency,
      status: 'PENDING',
      qrString: qrResult.qrString,
      qrImage: qrResult.qrImage,
      deeplink: qrResult.deeplink,
      expiresAt: qrResult.expiresAt,
      providerMetadata: qrResult.rawResponse,
    });

    return res.status(201).json({
      success: true,
      payment: {
        transactionId: payment.transactionId,
        orderId: payment.orderId,
        orderNumber: order.orderNumber || order._id.toString(),
        amount: payment.amount,
        currency: payment.currency,
        status: payment.status,
        qrString: payment.qrString,
        qrImage: payment.qrImage,
        deeplink: payment.deeplink,
        expiresAt: payment.expiresAt,
      },
    });
  } catch (err) {
    console.error('createAbaQrPayment error:', err.message);
    return res.status(err.statusCode || 500).json({
      success: false,
      message: err.message || 'Unable to create ABA KHQR payment.',
    });
  }
};

exports.handleAbaCallback = async (req, res) => {
  try {
    const body = req.body || {};
    const transactionId = String(
      body.tran_id || body.transactionId || body.data?.tran_id || ''
    ).trim();

    if (!transactionId) {
      return res.status(400).json({
        success: false,
        message: 'Missing transactionId (tran_id) in callback payload.',
      });
    }

    const signatureValid = abaPaywayService.verifyCallbackSignature(req);
    if (!signatureValid) {
      return res.status(401).json({
        success: false,
        message: 'Invalid ABA callback signature.',
      });
    }

    const payment = await Payment.findOne({ transactionId });
    if (!payment) {
      return res.status(404).json({
        success: false,
        message: 'Transaction not found.',
      });
    }

    payment.lastCallbackPayload = body;

    if (payment.status === 'PAID') {
      await payment.save();
      return res.status(200).json({
        success: true,
        idempotent: true,
        status: payment.status,
        transactionId: payment.transactionId,
      });
    }

    const verification = await abaPaywayService.checkTransaction(transactionId);

    if (verification.providerAmount !== null && verification.providerAmount !== undefined) {
      const providerAmt = Number(verification.providerAmount);
      if (Number.isFinite(providerAmt) && Math.abs(providerAmt - Number(payment.amount)) > 0.01) {
        await applyPaymentAndOrderStatus(payment, 'FAILED', verification.rawResponse);
        return res.status(400).json({
          success: false,
          message: 'Payment amount mismatch during verification.',
        });
      }
    }

    await applyPaymentAndOrderStatus(
      payment,
      verification.status,
      verification.rawResponse
    );

    return res.status(200).json({
      success: true,
      transactionId: payment.transactionId,
      status: payment.status,
    });
  } catch (err) {
    console.error('handleAbaCallback error:', err.message);
    return res.status(500).json({
      success: false,
      message: 'Error processing ABA callback.',
    });
  }
};

exports.getPaymentStatus = async (req, res) => {
  try {
    const userId = resolveAuthenticatedUserId(req);
    if (!userId) {
      return res.status(401).json({ success: false, message: 'Unauthorized user.' });
    }

    const transactionId = String(req.params.transactionId || '').trim();
    if (!transactionId || !/^[A-Za-z0-9_-]{4,64}$/.test(transactionId)) {
      return res.status(400).json({
        success: false,
        message: 'Invalid transaction ID format.',
      });
    }

    const payment = await Payment.findOne({ transactionId });
    if (!payment) {
      return res.status(404).json({
        success: false,
        message: 'Payment transaction not found.',
      });
    }

    if (payment.userId.toString() !== userId) {
      return res.status(403).json({
        success: false,
        message: 'Access denied: you do not own this payment.',
      });
    }

    let orderNumber = payment.orderId.toString();
    if (Order) {
      const order = await Order.findById(payment.orderId).lean().catch(() => null);
      if (order?.orderNumber) {
        orderNumber = order.orderNumber;
      }
    }

    if (payment.status === 'PENDING') {
      if (payment.expiresAt && new Date() > new Date(payment.expiresAt)) {
        await applyPaymentAndOrderStatus(payment, 'EXPIRED');
      } else {
        try {
          const verification = await abaPaywayService.checkTransaction(transactionId);
          await applyPaymentAndOrderStatus(
            payment,
            verification.status,
            verification.rawResponse
          );
        } catch (checkErr) {
          console.warn('Check transaction fallback:', checkErr.message);
        }
      }
    }

    return res.status(200).json({
      success: true,
      payment: {
        transactionId: payment.transactionId,
        orderId: payment.orderId,
        orderNumber,
        amount: payment.amount,
        currency: payment.currency,
        status: payment.status,
        qrString: payment.qrString,
        qrImage: payment.qrImage,
        deeplink: payment.deeplink,
        expiresAt: payment.expiresAt,
        paidAt: payment.paidAt,
      },
    });
  } catch (err) {
    console.error('getPaymentStatus error:', err.message);
    return res.status(500).json({
      success: false,
      message: 'Failed to retrieve payment status.',
    });
  }
};

exports.cancelPayment = async (req, res) => {
  try {
    const userId = resolveAuthenticatedUserId(req);
    if (!userId) {
      return res.status(401).json({ success: false, message: 'Unauthorized user.' });
    }

    const transactionId = String(req.params.transactionId || '').trim();
    const payment = await Payment.findOne({ transactionId });

    if (!payment) {
      return res.status(404).json({ success: false, message: 'Payment not found.' });
    }

    if (payment.userId.toString() !== userId) {
      return res.status(403).json({ success: false, message: 'Forbidden.' });
    }

    if (payment.status === 'PAID') {
      return res.status(400).json({
        success: false,
        message: 'Paid transactions cannot be cancelled.',
      });
    }

    await applyPaymentAndOrderStatus(payment, 'CANCELLED');

    return res.status(200).json({
      success: true,
      payment: {
        transactionId: payment.transactionId,
        status: payment.status,
      },
    });
  } catch (err) {
    console.error('cancelPayment error:', err.message);
    return res.status(500).json({ success: false, message: 'Failed to cancel payment.' });
  }
};
