const mongoose = require('mongoose');
const Product = require('../models/Product');
const Category = require('../models/Category');
const User = require('../models/User');
const StockMovement = require('../models/StockMovement');
const Cart = require('../models/Cart');
const Review = require('../models/Review');
const AppError = require('../utils/AppError');
const asyncHandler = require('../utils/asyncHandler');
const { parsePagination, escapeRegex, pick } = require('../utils/pagination');
const { looksLikeImage, removeUploaded } = require('../middleware/upload');

const WRITABLE = [
  'name', 'description', 'brand', 'price', 'discountPrice', 'category', 'subCategory',
  'sku', 'stock', 'lowStockThreshold', 'tags', 'variants', 'isFeatured', 'isActive',
];
const VARIANT_FIELDS = ['_id', 'sku', 'size', 'color', 'price', 'stock'];
const MAX_IMAGES = 10;

const SORTS = {
  newest: { createdAt: -1 },
  price_asc: { price: 1 },
  price_desc: { price: -1 },
  rating: { 'ratings.average': -1, createdAt: -1 },
  name: { name: 1 },
};

const populateRefs = [
  { path: 'category', select: 'name slug' },
  { path: 'subCategory', select: 'name slug' },
];

// ---------- helpers ----------
function normalize(d) {
  if (typeof d.tags === 'string') d.tags = d.tags.split(',').map((t) => t.trim()).filter(Boolean);
  if (d.sku !== undefined && !String(d.sku).trim()) delete d.sku; // '' would break the unique sparse index
  if (d.discountPrice === null || d.discountPrice === '') d.discountPrice = undefined;
  if (d.subCategory === null || d.subCategory === '') d.subCategory = undefined;
  if (Array.isArray(d.variants)) {
    d.variants = d.variants.map((v) => {
      const o = pick(v, VARIANT_FIELDS);
      if (!o.sku) delete o.sku;
      if (o.price === null || o.price === '') delete o.price;
      return o;
    });
  }
  return d;
}

async function assertCategories(categoryId, subId) {
  if (categoryId) {
    const c = await Category.findById(categoryId);
    if (!c) throw new AppError('Category not found', 404);
    if (c.parent) throw new AppError('"category" must be a top-level category. Use subCategory for sub-categories', 400);
  }
  if (subId) {
    const s = await Category.findById(subId);
    if (!s) throw new AppError('Sub-category not found', 404);
    if (!s.parent || String(s.parent) !== String(categoryId)) {
      throw new AppError('subCategory must belong to the selected category', 400);
    }
  }
}

function buildFilter(q, includeInactive) {
  const filter = {};
  const and = [];
  if (!includeInactive) filter.isActive = true;

  if (q.q) {
    const rx = new RegExp(escapeRegex(q.q.trim()), 'i');
    and.push({ $or: [{ name: rx }, { brand: rx }, { tags: rx }] });
  }
  if (q.category) and.push({ $or: [{ category: q.category }, { subCategory: q.category }] });
  if (q.minPrice || q.maxPrice) {
    filter.price = {};
    if (q.minPrice) filter.price.$gte = Number(q.minPrice);
    if (q.maxPrice) filter.price.$lte = Number(q.maxPrice);
  }
  if (q.rating) filter['ratings.average'] = { $gte: Number(q.rating) };
  if (q.featured === 'true') filter.isFeatured = true;
  if (q.inStock === 'true') and.push({ $or: [{ stock: { $gt: 0 } }, { 'variants.stock': { $gt: 0 } }] });
  if (and.length) filter.$and = and;
  return filter;
}

async function list(req, res, includeInactive) {
  const { page, limit, skip } = parsePagination(req.query, { defaultLimit: 20, maxLimit: 100 });
  const filter = buildFilter(req.query, includeInactive);
  const sort = SORTS[req.query.sort] || SORTS.newest;

  const [products, total] = await Promise.all([
    Product.find(filter).populate(populateRefs).sort(sort).skip(skip).limit(limit),
    Product.countDocuments(filter),
  ]);

  res.json({
    success: true,
    results: products.length,
    pagination: { page, limit, total, pages: Math.ceil(total / limit) },
    data: { products },
  });
}

