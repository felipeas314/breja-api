const { getItem, putItem, updateItem, deleteItem, query } = require('../../shared/database/dynamodb');
const { publishEvent } = require('../../shared/events/publisher');
const { success, created, noContent, badRequest, notFound, internalError } = require('../../shared/utils/response');

const TABLE_NAME = process.env.STORES_TABLE_NAME;

// Helper para gerar geohash simples (para busca por proximidade)
const generateGeohash = (lat, lng, precision = 5) => {
  // Implementação simplificada - em produção usar biblioteca como 'ngeohash'
  const latStr = Math.floor((lat + 90) * 1000).toString();
  const lngStr = Math.floor((lng + 180) * 1000).toString();
  return `${latStr}${lngStr}`.substring(0, precision);
};

// POST /stores - Criar loja
const createStore = async (event) => {
  try {
    const body = JSON.parse(event.body || '{}');

    if (!body.name || !body.address) {
      return badRequest('name and address are required');
    }

    const storeId = `store_${crypto.randomUUID()}`;
    const now = new Date().toISOString();
    const geohash = body.latitude && body.longitude
      ? generateGeohash(body.latitude, body.longitude)
      : null;

    const store = {
      PK: `STORE#${storeId}`,
      SK: `STORE#${storeId}`,
      id: storeId,
      name: body.name,
      address: body.address,
      latitude: body.latitude || null,
      longitude: body.longitude || null,
      phone: body.phone || null,
      isOpen: body.isOpen ?? true,
      createdAt: now,
      updatedAt: now,
      // GSI para busca por geolocalização
      ...(geohash && {
        GSI1PK: `GEO#${geohash}`,
        GSI1SK: `STORE#${storeId}`,
      }),
    };

    await putItem(TABLE_NAME, store);

    await publishEvent({
      type: 'store.created',
      source: 'stores',
      data: { storeId, name: store.name, address: store.address },
    });

    return created({
      id: store.id,
      name: store.name,
      address: store.address,
      latitude: store.latitude,
      longitude: store.longitude,
      phone: store.phone,
      isOpen: store.isOpen,
      createdAt: store.createdAt,
    });
  } catch (error) {
    console.error('Error creating store:', error);
    return internalError('Failed to create store');
  }
};

// GET /stores/{storeId} - Buscar loja por ID
const getStore = async (event) => {
  try {
    const { storeId } = event.pathParameters || {};

    if (!storeId) {
      return badRequest('storeId is required');
    }

    const store = await getItem(TABLE_NAME, {
      PK: `STORE#${storeId}`,
      SK: `STORE#${storeId}`,
    });

    if (!store) {
      return notFound('Store not found');
    }

    return success({
      id: store.id,
      name: store.name,
      address: store.address,
      latitude: store.latitude,
      longitude: store.longitude,
      phone: store.phone,
      isOpen: store.isOpen,
      createdAt: store.createdAt,
      updatedAt: store.updatedAt,
    });
  } catch (error) {
    console.error('Error getting store:', error);
    return internalError('Failed to get store');
  }
};

// GET /stores - Listar lojas
const listStores = async (event) => {
  try {
    const { geohash, limit = '20', lastKey } = event.queryStringParameters || {};

    let result;

    if (geohash) {
      // Busca por geolocalização usando GSI
      result = await query(TABLE_NAME, {
        expression: 'GSI1PK = :pk',
        values: { ':pk': `GEO#${geohash}` },
      }, {
        indexName: 'GSI1',
        limit: parseInt(limit),
        startKey: lastKey ? JSON.parse(decodeURIComponent(lastKey)) : undefined,
      });
    } else {
      // Lista todas as lojas (scan seria necessário - simplificado aqui)
      // Em produção, usar paginação adequada ou índice específico
      result = await query(TABLE_NAME, {
        expression: 'begins_with(PK, :pk)',
        values: { ':pk': 'STORE#' },
      }, {
        limit: parseInt(limit),
        startKey: lastKey ? JSON.parse(decodeURIComponent(lastKey)) : undefined,
      });
    }

    const stores = result.items.map((store) => ({
      id: store.id,
      name: store.name,
      address: store.address,
      latitude: store.latitude,
      longitude: store.longitude,
      isOpen: store.isOpen,
    }));

    return success({
      stores,
      lastKey: result.lastKey ? encodeURIComponent(JSON.stringify(result.lastKey)) : null,
    });
  } catch (error) {
    console.error('Error listing stores:', error);
    return internalError('Failed to list stores');
  }
};

