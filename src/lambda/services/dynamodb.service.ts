import {
  DeleteItemCommand,
  DynamoDBClient,
  PutItemCommand,
  ScanCommand,
} from "@aws-sdk/client-dynamodb";
import { marshall, unmarshall } from "@aws-sdk/util-dynamodb";
import type { Connection } from "../types";

export class DynamoDBService {
  private client: DynamoDBClient;
  private tableName: string;

  constructor() {
    this.tableName = process.env.AWS_TABLE_NAME || "WebSocketConnections";

    const isLocal = process.env.LOCALSTACK_ENDPOINT;

    this.client = new DynamoDBClient({
      region: process.env.AWS_REGION || "us-east-1",
      ...(isLocal && {
        endpoint: process.env.LOCALSTACK_ENDPOINT,
        credentials: {
          accessKeyId: process.env.AWS_ACCESS_KEY_ID || "test",
          secretAccessKey: process.env.AWS_SECRET_ACCESS_KEY || "test",
        },
      }),
    });
  }

  async saveConnection(connectionId: string): Promise<void> {
    const connection: Connection = {
      connectionId,
      timestamp: Date.now(),
    };

    await this.client.send(
      new PutItemCommand({
        TableName: this.tableName,
        Item: marshall(connection),
      })
    );
  }

  async deleteConnection(connectionId: string): Promise<void> {
    await this.client.send(
      new DeleteItemCommand({
        TableName: this.tableName,
        Key: marshall({ connectionId }),
      })
    );
  }

  async getAllConnections(): Promise<Connection[]> {
    const result = await this.client.send(
      new ScanCommand({
        TableName: this.tableName,
      })
    );

    return (result.Items || []).map((item) =>
      unmarshall(item)
    ) as Connection[];
  }
}
