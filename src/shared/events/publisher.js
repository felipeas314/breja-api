const { EventBridgeClient, PutEventsCommand } = require('@aws-sdk/client-eventbridge');

const client = new EventBridgeClient({});

const EVENT_BUS_NAME = process.env.EVENT_BUS_NAME || 'breja-api-dev-events';

const publishEvent = async ({ type, source, data }) => {
  const event = {
    version: '1.0',
    id: crypto.randomUUID(),
    source: `breja-api.${source}`,
    type,
    time: new Date().toISOString(),
    data,
  };

  const command = new PutEventsCommand({
    Entries: [
      {
        EventBusName: EVENT_BUS_NAME,
        Source: event.source,
        DetailType: event.type,
        Detail: JSON.stringify(event),
        Time: new Date(event.time),
      },
    ],
  });

  const response = await client.send(command);

  if (response.FailedEntryCount > 0) {
    throw new Error(`Failed to publish event: ${JSON.stringify(response.Entries)}`);
  }

  return event;
};

module.exports = { publishEvent };
