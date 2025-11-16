import { DynamoDBService } from "./services/dynamodb.service";
import { WebSocketService } from "./services/websocket.service";
import type {
  WebSocketEvent,
  LambdaResponse,
  MessagePayload,
} from "./types";

const dynamoDb = new DynamoDBService();

export const handler = async (
  event: WebSocketEvent
): Promise<LambdaResponse> => {
  const { routeKey, connectionId, domainName, stage } =
    event.requestContext;

  console.log(`Route: ${routeKey}, Connection: ${connectionId}`);

  try {
    switch (routeKey) {
      case "$connect":
        return await handleConnect(connectionId);

      case "$disconnect":
        return await handleDisconnect(connectionId);

      case "$default":
        return await handleMessage(
          connectionId,
          event.body || "{}",
          domainName,
          stage
        );

      default:
        return { statusCode: 400, body: "Unknown route" };
    }
  } catch (error) {
    console.error("Handler error:", error);
    return {
      statusCode: 500,
      body: JSON.stringify({ error: "Internal server error" }),
    };
  }
};

async function handleConnect(
  connectionId: string
): Promise<LambdaResponse> {
  await dynamoDb.saveConnection(connectionId);
  console.log(`Connection saved: ${connectionId}`);
  return { statusCode: 200, body: "Connected" };
}

async function handleDisconnect(
  connectionId: string
): Promise<LambdaResponse> {
  await dynamoDb.deleteConnection(connectionId);
  console.log(`Connection removed: ${connectionId}`);
  return { statusCode: 200, body: "Disconnected" };
}

async function handleMessage(
  connectionId: string,
  body: string,
  domainName: string,
  stage: string
): Promise<LambdaResponse> {
  const payload: MessagePayload = JSON.parse(body);

  const endpoint = `https://${domainName}/${stage}`;
  const wsService = new WebSocketService(endpoint);

  // Echo back to sender
  await wsService.sendMessage(connectionId, {
    type: "echo",
    message: `Received: ${payload.message}`,
    timestamp: new Date().toISOString(),
  });

  // Broadcast if requested
  if (payload.broadcast) {
    await wsService.broadcast(connectionId, {
      type: "broadcast",
      message: payload.message,
      from: connectionId.substring(0, 8),
      timestamp: new Date().toISOString(),
    });
  }

  return { statusCode: 200, body: "Message processed" };
}
