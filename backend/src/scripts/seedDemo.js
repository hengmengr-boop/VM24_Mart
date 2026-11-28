require('dotenv').config();
const mongoose = require('mongoose');
const Category = require('../models/Category');
const Product = require('../models/Product');
const User = require('../models/User');

const img = (text, color = '3F51B5') =>
  ({ url: `https://placehold.co/800x800/${color}/ffffff/png?text=${encodeURIComponent(text)}` });

async function cat(name, parent) {
  let c = await Category.findOne({ name, parent: parent ? parent._id : null });
  if (!c) c = await Category.create({ name, parent: parent ? parent._id : null });
  return c;
}

(async () => {
  await mongoose.connect(process.env.MONGO_URI);

  const electronics = await cat('Electronics');
  const phones = await cat('Phones', electronics);
  const laptops = await cat('Laptops', electronics);
  const fashion = await cat('Fashion');
  const men = await cat('Men', fashion);
  const women = await cat('Women', fashion);
  const home = await cat('Home');

  const sizes = (stock) => ['S', 'M', 'L', 'XL'].map((s) => ({ size: s, stock }));

  const products = [
    { sku: 'D-PHONE-PRO', name: 'Nova Phone Pro', brand: 'Nova', price: 999, discountPrice: 899, category: electronics, sub: phones, featured: true, color: '3F51B5',
      description: '6.7" OLED display, 256GB storage, triple camera.', variants: [{ color: 'Black', size: '128GB', stock: 12 }, { color: 'Silver', size: '256GB', price: 1099, stock: 6 }] },
    { sku: 'D-PHONE-LITE', name: 'Nova Phone Lite', brand: 'Nova', price: 399, category: electronics, sub: phones, color: '00897B', stock: 30,
      description: 'Great everyday phone with a 2-day battery.' },
    { sku: 'D-LAPTOP-AIR', name: 'AirBook 14', brand: 'Kora', price: 1299, discountPrice: 1199, category: electronics, sub: laptops, featured: true, color: '5E35B1', stock: 8,
      description: '14" ultralight laptop, 16GB RAM, 512GB SSD.' },
    { sku: 'D-WATCH', name: 'Pulse Smart Watch', brand: 'Pulse', price: 199, discountPrice: 149, category: electronics, featured: true, color: 'E91E63', stock: 25,
      description: 'Heart-rate, GPS and sleep tracking. 7-day battery.' },
    { sku: 'D-HEADPH', name: 'Quiet Wireless Headphones', brand: 'Kora', price: 129, category: electronics, color: '455A64', stock: 4,
      description: 'Active noise cancelling with 30-hour battery.' },
    { sku: 'D-TSHIRT', name: 'Classic Cotton T-Shirt', brand: 'Urban', price: 25, category: fashion, sub: men, color: '1E88E5', variants: sizes(15),
      description: '100% organic cotton, regular fit.' },
    { sku: 'D-JEANS', name: 'Slim Fit Jeans', brand: 'Urban', price: 59, discountPrice: 45, category: fashion, sub: men, featured: true, color: '3949AB', variants: sizes(10),
      description: 'Stretch denim, mid-rise, slim fit.' },
    { sku: 'D-DRESS', name: 'Summer Floral Dress', brand: 'Bloom', price: 79, category: fashion, sub: women, featured: true, color: 'D81B60', variants: sizes(8),
      description: 'Lightweight floral dress for warm days.' },
    { sku: 'D-SNEAKER', name: 'Street Runner Sneakers', brand: 'Stride', price: 89, category: fashion, color: 'F4511E', variants: ['39', '40', '41', '42', '43'].map((s) => ({ size: s, stock: 6 })),
      description: 'Breathable mesh sneakers with cushioned sole.' },
    { sku: 'D-LAMP', name: 'Minimal Desk Lamp', brand: 'Lumen', price: 45, category: home, color: 'FBC02D', stock: 20,
      description: 'Dimmable LED lamp with USB charging port.' },
    { sku: 'D-MUG', name: 'Ceramic Coffee Mug Set', brand: 'Lumen', price: 24, category: home, color: '6D4C41', stock: 3,
      description: 'Set of 4 handmade ceramic mugs.' },
    { sku: 'D-BLENDER', name: 'Power Blender 1000W', brand: 'Kitchy', price: 69, discountPrice: 55, category: home, color: '00ACC1', stock: 14,
      description: '1000W blender with 1.5L jar and 3 speeds.' },
  ];

  for (const p of products) {
    if (await Product.exists({ sku: p.sku })) continue;
    await Product.create({
      name: p.name, description: p.description, brand: p.brand, price: p.price,
      discountPrice: p.discountPrice, category: p.category._id, subCategory: p.sub && p.sub._id,
      sku: p.sku, stock: p.stock || 0, variants: p.variants || [], isFeatured: !!p.featured,
      images: [img(p.name, p.color)],
      ratings: { average: 3.5 + Math.round(Math.random() * 15) / 10, count: 5 + Math.floor(Math.random() * 90) },
    });
  }

  if (!(await User.exists({ email: 'customer@example.com' }))) {
    await User.create({ name: 'Demo Customer', email: 'customer@example.com', password: 'Customer123!', phone: '012345678' });
  }

  console.log('Demo data ready. Customer login: customer@example.com / Customer123!');
  await mongoose.disconnect();
})().catch((e) => { console.error(e); process.exit(1); });