// ---------- public ----------
// GET /products?q=&category=&minPrice=&maxPrice=&rating=&featured=&inStock=&sort=&page=&limit=
exports.getProducts = asyncHandler((req, res) => list(req, res, false));

// GET /products/:idOrSlug   -> { product, related }
exports.getProduct = asyncHandler(async (req, res) => {
  const { idOrSlug } = req.params;
  const where = mongoose.isValidObjectId(idOrSlug) ? { _id: idOrSlug } : { slug: idOrSlug };
  const product = await Product.findOne({ ...where, isActive: true }).populate(populateRefs);
  if (!product) throw new AppError('Product not found', 404);

  const related = await Product.find({
    isActive: true,
    category: product.category._id || product.category,
    _id: { $ne: product._id },
  })
    .populate(populateRefs)
    .limit(6);

  res.json({ success: true, data: { product, related } });
});

// ---------- admin ----------
// GET /products/admin/all   (includes inactive products)
exports.getAllProductsAdmin = asyncHandler((req, res) => list(req, res, true));

// POST /products
exports.createProduct = asyncHandler(async (req, res) => {
  const data = normalize(pick(req.body, WRITABLE));
  await assertCategories(data.category, data.subCategory);
  const product = await Product.create(data);
  const initialMovements = product.variants.length
    ? product.variants.filter((variant) => variant.stock > 0).map((variant) => ({
        product: product._id,
        type: 'stock_in',
        quantity: variant.stock,
        reason: `Initial product stock${variant.sku ? ` · ${variant.sku}` : ''}`,
        staff: req.user._id,
      }))
    : product.stock > 0
      ? [{ product: product._id, type: 'stock_in', quantity: product.stock, reason: 'Initial product stock', staff: req.user._id }]
      : [];
  if (initialMovements.length) {
    try {
      await StockMovement.insertMany(initialMovements);
    } catch (error) {
      await StockMovement.deleteMany({ product: product._id });
      await product.deleteOne();
      throw error;
    }
  }
  await product.populate(populateRefs);
  res.status(201).json({ success: true, data: { product } });
});

// PATCH /products/:id
exports.updateProduct = asyncHandler(async (req, res) => {
  const product = await Product.findById(req.params.id);
  if (!product) throw new AppError('Product not found', 404);

  const data = normalize(pick(req.body, WRITABLE));
  const previousStock = product.stock;
  const previousVariants = new Map(
    product.variants.map((variant) => [String(variant._id), { stock: variant.stock, sku: variant.sku, size: variant.size, color: variant.color }])
  );
  if ('category' in data || 'subCategory' in data) {
    const categoryId = data.category || product.category;
    const subId = 'subCategory' in data ? data.subCategory : product.subCategory;
    await assertCategories(categoryId, subId);
  }

  product.set(data);
  const movementReason = typeof req.body.stockMovementReason === 'string' && req.body.stockMovementReason.trim()
    ? req.body.stockMovementReason.trim().slice(0, 160)
    : 'Admin stock adjustment';
  const movements = [];
  if (Object.prototype.hasOwnProperty.call(data, 'stock')) {
    const difference = product.stock - previousStock;
    if (difference !== 0) {
      movements.push({ product: product._id, type: 'adjustment', quantity: difference, reason: movementReason, staff: req.user._id });
    }
  }
  if (Array.isArray(data.variants)) {
    for (const variant of product.variants) {
      const previousVariant = previousVariants.get(String(variant._id));
      const difference = variant.stock - (previousVariant?.stock || 0);
      if (difference !== 0) {
        movements.push({
          product: product._id,
          type: 'adjustment',
          quantity: difference,
          reason: `${movementReason}${variant.sku ? ` · ${variant.sku}` : ` · ${[variant.color, variant.size].filter(Boolean).join(' / ')}`}`,
          staff: req.user._id,
        });
      }
    }
    const submittedVariantIds = new Set(product.variants.map((variant) => String(variant._id)));
    for (const [variantId, previousVariant] of previousVariants) {
      if (submittedVariantIds.has(variantId) || previousVariant.stock <= 0) continue;
      const label = previousVariant.sku || [previousVariant.color, previousVariant.size].filter(Boolean).join(' / ');
      movements.push({
        product: product._id,
        type: 'adjustment',
        quantity: -previousVariant.stock,
        reason: `${movementReason} · removed variant${label ? ` ${label}` : ''}`,
        staff: req.user._id,
      });
    }
  }
  const recordedMovements = movements.length ? await StockMovement.insertMany(movements) : [];
  try {
    await product.save();
  } catch (error) {
    if (recordedMovements.length) {
      await StockMovement.deleteMany({ _id: { $in: recordedMovements.map((movement) => movement._id) } });
    }
    throw error;
  }
  await product.populate(populateRefs);
  res.json({ success: true, data: { product } });
});

