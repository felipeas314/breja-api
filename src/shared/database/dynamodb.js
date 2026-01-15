const { DynamoDBClient } = require('@aws-sdk/client-dynamodb');
const { DynamoDBDocumentClient, GetCommand, PutCommand, UpdateCommand, DeleteCommand, QueryCommand } = require('@aws-sdk/lib-dynamodb');

const client = new DynamoDBClient({});
const docClient = DynamoDBDocumentClient.from(client);

const getItem = async (tableName, key) => {
  const command = new GetCommand({
    TableName: tableName,
    Key: key,
  });
  const response = await docClient.send(command);
  return response.Item;
};

const putItem = async (tableName, item) => {
  const command = new PutCommand({
    TableName: tableName,
    Item: item,
  });
  await docClient.send(command);
  return item;
};

const updateItem = async (tableName, key, updates) => {
  const updateExpressions = [];
  const expressionAttributeNames = {};
  const expressionAttributeValues = {};

  Object.entries(updates).forEach(([field, value], index) => {
    const attrName = `#field${index}`;
    const attrValue = `:value${index}`;
    updateExpressions.push(`${attrName} = ${attrValue}`);
    expressionAttributeNames[attrName] = field;
    expressionAttributeValues[attrValue] = value;
  });

  const command = new UpdateCommand({
    TableName: tableName,
    Key: key,
    UpdateExpression: `SET ${updateExpressions.join(', ')}`,
    ExpressionAttributeNames: expressionAttributeNames,
    ExpressionAttributeValues: expressionAttributeValues,
    ReturnValues: 'ALL_NEW',
  });

  const response = await docClient.send(command);
  return response.Attributes;
};

const deleteItem = async (tableName, key) => {
  const command = new DeleteCommand({
    TableName: tableName,
    Key: key,
  });
  await docClient.send(command);
};

const query = async (tableName, keyCondition, options = {}) => {
  const command = new QueryCommand({
    TableName: tableName,
    KeyConditionExpression: keyCondition.expression,
    ExpressionAttributeValues: keyCondition.values,
    ExpressionAttributeNames: keyCondition.names,
    IndexName: options.indexName,
    Limit: options.limit,
    ExclusiveStartKey: options.startKey,
  });

  const response = await docClient.send(command);
  return {
    items: response.Items,
    lastKey: response.LastEvaluatedKey,
  };
};

module.exports = {
  getItem,
  putItem,
  updateItem,
  deleteItem,
  query,
};
