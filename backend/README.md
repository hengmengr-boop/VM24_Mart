# E-Commerce Backend

    cp .env.example .env        # then edit MONGO_URI / JWT_SECRET
    npm install
    npm run seed:admin          # admin@example.com / ChangeMe123!  (from .env)
    npm run seed:demo           # categories, 12 products, customer@example.com / Customer123!
    npm run dev                 # http://localhost:5000/api/v1/health
    # Swagger API Docs:           http://localhost:5000/api-docs

Base URL: /api/v1

| Area | Endpoints |
|---|---|
| Auth | POST /auth/signup, /auth/login, /auth/admin/login; GET /auth/me; PATCH /auth/change-password |
| Categories | GET /categories (?tree=true), GET /categories/:idOrSlug; admin: GET /categories/admin/all, POST, PATCH /:id, DELETE /:id |
| Products | GET /products (?q &category &minPrice &maxPrice &rating &featured &inStock &sort &page &limit), GET /products/:idOrSlug; admin: GET /products/admin/all, POST, PATCH /:id, DELETE /:id, POST /:id/images (multipart "images"), DELETE /:id/images/:imageId |
| Cart | GET/DELETE /cart, POST /cart/items, PATCH/DELETE /cart/items/:itemId |
| Orders | POST /orders, GET /orders/my, GET /orders/:id, PATCH /orders/:id/cancel; admin: GET /orders, PATCH /orders/:id/status |
| Users | PATCH /users/me, addresses CRUD /users/me/addresses, wishlist GET/PUT/DELETE /users/me/wishlist/:productId; admin: GET /users, PATCH /users/:id/status |
| Admin | GET /admin/stats |

Images are saved to ./uploads and served at /uploads/<file>.
