const AppError = require('../utils/AppError');

const SHIPPING_FLAT = Number(process.env.SHIPPING_FLAT ?? 0.50);
const FREE_SHIPPING_THRESHOLD = Number(process.env.FREE_SHIPPING_THRESHOLD ?? 100);
const TAX_RATE = Number(process.env.TAX_RATE ?? 0); // e.g. 0.1 for 10%

const round2 = (n) => Math.round((n + Number.EPSILON) * 100) / 100;

// Products with variants require a valid variantId; products without must not have one.
function resolveVariant(product, variantId) {
  const hasVariants = product.variants && product.variants.length > 0;
  if (hasVariants) {
    if (!variantId) throw new AppError(`Please select a variant for "${product.name}"`, 400);
    const variant = product.variants.id(variantId);
    if (!variant) throw new AppError(`Variant not found for "${product.name}"`, 404);
    return variant;
  }
  if (variantId) throw new AppError(`"${product.name}" has no variants`, 400);
  return null;
}

function getUnitPrice(product, variant) {
  if (variant && variant.price != null) return variant.price;
  return product.discountPrice > 0 && product.discountPrice < product.price
    ? product.discountPrice
    : product.price;
}

const getAvailableStock = (product, variant) => (variant ? variant.stock : product.stock);

function calcTotals(itemsPrice) {
  const shippingPrice = itemsPrice === 0 ? 0 : 0.50;
  const taxPrice = round2(itemsPrice * TAX_RATE);
  return {
    itemsPrice: round2(itemsPrice),
    shippingPrice,
    taxPrice,
    totalPrice: round2(itemsPrice + shippingPrice + taxPrice),
  };
}

module.exports = { round2, resolveVariant, getUnitPrice, getAvailableStock, calcTotals };