// PUT /stores/{storeId} - Atualizar loja
const updateStore = async (event) => {
  try {
    const { storeId } = event.pathParameters || {};
    const body = JSON.parse(event.body || '{}');

    if (!storeId) {
      return badRequest('storeId is required');
    }

    const existingStore = await getItem(TABLE_NAME, {
      PK: `STORE#${storeId}`,
      SK: `STORE#${storeId}`,
    });

    if (!existingStore) {
      return notFound('Store not found');
    }

    const allowedFields = ['name', 'address', 'latitude', 'longitude', 'phone', 'isOpen'];
    const updates = { updatedAt: new Date().toISOString() };

    allowedFields.forEach((field) => {
      if (body[field] !== undefined) {
        updates[field] = body[field];
      }
    });

    // Atualizar geohash se coordenadas mudaram
    if (body.latitude !== undefined || body.longitude !== undefined) {
      const lat = body.latitude ?? existingStore.latitude;
      const lng = body.longitude ?? existingStore.longitude;
      if (lat && lng) {
        const geohash = generateGeohash(lat, lng);
        updates.GSI1PK = `GEO#${geohash}`;
        updates.GSI1SK = `STORE#${storeId}`;
      }
    }

    const updatedStore = await updateItem(TABLE_NAME, {
      PK: `STORE#${storeId}`,
      SK: `STORE#${storeId}`,
    }, updates);

    await publishEvent({
      type: 'store.updated',
      source: 'stores',
      data: { storeId, updates: Object.keys(updates) },
    });

    return success({
      id: updatedStore.id,
      name: updatedStore.name,
      address: updatedStore.address,
      latitude: updatedStore.latitude,
      longitude: updatedStore.longitude,
      phone: updatedStore.phone,
      isOpen: updatedStore.isOpen,
      updatedAt: updatedStore.updatedAt,
    });
  } catch (error) {
    console.error('Error updating store:', error);
    return internalError('Failed to update store');
  }
};

// DELETE /stores/{storeId} - Deletar loja
const deleteStore = async (event) => {
  try {
    const { storeId } = event.pathParameters || {};

    if (!storeId) {
      return badRequest('storeId is required');
    }

    const existingStore = await getItem(TABLE_NAME, {
      PK: `STORE#${storeId}`,
      SK: `STORE#${storeId}`,
    });

    if (!existingStore) {
      return notFound('Store not found');
    }

    await deleteItem(TABLE_NAME, {
      PK: `STORE#${storeId}`,
      SK: `STORE#${storeId}`,
    });

    await publishEvent({
      type: 'store.deleted',
      source: 'stores',
      data: { storeId },
    });

    return noContent();
  } catch (error) {
    console.error('Error deleting store:', error);
    return internalError('Failed to delete store');
  }
};

// Router
const handler = async (event) => {
  const { httpMethod, routeKey } = event.requestContext || {};
  const method = httpMethod || routeKey?.split(' ')[0];
  const hasStoreId = event.pathParameters?.storeId;

  switch (method) {
    case 'POST':
      return createStore(event);
    case 'GET':
      return hasStoreId ? getStore(event) : listStores(event);
    case 'PUT':
      return updateStore(event);
    case 'DELETE':
      return deleteStore(event);
    default:
      return badRequest(`Unsupported method: ${method}`);
  }
};

module.exports = { handler };
