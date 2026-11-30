const User = require('../models/User');
const Product = require('../models/Product');
const Order = require('../models/Order');
const AppError = require('../utils/AppError');
const asyncHandler = require('../utils/asyncHandler');
const { parsePagination, escapeRegex, pick } = require('../utils/pagination');

const ADDRESS_FIELDS = ['fullName', 'phone', 'line1', 'line2', 'city', 'state', 'postalCode', 'country', 'isDefault'];

// ------------------------------------------------------------------ PROFILE
// PATCH /users/me   { name?, phone?, avatar? }
exports.updateProfile = asyncHandler(async (req, res) => {
  const data = pick(req.body, ['name', 'phone', 'avatar']);
  const user = await User.findByIdAndUpdate(req.user._id, data, { new: true, runValidators: true });
  res.json({ success: true, data: { user } });
});

// ---------------------------------------------------------------- ADDRESSES
// All handlers return the full, updated address list.
const sendAddresses = (res, user, status = 200) =>
  res.status(status).json({ success: true, data: { addresses: user.addresses } });

const normalizeDefault = (user, makeDefaultId) => {
  if (user.addresses.length === 0) return;
  if (makeDefaultId) {
    user.addresses.forEach((a) => { a.isDefault = String(a._id) === String(makeDefaultId); });
  } else if (!user.addresses.some((a) => a.isDefault)) {
    user.addresses[0].isDefault = true;
  }
};

exports.getAddresses = asyncHandler(async (req, res) => sendAddresses(res, req.user));

exports.addAddress = asyncHandler(async (req, res) => {
  const user = req.user;
  user.addresses.push(pick(req.body, ADDRESS_FIELDS));
  const added = user.addresses[user.addresses.length - 1];
  normalizeDefault(user, added.isDefault || user.addresses.length === 1 ? added._id : null);
  await user.save({ validateBeforeSave: false }); // fields already validated by express-validator
  sendAddresses(res, user, 201);
});

exports.updateAddress = asyncHandler(async (req, res) => {
  const user = req.user;
  const address = user.addresses.id(req.params.addressId);
  if (!address) throw new AppError('Address not found', 404);

  address.set(pick(req.body, ADDRESS_FIELDS));
  normalizeDefault(user, address.isDefault ? address._id : null);
  await user.save({ validateBeforeSave: false });
  sendAddresses(res, user);
});

exports.deleteAddress = asyncHandler(async (req, res) => {
  const user = req.user;
  const address = user.addresses.id(req.params.addressId);
  if (!address) throw new AppError('Address not found', 404);

  address.deleteOne();
  normalizeDefault(user, null);
  await user.save({ validateBeforeSave: false });
  sendAddresses(res, user);
});

// ----------------------------------------------------------------- WISHLIST
async function wishlistOf(userId) {
  const user = await User.findById(userId).populate({
    path: 'wishlist',
    match: { isActive: true },
    populate: { path: 'category', select: 'name slug' },
  });
  return user.wishlist;
}

exports.getWishlist = asyncHandler(async (req, res) => {
  res.json({ success: true, data: { products: await wishlistOf(req.user._id) } });
});

// PUT /users/me/wishlist/:productId
exports.addToWishlist = asyncHandler(async (req, res) => {
  if (!(await Product.exists({ _id: req.params.productId, isActive: true }))) {
    throw new AppError('Product not found', 404);
  }
  await User.updateOne({ _id: req.user._id }, { $addToSet: { wishlist: req.params.productId } });
  res.json({ success: true, data: { products: await wishlistOf(req.user._id) } });
});

// DELETE /users/me/wishlist/:productId
exports.removeFromWishlist = asyncHandler(async (req, res) => {
  await User.updateOne({ _id: req.user._id }, { $pull: { wishlist: req.params.productId } });
  res.json({ success: true, data: { products: await wishlistOf(req.user._id) } });
});

// -------------------------------------------------------------------- ADMIN
// GET /users?search=&role=&page=&limit=
exports.getUsers = asyncHandler(async (req, res) => {
  const { page, limit, skip } = parsePagination(req.query);
  const filter = {};
  if (req.query.role === 'customer' || req.query.role === 'admin') filter.role = req.query.role;
  if (req.query.search) {
    const rx = new RegExp(escapeRegex(req.query.search.trim()), 'i');
    filter.$or = [{ name: rx }, { email: rx }];
  }

  const [users, total] = await Promise.all([
    User.find(filter).sort({ createdAt: -1 }).skip(skip).limit(limit).lean(),
    User.countDocuments(filter),
  ]);

  // order count per user (one query for the whole page)
  const counts = await Order.aggregate([
    { $match: { user: { $in: users.map((u) => u._id) } } },
    { $group: { _id: '$user', orders: { $sum: 1 }, spent: { $sum: '$totalPrice' } } },
  ]);
  const map = new Map(counts.map((c) => [String(c._id), c]));
  users.forEach((u) => {
    const c = map.get(String(u._id));
    u.orderCount = c ? c.orders : 0;
    u.totalSpent = c ? c.spent : 0;
    delete u.password;
  });

  res.json({
    success: true,
    results: users.length,
    pagination: { page, limit, total, pages: Math.ceil(total / limit) },
    data: { users },
  });
});

// PATCH /users/:id/status   { isActive }
exports.setUserStatus = asyncHandler(async (req, res) => {
  if (String(req.params.id) === String(req.user._id)) {
    throw new AppError('You cannot change your own status', 400);
  }
  const user = await User.findByIdAndUpdate(req.params.id, { isActive: req.body.isActive }, { new: true });
  if (!user) throw new AppError('User not found', 404);
  res.json({ success: true, data: { user } });
});

// PATCH /users/admin/:id/wallet   { amount }   (admin)
exports.creditUserWallet = asyncHandler(async (req, res) => {
  const amount = Number(req.body.amount);
  if (isNaN(amount) || amount <= 0) throw new AppError('Invalid amount', 400);

  const user = await User.findByIdAndUpdate(
    req.params.id,
    { $inc: { walletBalance: amount } },
    { new: true, runValidators: true }
  );
  if (!user) throw new AppError('User not found', 404);
  res.json({ success: true, data: { user } });
});
