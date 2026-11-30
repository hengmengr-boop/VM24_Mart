const mongoose = require('mongoose');

const stockMovementSchema = new mongoose.Schema(
  {
    product: { type: mongoose.Schema.Types.ObjectId, ref: 'Product', required: true, index: true },
    type: {
      type: String,
      enum: ['stock_in', 'stock_out', 'adjustment', 'return'],
      required: true,
      index: true,
    },
    quantity: { type: Number, required: true }, // positive or negative
    reason: { type: String, trim: true },
    staff: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, index: true },
    supplier: { type: String, trim: true },
    unitCost: { type: Number, min: 0 },
    orderId: { type: mongoose.Schema.Types.ObjectId, ref: 'Order', index: true },
  },
  { timestamps: true }
);

stockMovementSchema.index({ createdAt: -1 });

module.exports = mongoose.model('StockMovement', stockMovementSchema);
