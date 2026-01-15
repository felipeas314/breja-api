const success = (data, statusCode = 200) => ({
  statusCode,
  headers: { 'Content-Type': 'application/json' },
  body: JSON.stringify(data),
});

const created = (data) => success(data, 201);

const noContent = () => ({
  statusCode: 204,
  headers: {},
  body: '',
});

const badRequest = (message = 'Bad Request') => ({
  statusCode: 400,
  headers: { 'Content-Type': 'application/json' },
  body: JSON.stringify({ error: message }),
});

const notFound = (message = 'Not Found') => ({
  statusCode: 404,
  headers: { 'Content-Type': 'application/json' },
  body: JSON.stringify({ error: message }),
});

const internalError = (message = 'Internal Server Error') => ({
  statusCode: 500,
  headers: { 'Content-Type': 'application/json' },
  body: JSON.stringify({ error: message }),
});

module.exports = {
  success,
  created,
  noContent,
  badRequest,
  notFound,
  internalError,
};
