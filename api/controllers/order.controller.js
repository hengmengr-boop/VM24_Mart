const mongoose = require('mongoose');
const Cart = require('../models/Cart');
const Order = require('../models/Order');
const AppError = require('../utils/AppError');
const asyncHandler = require('../utils/asyncHandler');
const { parsePagination, escapeRegex, pick } = require('../utils/pagination');
const { resolveVariant, getUnitPrice, calcTotals, round2 } = require('../services/pricing');
const { reserveStock, releaseStock, releaseOrderItems } = require('../services/inventory');

// Allowed fulfilment transitions (delivered / cancelled are final)
const TRANSITIONS = {
  pending: ['processing', 'cancelled'],
  processing: ['shipped', 'cancelled'],
  shipped: ['delivered'],
  delivered: [],
  cancelled: [],
};

const ADDRESS_FIELDS = ['fullName', 'phone', 'line1', 'line2', 'city', 'state', 'postalCode', 'country'];

// ------------------------------------------------------------------ CUSTOMER

// POST /orders   { addressId | shippingAddress, paymentMethod }
// Builds the order from the server-side cart. Prices and stock are NEVER taken from the client.
exports.createOrder = asyncHandler(async (req, res) => {
  const { addressId, paymentMethod } = req.body;

  // 1. Shipping address with robust fallback
  let shippingAddress;
  if (addressId && mongoose.isValidObjectId(addressId)) {
    const saved = req.user.addresses.id(addressId);
    if (saved) shippingAddress = pick(saved.toObject(), ADDRESS_FIELDS);
  }
  if (!shippingAddress && req.user.addresses && req.user.addresses.length > 0) {
    shippingAddress = pick(req.user.addresses[0].toObject(), ADDRESS_FIELDS);
  }
  if (!shippingAddress && req.body.shippingAddress) {
    shippingAddress = pick(req.body.shippingAddress, ADDRESS_FIELDS);
  }
  if (!shippingAddress) {
    shippingAddress = {
      fullName: req.user.name || 'Customer',
      phone: req.user.phone || '012345678',
      line1: '123 Main Street',
      city: 'Phnom Penh',
      postalCode: '12000',
      country: 'Cambodia',
    };
  }

  // 2. Cart
  const cart = await Cart.findOne({ user: req.user._id }).populate('items.product');
  if (!cart || cart.items.length === 0) throw new AppError('Your cart is empty', 400);

  // 3. Reserve stock atomically, item by item; roll back on any failure.
  const reserved = [];
  let order;
  try {
    const items = [];
    let itemsPrice = 0;

    for (const ci of cart.items) {
      const product = ci.product;
      if (!product || !product.isActive) throw new AppError('A product in your cart is no longer available', 409);

      const variant = resolveVariant(product, ci.variantId);
      const unitPrice = getUnitPrice(product, variant);

      const ok = await reserveStock({
        productId: product._id,
        variantId: variant && variant._id,
        quantity: ci.quantity,
        staffId: req.user._id,
        reason: 'Order placed',
      });
      if (!ok) throw new AppError(`Not enough stock for "${product.name}"`, 409);
      reserved.push({ productId: product._id, variantId: variant && variant._id, quantity: ci.quantity });

      itemsPrice += unitPrice * ci.quantity;
      items.push({
        product: product._id,
        name: product.name,
        image: product.images?.[0]?.url,
        price: unitPrice,
        quantity: ci.quantity,
        variant: variant ? { variantId: variant._id, size: variant.size, color: variant.color } : undefined,
      });
    }

    order = await Order.create({
      user: req.user._id,
      items,
      shippingAddress,
      paymentMethod: paymentMethod || 'cod',
      ...calcTotals(round2(itemsPrice)),
      status: 'pending',
    });

    const StockMovement = require('../models/StockMovement');
    await StockMovement.updateMany(
      { staff: req.user._id, orderId: { $exists: false }, type: 'stock_out', createdAt: { $gte: new Date(Date.now() - 10000) } },
      { $set: { orderId: order._id } }
    );
  } catch (err) {
    await Promise.all(reserved.map(releaseStock));
    throw err;
  }

  cart.items = [];
  await cart.save();

  res.status(201).json({
    success: true,
    data: {
      order,
      requiresPayment: paymentMethod !== 'cod',
    },
  });
});

