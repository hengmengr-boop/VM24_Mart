const AppError = require('../utils/AppError');

exports.notFound = (req, _res, next) =>
  next(new AppError(`Route not found: ${req.method} ${req.originalUrl}`, 404));

// eslint-disable-next-line no-unused-vars
exports.errorHandler = (err, _req, res, _next) => {
  let error = err;

  if (err.code === 11000) {
    const field = Object.keys(err.keyValue || {})[0] || 'field';
    error = new AppError(`Duplicate value for ${field}`, 409);
  } else if (err.name === 'ValidationError') {
    error = new AppError(Object.values(err.errors).map((e) => e.message).join('; '), 422);
  } else if (err.name === 'MulterError') {
    error = new AppError(err.code === 'LIMIT_FILE_SIZE' ? 'Image is too large (max 5 MB)' : err.message, 400);
  } else if (err.name === 'CastError') {
    error = new AppError(`Invalid ${err.path}: ${err.value}`, 400);
  }

  const status = error.statusCode || 500;
  if (status === 500) console.error(err);

  res.status(status).json({
    success: false,
    message:
      status === 500 && process.env.NODE_ENV === 'production' ? 'Something went wrong' : error.message,
    ...(process.env.NODE_ENV !== 'production' && status === 500 && { stack: err.stack }),
  });
};
