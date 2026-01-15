const handler = async (event) => {
  return {
    statusCode: 200,
    headers: {
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      status: 'healthy',
      service: 'breja-api',
      timestamp: new Date().toISOString(),
      version: process.env.APP_VERSION || '1.0.0',
    }),
  };
};

module.exports = { handler };
