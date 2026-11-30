const swaggerDocument = {
  openapi: '3.0.0',
  info: {
    title: 'E-Commerce REST API Documentation',
    version: '1.0.0',
    description: 'A RESTful API for E-Commerce & Admin API built with Express, MongoDB, and JWT authentication.',
  },
  servers: [
    {
      url: 'https://vm-24-mart.vercel.app/api/v1',
      description: 'Production Server (Vercel)',
    },
    {
      url: 'http://localhost:5000/api/v1',
      description: 'Local Server',
    },
  ],
  components: {
    securitySchemes: {
      bearerAuth: {
        type: 'http',
        scheme: 'bearer',
        bearerFormat: 'JWT',
        description: 'Enter your JWT token in the format: Bearer <token>',
      },
    },
  },
  security: [
    {
      bearerAuth: [],
    },
  ],
  paths: {
    '/health': {
      get: {
        summary: 'Health Check',
        tags: ['System'],
        responses: {
          200: {
            description: 'API is running successfully',
          },
        },
      },
    },
    '/auth/signup': {
      post: {
        summary: 'Register a new customer',
        tags: ['Auth'],
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: {
                type: 'object',
                required: ['name', 'email', 'password'],
                properties: {
                  name: { type: 'string', example: 'John Doe' },
                  email: { type: 'string', example: 'customer@example.com' },
                  password: { type: 'string', example: 'Customer123!' },
                  phone: { type: 'string', example: '+1234567890' },
                },
              },
            },
          },
        },
        responses: {
          201: { description: 'User registered successfully' },
          400: { description: 'Validation error or email already in use' },
        },
      },
    },
    '/auth/login': {
      post: {
        summary: 'Customer login',
        tags: ['Auth'],
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: {
                type: 'object',
                required: ['email', 'password'],
                properties: {
                  email: { type: 'string', example: 'customer@example.com' },
                  password: { type: 'string', example: 'Customer123!' },
                },
              },
            },
          },
        },
        responses: {
          200: { description: 'Login successful, returns JWT token and user details' },
          401: { description: 'Invalid email or password' },
        },
      },
    },
    '/auth/admin/login': {
      post: {
        summary: 'Admin login',
        tags: ['Auth'],
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: {
                type: 'object',
                required: ['email', 'password'],
                properties: {
                  email: { type: 'string', example: 'admin@example.com' },
                  password: { type: 'string', example: 'ChangeMe123!' },
                },
              },
            },
          },
        },
        responses: {
          200: { description: 'Admin login successful, returns JWT token' },
          401: { description: 'Invalid admin credentials' },
        },
      },
    },
    '/auth/me': {
      get: {
        summary: 'Get currently authenticated user',
        tags: ['Auth'],
        security: [{ bearerAuth: [] }],
        responses: {
          200: { description: 'Returns user profile' },
          401: { description: 'Unauthorized' },
        },
      },
    },
    '/categories': {
      get: {
        summary: 'Get list of categories',
        tags: ['Catalog'],
        parameters: [
          {
            name: 'tree',
            in: 'query',
            schema: { type: 'boolean' },
            description: 'Set true to return categories in a hierarchical tree',
          },
        ],
        responses: {
          200: { description: 'List of categories' },
        },
      },
    },
    '/products': {
      get: {
        summary: 'Get paginated list of products',
        tags: ['Catalog'],
        parameters: [
          { name: 'page', in: 'query', schema: { type: 'integer', default: 1 } },
          { name: 'limit', in: 'query', schema: { type: 'integer', default: 12 } },
          { name: 'search', in: 'query', schema: { type: 'string' } },
          { name: 'category', in: 'query', schema: { type: 'string' } },
          { name: 'featured', in: 'query', schema: { type: 'boolean' } },
          { name: 'sort', in: 'query', schema: { type: 'string', example: 'newest' } },
        ],
        responses: {
          200: { description: 'Paginated product list' },
        },
      },
    },
    '/products/{idOrSlug}': {
      get: {
        summary: 'Get product details by ID or slug',
        tags: ['Catalog'],
        parameters: [
          { name: 'idOrSlug', in: 'path', required: true, schema: { type: 'string' } },
        ],
        responses: {
          200: { description: 'Product details and related items' },
          404: { description: 'Product not found' },
        },
      },
    },
    '/cart': {
      get: {
        summary: 'Get current user cart',
        tags: ['Cart'],
        security: [{ bearerAuth: [] }],
        responses: {
          200: { description: 'User cart items and total amount' },
        },
      },
      delete: {
        summary: 'Clear cart',
        tags: ['Cart'],
        security: [{ bearerAuth: [] }],
        responses: {
          200: { description: 'Cart cleared successfully' },
        },
      },
    },
    '/cart/items': {
      post: {
        summary: 'Add item to cart',
        tags: ['Cart'],
        security: [{ bearerAuth: [] }],
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: {
                type: 'object',
                required: ['productId', 'quantity'],
                properties: {
                  productId: { type: 'string' },
                  quantity: { type: 'integer', default: 1 },
                  variantId: { type: 'string' },
                },
              },
            },
          },
        },
        responses: {
          200: { description: 'Item added to cart' },
        },
      },
    },
    '/orders': {
      get: {
        summary: 'Get user order history',
        tags: ['Orders'],
        security: [{ bearerAuth: [] }],
        responses: {
          200: { description: 'List of user orders' },
        },
      },
      post: {
        summary: 'Create a new order (Checkout)',
        tags: ['Orders'],
        security: [{ bearerAuth: [] }],
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: {
                type: 'object',
                required: ['shippingAddress'],
                properties: {
                  shippingAddress: {
                    type: 'object',
                    required: ['fullName', 'phone', 'addressLine', 'city'],
                    properties: {
                      fullName: { type: 'string' },
                      phone: { type: 'string' },
                      addressLine: { type: 'string' },
                      city: { type: 'string' },
                    },
                  },
                  paymentMethod: { type: 'string', example: 'cod' },
                },
              },
            },
          },
        },
        responses: {
          201: { description: 'Order created successfully' },
        },
      },
    },
    '/admin/dashboard': {
      get: {
        summary: 'Get admin dashboard analytics',
        tags: ['Admin'],
        security: [{ bearerAuth: [] }],
        responses: {
          200: { description: 'Revenue stats, order counts, product stats, and 7-day sales' },
        },
      },
    },
  },
};

module.exports = swaggerDocument;
