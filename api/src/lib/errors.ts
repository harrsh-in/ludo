import type { FastifyError, FastifyReply, FastifyRequest } from 'fastify';

// An expected failure. Its message is safe to show to a user.
export class AppError extends Error {
  readonly code: string;
  readonly statusCode: number;

  constructor(code: string, message: string, statusCode: number) {
    super(message);
    this.code = code;
    this.statusCode = statusCode;
  }
}

// Every error is `{code, message}`, so the app reads one kind. The text of an unexpected one stays in the log, as it can hold SQL and what the user typed.
export async function handleError(
  error: FastifyError,
  request: FastifyRequest,
  reply: FastifyReply,
): Promise<FastifyReply> {
  const { statusCode = 500, code, message } = error;
  if (statusCode < 500 || error instanceof AppError) {
    return reply.code(statusCode).send({ code, message });
  }

  request.log.error({ error }, 'Request failed');
  return reply
    .code(500)
    .send({ code: 'INTERNAL_ERROR', message: 'Something went wrong' });
}
