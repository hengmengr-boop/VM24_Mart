const Product = require('../models/Product');
const StockMovement = require('../models/StockMovement');

// Atomic: only decrements when enough stock remains, so two buyers can never oversell.
exports.reserveStock = async ({ productId, variantId, quantity, staffId, orderId, reason }) => {
  const filter = variantId
    ? { _id: productId, isActive: true, variants: { $elemMatch: { _id: variantId, stock: { $gte: quantity } } } }
    : { _id: productId, isActive: true, stock: { $gte: quantity } };
  const update = variantId
    ? { $inc: { 'variants.$.stock': -quantity } }
    : { $inc: { stock: -quantity } };
  const res = await Product.updateOne(filter, update);
  if (res.modifiedCount === 1 && staffId) {
    await StockMovement.create({
      product: productId,
      type: 'stock_out',
      quantity: -quantity,
      reason: reason || (orderId ? `Order placed` : `Stock reserved`),
      staff: staffId,
      orderId,
    }).catch(() => {});
  }
  return res.modifiedCount === 1;
};

exports.releaseStock = async ({ productId, variantId, quantity, staffId, orderId, reason, type = 'return' }) => {
  if (variantId) {
    await Product.updateOne(
      { _id: productId, 'variants._id': variantId },
      { $inc: { 'variants.$.stock': quantity } }
    );
  } else {
    await Product.updateOne({ _id: productId }, { $inc: { stock: quantity } });
  }
  if (staffId) {
    await StockMovement.create({
      product: productId,
      type: type,
      quantity: quantity,
      reason: reason || (orderId ? `Order cancelled / restocked` : `Stock returned`),
      staff: staffId,
      orderId,
    }).catch(() => {});
  }
};

exports.releaseOrderItems = (order, staffId) =>
  Promise.all(
    order.items.map((i) =>
      exports.releaseStock({
        productId: i.product,
        variantId: i.variant && i.variant.variantId,
        quantity: i.quantity,
        staffId: staffId || order.user,
        orderId: order._id,
        reason: `Order ${order.orderNumber} cancelled`,
        type: 'return',
      })
    )
  );

exports.receiveStock = async ({ productId, variantId, quantity, unitCost, supplier, staffId, reason }) => {
  if (variantId) {
    await Product.updateOne(
      { _id: productId, 'variants._id': variantId },
      { $inc: { 'variants.$.stock': quantity } }
    );
  } else {
    await Product.updateOne({ _id: productId }, { $inc: { stock: quantity } });
  }
  await StockMovement.create({
    product: productId,
    type: 'stock_in',
    quantity: quantity,
    reason: reason || 'Supplier stock receiving',
    staff: staffId,
    supplier,
    unitCost,
  });
};
