export function success(data, statusCode = 200) {
  return {
    statusCode,
    headers: {
      'Content-Type': 'application/json',
    },
    body: JSON.stringify(data),
  };
}

export function created(data) {
  return success(data, 201);
}

export function noContent() {
  return {
    statusCode: 204,
    headers: {},
    body: '',
  };
}

export function badRequest(message = 'Bad Request') {
  return {
    statusCode: 400,
    headers: {
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ error: message }),
  };
}

export function notFound(message = 'Not Found') {
  return {
    statusCode: 404,
    headers: {
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ error: message }),
  };
}

export function internalError(message = 'Internal Server Error') {
  return {
    statusCode: 500,
    headers: {
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ error: message }),
  };
}
