const mongoose = require('mongoose');
const Category = require('../models/Category');
const Product = require('../models/Product');
const AppError = require('../utils/AppError');
const asyncHandler = require('../utils/asyncHandler');
const { pick } = require('../utils/pagination');

const WRITABLE = ['name', 'description', 'image', 'parent', 'sortOrder', 'isActive'];

const buildTree = (list) => {
  const map = new Map(list.map((c) => [String(c._id), { ...c, children: [] }]));
  const roots = [];
  map.forEach((node) => {
    const parentId = node.parent && String(node.parent);
    if (parentId && map.has(parentId)) map.get(parentId).children.push(node);
    else roots.push(node);
  });
  return roots;
};

// Only two levels allowed: category -> sub-category.
async function assertValidParent(parentId, selfId) {
  if (!parentId) return;
  if (selfId && String(parentId) === String(selfId)) {
    throw new AppError('A category cannot be its own parent', 400);
  }
  const parent = await Category.findById(parentId);
  if (!parent) throw new AppError('Parent category not found', 404);
  if (parent.parent) throw new AppError('Sub-categories cannot have their own sub-categories', 400);
  if (selfId && (await Category.exists({ parent: selfId }))) {
    throw new AppError('This category has sub-categories, so it cannot become a sub-category', 400);
  }
}

// GET /categories?tree=true&parent=<id|null>   (public: active only)
exports.getCategories = asyncHandler(async (req, res) => {
  const filter = { isActive: true };
  if (req.query.parent === 'null') filter.parent = null;
  else if (req.query.parent) filter.parent = req.query.parent;

  const categories = await Category.find(filter).sort({ sortOrder: 1, name: 1 }).lean();
  const data = req.query.tree === 'true' ? buildTree(categories) : categories;
  res.json({ success: true, results: data.length, data: { categories: data } });
});

// GET /categories/admin/all   (admin: includes inactive)
exports.getAllCategoriesAdmin = asyncHandler(async (req, res) => {
  const categories = await Category.find()
    .populate('parent', 'name slug')
    .sort({ sortOrder: 1, name: 1 })
    .lean();

  const counts = await Product.aggregate([
    { $group: { _id: '$category', count: { $sum: 1 } } },
  ]);
  const countMap = new Map(counts.map((c) => [String(c._id), c.count]));
  categories.forEach((c) => { c.productCount = countMap.get(String(c._id)) || 0; });

  res.json({ success: true, results: categories.length, data: { categories } });
});

// GET /categories/:idOrSlug
exports.getCategory = asyncHandler(async (req, res) => {
  const { idOrSlug } = req.params;
  const query = mongoose.isValidObjectId(idOrSlug)
    ? Category.findById(idOrSlug)
    : Category.findOne({ slug: idOrSlug });

  const category = await query
    .where({ isActive: true })
    .populate({ path: 'children', match: { isActive: true }, options: { sort: { sortOrder: 1 } } });
  if (!category) throw new AppError('Category not found', 404);
  res.json({ success: true, data: { category } });
});

// POST /categories/upload   (admin)
exports.uploadCategoryImage = asyncHandler(async (req, res) => {
  if (!req.files || req.files.length === 0) throw new AppError('No image uploaded', 400);
  const file = req.files[0];
  const url = `/uploads/${file.filename}`;
  res.json({ success: true, data: { url, publicId: file.filename } });
});

// POST /categories   (admin)
exports.createCategory = asyncHandler(async (req, res) => {
  const body = pick(req.body, WRITABLE);
  await assertValidParent(body.parent);
  const category = await Category.create(body);
  res.status(201).json({ success: true, data: { category } });
});

// PATCH /categories/:id   (admin)
exports.updateCategory = asyncHandler(async (req, res) => {
  const category = await Category.findById(req.params.id);
  if (!category) throw new AppError('Category not found', 404);

  const body = pick(req.body, WRITABLE);
  if ('parent' in body) await assertValidParent(body.parent, category._id);

  category.set(body);
  await category.save(); // save() so the slug hook runs
  res.json({ success: true, data: { category } });
});

// DELETE /categories/:id   (admin)
exports.deleteCategory = asyncHandler(async (req, res) => {
  const category = await Category.findById(req.params.id);
  if (!category) throw new AppError('Category not found', 404);

  if (await Category.exists({ parent: category._id })) {
    throw new AppError('Delete or move its sub-categories first', 409);
  }
  if (await Product.exists({ $or: [{ category: category._id }, { subCategory: category._id }] })) {
    throw new AppError('Category has products. Move them or deactivate the category instead', 409);
  }

  await category.deleteOne();
  res.status(204).send();
});
