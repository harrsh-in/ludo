import type { ServerMessage } from './match-messages';

import { closeCodes } from './match-messages';

// The open socket of one person.
export interface Link {
  close: (code: number) => void;
  send: (message: ServerMessage) => void;
  // Of the session that opened it, to close it at its logout.
  tokenHash: string;
}

// Who of a match is online, one socket for each person.
export class Connections {
  readonly #links = new Map<string, Link>();

  get isAnyoneOnline(): boolean {
    return this.#links.size > 0;
  }

  has(playerId: string): boolean {
    return this.#links.has(playerId);
  }

  // A new socket of a person takes the place of their old one.
  add(playerId: string, link: Link): void {
    const old = this.#links.get(playerId);
    this.#links.set(playerId, link);
    old?.close(closeCodes.replaced);
  }

  // False for a socket that was replaced or closed by the server, which changes nothing.
  remove(playerId: string, link: Link): boolean {
    return this.#links.get(playerId) === link && this.#links.delete(playerId);
  }

  drop(playerId: string, code: number): void {
    const link = this.#links.get(playerId);
    this.#links.delete(playerId);
    link?.close(code);
  }

  closeAll(code: number): void {
    for (const playerId of this.#links.keys()) {
      this.drop(playerId, code);
    }
  }

  playersOf(tokenHash: string): string[] {
    return [...this.#links]
      .filter(([, link]) => link.tokenHash === tokenHash)
      .map(([playerId]) => playerId);
  }

  send(message: ServerMessage): void {
    for (const link of this.#links.values()) {
      link.send(message);
    }
  }
}