// DELETE /products/:id
exports.deleteProduct = asyncHandler(async (req, res) => {
  const product = await Product.findById(req.params.id);
  if (!product) throw new AppError('Product not found', 404);

  await product.deleteOne();
  product.images.forEach((img) => removeUploaded(img.url));
  // Clean references so nobody keeps a ghost item
  await Promise.all([
    User.updateMany({}, { $pull: { wishlist: product._id } }),
    Cart.updateMany({}, { $pull: { items: { product: product._id } } }),
  ]);
  res.status(204).send();
});

// POST /products/:id/images   multipart field "images" (max 8 files, 5 MB each)
exports.uploadImages = asyncHandler(async (req, res) => {
  const files = req.files || [];
  const discard = () => files.forEach((f) => removeUploaded(`/uploads/${f.filename}`));

  if (files.length === 0) throw new AppError('No image received (field name must be "images")', 400);

  const product = await Product.findById(req.params.id);
  if (!product) { discard(); throw new AppError('Product not found', 404); }

  if (!files.every((f) => looksLikeImage(f.path))) {
    discard();
    throw new AppError('One or more files are not valid JPG/PNG/WEBP images', 400);
  }
  if (product.images.length + files.length > MAX_IMAGES) {
    discard();
    throw new AppError(`A product can have at most ${MAX_IMAGES} images`, 400);
  }

  files.forEach((f) => product.images.push({ url: `/uploads/${f.filename}`, publicId: f.filename }));
  await product.save();
  await product.populate(populateRefs);
  res.status(201).json({ success: true, data: { product } });
});

// DELETE /products/:id/images/:imageId
exports.deleteImage = asyncHandler(async (req, res) => {
  const product = await Product.findById(req.params.id);
  if (!product) throw new AppError('Product not found', 404);

  const image = product.images.id(req.params.imageId);
  if (!image) throw new AppError('Image not found', 404);

  removeUploaded(image.url);
  image.deleteOne();
  await product.save();
  await product.populate(populateRefs);
  res.json({ success: true, data: { product } });
});

// ---------- reviews ----------
exports.getReviews = asyncHandler(async (req, res) => {
  const reviews = await Review.find({ product: req.params.id }).sort({ createdAt: -1 });
  res.json({ success: true, results: reviews.length, data: { reviews } });
});

exports.addReview = asyncHandler(async (req, res) => {
  const { rating, comment } = req.body;
  const productId = req.params.id;
  const product = await Product.findById(productId);
  if (!product) throw new AppError('Product not found', 404);

  let review = await Review.findOne({ product: productId, user: req.user._id });
  if (review) {
    review.rating = Number(rating);
    review.comment = comment.trim();
    review.userName = req.user.name;
    await review.save();
  } else {
    review = await Review.create({
      product: productId,
      user: req.user._id,
      userName: req.user.name,
      rating: Number(rating),
      comment: comment.trim(),
    });
  }

  const updatedProduct = await Product.findById(productId);
  res.status(201).json({ success: true, data: { review, product: updatedProduct } });
});
