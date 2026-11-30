const mongoose = require('mongoose');
const slugify = require('slugify');

const variantSchema = new mongoose.Schema(
  {
    sku: { type: String, trim: true },
    size: String,
    color: String,
    price: Number, // optional override of base price
    stock: { type: Number, default: 0, min: 0 },
  },
  { _id: true }
);

const productSchema = new mongoose.Schema(
  {
    name: { type: String, required: true, trim: true, maxlength: 160 },
    slug: { type: String, unique: true, index: true },
    description: { type: String, required: true },
    brand: { type: String, trim: true },
    price: { type: Number, required: true, min: 0 },
    discountPrice: {
      type: Number,
      min: 0,
      validate: {
        validator(v) { return v == null || v <= this.price; },
        message: 'discountPrice cannot exceed price',
      },
    },
    category: { type: mongoose.Schema.Types.ObjectId, ref: 'Category', required: true, index: true },
    subCategory: { type: mongoose.Schema.Types.ObjectId, ref: 'Category', index: true },
    images: [{ url: { type: String, required: true }, publicId: String }],
    variants: [variantSchema],
    sku: { type: String, trim: true, unique: true, sparse: true },
    stock: { type: Number, default: 0, min: 0 }, // used when no variants
    lowStockThreshold: { type: Number, default: 5 },
    ratings: {
      average: { type: Number, default: 0, min: 0, max: 5 },
      count: { type: Number, default: 0 },
    },
    tags: [String],
    isFeatured: { type: Boolean, default: false },
    isActive: { type: Boolean, default: true },
  },
  { timestamps: true, toJSON: { virtuals: true }, toObject: { virtuals: true } }
);

productSchema.index({ name: 'text', description: 'text', tags: 'text', brand: 'text' });
productSchema.index({ price: 1 });

productSchema.virtual('totalStock').get(function () {
  if (this.variants && this.variants.length) {
    return this.variants.reduce((sum, v) => sum + (v.stock || 0), 0);
  }
  return this.stock;
});

productSchema.virtual('isLowStock').get(function () {
  return this.totalStock <= this.lowStockThreshold;
});

productSchema.pre('validate', function (next) {
  if (this.isModified('name') || !this.slug) {
    const base = slugify(this.name, { lower: true, strict: true });
    this.slug = `${base}-${Math.random().toString(36).slice(2, 7)}`;
  }
  next();
});

module.exports = mongoose.model('Product', productSchema);