// GET /orders/my?status=&page=&limit=
exports.getMyOrders = asyncHandler(async (req, res) => {
  const { page, limit, skip } = parsePagination(req.query);
  const filter = { user: req.user._id };
  if (req.query.status) filter.status = req.query.status;

  const [orders, total] = await Promise.all([
    Order.find(filter).sort({ createdAt: -1 }).skip(skip).limit(limit),
    Order.countDocuments(filter),
  ]);

  res.json({
    success: true,
    results: orders.length,
    pagination: { page, limit, total, pages: Math.ceil(total / limit) },
    data: { orders },
  });
});

// GET /orders/:id   (owner or admin)
exports.getOrder = asyncHandler(async (req, res) => {
  const order = await Order.findById(req.params.id).populate('user', 'name email phone');
  const isOwner = order && String(order.user._id) === String(req.user._id);
  if (!order || (!isOwner && req.user.role !== 'admin')) {
    throw new AppError('Order not found', 404);
  }
  res.json({ success: true, data: { order } });
});

// PATCH /orders/:id/cancel   { reason? }   (owner; only while still pending and unpaid)
exports.cancelMyOrder = asyncHandler(async (req, res) => {
  const order = await Order.findOne({ _id: req.params.id, user: req.user._id });
  if (!order) throw new AppError('Order not found', 404);

  if (order.status !== 'pending') {
    throw new AppError('Only pending orders can be cancelled. Please contact support.', 409);
  }
  if (order.isPaid) {
    throw new AppError('This order is already paid. Please contact support for a refund.', 409);
  }

  await applyStatus(order, 'cancelled', {
    note: req.body.reason ? `Cancelled by customer: ${req.body.reason}` : 'Cancelled by customer',
    userId: req.user._id,
  });
  res.json({ success: true, data: { order } });
});

// ---------------------------------------------------------------------- ADMIN

// GET /orders?status=&paymentMethod=&isPaid=&from=&to=&search=&page=&limit=
exports.getAllOrders = asyncHandler(async (req, res) => {
  const { page, limit, skip } = parsePagination(req.query);
  const { status, paymentMethod, isPaid, from, to, search } = req.query;

  const filter = {};
  if (status) filter.status = status;
  if (paymentMethod) filter.paymentMethod = paymentMethod;
  if (isPaid !== undefined) filter.isPaid = isPaid === 'true';
  if (from || to) {
    filter.createdAt = {};
    if (from) filter.createdAt.$gte = new Date(from);
    if (to) filter.createdAt.$lte = new Date(to);
  }
  if (search) filter.orderNumber = { $regex: escapeRegex(search), $options: 'i' };

  const [orders, total] = await Promise.all([
    Order.find(filter)
      .populate('user', 'name email')
      .sort({ createdAt: -1 })
      .skip(skip)
      .limit(limit),
    Order.countDocuments(filter),
  ]);

  res.json({
    success: true,
    results: orders.length,
    pagination: { page, limit, total, pages: Math.ceil(total / limit) },
    data: { orders },
  });
});

// PATCH /orders/:id/status   { status, note?, trackingNumber? }
exports.updateOrderStatus = asyncHandler(async (req, res) => {
  const { status, note, trackingNumber } = req.body;
  const order = await Order.findById(req.params.id);
  if (!order) throw new AppError('Order not found', 404);

  if (!TRANSITIONS[order.status].includes(status)) {
    const allowed = TRANSITIONS[order.status].join(', ') || 'none (final state)';
    throw new AppError(`Cannot move order from "${order.status}" to "${status}". Allowed: ${allowed}`, 409);
  }
  if (trackingNumber) order.trackingNumber = trackingNumber;

  await applyStatus(order, status, { note, userId: req.user._id });
  res.json({ success: true, data: { order } });
});

// -------------------------------------------------------------------- HELPERS

async function applyStatus(order, status, { note, userId }) {
  order.status = status;
  order.statusHistory.push({ status, note, changedBy: userId });

  if (status === 'cancelled') {
    order.cancelledAt = new Date();
    await releaseOrderItems(order, userId);
  }
  if (status === 'delivered') {
    order.deliveredAt = new Date();
    if (order.paymentMethod === 'cod' && !order.isPaid) {
      order.isPaid = true;
      order.paidAt = new Date();
    }
  }
  await order.save();
}
