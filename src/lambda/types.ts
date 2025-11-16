export interface WebSocketEvent {
  requestContext: {
    routeKey: string;
    connectionId: string;
    apiId: string;
    domainName: string;
    stage: string;
  };
  body?: string;
  isBase64Encoded: boolean;
}

export interface LambdaResponse {
  statusCode: number;
  body?: string;
}

export interface Connection {
  connectionId: string;
  timestamp: number;
  userId?: string;
}

export interface MessagePayload {
  message: string;
  broadcast?: boolean;
  action?: string;
}
