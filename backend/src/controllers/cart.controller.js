const Cart = require('../models/Cart');
const Product = require('../models/Product');
const AppError = require('../utils/AppError');
const asyncHandler = require('../utils/asyncHandler');
const { resolveVariant, getUnitPrice, getAvailableStock, round2, calcTotals } = require('../services/pricing');

const getOrCreateCart = (userId) =>
  Cart.findOneAndUpdate(
    { user: userId },
    { $setOnInsert: { user: userId } },
    { upsert: true, new: true, setDefaultsOnInsert: true }
  );

// Shape the cart for the client with live prices/stock (prices are never stored in the cart).
async function present(cart) {
  await cart.populate('items.product', 'name slug price discountPrice images stock variants isActive');

  let subtotal = 0;
  let itemsCount = 0;
  const items = cart.items.map((item) => {
    const p = item.product;
    if (!p || !p.isActive) {
      return { _id: item._id, quantity: item.quantity, available: false, message: 'Product no longer available' };
    }
    const variant = item.variantId ? p.variants.id(item.variantId) : null;
    if (item.variantId && !variant) {
      return { _id: item._id, quantity: item.quantity, available: false, message: 'Variant no longer available' };
    }
    const unitPrice = getUnitPrice(p, variant);
    const stock = getAvailableStock(p, variant);
    const lineTotal = round2(unitPrice * item.quantity);
    const inStock = stock >= item.quantity;
    if (inStock) { subtotal += lineTotal; itemsCount += item.quantity; }

    return {
      _id: item._id,
      product: { _id: p._id, name: p.name, slug: p.slug, image: p.images?.[0]?.url },
      variant: variant ? { _id: variant._id, size: variant.size, color: variant.color } : null,
      quantity: item.quantity,
      unitPrice,
      lineTotal,
      stock,
      available: inStock,
      message: inStock ? undefined : `Only ${stock} left in stock`,
    };
  });

  const totals = calcTotals(round2(subtotal));
  return {
    _id: cart._id,
    items,
    itemsCount,
    subtotal: totals.itemsPrice,
    shippingPrice: totals.shippingPrice,
    taxPrice: totals.taxPrice,
    total: totals.totalPrice,
  };
}

// GET /cart
exports.getCart = asyncHandler(async (req, res) => {
  const cart = await getOrCreateCart(req.user._id);
  res.json({ success: true, data: { cart: await present(cart) } });
});

// POST /cart/items  { productId, variantId?, quantity? }
exports.addItem = asyncHandler(async (req, res) => {
  const { productId, variantId, quantity = 1 } = req.body;

  const product = await Product.findOne({ _id: productId, isActive: true });
  if (!product) throw new AppError('Product not found', 404);
  const variant = resolveVariant(product, variantId);

  const cart = await getOrCreateCart(req.user._id);
  const existing = cart.items.find(
    (i) => String(i.product) === String(productId) && String(i.variantId || '') === String(variantId || '')
  );

  const newQty = (existing ? existing.quantity : 0) + quantity;
  if (newQty > 99) throw new AppError('Maximum quantity per item is 99', 400);
  if (newQty > getAvailableStock(product, variant)) {
    throw new AppError(`Only ${getAvailableStock(product, variant)} in stock`, 409);
  }

  if (existing) existing.quantity = newQty;
  else cart.items.push({ product: productId, variantId: variant ? variant._id : undefined, quantity });

  await cart.save();
  res.status(201).json({ success: true, data: { cart: await present(cart) } });
});

// PATCH /cart/items/:itemId  { quantity }
exports.updateItem = asyncHandler(async (req, res) => {
  const cart = await getOrCreateCart(req.user._id);
  const item = cart.items.id(req.params.itemId);
  if (!item) throw new AppError('Cart item not found', 404);

  const product = await Product.findOne({ _id: item.product, isActive: true });
  if (!product) throw new AppError('Product is no longer available', 404);
  const variant = resolveVariant(product, item.variantId);

  const stock = getAvailableStock(product, variant);
  if (req.body.quantity > stock) throw new AppError(`Only ${stock} in stock`, 409);

  item.quantity = req.body.quantity;
  await cart.save();
  res.json({ success: true, data: { cart: await present(cart) } });
});

// DELETE /cart/items/:itemId
exports.removeItem = asyncHandler(async (req, res) => {
  const cart = await getOrCreateCart(req.user._id);
  const item = cart.items.id(req.params.itemId);
  if (!item) throw new AppError('Cart item not found', 404);
  item.deleteOne();
  await cart.save();
  res.json({ success: true, data: { cart: await present(cart) } });
});

// DELETE /cart
exports.clearCart = asyncHandler(async (req, res) => {
  await Cart.updateOne({ user: req.user._id }, { $set: { items: [] } });
  res.status(204).send();
});
