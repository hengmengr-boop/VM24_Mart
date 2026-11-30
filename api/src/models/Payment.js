const mongoose = require('mongoose');

const PAYMENT_STATUSES = ['PENDING', 'PAID', 'FAILED', 'EXPIRED', 'CANCELLED'];

const paymentSchema = new mongoose.Schema(
  {
    userId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
      index: true,
    },
    orderId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Order',
      required: true,
      index: true,
    },
    transactionId: {
      type: String,
      required: true,
      unique: true,
      index: true,
      trim: true,
      maxlength: 64,
    },
    provider: {
      type: String,
      required: true,
      default: 'ABA_PAYWAY',
      trim: true,
    },
    paymentMethod: {
      type: String,
      required: true,
      default: 'KHQR',
      trim: true,
    },
    amount: {
      type: Number,
      required: true,
      min: 0.01,
    },
    currency: {
      type: String,
      required: true,
      enum: ['USD', 'KHR'],
      default: 'USD',
    },
    status: {
      type: String,
      required: true,
      enum: PAYMENT_STATUSES,
      default: 'PENDING',
      index: true,
    },
    qrString: {
      type: String,
      default: '',
    },
    qrImage: {
      type: String,
      default: '',
    },
    deeplink: {
      type: String,
      default: '',
    },
    expiresAt: {
      type: Date,
      default: null,
    },
    paidAt: {
      type: Date,
      default: null,
    },
    lastCallbackPayload: {
      type: mongoose.Schema.Types.Mixed,
      default: null,
    },
    lastCheckedAt: {
      type: Date,
      default: null,
    },
    providerMetadata: {
      type: mongoose.Schema.Types.Mixed,
      default: null,
    },
  },
  {
    timestamps: true,
  }
);

paymentSchema.index({ orderId: 1, status: 1 });
paymentSchema.index({ userId: 1, createdAt: -1 });

module.exports = mongoose.model('Payment', paymentSchema);
module.exports.PAYMENT_STATUSES = PAYMENT_STATUSES;
