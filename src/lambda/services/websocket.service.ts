import {
  ApiGatewayManagementApiClient,
  PostToConnectionCommand,
} from "@aws-sdk/client-apigatewaymanagementapi";
import { DynamoDBService } from "./dynamodb.service";

export class WebSocketService {
  private client: ApiGatewayManagementApiClient;
  private dynamoDb: DynamoDBService;

  constructor(endpoint: string) {
    const isLocal = process.env.LOCALSTACK_ENDPOINT;

    this.client = new ApiGatewayManagementApiClient({
      region: process.env.AWS_REGION || "us-east-1",
      endpoint: isLocal
        ? process.env.LOCALSTACK_ENDPOINT
        : endpoint,
      ...(isLocal && {
        credentials: {
          accessKeyId: process.env.AWS_ACCESS_KEY_ID || "test",
          secretAccessKey:
            process.env.AWS_SECRET_ACCESS_KEY || "test",
        },
      }),
    });

    this.dynamoDb = new DynamoDBService();
  }

  async sendMessage(
    connectionId: string,
    data: any
  ): Promise<boolean> {
    try {
      await this.client.send(
        new PostToConnectionCommand({
          ConnectionId: connectionId,
          Data: Buffer.from(JSON.stringify(data)),
        })
      );
      return true;
    } catch (error: any) {
      if (error.statusCode === 410) {
        console.log(
          `Connection ${connectionId} is stale, removing...`
        );
        await this.dynamoDb.deleteConnection(connectionId);
      }
      return false;
    }
  }

  async broadcast(
    senderConnectionId: string,
    data: any
  ): Promise<void> {
    const connections = await this.dynamoDb.getAllConnections();

    const sendPromises = connections
      .filter((conn) => conn.connectionId !== senderConnectionId)
      .map((conn) => this.sendMessage(conn.connectionId, data));

    await Promise.allSettled(sendPromises);
  }
}
